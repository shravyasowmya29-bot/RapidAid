import io
from fastapi import FastAPI, Query, Response
from fastapi.middleware.cors import CORSMiddleware
from fastapi.responses import StreamingResponse
from pydantic import BaseModel
from gtts import gTTS

app = FastAPI(title="RapidAid EMD Dispatcher Engine", version="3.5.0")

app.add_middleware(
    CORSMiddleware,
    allow_origins=["*"],
    allow_credentials=True,
    allow_methods=["*"],
    allow_headers=["*"],
)

class ScenarioRequest(BaseModel):
    text: str
    language: str = "en"
    session_stage: str = "INTAKE"
    country_mode: str = "IN"
    confidence_mode: str = "PANIC"  # "CONFIDENT", "PANIC", "HELPER"
    pending_protocol: str = ""

SUPPORTED_LANGS = {"en", "kn", "te", "hi", "ta", "ml"}

def detect_indic_language(text: str, fallback_lang: str) -> str:
    for ch in text:
        code = ord(ch)
        if 0x0C80 <= code <= 0x0CFF:
            return "kn"
        if 0x0C00 <= code <= 0x0C7F:
            return "te"
        if 0x0900 <= code <= 0x097F:
            return "hi"
        if 0x0B80 <= code <= 0x0BFF:
            return "ta"
        if 0x0D00 <= code <= 0x0D7F:
            return "ml"
    return fallback_lang if fallback_lang in SUPPORTED_LANGS else "en"

def classify_protocol(text: str) -> str:
    t = text.lower()
    has_helmet = any(k in t for k in ["helmet", "bike", "biker", "motorcycle", "ಹೆಲ್ಮೆಟ್", "బైక్", "हेलमेट", "ஹெல்மெட்", "ഹെൽമെറ്റ്"])
    has_bleed = any(k in t for k in ["bleed", "blood", "cut", "wound", "ರಕ್ತ", "రక్తం", "खून", "रक्त", "இரத்தம்", "രക്തം"])
    if has_helmet and has_bleed:
        return "BLEEDING_AND_HELMET"
    if any(k in t for k in ["seizure", "convulsion", "shaking", "fits", "ಮೂರ್ಛೆ", "ಫಿಟ್ಸ್", "మూర్ఛ", "दौरा", "मिर्गी", "வலிப்பு", "അപസ്മാരം"]):
        return "SEIZURE"
    if any(k in t for k in ["chok", "swallow", "airway", "ಉಸಿರು", "గొంతు", "दम", "गले", "மூச்சு", "ശ്വാസം"]):
        return "CHOKING"
    if any(k in t for k in ["neck", "spine", "spinal", "fell", "ಕುತ್ತಿಗೆ", "ಬೆನ್ನು", "మెడ", "गर्दन", "रीढ़", "கழுத்து", "കഴുത്ത്"]):
        return "SPINAL_CAUTION"
    if has_bleed:
        return "BLEEDING"
    if any(k in t for k in ["cpr", "heart", "pulse", "not breathing", "unresponsive", "collapsed"]):
        return "CPR"
    return ""

