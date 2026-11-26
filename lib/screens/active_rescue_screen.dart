import 'dart:async';
import 'dart:js' as js;
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:video_player/video_player.dart';

class ActiveRescueScreen extends StatefulWidget {
  final String protocolKey;
  final String language;
  final List<String>? localizedSteps;
  final String? imageAsset;
  final String? videoAsset;

  const ActiveRescueScreen({
    super.key,
    required this.protocolKey,
    required this.language,
    this.localizedSteps,
    this.imageAsset,
    this.videoAsset,
  });

  @override
  State<ActiveRescueScreen> createState() => _ActiveRescueScreenState();
}

class _ActiveRescueScreenState extends State<ActiveRescueScreen> {
  int _currentStep = 0;
  bool _showVideo = true;
  VideoPlayerController? _videoController;
  bool _videoInitialized = false;

  Timer? _metronomeTimer;
  Timer? _stopwatchTimer;
  bool _pulseBeat = false;
  int _elapsedSeconds = 0;

  late List<String> _steps;
  late String _imagePath;
  late String _videoPath;

  static const Map<String, Map<String, List<String>>> _offlineProtocols = {
    'CPR': {
      'en': [
        'Check scene safety, put phone on speakerphone, and lay the person flat on their back on a firm surface.',
        'Kneel beside the chest, place the heel of one hand on the center of the chest, interlock your other hand on top, and lock elbows straight.',
        'Push hard and fast—2 inches deep—at 110 compressions per minute following the pulse, allowing full chest recoil.',
        'If vomiting occurs, briefly log-roll onto their side to drain fluid, then immediately resume compressions until paramedics arrive.',
      ],
      'kn': [
        'ಸುತ್ತಮುತ್ತಲಿನ ಸುರಕ್ಷತೆ ಗಮನಿಸಿ, ಫೋನ್ ಸ್ಪೀಕರ್ ಆನ್ ಮಾಡಿ ಮತ್ತು ವ್ಯಕ್ತಿಯನ್ನು ಗಟ್ಟಿಯಾದ ನೆಲದ ಮೇಲೆ ಅಂಗಾತ ಮಲಗಿಸಿ.',
        'ಎದೆಯ ಪಕ್ಕದಲ್ಲಿ ಮಂಡಿಯೂರಿ ಕುಳಿತು, ಒಂದು ಅಂಗೈಯನ್ನು ಎದೆಯ ಮಧ್ಯದಲ್ಲಿ ಇರಿಸಿ, ಇನ್ನೊಂದು ಕೈಯನ್ನು ಅದರ ಮೇಲೆ ಇಟ್ಟು ಬೆರಳುಗಳನ್ನು ಜೋಡಿಸಿ.',
        'ಮೊಣಕೈಗಳನ್ನು ನೇರವಾಗಿಟ್ಟು, ನಿಮಿಷಕ್ಕೆ 110 ಬಾರಿ ಎದೆಯನ್ನು 2 ಇಂಚು ಆಳಕ್ಕೆ ವೇಗವಾಗಿ ಒತ್ತಿರಿ.',
        'ವಾಂತಿಯಾದರೆ ವ್ಯಕ್ತಿಯನ್ನು ಒಂದು ಪಕ್ಕಕ್ಕೆ ತಿರುಗಿಸಿ ಬಾಯಿ ಸ್ವಚ್ಛಗೊಳಿಸಿ, ತಕ್ಷಣವೇ ಮತ್ತೆ ಎದೆಯ ಒತ್ತಡ ಮುಂದುವರಿಸಿ.',
      ],
      'te': [
        'పరిసరాల భద్రతను గమనించి, ఫోన్ స్పీకర్ ఆన్ చేసి వ్యక్తిని గట్టి నేలపై వెల్లకిలా పడుకోబెట్టండి.',
        'ఛాతీ పక్కన మోకాళ్లపై కూర్చుని, ఒక అరచేతిని ఛాతీ మధ్యలో ఉంచి రెండో చేతిని దానిపై పెట్టి వేళ్లను కలపండి.',
        'మోచేతులను నిటారుగా ఉంచి, నిమిషానికి 110 సార్లు ఛాతీని 2 అంగుళాల లోతుకు గట్టిగా నొక్కండి.',
        'వాంతి అయితే వ్యక్తిని పక్కకు తిప్పి నోరు శుభ్రం చేసి, వెంటనే మళ్లీ ఛాతీ ఒత్తిడి కొనసాగించండి.',
      ],
      'hi': [
        'आसपास की सुरक्षा जांचें, फोन स्पीकर पर रखें और व्यक्ति को सख्त जमीन पर पीठ के बल सीधा लिटाएं।',
        'छाती के पास घुटनों के बल बैठें, एक हथेली को छाती के बीच रखें, दूसरा हाथ ऊपर रखकर उंगलियां फंसाएं और कोहनियां सीधी रखें।',
        'पल्स के साथ 110 प्रति मिनट की गति से छाती को 2 इंच गहरा और तेज दबाएं।',
        'यदि उल्टी हो, तो व्यक्ति को करवट पर लिटाकर मुंह साफ करें और तुरंत सीपीआर फिर से शुरू करें।',
      ],
      'ta': [
        'சுற்றுப்புற பாதுகாப்பை உறுதி செய்து, போனை ஸ்பீக்கரில் போட்டு நபரை கடினமான தரையில் மல்லாக்க படுக்க வைக்கவும்.',
        'மார்புக்கு அருகில் மண்டியிட்டு, ஒரு உள்ளங்கையை மார்பின் மையத்தில் வைத்து மற்றொரு கையை மேல் வைத்து விரல்களை கோர்க்கவும்.',
        'முழங்கைகளை நேராக வைத்து நிமிடத்திற்கு 110 முறை மார்பை 2 அங்குல ஆழத்திற்கு அழுத்தவும்.',
        'வாந்தி ஏற்பட்டால் ஒரு பக்கமாக சாய்த்து வாயை சுத்தம் செய்து உடனடியாக மீண்டும் மார்பு அழுத்தத்தை தொடரவும்.',
      ],
      'ml': [
        'സുരക്ഷ ഉറപ്പാക്കി ഫോൺ സ്പീക്കറിലിട്ട് വ്യക്തിയെ ഉറപ്പുള്ള നിലത്ത് മലർത്തി കിടത്തുക.',
        'നെഞ്ചിന് സമീപം മുട്ടുകുത്തി ഒരു കൈപ്പത്തി നെഞ്ചിന്റെ മധ്യഭാഗത്തും മറ്റേ കൈ അതിന് മുകളിലും വെച്ച് വിരലുകൾ കോർക്കുക.',
        'കൈമുട്ടുകൾ വളയ്ക്കാതെ മിനിറ്റിൽ 110 തവണ നെഞ്ച് 2 ഇഞ്ച് താഴ്ചയിൽ ശക്തമായി അമർത്തുക.',
        'ഛർദ്ദിക്കുകയാണെങ്കിൽ ഒരു വശത്തേക്ക് ചരിച്ചു കിടത്തി വായ വൃത്തിയാക്കിയ ശേഷം ഉടൻ CPR തുടരുക.',
      ],
    },
    'BLEEDING': {
      'en': [
        'Expose the wound and place a clean cloth, sterile gauze, or folded shirt directly over the bleeding site.',
        'Press down firmly and continuously with both palms. Do NOT lift the cloth to check if bleeding has stopped.',
        'If blood soaks through, place another clean cloth layer on top without removing the first and keep pressing firmly.',
      ],
      'kn': [
        'ರಕ್ತಸ್ರಾವವಾಗುತ್ತಿರುವ ಗಾಯದ ಮೇಲೆ ಸ್ವಚ್ಛವಾದ ಬಟ್ಟೆಯನ್ನು ನೇರವಾಗಿ ಇರಿಸಿ.',
        'ಎರಡೂ ಅಂಗೈಗಳಿಂದ ಗಟ್ಟಿಯಾಗಿ ಒತ್ತಿ ಹಿಡಿಯಿರಿ. ರಕ್ತ ನಿಂತಿದೆಯೇ ಎಂದು ನೋಡಲು ಬಟ್ಟೆಯನ್ನು ಎತ್ತಬೇಡಿ.',
        'ರಕ್ತ ಬಟ್ಟೆಯನ್ನು ಒದ್ದೆ ಮಾಡಿದರೆ, ಮೊದಲ ಬಟ್ಟೆ ತೆಗೆಯದೆ ಅದರ ಮೇಲೆ ಇನ್ನೊಂದು ಬಟ್ಟೆ ಇಟ್ಟು ಒತ್ತಡ ಮುಂದುವರಿಸಿ.',
      ],
      'te': [
        'రక్తస్రావం అవుతున్న గాయంపై శుభ్రమైన గుడ్డను నేరుగా ఉంచండి.',
        'రెండు అరచేతులతో గట్టిగా నొక్కి పట్టండి. రక్తం ఆగిందో లేదో చూడటానికి గుడ్డను ఎత్తవద్దు.',
        'గుడ్డ రక్తంతో తడిసిపోతే, మొదటి గుడ్డ తీయకుండా దానిపై మరో గుడ్డ వేసి ఒత్తిడి కొనసాగించండి.',
      ],
      'hi': [
        'खून बहने वाले घाव पर सीधे साफ कपड़ा या पट्टी रखें।',
        'दोनों हथेलियों से जोर से और लगातार दबाएं। खून रुका है या नहीं यह देखने के लिए कपड़ा न हटाएं।',
        'यदि कपड़ा खून से भीग जाए, तो पहला कपड़ा हटाए बिना ऊपर एक और कपड़ा रखकर दबाते रहें।',
      ],
      'ta': [
        'இரத்தம் வடியும் காயத்தின் மீது சுத்தமான துணியை நேரடியாக வைக்கவும்.',
        'இரு உள்ளங்கைகளாலும் அழுத்தமாக பிடிக்கவும். இரத்தம் நின்றதா என பார்க்க துணியை எடுக்க வேண்டாம்.',
        'துணி நனைந்தால், முதல் துணியை அகற்றாமல் அதன் மேல் இன்னொரு துணியை வைத்து தொடர்ந்து அழுத்தவும்.',
      ],
      'ml': [
        'രക്തം വരുന്ന മുറിവിന് മുകളിൽ വൃത്തിയുള്ള തുണി നേരിട്ട് വെക്കുക.',
        'ഇരു കൈപ്പത്തികളും ഉപയോഗിച്ച് ശക്തമായി അമർത്തുക. രക്തം നിന്നോ എന്നറിയാൻ തുണി ഉയർത്തരുത്.',
        'തുണി നനഞ്ഞാൽ ആദ്യത്തെ തുണി മാറ്റാതെ അതിന് മുകളിൽ മറ്റൊരു തുണി വെച്ച് അമർത്തുന്നത് തുടരുക.',
      ],
    },
    'BLEEDING_AND_HELMET': {
      'en': [
        'PRIORITY 1 (SPINE LOCK): Leave the helmet on. Hold both sides of the helmet firmly to keep head and neck aligned.',
        'PRIORITY 2 (BLEEDING): Apply firm direct palm pressure using clean cloth layers onto the bleeding wound.',
        'Do NOT twist, lift, or move the victim\'s body until ambulance spinal immobilization arrives.',
      ],
      'kn': [
        'ಆದ್ಯತೆ 1 (ಬೆನ್ನುಮೂಳೆ ರಕ್ಷಣೆ): ಹೆಲ್ಮೆಟ್ ತೆಗೆಯಬೇಡಿ. ತಲೆ ಮತ್ತು ಕುತ್ತಿಗೆ ಅಲ್ಲಾಡದಂತೆ ಹೆಲ್ಮೆಟ್ ಎರಡೂ ಬದಿ ಸ್ಥಿರವಾಗಿ ಹಿಡಿಯಿರಿ.',
        'ಆದ್ಯತೆ 2 (ರಕ್ತಸ್ರಾವ ನಿಯಂತ್ರಣ): ಸ್ವಚ್ಛವಾದ ಬಟ್ಟೆಯಿಂದ ರಕ್ತಸ್ರಾವವಾಗುವ ಗಾಯದ ಮೇಲೆ ಗಟ್ಟಿಯಾಗಿ ಒತ್ತಿರಿ.',
        'ಆಂಬ್ಯುಲೆನ್ಸ್ ಬರುವವರೆಗೆ ಗಾಯಾಳುವಿನ ದೇಹವನ್ನು ತಿರುಗಿಸಬೇಡಿ ಅಥವಾ ಎತ್ತಬೇಡಿ.',
      ],
      'te': [
        'ప్రాధాన్యత 1 (వెన్నెముక రక్షణ): హెల్మెట్ తీయకండి. తల మరియు మెడ కదలకుండా హెల్మెట్ రెండు వైపులా స్థిరంగా పట్టుకోండి.',
        'ప్రాధాన్యత 2 (రక్తస్రావం): శుభ్రమైన గుడ్డతో రక్తస్రావం అవుతున్న గాయంపై గట్టిగా నొక్కండి.',
        'అంబులెన్స్ వచ్చే వరకు బాధితుడి శరీరాన్ని కదపవద్దు.',
      ],
      'hi': [
        'प्राथमिकता 1 (रीढ़ की सुरक्षा): हेलमेट लगा रहने दें। सिर और गर्दन को सीधा रखने के लिए हेलमेट के दोनों किनारे पकड़ें।',
        'प्राथमिकता 2 (रक्तस्राव नियंत्रण): साफ कपड़े से खून बहने वाले घाव पर जोर से दबाव डालें।',
        'एम्बुलेंस आने तक घायल व्यक्ति के शरीर को न हिलाएं।',
      ],
      'ta': [
        'முன்னுரிமை 1 (முதுகெலும்பு பாதுகாப்பு): ஹெல்மெட்டை அகற்ற வேண்டாம். தலையையும் கழுத்தையும் அசையாமல் பிடிக்கவும்.',
        'முன்னுரிமை 2 (இரத்தப்போக்கு): சுத்தமான துணியால் காயத்தின் மீது அழுத்தமாக பிடிக்கவும்.',
        'ஆம்புலன்ஸ் வரும் வரை பாதிக்கப்பட்டவரை நகர்த்த வேண்டாம்.',
      ],
      'ml': [
        'മുൻഗണന 1 (നട്ടെല്ല് സംരക്ഷണം): ഹെൽമെറ്റ് ഊരരുത്. തലയും കഴുത്തും അനങ്ങാതെ ഹെൽമെറ്റിന്റെ ഇരുവശവും പിടിക്കുക.',
        'മുൻഗണന 2 (രക്തസ്രാവം): വൃത്തിയുള്ള തുണി ഉപയോഗിച്ച് മുറിവിൽ ശക്തമായി അമർത്തുക.',
        'ആംബുലൻസ് എത്തുന്നത് വരെ രോഗിയെ അനക്കരുത്.',
      ],
    },
    'SEIZURE': {
      'en': [
        'Move furniture and sharp objects away. Place a folded jacket or soft cloth under their head.',
        'DO NOT restrain their shaking limbs and NEVER force spoons, fingers, or water into their mouth.',
        'Once convulsions stop, gently roll them onto their side (Recovery Position) and monitor breathing.',
      ],
      'kn': [
        'ಸುತ್ತಮುತ್ತಲಿನ ಚೂಪಾದ ವಸ್ತುಗಳನ್ನು ಸರಿಸಿ. ತಲೆಯ ಕೆಳಗೆ ಮಡಚಿದ ಬಟ್ಟೆ ಇರಿಸಿ.',
        'ಕೈಕಾಲುಗಳನ್ನು ಬಲವಾಗಿ ಹಿಡಿಯಬೇಡಿ ಮತ್ತು ಬಾಯಿಗೆ ಚಮಚ, ಬೆರಳು ಅಥವಾ ನೀರು ಹಾಕಬೇಡಿ.',
        'ನಡುಕ ನಿಂತ ನಂತರ ಅವರನ್ನು ಒಂದು ಪಕ್ಕಕ್ಕೆ ತಿರುಗಿಸಿ ಮಲಗಿಸಿ ಮತ್ತು ಉಸಿರಾಟ ಗಮನಿಸಿ.',
      ],
      'te': [
        'చుట్టుపక్కల ఉన్న పదునైన వస్తువులను తొలగించండి. తల కింద మడిచిన గుడ్డ ఉంచండి.',
        'కాళ్లు చేతులను గట్టిగా పట్టుకోవద్దు మరియు నోట్లో చెంచా, వేళ్లు లేదా నీరు పెట్టవద్దు.',
        'వణుకు ఆగిన తర్వాత వారిని ఒక పక్కకు తిప్పి పడుకోబెట్టి శ్వాసను గమనించండి.',
      ],
      'hi': [
        'आसपास से फर्नीचर और नुकीली चीजें हटा दें। सिर के नीचे मुड़ा हुआ कपड़ा रखें।',
        'हाथ-पैरों को जबरदस्ती न रोकें और मुंह में चम्मच, उंगली या पानी बिल्कुल न डालें।',
        'झटके रुकने पर व्यक्ति को करवट के बल लिटाएं और सांस की जांच करें।',
      ],
      'ta': [
        'அருகிலுள்ள கூர்மையான பொருட்களை அகற்றவும். தலையின் கீழ் மடித்த துணியை வைக்கவும்.',
        'கைகால்களை அழுத்திப் பிடிக்க வேண்டாம்; வாயில் கரண்டி, விரல் அல்லது தண்ணீர் கொடுக்க வேண்டாம்.',
        'வலிப்பு நின்றதும் ஒரு பக்கமாக சாய்த்து படுக்க வைத்து சுவாசத்தைக் கண்காணிக்கவும்.',
      ],
      'ml': [
        'ചുറ്റുമുള്ള മൂർച്ചയുള്ള വസ്തുക്കൾ മാറ്റുക. തലയ്ക്ക് താഴെ മടക്കിയ തുണി വെക്കുക.',
        'കൈകാലുകൾ ബലമായി പിടിച്ചു നിർത്തരുത്; വായിൽ സ്പൂണോ വിരലോ വെള്ളമോ നൽകരുത്.',
        'വിറയൽ നിന്ന ശേഷം അവരെ ഒരു വശത്തേക്ക് ചരിച്ചു കിടത്തി ശ്വാസം നിരീക്ഷിക്കുക.',
      ],
    },
    'CHOKING': {
      'en': [
        'Lean the person forward and deliver 5 sharp blows between the shoulder blades using the heel of your hand.',
        'Stand behind them, place a closed fist just above the navel, grasp it with your other hand, and pull inward and upward 5 times.',
        'Alternate 5 back blows and 5 abdominal thrusts until the object is expelled—if unresponsive, start CPR.',
      ],
      'kn': [
        'ವ್ಯಕ್ತಿಯನ್ನು ಮುಂದಕ್ಕೆ ಬಾಗಿಸಿ ಭುಜದ ಎಲುಬುಗಳ ನಡುವೆ ಅಂಗೈಯಿಂದ 5 ಬಾರಿ ಬಲವಾಗಿ ತಟ್ಟಿ.',
        'ಹಿಂದೆ ನಿಂತು ಹೊಕ್ಕುಳಿನ ಸ್ವಲ್ಪ ಮೇಲೆ ಮುಷ್ಟಿ ಇರಿಸಿ, ಇನ್ನೊಂದು ಕೈಯಿಂದ ಹಿಡಿದು ಒಳಕ್ಕೆ ಮತ್ತು ಮೇಲಕ್ಕೆ 5 ಬಾರಿ ಎಳೆಯಿರಿ.',
        'ಗಂಟಲಿನಲ್ಲಿ ಸಿಲುಕಿದ ವಸ್ತು ಹೊರಬರುವವರೆಗೆ ಇದನ್ನು ಪುನರಾವರ್ತಿಸಿ.',
      ],
      'te': [
        'వ్యక్తిని ముందుకు వంచి భుజాల మధ్య అరచేతితో 5 సార్లు గట్టిగా తట్టండి.',
        'వెనుక నిలబడి బొడ్డు పైన పిడికిలి ఉంచి, రెండో చేతితో పట్టుకుని లోపలికి, పైకి 5 సార్లు లాగండి.',
        'ఇరుక్కున్న పదార్థం బయటకు వచ్చే వరకు ఇలా చేస్తూ ఉండండి.',
      ],
      'hi': [
        'व्यक्ति को आगे झुकाएं और कंधों के बीच हथेली से 5 तेज थपकियां मारें।',
        'पीछे खड़े होकर नाभि के ठीक ऊपर मुट्ठी रखें, दूसरे हाथ से पकड़ें और 5 बार अंदर और ऊपर की ओर झटका दें।',
        'फंसी हुई वस्तु बाहर निकलने तक इसे दोहराते रहें।',
      ],
      'ta': [
        'நபரை முன்னோக்கி சாய்த்து தோள்பட்டைகளுக்கு இடையில் உள்ளங்கையால் 5 முறை தட்டவும்.',
        'பின்னால் நின்று தொப்புளுக்கு மேல் கைமுட்டியை வைத்து, மற்றொரு கையால் பிடித்து 5 முறை உள்நோக்கி மேல்நோக்கி இழுக்கவும்.',
        'அடைத்த பொருள் வெளியேறும் வரை இதைத் தொடரவும்.',
      ],
      'ml': [
        'വ്യക്തിയെ മുന്നോട്ട് ചരിച്ച് തോളെല്ലുകൾക്കിടയിൽ കൈപ്പത്തി കൊണ്ട് 5 തവണ ശക്തമായി തട്ടുക.',
        'പിന്നിൽ നിന്ന് പൊക്കിളിന് മുകളിലായി മുഷ്ടി വെച്ച് മറ്റേ കൈകൊണ്ട് പിടിച്ച് 5 തവണ ഉള്ളിലേക്കും മുകളിലേക്കും വലിക്കുക.',
        'തടസ്സം മാറുന്നത് വരെ ഇത് ആവർത്തിക്കുക.',
      ],
    },
  };