DISPATCH_QUESTIONS = {
    "CONSCIOUSNESS": {
        "en": {
            "panic": "Stay calm, I am right here with you. Step 1: Tap their shoulders firmly and shout 'Are you okay?' — Are they awake or responding?",
            "confident": "Dispatcher Check 1: Tap shoulders and shout. Is the victim responsive?",
            "options": ["YES — AWAKE", "NO — UNRESPONSIVE", "NOT SURE"],
        },
        "kn": {
            "panic": "ಗಾಬರಿಯಾಗಬೇಡಿ, ನಾನು ನಿಮ್ಮೊಂದಿಗಿದ್ದೇನೆ. ಹಂತ 1: ಅವರ ಭುಜಗಳನ್ನು ತಟ್ಟಿ 'ನೀವು ಚೆನ್ನಾಗಿದ್ದೀರಾ?' ಎಂದು ಜೋರಾಗಿ ಕೇಳಿ — ಅವರಿಗೆ ಪ್ರಜ್ಞೆ ಇದೆಯೇ?",
            "confident": "ಪರಿಶೀಲನೆ 1: ಭುಜ ತಟ್ಟಿ ಕೇಳಿ. ವ್ಯಕ್ತಿ ಪ್ರತಿಕ್ರಿಯಿಸುತ್ತಿದ್ದಾರೆಯೇ?",
            "options": ["ಹೌದು — ಪ್ರಜ್ಞೆ ಇದೆ (YES)", "ಇಲ್ಲ — ಪ್ರಜ್ಞೆಯಿಲ್ಲ (NO)", "ಖಚಿತವಿಲ್ಲ (NOT SURE)"],
        },
        "te": {
            "panic": "భయపడకండి, నేను మీకు సహాయం చేస్తున్నాను. దశ 1: వారి భుజాలను గట్టిగా తట్టి 'మీరు బాగున్నారా?' అని అడగండి — వారు స్పృహలో ఉన్నారా?",
            "confident": "తనిఖీ 1: భుజాలు తట్టి పిలవండి. బాధితుడు స్పందిస్తున్నారా?",
            "options": ["అవును — స్పృహ ఉంది (YES)", "కాదు — స్పృహ లేదు (NO)", "తెలియదు (NOT SURE)"],
        },
        "hi": {
            "panic": "घबराएं नहीं, मैं आपके साथ हूं। चरण 1: उनके कंधों को जोर से थपथपाएं और पूछें 'क्या आप ठीक हैं?' — क्या वे होश में हैं?",
            "confident": "जांच 1: कंधे थपथपाकर आवाज दें। क्या व्यक्ति प्रतिक्रिया दे रहा है?",
            "options": ["हाँ — होश में है (YES)", "नहीं — बेहोश है (NO)", "पता नहीं (NOT SURE)"],
        },
        "ta": {
            "panic": "பதறாதீர்கள், நான் உங்களுடன் இருக்கிறேன். படி 1: தோள்களைத் தட்டி 'நலமாக இருக்கிறீர்களா?' என்று கேளுங்கள் — சுயநினைவு உள்ளதா?",
            "confident": "சோதனை 1: தோள்களைத் தட்டி அழைக்கவும். பாதிக்கப்பட்டவர் பதிலளிக்கிறாரா?",
            "options": ["ஆம் — சுயநினைவு உள்ளது (YES)", "இல்லை — சுயநினைவில்லை (NO)", "தெரியவில்லை (NOT SURE)"],
        },
        "ml": {
            "panic": "പരിഭ്രമിക്കരുത്, ഞാൻ കൂടെയുണ്ട്. ഘട്ടം 1: തോളിൽ തട്ടി 'സുഖമാണോ?' എന്ന് ഉറക്കെ ചോദിക്കുക — അവർക്ക് ബോധമുണ്ടോ?",
            "confident": "പരിശോധന 1: തോളിൽ തട്ടി വിളിക്കുക. വ്യക്തി പ്രതികരിക്കുന്നുണ്ടോ?",
            "options": ["അതെ — ബോധമുണ്ട് (YES)", "അല്ല — ബോധമില്ല (NO)", "ഉറപ്പില്ല (NOT SURE)"],
        },
    },
    "BREATHING": {
        "en": {
            "panic": "Good, keep the phone on speaker. Step 2: Look closely at their chest for 5 seconds — Are they breathing normally, or just gasping?",
            "confident": "Dispatcher Check 2: Observe chest rise for 5 seconds. Normal breathing present?",
            "options": ["YES — BREATHING NORMALLY", "NO — NOT BREATHING / GASPING", "NOT SURE"],
        },
        "kn": {
            "panic": "ಸರಿ, ಫೋನ್ ಸ್ಪೀಕರ್‌ನಲ್ಲಿರಲಿ. ಹಂತ 2: 5 ಸೆಕೆಂಡುಗಳ ಕಾಲ ಅವರ ಎದೆಯನ್ನು ಗಮನಿಸಿ — ಅವರು ಸಾಮಾನ್ಯವಾಗಿ ಉಸಿರಾಡುತ್ತಿದ್ದಾರೆಯೇ?",
            "confident": "ಪರಿಶೀಲನೆ 2: 5 ಸೆಕೆಂಡ್ ಎದೆಯ ಚಲನೆ ಗಮನಿಸಿ. ಸಾಮಾನ್ಯ ಉಸಿರಾಟವಿದೆಯೇ?",
            "options": ["ಹೌದು — ಉಸಿರಾಡುತ್ತಿದ್ದಾರೆ (YES)", "ಇಲ್ಲ — ಉಸಿರಾಟವಿಲ್ಲ (NO)", "ಖಚಿತವಿಲ್ಲ (NOT SURE)"],
        },
        "te": {
            "panic": "సరే, ఫోన్ స్పీకర్‌లో ఉంచండి. దశ 2: 5 సెకన్ల పాటు వారి ఛాతీని గమనించండి — వారు సాధారణంగా శ్వాస తీసుకుంటున్నారా?",
            "confident": "తనిఖీ 2: 5 సెకన్లు ఛాతీ కదలిక చూడండి. సాధారణ శ్వాస ఉందా?",
            "options": ["అవును — శ్వాస ఉంది (YES)", "కాదు — శ్వాస లేదు (NO)", "తెలియదు (NOT SURE)"],
        },
        "hi": {
            "panic": "ठीक है, फोन स्पीकर पर रखें। चरण 2: 5 सेकंड तक उनके सीने को ध्यान से देखें — क्या वे सामान्य रूप से सांस ले रहे हैं?",
            "confident": "जांच 2: 5 सेकंड तक छाती की गति देखें। क्या सामान्य सांस चल रही है?",
            "options": ["हाँ — सांस चल रही है (YES)", "नहीं — सांस नहीं चल रही (NO)", "पता नहीं (NOT SURE)"],
        },
        "ta": {
            "panic": "சரி, போனை ஸ்பீக்கரில் வைக்கவும். படி 2: 5 வினாடிகள் மார்பைக் கவனியுங்கள் — சாதாரணமாக மூச்சு விடுகிறார்களா?",
            "confident": "சோதனை 2: 5 வினாடிகள் மார்பு அசைவைப் பார்க்கவும். சாதாரண சுவாசம் உள்ளதா?",
            "options": ["ஆம் — மூச்சு விடுகிறார் (YES)", "இல்லை — மூச்சு இல்லை (NO)", "தெரியவில்லை (NOT SURE)"],
        },
        "ml": {
            "panic": "ശരി, ഫോൺ സ്പീക്കറിൽ വെക്കുക. ഘട്ടം 2: 5 സെക്കൻഡ് നെഞ്ച് ശ്രദ്ധിക്കുക — സാധാരണ പോലെ ശ്വസിക്കുന്നുണ്ടോ?",
            "confident": "പരിശോധന 2: 5 സെക്കൻഡ് നെഞ്ചിന്റെ ചലനം നോക്കുക. സാധാരണ ശ്വാസമുണ്ടോ?",
            "options": ["അതെ — ശ്വസിക്കുന്നുണ്ട് (YES)", "അല്ല — ശ്വാസമില്ല (NO)", "ഉറപ്പില്ല (NOT SURE)"],
        },
    },
    "SECONDARY_TRIAGE": {
        "en": {
            "panic": "Okay, they are awake/breathing. Tell me what injury you see: Are they bleeding heavily, choking, having a seizure, or in a bike crash with a helmet?",
            "confident": "Airway/Breathing intact. Select primary trauma: Bleeding, Bike Crash + Helmet, Choking, Seizure, or Spine Pain.",
            "options": ["HEAVY BLEEDING", "BIKE CRASH + HELMET", "CHOKING", "SEIZURE", "NECK / SPINE PAIN"],
        },
        "kn": {
            "panic": "ಸರಿ, ಅವರಿಗೆ ಉಸಿರಾಟವಿದೆ. ಯಾವ ಗಾಯವಾಗಿದೆ ಎಂದು ತಿಳಿಸಿ: ತೀವ್ರ ರಕ್ತಸ್ರಾವ, ಬೈಕ್ ಅಪಘಾತ + ಹೆಲ್ಮೆಟ್, ಉಸಿರುಗಟ್ಟುವಿಕೆ, ಅಥವಾ ಫಿಟ್ಸ್?",
            "confident": "ಮುಖ್ಯ ಗಾಯವನ್ನು ಆಯ್ಕೆಮಾಡಿ: ರಕ್ತಸ್ರಾವ, ಬೈಕ್ ಅಪಘಾತ, ಉಸಿರುಗಟ್ಟುವಿಕೆ, ಅಥವಾ ಫಿಟ್ಸ್.",
            "options": ["ತೀವ್ರ ರಕ್ತಸ್ರಾವ (BLEEDING)", "ಬೈಕ್ ಅಪಘಾತ + ಹೆಲ್ಮೆಟ್", "ಉಸಿರುಗಟ್ಟುವಿಕೆ (CHOKING)", "ಫಿಟ್ಸ್ (SEIZURE)", "ಕುತ್ತಿಗೆ ನೋವು (SPINE)"],
        },
        "te": {
            "panic": "సరే, వారికి శ్వాస ఉంది. ఏమి జరిగిందో చెప్పండి: అధిక రక్తస్రావం, బైక్ ప్రమాదం + హెల్మెట్, గొంతులో ఇరుక్కోవడం, లేదా మూర్ఛ?",
            "confident": "ప్రధాన గాయాన్ని ఎంచుకోండి: రక్తస్రావం, బైక్ ప్రమాదం, చోకింగ్, మూర్ఛ, లేదా వెన్నెముక నొప్పి.",
            "options": ["తీవ్ర రక్తస్రావం (BLEEDING)", "బైక్ ప్రమాదం + హెల్మెట్", "గొంతులో ఇరుక్కోవడం (CHOKING)", "మూర్ఛ (SEIZURE)", "మెడ నొప్పి (SPINE)"],
        },
        "hi": {
            "panic": "ठीक है, वे सांस ले रहे हैं। बताएं क्या चोट लगी है: तेज खून बहना, बाइक दुर्घटना + हेलमेट, गला घुटना, या दौरा?",
            "confident": "मुख्य चोट चुनें: रक्तस्राव, बाइक दुर्घटना, चोकिंग, दौरा, या गर्दन दर्द।",
            "options": ["तेज रक्तस्राव (BLEEDING)", "बाइक दुर्घटना + हेलमेट", "गला घुटना (CHOKING)", "दौरा (SEIZURE)", "गर्दन दर्द (SPINE)"],
        },
        "ta": {
            "panic": "சரி, சுவாசம் உள்ளது. என்ன காயம் என்று சொல்லுங்கள்: அதிக இரத்தப்போக்கு, பைக் விபத்து + ஹெல்மெட், மூச்சுத்திணறல், அல்லது வலிப்பு?",
            "confident": "முக்கிய காயத்தைத் தேர்ந்தெடுக்கவும்: இரத்தப்போக்கு, பைக் விபத்து, மூச்சுத்திணறல், அல்லது வலிப்பு.",
            "options": ["இரத்தப்போக்கு (BLEEDING)", "பைக் விபத்து + ஹெல்மெட்", "மூச்சுத்திணறல் (CHOKING)", "வலிப்பு (SEIZURE)", "கழுத்து வலி (SPINE)"],
        },
        "ml": {
            "panic": "ശരി, ശ്വാസമുണ്ട്. എന്ത് പരിക്കാണ് ഉള്ളതെന്ന് പറയുക: അമിത രക്തസ്രാവം, ബൈക്ക് അപകടം + ഹെൽമെറ്റ്, ശ്വാസംമുട്ടൽ, അല്ലെങ്കിൽ അപസ്മാരം?",
            "confident": "പ്രധാന പരിക്ക് തിരഞ്ഞെടുക്കുക: രക്തസ്രാവം, ബൈക്ക് അപകടം, ശ്വാസംമുട്ടൽ, അല്ലെങ്കിൽ അപസ്മാരം.",
            "options": ["രക്തസ്രാവം (BLEEDING)", "ബൈക്ക് അപകടം + ഹെൽമെറ്റ്", "ശ്വാസംമുട്ടൽ (CHOKING)", "അപസ്മാരം (SEIZURE)", "കഴുത്ത് വേദന (SPINE)"],
        },
    },
}

HELPER_MODE_MESSAGE = {
    "en": "FIND A HELPER MODE ACTIVE: If you feel unable to perform first aid alone, shout 'HELP! MEDICAL EMERGENCY!' to nearby bystanders. Hand them this phone on speaker, ask one person to call 112/911, and tap below to open the visual guide together.",
    "kn": "ಸಹಾಯಕರನ್ನು ಹುಡುಕಿ: ನಿಮಗೆ ಒಬ್ಬರೇ ಮಾಡಲು ಸಾಧ್ಯವಾಗದಿದ್ದರೆ 'ಸಹಾಯ ಮಾಡಿ! ತುರ್ತು ಪರಿಸ್ಥಿತಿ!' ಎಂದು ಕೂಗಿ. ಒಬ್ಬರಿಗೆ 112 ಗೆ ಕರೆ ಮಾಡಲು ಹೇಳಿ ಮತ್ತು ಕೆಳಗಿನ ಮಾರ್ಗದರ್ಶಿ ತೆರೆಯಿರಿ.",
    "te": "సహాయకుడిని పిలవండి: మీరు ఒంటరిగా చేయలేకపోతే 'సహాయం చేయండి! అత్యవసర పరిస్థితి!' అని గట్టిగా పిలవండి. ఒకరిని 112 కి కాల్ చేయమని చెప్పి క్రింది గైడ్ తెరవండి.",
    "hi": "मददगार बुलाएं: यदि आप अकेले करने में असमर्थ हैं, तो जोर से 'मदद करें! मेडिकल इमरजेंसी!' चिल्लाएं। किसी को 112 पर कॉल करने को कहें और नीचे गाइड खोलें।",
    "ta": "உதவியாளரை அழையுங்கள்: தனியாக செய்ய முடியாவிட்டால் 'உதவி! அவசர நிலை!' என்று சத்தமாக அழையுங்கள். ஒருவரை 112-க்கு அழைக்கச் சொல்லி கீழே உள்ள வழிகாட்டியைத் திறக்கவும்.",
    "ml": "സഹായിയെ വിളിക്കുക: ഒറ്റയ്ക്ക് ചെയ്യാൻ കഴിയുന്നില്ലെങ്കിൽ 'സഹായിക്കൂ! അടിയന്തര സാഹചര്യം!' എന്ന് ഉറക്കെ വിളിക്കുക. ഒരാളോട് 112 വിളിക്കാൻ പറഞ്ഞ് താഴെയുള്ള ഗൈഡ് തുറക്കുക.",
}