  @override
  void initState() {
    super.initState();
    final safeKey =
        _offlineProtocols.containsKey(widget.protocolKey) ? widget.protocolKey : 'CPR';
    final protoMap = _offlineProtocols[safeKey]!;
    final localFallback = protoMap[widget.language] ?? protoMap['en']!;

    _steps = (widget.localizedSteps != null && widget.localizedSteps!.isNotEmpty)
        ? widget.localizedSteps!
        : localFallback;

    _imagePath = widget.imageAsset ?? _defaultImage(safeKey);
    _videoPath = widget.videoAsset ?? _defaultVideo(safeKey);

    _initVideoPlayer();
    _startClinicalTimers(safeKey);
    _speakCurrentStep();
  }

  void _startClinicalTimers(String activeKey) {
    _stopwatchTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) {
        setState(() => _elapsedSeconds++);
      }
    });

    if (activeKey == 'CPR') {
      _metronomeTimer =
          Timer.periodic(const Duration(milliseconds: 545), (_) {
        if (mounted) {
          setState(() => _pulseBeat = !_pulseBeat);
        }
      });
    }
  }

  String _formatDuration(int totalSeconds) {
    final mins = (totalSeconds ~/ 60).toString().padLeft(2, '0');
    final secs = (totalSeconds % 60).toString().padLeft(2, '0');
    return '$mins:$secs';
  }

  String _defaultImage(String key) {
    switch (key) {
      case 'BLEEDING':
        return 'assets/images/bleeding_guide.png';
      case 'BLEEDING_AND_HELMET':
        return 'assets/images/spinal_guide.png';
      case 'SEIZURE':
        return 'assets/images/seizure_guide.png';
      case 'CHOKING':
        return 'assets/images/choking_guide.png';
      default:
        return 'assets/images/cpr_guide.png';
    }
  }

  String _defaultVideo(String key) {
    switch (key) {
      case 'BLEEDING':
        return 'assets/videos/bleeding_demo.mp4';
      case 'BLEEDING_AND_HELMET':
        return 'assets/videos/helmet_spine_demo.mp4';
      case 'SEIZURE':
        return 'assets/videos/seizure_demo.mp4';
      case 'CHOKING':
        return 'assets/videos/choking_demo.mp4';
      default:
        return 'assets/videos/cpr_demo.mp4';
    }
  }

  Future<void> _initVideoPlayer() async {
    try {
      final controller = VideoPlayerController.asset(_videoPath);
      await controller.initialize();
      await controller.setLooping(true);
      await controller.setVolume(0.0);
      await controller.play();
      if (mounted) {
        setState(() {
          _videoController = controller;
          _videoInitialized = true;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() => _videoInitialized = false);
      }
    }
  }

  String _toBcp47(String lang) {
    switch (lang) {
      case 'kn':
        return 'kn-IN';
      case 'te':
        return 'te-IN';
      case 'hi':
        return 'hi-IN';
      case 'ta':
        return 'ta-IN';
      case 'ml':
        return 'ml-IN';
      default:
        return 'en-US';
    }
  }

  void _stopAudio() {
    if (kIsWeb) {
      js.context.callMethod('eval', [
        """
        if (window.rapidAidAudio) {
          window.rapidAidAudio.pause();
          window.rapidAidAudio.currentTime = 0;
        }
        if (window.speechSynthesis) {
          window.speechSynthesis.cancel();
        }
        """
      ]);
    }
  }

  void _speakCurrentStep() {
    if (!kIsWeb) return;
    _stopAudio();
    final stepText = _steps[_currentStep];
    final encoded = Uri.encodeComponent(stepText);
    final lang = widget.language;
    final bcpLang = _toBcp47(lang);
    final url = "http://127.0.0.1:8000/api/tts?text=$encoded&lang=$lang";

    js.context['_rapidAidTtsText'] = stepText;
    js.context['_rapidAidTtsLang'] = bcpLang;
    js.context['_rapidAidTtsUrl'] = url;

    js.context.callMethod('eval', [
      """
      (function() {
        var audio = new Audio(window._rapidAidTtsUrl);
        window.rapidAidAudio = audio;
        audio.onerror = function() {
          if ('speechSynthesis' in window) {
            var u = new SpeechSynthesisUtterance(window._rapidAidTtsText || '');
            u.lang = window._rapidAidTtsLang || 'en-US';
            window.speechSynthesis.speak(u);
          }
        };
        audio.play().catch(function() {
          if ('speechSynthesis' in window) {
            var u = new SpeechSynthesisUtterance(window._rapidAidTtsText || '');
            u.lang = window._rapidAidTtsLang || 'en-US';
            window.speechSynthesis.speak(u);
          }
        });
      })();
      """
    ]);
  }

  Future<void> _replayDemonstration() async {
    if (_videoInitialized && _videoController != null) {
      await _videoController!.seekTo(Duration.zero);
      await _videoController!.play();
      if (mounted) setState(() {});
    }
    _speakCurrentStep();
  }

  @override
  void dispose() {
    _stopAudio();
    _metronomeTimer?.cancel();
    _stopwatchTimer?.cancel();
    _videoController?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isCpr = widget.protocolKey == 'CPR';

    return Scaffold(
      backgroundColor: const Color(0xFF0B1120),
      appBar: AppBar(
        backgroundColor: const Color(0xFF111827),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_rounded, color: Colors.white),
          onPressed: () {
            _stopAudio();
            Navigator.pop(context);
          },
        ),
        title: Text(
          '${widget.protocolKey} (${widget.language.toUpperCase()})',
          style:
              const TextStyle(color: Colors.white, fontWeight: FontWeight.w900),
        ),
        actions: [
          Container(
            margin: const EdgeInsets.symmetric(vertical: 10, horizontal: 6),
            padding: const EdgeInsets.symmetric(horizontal: 10),
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: const Color(0xFF1E293B),
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: Colors.white24),
            ),
            child: Row(
              children: [
                const Icon(Icons.timer_outlined,
                    color: Colors.amberAccent, size: 16),
                const SizedBox(width: 4),
                Text(
                  _formatDuration(_elapsedSeconds),
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w800,
                    fontSize: 13,
                  ),
                ),
              ],
            ),
          ),
          IconButton(
            tooltip: 'Repeat Voice in ${widget.language.toUpperCase()}',
            icon: const Icon(Icons.volume_up_rounded, color: Colors.amberAccent),
            onPressed: _speakCurrentStep,
          ),
        ],
      ),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            if (isCpr) ...[
              AnimatedContainer(
                duration: const Duration(milliseconds: 220),
                width: double.infinity,
                padding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                decoration: BoxDecoration(
                  color: _pulseBeat
                      ? const Color(0xFFDC2626)
                      : const Color(0xFF7F1D1D),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.favorite_rounded, color: Colors.white, size: 22),
                    SizedBox(width: 10),
                    Text(
                      '110 BPM CPR METRONOME — PUSH ON PULSE',
                      style: TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w900,
                        fontSize: 13.5,
                        letterSpacing: 0.6,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
            ],

            Expanded(
              flex: 5,
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: const Color(0xFF1E293B),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: Colors.white12),
                ),
                child: Column(
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text(
                          'VISUAL & VIDEO DEMONSTRATION',
                          style: TextStyle(
                            color: Colors.white70,
                            fontWeight: FontWeight.w800,
                            fontSize: 12,
                          ),
                        ),
                        SegmentedButton<bool>(
                          segments: const [
                            ButtonSegment<bool>(
                              value: true,
                              icon: Icon(Icons.videocam_rounded, size: 16),
                              label: Text('Video + Diagram'),
                            ),
                            ButtonSegment<bool>(
                              value: false,
                              icon: Icon(Icons.image_rounded, size: 16),
                              label: Text('Diagram Only'),
                            ),
                          ],
                          selected: {_showVideo},
                          onSelectionChanged: (val) {
                            setState(() => _showVideo = val.first);
                          },
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Expanded(
                      child: Row(
                        children: [
                          if (_showVideo) ...[
                            Expanded(
                              child: ClipRRect(
                                borderRadius: BorderRadius.circular(12),
                                child: Container(
                                  color: Colors.black,
                                  child: _videoInitialized &&
                                          _videoController != null
                                      ? Stack(
                                          alignment: Alignment.bottomRight,
                                          children: [
                                            Center(
                                              child: AspectRatio(
                                                aspectRatio: _videoController!
                                                    .value.aspectRatio,
                                                child: VideoPlayer(
                                                    _videoController!),
                                              ),
                                            ),
                                            IconButton(
                                              icon: Icon(
                                                _videoController!
                                                        .value.isPlaying
                                                    ? Icons.pause_circle_filled
                                                    : Icons.play_circle_filled,
                                                color: Colors.white,
                                                size: 32,
                                              ),
                                              onPressed: () {
                                                setState(() {
                                                  _videoController!
                                                          .value.isPlaying
                                                      ? _videoController!
                                                          .pause()
                                                      : _videoController!
                                                          .play();
                                                });
                                              },
                                            ),
                                          ],
                                        )
                                      : Column(
                                          mainAxisAlignment:
                                              MainAxisAlignment.center,
                                          children: [
                                            const Icon(
                                                Icons.ondemand_video_rounded,
                                                color: Colors.redAccent,
                                                size: 42),
                                            const SizedBox(height: 8),
                                            Text(
                                              'Process Video:\n$_videoPath',
                                              textAlign: TextAlign.center,
                                              style: const TextStyle(
                                                  color: Colors.white70,
                                                  fontSize: 12),
                                            ),
                                          ],
                                        ),
                                ),
                              ),
                            ),
                            const SizedBox(width: 12),
                          ],
                          Expanded(
                            child: ClipRRect(
                              borderRadius: BorderRadius.circular(12),
                              child: Container(
                                color: Colors.white,
                                padding: const EdgeInsets.all(8),
                                child: Image.asset(
                                  _imagePath,
                                  fit: BoxFit.contain,
                                  errorBuilder: (context, error, stackTrace) =>
                                      Center(
                                    child: Text(
                                      'Diagram: $_imagePath',
                                      style: const TextStyle(
                                          color: Colors.black87),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),

            const SizedBox(height: 14),

            Expanded(
              flex: 3,
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  color: const Color(0xFF1E293B),
                  borderRadius: BorderRadius.circular(16),
                  border:
                      Border.all(color: const Color(0xFFEF4444), width: 1.5),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      'STEP ${_currentStep + 1} OF ${_steps.length}',
                      style: const TextStyle(
                        color: Color(0xFFF87171),
                        fontWeight: FontWeight.w900,
                        fontSize: 13,
                        letterSpacing: 1.0,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Expanded(
                      child: SingleChildScrollView(
                        child: Text(
                          _steps[_currentStep],
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 18.5,
                            fontWeight: FontWeight.w700,
                            height: 1.4,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),

            const SizedBox(height: 14),

            Row(
              children: [
                Expanded(
                  child: SizedBox(
                    height: 52,
                    child: OutlinedButton.icon(
                      style: OutlinedButton.styleFrom(
                        foregroundColor: Colors.white,
                        side: const BorderSide(color: Colors.white24),
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12)),
                      ),
                      icon: const Icon(Icons.arrow_back_rounded),
                      label: const Text('PREVIOUS'),
                      onPressed: _currentStep > 0
                          ? () {
                              setState(() => _currentStep--);
                              _speakCurrentStep();
                            }
                          : null,
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: SizedBox(
                    height: 52,
                    child: ElevatedButton.icon(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF2563EB),
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12)),
                      ),
                      icon: const Icon(Icons.replay_rounded, size: 20),
                      label: const Text(
                        'SHOW ME AGAIN',
                        style: TextStyle(
                            fontWeight: FontWeight.w800, fontSize: 12.5),
                      ),
                      onPressed: _replayDemonstration,
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: SizedBox(
                    height: 52,
                    child: ElevatedButton.icon(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFFDC2626),
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12)),
                      ),
                      icon: const Icon(Icons.arrow_forward_rounded),
                      label: Text(_currentStep < _steps.length - 1
                          ? 'NEXT STEP'
                          : 'REPEAT STEP 1'),
                      onPressed: () {
                        setState(() {
                          _currentStep = (_currentStep + 1) % _steps.length;
                        });
                        _speakCurrentStep();
                      },
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}