@app.get("/")
def home():
    return {"message": "RapidAid EMD Dispatcher Engine v3.5 is Running!"}

@app.post("/api/analyze-scenario")
def analyze_scenario(req: ScenarioRequest):
    lang = detect_indic_language(req.text, req.language)
    t = req.text.lower()
    stage = req.session_stage.upper()
    detected_proto = classify_protocol(req.text) or req.pending_protocol

    is_yes = any(w in t for w in ["yes", "awake", "breathing normally", "ಹೌದು", "అవును", "हाँ", "ஆம்", "അതെ"])
    is_no = any(w in t for w in ["no", "unresponsive", "not breathing", "gasp", "not sure", "ಇಲ್ಲ", "ಖಚಿತವಿಲ್ಲ", "కాదు", "తెలియదు", "नहीं", "पता नहीं", "இல்லை", "தெரியவில்லை", "അല്ല", "ഉറപ്പില്ല"])

    # If user explicitly picked a specific injury card or named an injury directly
    if detected_proto in {"BLEEDING_AND_HELMET", "SEIZURE", "CHOKING", "SPINAL_CAUTION", "BLEEDING"} and stage == "INTAKE":
        # Ask quick safety/breathing check first like a real dispatcher, while keeping protocol ready
        q = DISPATCH_QUESTIONS["CONSCIOUSNESS"].get(lang, DISPATCH_QUESTIONS["CONSCIOUSNESS"]["en"])
        tone_key = "confident" if req.confidence_mode == "CONFIDENT" else "panic"
        reply = q[tone_key]
        if req.confidence_mode == "HELPER":
            reply = HELPER_MODE_MESSAGE.get(lang, HELPER_MODE_MESSAGE["en"])
        return {
            "detected_language": lang,
            "protocol": detected_proto,
            "next_stage": "CONSCIOUSNESS",
            "response": reply,
            "options": q["options"],
        }

    # Stage 1 -> Stage 2: Ask Consciousness Question
    if stage == "INTAKE":
        q = DISPATCH_QUESTIONS["CONSCIOUSNESS"].get(lang, DISPATCH_QUESTIONS["CONSCIOUSNESS"]["en"])
        tone_key = "confident" if req.confidence_mode == "CONFIDENT" else "panic"
        reply = HELPER_MODE_MESSAGE.get(lang, HELPER_MODE_MESSAGE["en"]) if req.confidence_mode == "HELPER" else q[tone_key]
        return {
            "detected_language": lang,
            "protocol": detected_proto or None,
            "next_stage": "CONSCIOUSNESS",
            "response": reply,
            "options": q["options"],
        }

    # Stage 2 -> Stage 3: User answered Consciousness check
    if stage == "CONSCIOUSNESS":
        if is_yes and not is_no:
            # Person is awake! Move to Secondary Trauma Triage (or launch known trauma protocol)
            if detected_proto:
                return {
                    "detected_language": lang,
                    "protocol": detected_proto,
                    "next_stage": "ACTIVE_RESCUE",
                    "response": "Understood — they are awake. Tap the red guide button below to start immediate step-by-step care while keeping them calm.",
                    "options": [],
                }
            q = DISPATCH_QUESTIONS["SECONDARY_TRIAGE"].get(lang, DISPATCH_QUESTIONS["SECONDARY_TRIAGE"]["en"])
            tone_key = "confident" if req.confidence_mode == "CONFIDENT" else "panic"
            return {
                "detected_language": lang,
                "protocol": None,
                "next_stage": "SECONDARY_TRIAGE",
                "response": q[tone_key],
                "options": q["options"],
            }
        else:
            # Unresponsive or Not Sure -> Must check breathing immediately!
            q = DISPATCH_QUESTIONS["BREATHING"].get(lang, DISPATCH_QUESTIONS["BREATHING"]["en"])
            tone_key = "confident" if req.confidence_mode == "CONFIDENT" else "panic"
            return {
                "detected_language": lang,
                "protocol": detected_proto or None,
                "next_stage": "BREATHING",
                "response": q[tone_key],
                "options": q["options"],
            }

    # Stage 3 -> Stage 4: User answered Breathing check (Agonal Gasp Override!)
    if stage == "BREATHING":
        if is_yes and not is_no:
            # Unresponsive BUT breathing normally -> Recovery Position / Secondary Injury Check
            final_proto = detected_proto or "SPINAL_CAUTION"
            return {
                "detected_language": lang,
                "protocol": final_proto,
                "next_stage": "ACTIVE_RESCUE",
                "response": "They are breathing normally. Protect their airway and spine — tap the red button below for immediate visual steps.",
                "options": [],
            }
        else:
            # Not breathing, gasping (Agonal Gasps), or Not Sure -> Immediate CPR!
            return {
                "detected_language": lang,
                "protocol": "CPR",
                "next_stage": "ACTIVE_RESCUE",
                "response": "CRITICAL: Absent breathing or agonal gasps detected. Start 110 BPM chest compressions immediately! Tap the red button below for live CPR pacing and video.",
                "options": [],
            }

    # Stage 4: Secondary Triage resolution
    final_proto = detected_proto or "BLEEDING"
    return {
        "detected_language": lang,
        "protocol": final_proto,
        "next_stage": "ACTIVE_RESCUE",
        "response": "Emergency pathway locked. Tap the red button below to follow the step-by-step visual and video rescue guide.",
        "options": [],
    }

@app.get("/api/tts")
def voice_stream(text: str = Query(..., min_length=1), lang: str = Query("en")):
    safe_lang = lang if lang in SUPPORTED_LANGS else "en"
    try:
        tts = gTTS(text=text, lang=safe_lang, slow=False)
        buffer = io.BytesIO()
        tts.write_to_fp(buffer)
        buffer.seek(0)
        return StreamingResponse(
            buffer,
            media_type="audio/mpeg",
            headers={"Content-Disposition": "inline; filename=speech.mp3"},
        )
    except Exception:
        return Response(status_code=503, content="TTS upstream unavailable")