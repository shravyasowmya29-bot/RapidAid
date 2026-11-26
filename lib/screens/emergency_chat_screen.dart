import 'dart:async';
import 'dart:convert';
import 'dart:js' as js;
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'active_rescue_screen.dart';

typedef JsonMap = Map<String, dynamic>;

class EmergencyChatScreen extends StatefulWidget {
  const EmergencyChatScreen({super.key});

  @override
  State<EmergencyChatScreen> createState() => _EmergencyChatScreenState();
}

class _EmergencyChatScreenState extends State<EmergencyChatScreen> {
  final TextEditingController _controller = TextEditingController();
  final ScrollController _scrollController = ScrollController();

  final List<JsonMap> _messages = [];
  String _selectedLang = 'en';
  String _countryMode = 'IN';
  String _accessMode = 'STANDARD'; // 'STANDARD', 'DEAF', 'BLIND'
  String _confidenceMode = 'PANIC'; // 'PANIC', 'CONFIDENT', 'HELPER'
  String _sessionStage = 'INTAKE';
  String? _pendingProtocol;
  bool _isLoading = false;
  bool _showQuickGrid = true;
  bool _isListening = false;

  Timer? _inactivityTimer;
  bool _hasPromptedBlindOrPanic = false;
  String _locationLabel = '📍 Locating GPS for 112...';

  final Map<String, String> _languages = const {
    'en': 'English',
    'kn': 'ಕನ್ನಡ',
    'te': 'తెలుగు',
    'hi': 'हिंदी',
    'ta': 'தமிழ்',
    'ml': 'മലയാളം',
  };

  static const Map<String, String> _welcomeDisplayText = {
    'en':
        'RAPIDAID DISPATCHER ON LINE.\nPut your phone on SPEAKERPHONE now to keep both hands free. Tell me what happened, or tap an emergency below so I can guide you step by step.',
    'kn':
        'ರಾಪಿಡ್ ಏಡ್ ತುರ್ತು ಡಿಸ್ಪ್ಯಾಚರ್ ಸಿದ್ಧರಿದ್ದಾರೆ.\nಎರಡೂ ಕೈಗಳು ಮುಕ್ತವಾಗಿರಲು ಫೋನ್ ಅನ್ನು ಸ್ಪೀಕರ್‌ಫೋನ್‌ನಲ್ಲಿ ಇರಿಸಿ. ಏನಾಗಿದೆ ಎಂದು ಹೇಳಿ ಅಥವಾ ಕೆಳಗಿನ ತುರ್ತು ಪರಿಸ್ಥಿತಿ ಆಯ್ಕೆಮಾಡಿ.',
    'te':
        'రాపిడ్ ఎయిడ్ ఎమర్జెన్సీ డిస్పాచర్ సిద్ధంగా ఉన్నారు.\nరెండు చేతులు ఖాళీగా ఉంచడానికి మీ ఫోన్‌ను స్పీకర్‌ఫోన్‌లో పెట్టండి. ఏమి జరిగిందో చెప్పండి లేదా క్రింది అత్యవసర పరిస్థితిని ఎంచుకోండి.',
    'hi':
        'रैपिड एड इमरजेंसी डिस्पैचर लाइन पर हैं।\nदोनों हाथ खाली रखने के लिए फोन को स्पीकरफोन पर रखें। बताएं क्या हुआ है या नीचे आपात स्थिति चुनें।',
    'ta':
        'ரேபிட் எய்ட் அவசர டிஸ்பாட்சர் தயாராக உள்ளார்.\nஇரு கைகளையும் சுதந்திரமாக வைத்திருக்க போனை ஸ்பீக்கர்ஃபோனில் வைக்கவும். என்ன நடந்தது என்று சொல்லுங்கள்.',
    'ml':
        'റാപ്പിഡ് എയ്ഡ് എമർജൻസി ഡിസ്പാച്ചർ തയ്യാറാണ്.\nഇരു കൈകളും സ്വതന്ത്രമാക്കാൻ ഫോൺ സ്പീക്കർഫോണിൽ ഇടുക. എന്ത് സംഭവിച്ചു എന്ന് പറയുക.',
  };

  static const Map<String, String> _welcomeSpokenText = {
    'en':
        'Rapid Aid emergency dispatcher on line. Put your phone on speakerphone now to keep both hands free. Tell me what happened, or tap an emergency below.',
    'kn':
        'ರಾಪಿಡ್ ಏಡ್ ತುರ್ತು ಡಿಸ್ಪ್ಯಾಚರ್ ಸಿದ್ಧರಿದ್ದಾರೆ. ಫೋನ್ ಅನ್ನು ಸ್ಪೀಕರ್‌ಫೋನ್‌ನಲ್ಲಿ ಇರಿಸಿ. ಏನಾಗಿದೆ ಎಂದು ಹೇಳಿ.',
    'te':
        'రాపిడ్ ఎయిడ్ ఎమర్జెన్సీ డిస్పాచర్ సిద్ధంగా ఉన్నారు. మీ ఫోన్‌ను స్పీకర్‌ఫోన్‌లో పెట్టండి. ఏమి జరిగిందో చెప్పండి.',
    'hi':
        'रैपिड एड इमरजेंसी डिस्पैचर लाइन पर हैं। फोन को स्पीकरफोन पर रखें। बताएं क्या हुआ है।',
    'ta':
        'ரேபிட் எய்ட் அவசர டிஸ்பாட்சர் தயாராக உள்ளார். போனை ஸ்பீக்கர்ஃபோனில் வைக்கவும். என்ன நடந்தது என்று சொல்லுங்கள்.',
    'ml':
        'റാപ്പിഡ് എയ്ഡ് എമർജൻസി ഡിസ്പാച്ചർ തയ്യാറാണ്. ഫോൺ സ്പീക്കർഫോണിൽ ഇടുക. എന്ത് സംഭവിച്ചു എന്ന് പറയുക.',
  };

  static const Map<String, Map<String, String>> _signLanguageGuides = {
    'DEFAULT': {
      'sign_title': 'ISL / ASL SIGN GUIDE: EMERGENCY & HELP',
      'gesture_1':
          '🆘 HELP: Place closed fist (thumb up) on open flat palm and lift both hands upward.',
      'gesture_2':
          '📞 CALL 112: Form "Y" handshape (thumb + pinky out) and hold next to ear.',
      'gesture_3':
          '✋ STAY CALM: Hold both open palms facing down and gently press downward.',
    },
    'CPR': {
      'sign_title': 'ISL / ASL SIGN GUIDE: HEART / CPR',
      'gesture_1': '❤️ HEART: Tap center of chest with middle finger.',
      'gesture_2':
          '🙌 PUSH CHEST: Place one flat hand over the other and press downward rhythmically (110 BPM).',
      'gesture_3':
          '😮‍💨 BREATHE: Place both hands on chest and move outward/inward to check breathing.',
    },
    'BLEEDING': {
      'sign_title': 'ISL / ASL SIGN GUIDE: BLEEDING & PRESSURE',
      'gesture_1':
          '🩸 BLOOD: Wiggle fingers downward from hand to indicate flowing blood.',
      'gesture_2':
          '✊ PRESS FIRM: Press open palm firmly onto opposite forearm/wound and hold steady.',
    },
    'BLEEDING_AND_HELMET': {
      'sign_title': 'ISL / ASL SIGN GUIDE: DO NOT REMOVE HELMET',
      'gesture_1':
          '🚫 STOP / DO NOT: Cross both wrists in an "X" or wave open palm firmly side-to-side.',
      'gesture_2':
          '🪖 HEAD / NECK STILL: Place both hands beside head and hold completely still.',
    },
    'SEIZURE': {
      'sign_title': 'ISL / ASL SIGN GUIDE: SEIZURE SAFETY',
      'gesture_1':
          '🛡️ PROTECT HEAD: Cup both hands behind head like a cushion.',
      'gesture_2':
          '🚫 MOUTH CLEAR: Point to mouth and shake head "NO" — never insert objects.',
    },
    'CHOKING': {
      'sign_title': 'ISL / ASL SIGN GUIDE: CHOKING',
      'gesture_1':
          '🤲 THROAT: Clutch throat with thumb and index finger (universal choking sign).',
      'gesture_2':
          '👊 THRUST UP: Make a fist above navel and pull inward & upward 5 times.',
    },
  };

  static const Map<String, Map<String, String>> _uiLabels = {
    'en': {
      'select_header': 'DESCRIBE SITUATION OR TAP EMERGENCY TO START DISPATCH',
      'open_guide': 'OPEN STEP-BY-STEP VISUAL & VIDEO GUIDE',
      'hint': 'Tell dispatcher what happened or tap Voice Assistant...',
    },
    'kn': {
      'select_header': 'ಪರಿಸ್ಥಿತಿ ವಿವರಿಸಿ ಅಥವಾ ತುರ್ತು ಕಾರ್ಡ್ ಒತ್ತಿರಿ',
      'open_guide': 'ಹಂತ-ಹಂತದ ದೃಶ್ಯ ಮತ್ತು ವೀಡಿಯೊ ಮಾರ್ಗದರ್ಶಿ ತೆರೆಯಿರಿ',
      'hint': 'ಡಿಸ್ಪ್ಯಾಚರ್‌ಗೆ ಏನಾಗಿದೆ ಎಂದು ತಿಳಿಸಿ...',
    },
    'te': {
      'select_header': 'పరిస్థితిని వివరించండి లేదా అత్యవసర కార్డు నొక్కండి',
      'open_guide': 'దశలవారీ విజువల్ & వీడియో గైడ్ తెరవండి',
      'hint': 'డిస్పాచర్‌కు ఏమి జరిగిందో చెప్పండి...',
    },
    'hi': {
      'select_header': 'स्थिति बताएं या आपातकालीन कार्ड चुनें',
      'open_guide': 'चरण-दर-चरण विज़ुअल और वीडियो गाइड खोलें',
      'hint': 'डिस्पैचर को बताएं क्या हुआ है...',
    },
    'ta': {
      'select_header': 'சூழ்நிலையை விவரிக்கவும் அல்லது அவசர அட்டையைத் தட்டவும்',
      'open_guide': 'படிப்படியான காட்சி & வீடியோ வழிகாட்டியைத் திறக்கவும்',
      'hint': 'டிஸ்பாட்சரிடம் என்ன நடந்தது என்று சொல்லுங்கள்...',
    },
    'ml': {
      'select_header': 'സാഹചര്യം വിവരിക്കുക അല്ലെങ്കിൽ അടിയന്തര കാർഡ് അമർത്തുക',
      'open_guide': 'ഘട്ടം ഘട്ടമായുള്ള വിഷ്വൽ & വീഡിയോ ഗൈഡ് തുറക്കുക',
      'hint': 'ഡിസ്പാച്ചറോട് എന്ത് സംഭവിച്ചു എന്ന് പറയുക...',
    },
  };

  static const Map<String, Map<String, JsonMap>> _localizedContent = {
    'CPR': {
      'en': {
        'title': 'Not Breathing / CPR',
        'subtitle': 'Unresponsive & no pulse',
        'steps': [
          'Check scene safety, put phone on speakerphone, and lay the person flat on their back on a firm surface.',
          'Kneel beside the chest, place the heel of one hand on the center of the chest, interlock your other hand on top, and lock elbows straight.',
          'Push hard and fast—2 inches deep—at 110 compressions per minute following the pulse, allowing full chest recoil.',
          'If vomiting occurs, briefly log-roll onto their side to drain fluid, then immediately resume compressions until paramedics arrive.',
        ],
      },
      'kn': {
        'title': 'ಉಸಿರಾಡುತ್ತಿಲ್ಲ / CPR',
        'subtitle': 'ಪ್ರಜ್ಞೆಯಿಲ್ಲ & ನಾಡಿಮಿಡಿತವಿಲ್ಲ',
        'steps': [
          'ಸುತ್ತಮುತ್ತಲಿನ ಸುರಕ್ಷತೆ ಗಮನಿಸಿ, ಫೋನ್ ಸ್ಪೀಕರ್ ಆನ್ ಮಾಡಿ ಮತ್ತು ವ್ಯಕ್ತಿಯನ್ನು ಗಟ್ಟಿಯಾದ ನೆಲದ ಮೇಲೆ ಅಂಗಾತ ಮಲಗಿಸಿ.',
          'ಎದೆಯ ಪಕ್ಕದಲ್ಲಿ ಮಂಡಿಯೂರಿ ಕುಳಿತು, ಒಂದು ಅಂಗೈಯನ್ನು ಎದೆಯ ಮಧ್ಯದಲ್ಲಿ ಇರಿಸಿ, ಇನ್ನೊಂದು ಕೈಯನ್ನು ಅದರ ಮೇಲೆ ಇಟ್ಟು ಬೆರಳುಗಳನ್ನು ಜೋಡಿಸಿ.',
          'ಮೊಣಕೈಗಳನ್ನು ನೇರವಾಗಿಟ್ಟು, ನಿಮಿಷಕ್ಕೆ 110 ಬಾರಿ ಎದೆಯನ್ನು 2 ಇಂಚು ಆಳಕ್ಕೆ ವೇಗವಾಗಿ ಒತ್ತಿರಿ.',
          'ವಾಂತಿಯಾದರೆ ವ್ಯಕ್ತಿಯನ್ನು ಒಂದು ಪಕ್ಕಕ್ಕೆ ತಿರುಗಿಸಿ ಬಾಯಿ ಸ್ವಚ್ಛಗೊಳಿಸಿ, ತಕ್ಷಣವೇ ಮತ್ತೆ ಎದೆಯ ಒತ್ತಡ ಮುಂದುವರಿಸಿ.',
        ],
      },
      'te': {
        'title': 'శ్వాస ఆడటం లేదు / CPR',
        'subtitle': 'స్పృహ లేదు & నాడి లేదు',
        'steps': [
          'పరిసరాల భద్రతను గమనించి, ఫోన్ స్పీకర్ ఆన్ చేసి వ్యక్తిని గట్టి నేలపై వెల్లకిలా పడుకోబెట్టండి.',
          'ఛాతీ పక్కన మోకాళ్లపై కూర్చుని, ఒక అరచేతిని ఛాతీ మధ్యలో ఉంచి రెండో చేతిని దానిపై పెట్టి వేళ్లను కలపండి.',
          'మోచేతులను నిటారుగా ఉంచి, నిమిషానికి 110 సార్లు ఛాతీని 2 అంగుళాల లోతుకు గట్టిగా నొక్కండి.',
          'వాంతి అయితే వ్యక్తిని పక్కకు తిప్పి నోరు శుభ్రం చేసి, వెంటనే మళ్లీ ఛాతీ ఒత్తిడి కొనసాగించండి.',
        ],
      },
      'hi': {
        'title': 'सांस नहीं चल रही / CPR',
        'subtitle': 'बेहोश और नब्ज नहीं',
        'steps': [
          'आसपास की सुरक्षा जांचें, फोन स्पीकर पर रखें और व्यक्ति को सख्त जमीन पर पीठ के बल सीधा लिटाएं।',
          'छाती के पास घुटनों के बल बैठें, एक हथेली को छाती के बीच रखें, दूसरा हाथ ऊपर रखकर उंगलियां फंसाएं और कोहनियां सीधी रखें।',
          'पल्स के साथ 110 प्रति मिनट की गति से छाती को 2 इंच गहरा और तेज दबाएं।',
          'यदि उल्टी हो, तो व्यक्ति को करवट पर लिटाकर मुंह साफ करें और तुरंत सीपीआर फिर से शुरू करें।',
        ],
      },
      'ta': {
        'title': 'மூச்சு இல்லை / CPR',
        'subtitle': 'சுயநினைவு & நாடித்துடிப்பு இல்லை',
        'steps': [
          'சுற்றுப்புற பாதுகாப்பை உறுதி செய்து, போனை ஸ்பீக்கரில் போட்டு நபரை கடினமான தரையில் மல்லாக்க படுக்க வைக்கவும்.',
          'மார்புக்கு அருகில் மண்டியிட்டு, ஒரு உள்ளங்கையை மார்பின் மையத்தில் வைத்து மற்றொரு கையை மேல் வைத்து விரல்களை கோர்க்கவும்.',
          'முழங்கைகளை நேராக வைத்து நிமிடத்திற்கு 110 முறை மார்பை 2 அங்குல ஆழத்திற்கு அழுத்தவும்.',
          'வாந்தி ஏற்பட்டால் ஒரு பக்கமாக சாய்த்து வாயை சுத்தம் செய்து உடனடியாக மீண்டும் மார்பு அழுத்தத்தை தொடரவும்.',
        ],
      },
      'ml': {
        'title': 'ശ്വാസമില്ല / CPR',
        'subtitle': 'ബോധമില്ല & നാഡിമിടിപ്പില്ല',
        'steps': [
          'സുരക്ഷ ഉറപ്പാക്കി ഫോൺ സ്പീക്കറിലിട്ട് വ്യക്തിയെ ഉറപ്പുള്ള നിലത്ത് മലർത്തി കിടത്തുക.',
          'നെഞ്ചിന് സമീപം മുട്ടുകുത്തി ഒരു കൈപ്പത്തി നെഞ്ചിന്റെ മധ്യഭാഗത്തും മറ്റേ കൈ അതിന് മുകളിലും വെച്ച് വിരലുകൾ കോർക്കുക.',
          'കൈമുട്ടുകൾ വളയ്ക്കാതെ മിനിറ്റിൽ 110 തവണ നെഞ്ച് 2 ഇഞ്ച് താഴ്ചയിൽ ശക്തമായി അമർത്തുക.',
          'ഛർദ്ദിക്കുകയാണെങ്കിൽ ഒരു വശത്തേക്ക് ചരിച്ചു കിടത്തി വായ വൃത്തിയാക്കിയ ശേഷം ഉടൻ CPR തുടരുക.',
        ],
      },
    },
    'BLEEDING': {
      'en': {
        'title': 'Severe Bleeding',
        'subtitle': 'Heavy blood loss / deep cut',
        'steps': [
          'Expose the wound and place a clean cloth, sterile gauze, or folded shirt directly over the bleeding site.',
          'Press down firmly and continuously with both palms. Do NOT lift the cloth to check if bleeding has stopped.',
          'If blood soaks through, place another clean cloth layer on top without removing the first and keep pressing firmly.',
        ],
      },
      'kn': {
        'title': 'ತೀವ್ರ ರಕ್ತಸ್ರಾವ',
        'subtitle': 'ಹೆಚ್ಚು ರಕ್ತ ನಷ್ಟ / ಆಳವಾದ ಗಾಯ',
        'steps': [
          'ರಕ್ತಸ್ರಾವವಾಗುತ್ತಿರುವ ಗಾಯದ ಮೇಲೆ ಸ್ವಚ್ಛವಾದ ಬಟ್ಟೆಯನ್ನು ನೇರವಾಗಿ ಇರಿಸಿ.',
          'ಎರಡೂ ಅಂಗೈಗಳಿಂದ ಗಟ್ಟಿಯಾಗಿ ಒತ್ತಿ ಹಿಡಿಯಿರಿ. ರಕ್ತ ನಿಂತಿದೆಯೇ ಎಂದು ನೋಡಲು ಬಟ್ಟೆಯನ್ನು ಎತ್ತಬೇಡಿ.',
          'ರಕ್ತ ಬಟ್ಟೆಯನ್ನು ಒದ್ದೆ ಮಾಡಿದರೆ, ಮೊದಲ ಬಟ್ಟೆ ತೆಗೆಯದೆ ಅದರ ಮೇಲೆ ಇನ್ನೊಂದು ಬಟ್ಟೆ ಇಟ್ಟು ಒತ್ತಡ ಮುಂದುವರಿಸಿ.',
        ],
      },
      'te': {
        'title': 'తీవ్ర రక్తస్రావం',
        'subtitle': 'అధిక రక్తస్రావం / లోతైన గాయం',
        'steps': [
          'రక్తస్రావం అవుతున్న గాయంపై శుభ్రమైన గుడ్డను నేరుగా ఉంచండి.',
          'రెండు అరచేతులతో గట్టిగా నొక్కి పట్టండి. రక్తం ఆగిందో లేదో చూడటానికి గుడ్డను ఎత్తవద్దు.',
          'గుడ్డ రక్తంతో తడిసిపోతే, మొదటి గుడ్డ తీయకుండా దానిపై మరో గుడ్డ వేసి ఒత్తిడి కొనసాగించండి.',
        ],
      },
      'hi': {
        'title': 'गंभीर रक्तस्राव',
        'subtitle': 'तेज खून बहना / गहरा घाव',
        'steps': [
          'खून बहने वाले घाव पर सीधे साफ कपड़ा या पट्टी रखें।',
          'दोनों हथेलियों से जोर से और लगातार दबाएं। खून रुका है या नहीं यह देखने के लिए कपड़ा न हटाएं।',
          'यदि कपड़ा खून से भीग जाए, तो पहला कपड़ा हटाए बिना ऊपर एक और कपड़ा रखकर दबाते रहें।',
        ],
      },
      'ta': {
        'title': 'கடுமையான இரத்தப்போக்கு',
        'subtitle': 'அதிக இரத்த இழப்பு / ஆழமான வெட்டு',
        'steps': [
          'இரத்தம் வடியும் காயத்தின் மீது சுத்தமான துணியை நேரடியாக வைக்கவும்.',
          'இரு உள்ளங்கைகளாலும் அழுத்தமாக பிடிக்கவும். இரத்தம் நின்றதா என பார்க்க துணியை எடுக்க வேண்டாம்.',
          'துணி நனைந்தால், முதல் துணியை அகற்றாமல் அதன் மேல் இன்னொரு துணியை வைத்து தொடர்ந்து அழுத்தவும்.',
        ],
      },
      'ml': {
        'title': 'കഠിനമായ രക്തസ്രാവം',
        'subtitle': 'അമിത രക്തനഷ്ടം / ആഴത്തിലുള്ള മുറിവ്',
        'steps': [
          'രക്തം വരുന്ന മുറിവിന് മുകളിൽ വൃത്തിയുള്ള തുണി നേരിട്ട് വെക്കുക.',
          'ഇരു കൈപ്പത്തികളും ഉപയോഗിച്ച് ശക്തമായി അമർത്തുക. രക്തം നിന്നോ എന്നറിയാൻ തുണി ഉയർത്തരുത്.',
          'തുണി നനഞ്ഞാൽ ആദ്യത്തെ തുണി മാറ്റാതെ അതിന് മുകളിൽ മറ്റൊരു തുണി വെച്ച് അമർത്തുന്നത് തുടരുക.',
        ],
      },
    },
    'BLEEDING_AND_HELMET': {
      'en': {
        'title': 'Bike Crash + Helmet',
        'subtitle': 'Bleeding with helmet on',
        'steps': [
          'PRIORITY 1 (SPINE LOCK): Leave the helmet on. Hold both sides of the helmet firmly to keep head and neck aligned.',
          'PRIORITY 2 (BLEEDING): Apply firm direct palm pressure using clean cloth layers onto the bleeding wound.',
          'Do NOT twist, lift, or move the victim\'s body until ambulance spinal immobilization arrives.',
        ],
      },
      'kn': {
        'title': 'ಬೈಕ್ ಅಪಘಾತ + ಹೆಲ್ಮೆಟ್',
        'subtitle': 'ಹೆಲ್ಮೆಟ್ ಧರಿಸಿ ರಕ್ತಸ್ರಾವ',
        'steps': [
          'ಆದ್ಯತೆ 1 (ಬೆನ್ನುಮೂಳೆ ರಕ್ಷಣೆ): ಹೆಲ್ಮೆಟ್ ತೆಗೆಯಬೇಡಿ. ತಲೆ ಮತ್ತು ಕುತ್ತಿಗೆ ಅಲ್ಲಾಡದಂತೆ ಹೆಲ್ಮೆಟ್ ಎರಡೂ ಬದಿ ಸ್ಥಿರವಾಗಿ ಹಿಡಿಯಿರಿ.',
          'ಆದ್ಯತೆ 2 (ರಕ್ತಸ್ರಾವ ನಿಯಂತ್ರಣ): ಸ್ವಚ್ಛವಾದ ಬಟ್ಟೆಯಿಂದ ರಕ್ತಸ್ರಾವವಾಗುವ ಗಾಯದ ಮೇಲೆ ಗಟ್ಟಿಯಾಗಿ ಒತ್ತಿರಿ.',
          'ಆಂಬ್ಯುಲೆನ್ಸ್ ಬರುವವರೆಗೆ ಗಾಯಾಳುವಿನ ದೇಹವನ್ನು ತಿರುಗಿಸಬೇಡಿ ಅಥವಾ ಎತ್ತಬೇಡಿ.',
        ],
      },
      'te': {
        'title': 'బైక్ ప్రమాదం + హెల్మెట్',
        'subtitle': 'హెల్మెట్‌తో రక్తస్రావం',
        'steps': [
          'ప్రాధాన్యత 1 (వెన్నెముక రక్షణ): హెల్మెట్ తీయకండి. తల మరియు మెడ కదలకుండా హెల్మెట్ రెండు వైపులా స్థిరంగా పట్టుకోండి.',
          'ప్రాధాన్యత 2 (రక్తస్రావం): శుభ్రమైన గుడ్డతో రక్తస్రావం అవుతున్న గాయంపై గట్టిగా నొక్కండి.',
          'అంబులెన్స్ వచ్చే వరకు బాధితుడి శరీరాన్ని కదపవద్దు.',
        ],
      },
      'hi': {
        'title': 'बाइक दुर्घटना + हेलमेट',
        'subtitle': 'हेलमेट के साथ रक्तस्राव',
        'steps': [
          'प्राथमिकता 1 (रीढ़ की सुरक्षा): हेलमेट लगा रहने दें। सिर और गर्दन को सीधा रखने के लिए हेलमेट के दोनों किनारे पकड़ें।',
          'प्राथमिकता 2 (रक्तस्राव नियंत्रण): साफ कपड़े से खून बहने वाले घाव पर जोर से दबाव डालें।',
          'एम्बुलेंस आने तक घायल व्यक्ति के शरीर को न हिलाएं।',
        ],
      },
      'ta': {
        'title': 'பைக் விபத்து + ஹெல்மெட்',
        'subtitle': 'ஹெல்மெட்டுடன் இரத்தப்போக்கு',
        'steps': [
          'முன்னுரிமை 1 (முதுகெலும்பு பாதுகாப்பு): ஹெல்மெட்டை அகற்ற வேண்டாம். தலையையும் கழுத்தையும் அசையாமல் பிடிக்கவும்.',
          'முன்னுரிமை 2 (இரத்தப்போக்கு): சுத்தமான துணியால் காயத்தின் மீது அழுத்தமாக பிடிக்கவும்.',
          'ஆம்புலன்ஸ் வரும் வரை பாதிக்கப்பட்டவரை நகர்த்த வேண்டாம்.',
        ],
      },
      'ml': {
        'title': 'ബൈക്ക് അപകടം + ഹെൽമെറ്റ്',
        'subtitle': 'ഹെൽമെറ്റോടുകൂടി രക്തസ്രാവം',
        'steps': [
          'മുൻഗണന 1 (നട്ടെല്ല് സംരക്ഷണം): ഹെൽമെറ്റ് ഊരരുത്. തലയും കഴുത്തും അനങ്ങാതെ ഹെൽമെറ്റിന്റെ ഇരുവശവും പിടിക്കുക.',
          'മുൻഗണന 2 (രക്തസ്രാവം): വൃത്തിയുള്ള തുണി ഉപയോഗിച്ച് മുറിവിൽ ശക്തമായി അമർത്തുക.',
          'ആംബുലൻസ് എത്തുന്നത് വരെ രോഗിയെ അനക്കരുത്.',
        ],
      },
    },
    'SEIZURE': {
      'en': {
        'title': 'Active Seizure',
        'subtitle': 'Convulsions / shaking',
        'steps': [
          'Move furniture and sharp objects away. Place a folded jacket or soft cloth under their head.',
          'DO NOT restrain their shaking limbs and NEVER force spoons, fingers, or water into their mouth.',
          'Once convulsions stop, gently roll them onto their side (Recovery Position) and monitor breathing.',
        ],
      },
      'kn': {
        'title': 'ಫಿಟ್ಸ್ / ಮೂರ್ಛೆ',
        'subtitle': 'ದೇಹ ನಡುಗುವಿಕೆ',
        'steps': [
          'ಸುತ್ತಮುತ್ತಲಿನ ಚೂಪಾದ ವಸ್ತುಗಳನ್ನು ಸರಿಸಿ. ತಲೆಯ ಕೆಳಗೆ ಮಡಚಿದ ಬಟ್ಟೆ ಇರಿಸಿ.',
          'ಕೈಕಾಲುಗಳನ್ನು ಬಲವಾಗಿ ಹಿಡಿಯಬೇಡಿ ಮತ್ತು ಬಾಯಿಗೆ ಚಮಚ, ಬೆರಳು ಅಥವಾ ನೀರು ಹಾಕಬೇಡಿ.',
          'ನಡುಕ ನಿಂತ ನಂತರ ಅವರನ್ನು ಒಂದು ಪಕ್ಕಕ್ಕೆ ತಿರುಗಿಸಿ ಮಲಗಿಸಿ ಮತ್ತು ಉಸಿರಾಟ ಗಮನಿಸಿ.',
        ],
      },
      'te': {
        'title': 'మూర్ఛ (ఫిట్స్)',
        'subtitle': 'శరీరం వణుకుతోంది',
        'steps': [
          'చుట్టుపక్కల ఉన్న పదునైన వస్తువులను తొలగించండి. తల కింద మడిచిన గుడ్డ ఉంచండి.',
          'కాళ్లు చేతులను గట్టిగా పట్టుకోవద్దు మరియు నోట్లో చెంచా, వేళ్లు లేదా నీరు పెట్టవద్దు.',
          'వణుకు ఆగిన తర్వాత వారిని ఒక పక్కకు తిప్పి పడుకోబెట్టి శ్వాసను గమనించండి.',
        ],
      },
      'hi': {
        'title': 'मिर्गी का दौरा',
        'subtitle': 'शरीर में कंपन / झटके',
        'steps': [
          'आसपास से फर्नीचर और नुकीली चीजें हटा दें। सिर के नीचे मुड़ा हुआ कपड़ा रखें।',
          'हाथ-पैरों को जबरदस्ती न रोकें और मुंह में चम्मच, उंगली या पानी बिल्कुल न डालें।',
          'झटके रुकने पर व्यक्ति को करवट के बल लिटाएं और सांस की जांच करें।',
        ],
      },
      'ta': {
        'title': 'வலிப்பு நோய்',
        'subtitle': 'உடல் நடுக்கம் / வலிப்பு',
        'steps': [
          'அருகிலுள்ள கூர்மையான பொருட்களை அகற்றவும். தலையின் கீழ் மடித்த துணியை வைக்கவும்.',
          'கைகால்களை அழுத்திப் பிடிக்க வேண்டாம்; வாயில் கரண்டி, விரல் அல்லது தண்ணீர் கொடுக்க வேண்டாம்.',
          'வலிப்பு நின்றதும் ஒரு பக்கமாக சாய்த்து படுக்க வைத்து சுவாசத்தைக் கண்காணிக்கவும்.',
        ],
      },
      'ml': {
        'title': 'അപസ്മാരം (ഫിറ്റ്സ്)',
        'subtitle': 'ശരീരം വിറയ്ക്കുന്നു',
        'steps': [
          'ചുറ്റുമുള്ള മൂർച്ചയുള്ള വസ്തുക്കൾ മാറ്റുക. തലയ്ക്ക് താഴെ മടക്കിയ തുണി വെക്കുക.',
          'കൈകാലുകൾ ബലമായി പിടിച്ചു നിർത്തരുത്; വായിൽ സ്പൂണോ വിരലോ വെള്ളമോ നൽകരുത്.',
          'വിറയൽ നിന്ന ശേഷം അവരെ ഒരു വശത്തേക്ക് ചരിച്ചു കിടത്തി ശ്വാസം നിരീക്ഷിക്കുക.',
        ],
      },
    },
    'CHOKING': {
      'en': {
        'title': 'Choking / Airway',
        'subtitle': 'Cannot breathe or speak',
        'steps': [
          'Lean the person forward and deliver 5 sharp blows between the shoulder blades using the heel of your hand.',
          'Stand behind them, place a closed fist just above the navel, grasp it with your other hand, and pull inward and upward 5 times.',
          'Alternate 5 back blows and 5 abdominal thrusts until the object is expelled—if unresponsive, start CPR.',
        ],
      },
      'kn': {
        'title': 'ಉಸಿರುಗಟ್ಟುವಿಕೆ',
        'subtitle': 'ಉಸಿರಾಡಲು ಅಥವಾ ಮಾತನಾಡಲು ಸಾಧ್ಯವಿಲ್ಲ',
        'steps': [
          'ವ್ಯಕ್ತಿಯನ್ನು ಮುಂದಕ್ಕೆ ಬಾಗಿಸಿ ಭುಜದ ಎಲುಬುಗಳ ನಡುವೆ ಅಂಗೈಯಿಂದ 5 ಬಾರಿ ಬಲವಾಗಿ ತಟ್ಟಿ.',
          'ಹಿಂದೆ ನಿಂತು ಹೊಕ್ಕುಳಿನ ಸ್ವಲ್ಪ ಮೇಲೆ ಮುಷ್ಟಿ ಇರಿಸಿ, ಇನ್ನೊಂದು ಕೈಯಿಂದ ಹಿಡಿದು ಒಳಕ್ಕೆ ಮತ್ತು ಮೇಲಕ್ಕೆ 5 ಬಾರಿ ಎಳೆಯಿರಿ.',
          'ಗಂಟಲಿನಲ್ಲಿ ಸಿಲುಕಿದ ವಸ್ತು ಹೊರಬರುವವರೆಗೆ ಇದನ್ನು ಪುನರಾವರ್ತಿಸಿ.',
        ],
      },
      'te': {
        'title': 'గొంతులో ఇరుక్కోవడం',
        'subtitle': 'శ్వాస తీసుకోలేరు / మాట్లాడలేరు',
        'steps': [
          'వ్యక్తిని ముందుకు వంచి భుజాల మధ్య అరచేతితో 5 సార్లు గట్టిగా తట్టండి.',
          'వెనుక నిలబడి బొడ్డు పైన పిడికిలి ఉంచి, రెండో చేతితో పట్టుకుని లోపలికి, పైకి 5 సార్లు లాగండి.',
          'ఇరుక్కున్న పదార్థం బయటకు వచ్చే వరకు ఇలా చేస్తూ ఉండండి.',
        ],
      },
      'hi': {
        'title': 'गला घुटना / चोकिंग',
        'subtitle': 'सांस या बोल नहीं पा रहे',
        'steps': [
          'व्यक्ति को आगे झुकाएं और कंधों के बीच हथेली से 5 तेज थपकियां मारें।',
          'पीछे खड़े होकर नाभि के ठीक ऊपर मुट्ठी रखें, दूसरे हाथ से पकड़ें और 5 बार अंदर और ऊपर की ओर झटका दें।',
          'फंसी हुई वस्तु बाहर निकलने तक इसे दोहराते रहें।',
        ],
      },
      'ta': {
        'title': 'மூச்சுத்திணறல்',
        'subtitle': 'மூச்சு விடவோ பேசவோ முடியவில்லை',
        'steps': [
          'நபரை முன்னோக்கி சாய்த்து தோள்பட்டைகளுக்கு இடையில் உள்ளங்கையால் 5 முறை தட்டவும்.',
          'பின்னால் நின்று தொப்புளுக்கு மேல் கைமுட்டியை வைத்து, மற்றொரு கையால் பிடித்து 5 முறை உள்நோக்கி மேல்நோக்கி இழுக்கவும்.',
          'அடைத்த பொருள் வெளியேறும் வரை இதைத் தொடரவும்.',
        ],
      },
      'ml': {
        'title': 'ശ്വാസംമുട്ടൽ',
        'subtitle': 'ശ്വസിക്കാനോ സംസാരിക്കാനോ കഴിയുന്നില്ല',
        'steps': [
          'വ്യക്തിയെ മുന്നോട്ട് ചരിച്ച് തോളെല്ലുകൾക്കിടയിൽ കൈപ്പത്തി കൊണ്ട് 5 തവണ ശക്തമായി തട്ടുക.',
          'പിന്നിൽ നിന്ന് പൊക്കിളിന് മുകളിലായി മുഷ്ടി വെച്ച് മറ്റേ കൈകൊണ്ട് പിടിച്ച് 5 തവണ ഉള്ളിലേക്കും മുകളിലേക്കും വലിക്കുക.',
          'തടസ്സം മാറുന്നത് വരെ ഇത് ആവർത്തിക്കുക.',
        ],
      },
    },
  };

  final List<JsonMap> _quickEmergencies = [
    {
      'protocol': 'CPR',
      'query': 'Person collapsed, unresponsive and not breathing',
      'icon': Icons.favorite_rounded,
      'color': const Color(0xFFDC2626),
    },
    {
      'protocol': 'BLEEDING',
      'query': 'Heavy bleeding from a deep wound',
      'icon': Icons.water_drop_rounded,
      'color': const Color(0xFFE11D48),
    },
    {
      'protocol': 'BLEEDING_AND_HELMET',
      'query': 'Biker bleeding from leg and wearing a helmet',
      'icon': Icons.sports_motorsports_rounded,
      'color': const Color(0xFFD97706),
    },
    {
      'protocol': 'SEIZURE',
      'query': 'Person is having a seizure and shaking on the floor',
      'icon': Icons.timer_rounded,
      'color': const Color(0xFF7C3AED),
    },
    {
      'protocol': 'CHOKING',
      'query': 'Person is choking on food and cannot breathe',
      'icon': Icons.air_rounded,
      'color': const Color(0xFFEA580C),
    },
  ];

  @override
  void initState() {
    super.initState();
    _messages.add({
      'sender': 'bot',
      'text': _welcomeDisplayText[_selectedLang]!,
      'spokenText': _welcomeSpokenText[_selectedLang]!,
      'options': [],
      'protocol': null,
      'showGuideButton': false,
      'steps': [],
    });
    _registerVoiceCallback();
    _fetchLiveLocation();
    _resetInactivityWatchdog();
  }

  void _registerVoiceCallback() {
    if (!kIsWeb) return;
    js.context['onRapidAidSpeechResult'] = (String transcript) {
      if (!mounted) return;
      final lower = transcript.toLowerCase();
      setState(() => _isListening = false);

      if (lower.contains('blind') || lower.contains('cannot see')) {
        _setAccessMode('BLIND');
        _sendMessage('I am blind, guide me by voice');
      } else if (lower.contains('panic') || lower.contains('scared')) {
        _setConfidenceMode('PANIC');
        _sendMessage(transcript);
      } else {
        _sendMessage(transcript);
      }
    };
    js.context['onRapidAidSpeechEnd'] = () {
      if (mounted) {
        setState(() => _isListening = false);
      }
    };
  }

  void _fetchLiveLocation() {
    if (!kIsWeb) return;
    js.context['onRapidAidLocation'] = (String coords) {
      if (mounted) {
        setState(() => _locationLabel = '📍 GPS: $coords');
      }
    };
    js.context.callMethod('eval', [
      """
      (function() {
        if (navigator.geolocation) {
          navigator.geolocation.getCurrentPosition(
            function(pos) {
              var lat = pos.coords.latitude.toFixed(4);
              var lng = pos.coords.longitude.toFixed(4);
              if (window.onRapidAidLocation) {
                window.onRapidAidLocation(lat + ', ' + lng);
              }
            },
            function() {
              if (window.onRapidAidLocation) {
                window.onRapidAidLocation('Bengaluru, IN (Ready)');
              }
            },
            { timeout: 5000 }
          );
        }
      })();
      """
    ]);
  }

  void _startVoiceRecorder() {
    if (!kIsWeb) return;
    _stopChatAudio();
    final bcpLang = _toBcp47(_selectedLang);
    setState(() => _isListening = true);
    js.context['_rapidAidRecLang'] = bcpLang;

    js.context.callMethod('eval', [
      """
      (function() {
        var SpeechRec = window.SpeechRecognition || window.webkitSpeechRecognition;
        if (!SpeechRec) {
          if (window.onRapidAidSpeechEnd) window.onRapidAidSpeechEnd();
          return;
        }
        if (window.rapidAidRec) {
          try { window.rapidAidRec.stop(); } catch(e) {}
        }
        var rec = new SpeechRec();
        window.rapidAidRec = rec;
        rec.lang = window._rapidAidRecLang || 'en-US';
        rec.interimResults = false;
        rec.maxAlternatives = 1;
        rec.onresult = function(event) {
          var text = event.results[0][0].transcript;
          if (window.onRapidAidSpeechResult) {
            window.onRapidAidSpeechResult(text);
          }
        };
        rec.onerror = function() {
          if (window.onRapidAidSpeechEnd) window.onRapidAidSpeechEnd();
        };
        rec.onend = function() {
          if (window.onRapidAidSpeechEnd) window.onRapidAidSpeechEnd();
        };
        rec.start();
      })();
      """
    ]);
  }

  void _resetInactivityWatchdog() {
    _inactivityTimer?.cancel();
    if (_accessMode == 'DEAF') return;

    _inactivityTimer = Timer(const Duration(seconds: 10), () {
      if (!mounted || _hasPromptedBlindOrPanic) return;
      _hasPromptedBlindOrPanic = true;

      const promptDisplay =
          'NO RESPONSE DETECTED — DISPATCH CHECK:\nAre you visually impaired (Blind) or panicking? The Voice Assistant microphone is now ON. Speak clearly to tell me what happened.';
      const promptSpoken =
          'I have not received a reply from you. Are you blind or are you panicking? I have turned on the voice assistant. Speak clearly and tell me what happened.';

      setState(() {
        _messages.add({
          'sender': 'bot',
          'text': promptDisplay,
          'spokenText': promptSpoken,
          'options': ['I AM BLIND (VOICE MODE)', 'I AM PANICKING (CALM GUIDE)'],
          'protocol': null,
          'showGuideButton': false,
          'steps': [],
        });
      });
      _scrollToBottom();
      _playBotVoice(promptSpoken, 'en', autoListenAfter: true);
    });
  }

  void _setAccessMode(String mode) {
    _stopChatAudio();
    setState(() => _accessMode = mode);

    if (mode == 'BLIND') {
      _hasPromptedBlindOrPanic = true;
      const blindMsg =
          'Blind mode activated. Hands-free voice assistant and microphone are on. Tell me the emergency.';
      _playBotVoice(blindMsg, 'en', autoListenAfter: true);
    } else if (mode == 'DEAF') {
      _inactivityTimer?.cancel();
    } else {
      _resetInactivityWatchdog();
    }
  }

  void _setConfidenceMode(String mode) {
    setState(() => _confidenceMode = mode);
    if (mode == 'HELPER') {
      const helperMsg =
          'Find a Helper mode active. Shout for a bystander nearby, put your phone on speaker, and ask someone to call emergency services while we follow the steps together.';
      _playBotVoice(helperMsg, _selectedLang);
    }
  }

  void _changeLanguage(String newLang) {
    _stopChatAudio();
    _resetInactivityWatchdog();
    setState(() {
      _selectedLang = newLang;
      if (_messages.isNotEmpty && _messages.first['protocol'] == null) {
        _messages[0]['text'] =
            _welcomeDisplayText[newLang] ?? _welcomeDisplayText['en']!;
        _messages[0]['spokenText'] =
            _welcomeSpokenText[newLang] ?? _welcomeSpokenText['en']!;
      }
    });
    _playBotVoice(
      _welcomeSpokenText[newLang] ?? _welcomeSpokenText['en']!,
      newLang,
      autoListenAfter: _accessMode == 'BLIND',
    );
  }

  void _stopChatAudio() {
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

  void _playBotVoice(String text, String lang,
      {bool autoListenAfter = false}) {
    if (_accessMode == 'DEAF' || !kIsWeb || text.isEmpty) return;
    _stopChatAudio();
    final encoded = Uri.encodeComponent(text);
    final bcpLang = _toBcp47(lang);
    final url = "http://127.0.0.1:8000/api/tts?text=$encoded&lang=$lang";

    js.context['_rapidAidTtsText'] = text;
    js.context['_rapidAidTtsLang'] = bcpLang;
    js.context['_rapidAidTtsUrl'] = url;

    js.context['onRapidAidTtsFinished'] = () {
      if (mounted && (autoListenAfter || _accessMode == 'BLIND')) {
        _startVoiceRecorder();
      }
    };

    js.context.callMethod('eval', [
      """
      (function() {
        var finish = function() {
          if (window.onRapidAidTtsFinished) window.onRapidAidTtsFinished();
        };
        var fallbackSpeak = function() {
          if ('speechSynthesis' in window) {
            var u = new SpeechSynthesisUtterance(window._rapidAidTtsText || '');
            u.lang = window._rapidAidTtsLang || 'en-US';
            u.onend = finish;
            u.onerror = finish;
            window.speechSynthesis.speak(u);
          } else {
            finish();
          }
        };
        var audio = new Audio(window._rapidAidTtsUrl);
        window.rapidAidAudio = audio;
        audio.onended = finish;
        audio.onerror = fallbackSpeak;
        audio.play().catch(fallbackSpeak);
      })();
      """
    ]);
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

  void _triggerEmergencyCall() {
    final number = _countryMode == 'IN' ? '112' : '911';
    if (kIsWeb) {
      js.context.callMethod('eval', ["window.location.href = 'tel:$number';"]);
    }
  }

  void _launchVisualProtocol(String protocolKey) {
    _inactivityTimer?.cancel();
    _stopChatAudio();
    final safeKey =
        _localizedContent.containsKey(protocolKey) ? protocolKey : 'CPR';
    final fallbackSteps = List<String>.from(
      (_localizedContent[safeKey]?[_selectedLang]?['steps'] as List?) ??
          (_localizedContent['CPR']!['en']!['steps'] as List),
    );

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => ActiveRescueScreen(
          protocolKey: safeKey,
          language: _selectedLang,
          localizedSteps: fallbackSteps,
        ),
      ),
    );
  }

  JsonMap _runLocalDispatcherFallback(String text) {
    final lower = text.toLowerCase();
    final isYes = lower.contains('yes') ||
        lower.contains('awake') ||
        lower.contains('breathing normally') ||
        lower.contains('ಹೌದು') ||
        lower.contains('అవును') ||
        lower.contains('हाँ') ||
        lower.contains('ஆம்') ||
        lower.contains('അതെ');
    final isNo = lower.contains('no') ||
        lower.contains('unresponsive') ||
        lower.contains('not breathing') ||
        lower.contains('gasp') ||
        lower.contains('not sure') ||
        lower.contains('ಇಲ್ಲ') ||
        lower.contains('ಖಚಿತವಿಲ್ಲ') ||
        lower.contains('కాదు') ||
        lower.contains('తెలియదు') ||
        lower.contains('नहीं') ||
        lower.contains('पता नहीं') ||
        lower.contains('இல்லை') ||
        lower.contains('தெரியவில்லை') ||
        lower.contains('അല്ല') ||
        lower.contains('ഉറപ്പില്ല');

    const Map<String, String> q1 = {
      'en':
          'Stay calm, I am right here with you. Step 1: Tap their shoulders firmly and shout "Are you okay?" — Are they awake or responding?',
      'kn':
          'ಗಾಬರಿಯಾಗಬೇಡಿ, ನಾನು ನಿಮ್ಮೊಂದಿಗಿದ್ದೇನೆ. ಹಂತ 1: ಅವರ ಭುಜಗಳನ್ನು ತಟ್ಟಿ "ನೀವು ಚೆನ್ನಾಗಿದ್ದೀರಾ?" ಎಂದು ಕೇಳಿ — ಅವರಿಗೆ ಪ್ರಜ್ಞೆ ಇದೆಯೇ?',
      'te':
          'భయపడకండి, నేను మీకు సహాయం చేస్తున్నాను. దశ 1: వారి భుజాలను గట్టిగా తట్టి "మీరు బాగున్నారా?" అని అడగండి — వారు స్పృహలో ఉన్నారా?',
      'hi':
          'घबराएं नहीं, मैं आपके साथ हूं। चरण 1: उनके कंधों को जोर से थपथपाएं और पूछें "क्या आप ठीक हैं?" — क्या वे होश में हैं?',
      'ta':
          'பதறாதீர்கள், நான் உங்களுடன் இருக்கிறேன். படி 1: தோள்களைத் தட்டி "நலமாக இருக்கிறீர்களா?" என்று கேளுங்கள் — சுயநினைவு உள்ளதா?',
      'ml':
          'പരിഭ്രമിക്കരുത്, ഞാൻ കൂടെയുണ്ട്. ഘട്ടം 1: തോളിൽ തട്ടി "സുഖമാണോ?" എന്ന് ഉറക്കെ ചോദിക്കുക — അവർക്ക് ബോധമുണ്ടോ?',
    };

    const Map<String, String> q2 = {
      'en':
          'Step 2: Look closely at their chest for 5 seconds — Are they breathing normally, or just gasping?',
      'kn':
          'ಹಂತ 2: 5 ಸೆಕೆಂಡುಗಳ ಕಾಲ ಅವರ ಎದೆಯನ್ನು ಗಮನಿಸಿ — ಅವರು ಸಾಮಾನ್ಯವಾಗಿ ಉಸಿರಾಡುತ್ತಿದ್ದಾರೆಯೇ?',
      'te':
          'దశ 2: 5 సెకన్ల పాటు వారి ఛాతీని గమనించండి — వారు సాధారణంగా శ్వాస తీసుకుంటున్నారా?',
      'hi':
          'चरण 2: 5 सेकंड तक उनके सीने को ध्यान से देखें — क्या वे सामान्य रूप से सांस ले रहे हैं?',
      'ta':
          'படி 2: 5 வினாடிகள் மார்பைக் கவனியுங்கள் — சாதாரணமாக மூச்சு விடுகிறார்களா?',
      'ml':
          'ഘട്ടം 2: 5 സെക്കൻഡ് നെഞ്ച് ശ്രദ്ധിക്കുക — സാധാരണ പോലെ ശ്വസിക്കുന്നുണ്ടോ?',
    };

    const Map<String, List<String>> yesNoOpts = {
      'en': ['YES', 'NO', 'NOT SURE'],
      'kn': ['ಹೌದು (YES)', 'ಇಲ್ಲ (NO)', 'ಖಚಿತವಿಲ್ಲ (NOT SURE)'],
      'te': ['అవును (YES)', 'కాదు (NO)', 'తెలియదు (NOT SURE)'],
      'hi': ['हाँ (YES)', 'नहीं (NO)', 'पता नहीं (NOT SURE)'],
      'ta': ['ஆம் (YES)', 'இல்லை (NO)', 'தெரியவில்லை (NOT SURE)'],
      'ml': ['അതെ (YES)', 'അല്ല (NO)', 'ഉറപ്പില്ല (NOT SURE)'],
    };

    final opts = yesNoOpts[_selectedLang] ?? yesNoOpts['en']!;

    if (_sessionStage == 'INTAKE') {
      return {
        'next_stage': 'CONSCIOUSNESS',
        'protocol': _pendingProtocol,
        'response': q1[_selectedLang] ?? q1['en']!,
        'options': opts,
      };
    } else if (_sessionStage == 'CONSCIOUSNESS') {
      if (isYes && !isNo) {
        if (_pendingProtocol != null) {
          return {
            'next_stage': 'ACTIVE_RESCUE',
            'protocol': _pendingProtocol,
            'response':
                'Understood — they are awake. Tap the red guide button below to start immediate step-by-step care.',
            'options': [],
          };
        }
        return {
          'next_stage': 'SECONDARY_TRIAGE',
          'protocol': null,
          'response':
              'Okay, they are awake. Select the injury: Heavy bleeding, Bike crash + helmet, Choking, or Seizure?',
          'options': [
            'HEAVY BLEEDING',
            'BIKE CRASH + HELMET',
            'CHOKING',
            'SEIZURE'
          ],
        };
      } else {
        return {
          'next_stage': 'BREATHING',
          'protocol': _pendingProtocol,
          'response': q2[_selectedLang] ?? q2['en']!,
          'options': opts,
        };
      }
    } else if (_sessionStage == 'BREATHING') {
      if (isYes && !isNo) {
        return {
          'next_stage': 'ACTIVE_RESCUE',
          'protocol': _pendingProtocol ?? 'BLEEDING',
          'response':
              'They are breathing normally. Keep their airway clear and tap the red button below for visual steps.',
          'options': [],
        };
      } else {
        return {
          'next_stage': 'ACTIVE_RESCUE',
          'protocol': 'CPR',
          'response':
              'CRITICAL: Absent breathing or agonal gasps detected. Start 110 BPM chest compressions immediately! Tap the red button below for live CPR pacing and video.',
          'options': [],
        };
      }
    }

    String resolved = _pendingProtocol ?? 'BLEEDING';
    if (lower.contains('helmet') ||
        lower.contains('spine') ||
        lower.contains('neck')) {
      resolved = 'BLEEDING_AND_HELMET';
    }
    if (lower.contains('chok')) resolved = 'CHOKING';
    if (lower.contains('seizure')) resolved = 'SEIZURE';

    return {
      'next_stage': 'ACTIVE_RESCUE',
      'protocol': resolved,
      'response':
          'Emergency pathway locked. Tap the red button below to follow the step-by-step visual and video rescue guide.',
      'options': [],
    };
  }

  Future<void> _sendMessage(String text, {String? directProtocol}) async {
    if (text.trim().isEmpty) return;
    _inactivityTimer?.cancel();
    _hasPromptedBlindOrPanic = true;
    _stopChatAudio();

    if (text.contains('I AM BLIND')) {
      _setAccessMode('BLIND');
    } else if (text.contains('I AM PANICKING')) {
      _setConfidenceMode('PANIC');
    }

    if (directProtocol != null) {
      _pendingProtocol = directProtocol;
    }

    final displayUserText = directProtocol != null
        ? (_localizedContent[directProtocol]?[_selectedLang]?['title']
                ?.toString() ??
            text)
        : text;

    setState(() {
      _messages.add({'sender': 'user', 'text': displayUserText});
      _isLoading = true;
      _showQuickGrid = false;
    });
    _controller.clear();
    _scrollToBottom();

    try {
      final response = await http.post(
        Uri.parse('http://127.0.0.1:8000/api/analyze-scenario'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'text': text,
          'language': _selectedLang,
          'session_stage': _sessionStage,
          'country_mode': _countryMode,
          'confidence_mode': _confidenceMode,
          'pending_protocol': _pendingProtocol ?? '',
        }),
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(utf8.decode(response.bodyBytes)) as JsonMap;
        final detectedLang =
            (data['detected_language'] ?? _selectedLang).toString();
        final nextStage = (data['next_stage'] ?? 'CONSCIOUSNESS').toString();
        final rawProto = data['protocol']?.toString();
        final protocol =
            (rawProto == 'SPINAL_CAUTION') ? 'BLEEDING_AND_HELMET' : rawProto;
        if (protocol != null && protocol.isNotEmpty) {
          _pendingProtocol = protocol;
        }

        final reply =
            (data['response'] ?? 'Follow instructions.').toString();
        final options =
            List<String>.from((data['options'] as List?) ?? []);
        final showGuide =
            nextStage == 'ACTIVE_RESCUE' && _pendingProtocol != null;

        setState(() {
          _selectedLang = detectedLang;
          _sessionStage = nextStage;
          _messages.add({
            'sender': 'bot',
            'text': reply,
            'spokenText': reply,
            'options': options,
            'protocol': _pendingProtocol,
            'showGuideButton': showGuide,
          });
          _isLoading = false;
        });

        _playBotVoice(reply, detectedLang,
            autoListenAfter: _accessMode == 'BLIND');
        _scrollToBottom();
      } else {
        throw Exception('Server error');
      }
    } catch (e) {
      final fallback = _runLocalDispatcherFallback(text);
      final nextStage = fallback['next_stage'].toString();
      final proto = fallback['protocol']?.toString();
      if (proto != null) _pendingProtocol = proto;
      final reply = fallback['response'].toString();
      final options = List<String>.from((fallback['options'] as List?) ?? []);

      setState(() {
        _isLoading = false;
        _sessionStage = nextStage;
        _messages.add({
          'sender': 'bot',
          'text': reply,
          'spokenText': reply,
          'options': options,
          'protocol': _pendingProtocol,
          'showGuideButton':
              nextStage == 'ACTIVE_RESCUE' && _pendingProtocol != null,
        });
      });
      _playBotVoice(reply, _selectedLang,
          autoListenAfter: _accessMode == 'BLIND');
      _scrollToBottom();
    }
  }

  void _resetSession() {
    _stopChatAudio();
    _hasPromptedBlindOrPanic = false;
    _pendingProtocol = null;
    setState(() {
      _sessionStage = 'INTAKE';
      _showQuickGrid = true;
      _messages.clear();
      _messages.add({
        'sender': 'bot',
        'text': _welcomeDisplayText[_selectedLang] ?? _welcomeDisplayText['en']!,
        'spokenText':
            _welcomeSpokenText[_selectedLang] ?? _welcomeSpokenText['en']!,
        'options': [],
        'protocol': null,
        'showGuideButton': false,
      });
    });
    _resetInactivityWatchdog();
  }

  void _scrollToBottom() {
    Future.delayed(const Duration(milliseconds: 120), () {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 250),
          curve: Curves.easeOut,
        );
      }
    });
  }

  @override
  void dispose() {
    _inactivityTimer?.cancel();
    _stopChatAudio();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final emergencyNum = _countryMode == 'IN' ? '112' : '911';
    final labels = _uiLabels[_selectedLang] ?? _uiLabels['en']!;
    final activeProto = _pendingProtocol ?? 'DEFAULT';
    final signGuide =
        _signLanguageGuides[activeProto] ?? _signLanguageGuides['DEFAULT']!;

    return Scaffold(
      backgroundColor: const Color(0xFF0B1120),
      appBar: AppBar(
        backgroundColor: const Color(0xFF111827),
        elevation: 2,
        titleSpacing: 16,
        title: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(6),
              decoration: BoxDecoration(
                color: const Color(0xFFDC2626).withOpacity(0.18),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: const Color(0xFFEF4444), width: 1.2),
              ),
              child: const Icon(Icons.medical_services_rounded,
                  color: Color(0xFFEF4444), size: 22),
            ),
            const SizedBox(width: 10),
            const Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'RapidAid EMD',
                  style: TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w900,
                    fontSize: 18,
                    letterSpacing: 0.3,
                  ),
                ),
                Text(
                  'Live Emergency Dispatcher',
                  style: TextStyle(color: Colors.white60, fontSize: 11),
                ),
              ],
            ),
          ],
        ),
        actions: [
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 4),
            child: ElevatedButton.icon(
              style: ElevatedButton.styleFrom(
                backgroundColor: _isListening
                    ? const Color(0xFFD97706)
                    : const Color(0xFF1E293B),
                foregroundColor: Colors.white,
                side: BorderSide(
                  color: _isListening ? Colors.amberAccent : Colors.white24,
                ),
                padding: const EdgeInsets.symmetric(horizontal: 12),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
              icon: Icon(
                _isListening
                    ? Icons.mic_rounded
                    : Icons.record_voice_over_rounded,
                size: 18,
                color: Colors.amberAccent,
              ),
              label: Text(
                _isListening ? 'LISTENING...' : 'VOICE ASSISTANT',
                style:
                    const TextStyle(fontWeight: FontWeight.w800, fontSize: 12),
              ),
              onPressed: _startVoiceRecorder,
            ),
          ),
          IconButton(
            tooltip: 'Show All Emergencies',
            icon: Icon(
              _showQuickGrid
                  ? Icons.chat_bubble_outline
                  : Icons.grid_view_rounded,
              color: Colors.white,
            ),
            onPressed: () {
              setState(() => _showQuickGrid = !_showQuickGrid);
            },
          ),
          IconButton(
            tooltip: 'Reset Triage',
            icon: const Icon(Icons.refresh_rounded, color: Colors.white70),
            onPressed: _resetSession,
          ),
          Padding(
            padding: const EdgeInsets.only(right: 12, top: 8, bottom: 8),
            child: ElevatedButton.icon(
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFFDC2626),
                foregroundColor: Colors.white,
                elevation: 4,
                padding: const EdgeInsets.symmetric(horizontal: 14),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
              icon: const Icon(Icons.call_rounded, size: 18),
              label: Text(
                'CALL $emergencyNum',
                style:
                    const TextStyle(fontWeight: FontWeight.w900, fontSize: 13),
              ),
              onPressed: _triggerEmergencyCall,
            ),
          ),
        ],
      ),
      body: Column(
        children: [
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
            decoration: const BoxDecoration(
              color: Color(0xFF1E293B),
              border: Border(bottom: BorderSide(color: Colors.white10)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      ..._languages.entries.map((entry) {
                        return Padding(
                          padding: const EdgeInsets.only(right: 6),
                          child: _buildPillChip(
                            label: entry.value,
                            selected: _selectedLang == entry.key,
                            activeColor: const Color(0xFF059669),
                            onTap: () => _changeLanguage(entry.key),
                          ),
                        );
                      }),
                      const SizedBox(width: 10),
                      _buildPillChip(
                        label: '🛡️ Calm / Panic Guide',
                        selected: _confidenceMode == 'PANIC',
                        activeColor: const Color(0xFFE11D48),
                        onTap: () => _setConfidenceMode('PANIC'),
                      ),
                      const SizedBox(width: 6),
                      _buildPillChip(
                        label: '⚡ Confident (Brief)',
                        selected: _confidenceMode == 'CONFIDENT',
                        activeColor: const Color(0xFF0284C7),
                        onTap: () => _setConfidenceMode('CONFIDENT'),
                      ),
                      const SizedBox(width: 6),
                      _buildPillChip(
                        label: '🤝 Find a Helper',
                        selected: _confidenceMode == 'HELPER',
                        activeColor: const Color(0xFF9333EA),
                        onTap: () => _setConfidenceMode('HELPER'),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 6),
                Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  alignment: WrapAlignment.spaceBetween,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        _buildPillChip(
                          label: '🇮🇳 India (112)',
                          selected: _countryMode == 'IN',
                          activeColor: const Color(0xFF2563EB),
                          onTap: () => setState(() => _countryMode = 'IN'),
                        ),
                        const SizedBox(width: 6),
                        _buildPillChip(
                          label: '🇺🇸 US (911)',
                          selected: _countryMode == 'US',
                          activeColor: const Color(0xFF2563EB),
                          onTap: () => setState(() => _countryMode = 'US'),
                        ),
                        const SizedBox(width: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 10, vertical: 6),
                          decoration: BoxDecoration(
                            color: const Color(0xFF064E3B),
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(
                                color: Colors.tealAccent.withOpacity(0.4)),
                          ),
                          child: Text(
                            _locationLabel,
                            style: const TextStyle(
                              color: Colors.tealAccent,
                              fontWeight: FontWeight.w700,
                              fontSize: 11.5,
                            ),
                          ),
                        ),
                      ],
                    ),
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        _buildPillChip(
                          label: 'Standard',
                          selected: _accessMode == 'STANDARD',
                          activeColor: const Color(0xFF0D9488),
                          onTap: () => _setAccessMode('STANDARD'),
                        ),
                        const SizedBox(width: 6),
                        _buildPillChip(
                          label: '🔇 Deaf + Sign Mode',
                          selected: _accessMode == 'DEAF',
                          activeColor: const Color(0xFF7C3AED),
                          onTap: () => _setAccessMode('DEAF'),
                        ),
                        const SizedBox(width: 6),
                        _buildPillChip(
                          label: '🎙️ Blind + Auto-Voice',
                          selected: _accessMode == 'BLIND',
                          activeColor: const Color(0xFFD97706),
                          onTap: () => _setAccessMode('BLIND'),
                        ),
                      ],
                    ),
                  ],
                ),
              ],
            ),
          ),

          if (_accessMode == 'DEAF')
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: const Color(0xFF2E1065),
                border: Border.all(color: const Color(0xFFA855F7), width: 1.5),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Icon(Icons.sign_language_rounded,
                          color: Color(0xFFD8B4FE), size: 22),
                      const SizedBox(width: 8),
                      Text(
                        signGuide['sign_title']!,
                        style: const TextStyle(
                          color: Color(0xFFE9D5FF),
                          fontWeight: FontWeight.w900,
                          fontSize: 13,
                          letterSpacing: 0.6,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    signGuide['gesture_1']!,
                    style: const TextStyle(color: Colors.white, fontSize: 13.5),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    signGuide['gesture_2']!,
                    style: const TextStyle(color: Colors.white, fontSize: 13.5),
                  ),
                  if (signGuide.containsKey('gesture_3')) ...[
                    const SizedBox(height: 4),
                    Text(
                      signGuide['gesture_3']!,
                      style:
                          const TextStyle(color: Colors.white, fontSize: 13.5),
                    ),
                  ],
                ],
              ),
            ),

          if (_accessMode == 'BLIND' || _isListening)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              color: _isListening
                  ? const Color(0xFFB45309)
                  : const Color(0xFF78350F),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(
                    children: [
                      Icon(
                        _isListening
                            ? Icons.mic_rounded
                            : Icons.hearing_rounded,
                        color: Colors.white,
                        size: 22,
                      ),
                      const SizedBox(width: 10),
                      Text(
                        _isListening
                            ? 'VOICE ASSISTANT LISTENING... SPEAK NOW'
                            : 'BLIND HANDS-FREE VOICE ASSISTANT ACTIVE',
                        style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.w900,
                          fontSize: 13,
                        ),
                      ),
                    ],
                  ),
                  ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.white,
                      foregroundColor: const Color(0xFF78350F),
                    ),
                    icon: const Icon(Icons.mic, size: 18),
                    label: Text(_isListening ? 'Listening...' : 'Speak Now'),
                    onPressed: _startVoiceRecorder,
                  ),
                ],
              ),
            ),

          Expanded(
            child: ListView(
              controller: _scrollController,
              padding: const EdgeInsets.all(16),
              children: [
                if (_showQuickGrid) ...[
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Flexible(
                        child: Text(
                          labels['select_header']!,
                          style: const TextStyle(
                            color: Colors.white70,
                            fontWeight: FontWeight.w800,
                            fontSize: 12,
                            letterSpacing: 0.5,
                          ),
                        ),
                      ),
                      Text(
                        'Stage: $_sessionStage',
                        style: TextStyle(
                          color: Colors.tealAccent.shade200,
                          fontSize: 12,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  LayoutBuilder(
                    builder: (context, constraints) {
                      final crossAxisCount = constraints.maxWidth > 700 ? 3 : 2;
                      return GridView.builder(
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        itemCount: _quickEmergencies.length,
                        gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: crossAxisCount,
                          crossAxisSpacing: 12,
                          mainAxisSpacing: 12,
                          childAspectRatio:
                              constraints.maxWidth > 700 ? 2.6 : 1.9,
                        ),
                        itemBuilder: (context, index) {
                          final item = _quickEmergencies[index];
                          final proto = item['protocol'].toString();
                          final loc = _localizedContent[proto]?[_selectedLang] ??
                              _localizedContent[proto]!['en']!;
                          final cardColor = item['color'] as Color;
                          return Material(
                            color: const Color(0xFF1E293B),
                            borderRadius: BorderRadius.circular(14),
                            child: InkWell(
                              borderRadius: BorderRadius.circular(14),
                              onTap: () => _sendMessage(
                                item['query'].toString(),
                                directProtocol: proto,
                              ),
                              child: Container(
                                padding: const EdgeInsets.all(12),
                                decoration: BoxDecoration(
                                  borderRadius: BorderRadius.circular(14),
                                  border: Border.all(
                                    color: cardColor.withOpacity(0.55),
                                    width: 1.5,
                                  ),
                                  gradient: LinearGradient(
                                    colors: [
                                      cardColor.withOpacity(0.22),
                                      const Color(0xFF1E293B),
                                    ],
                                    begin: Alignment.topLeft,
                                    end: Alignment.bottomRight,
                                  ),
                                ),
                                child: Row(
                                  children: [
                                    Container(
                                      padding: const EdgeInsets.all(10),
                                      decoration: BoxDecoration(
                                        color: cardColor,
                                        borderRadius: BorderRadius.circular(10),
                                      ),
                                      child: Icon(item['icon'] as IconData,
                                          color: Colors.white, size: 24),
                                    ),
                                    const SizedBox(width: 12),
                                    Expanded(
                                      child: Column(
                                        mainAxisAlignment:
                                            MainAxisAlignment.center,
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            loc['title'].toString(),
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: const TextStyle(
                                              color: Colors.white,
                                              fontWeight: FontWeight.w800,
                                              fontSize: 14,
                                            ),
                                          ),
                                          const SizedBox(height: 3),
                                          Text(
                                            loc['subtitle'].toString(),
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: const TextStyle(
                                              color: Colors.white70,
                                              fontSize: 11,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          );
                        },
                      );
                    },
                  ),
                  const SizedBox(height: 18),
                  const Divider(color: Colors.white12),
                  const SizedBox(height: 10),
                ],
                ..._messages.map((msg) {
                  final isBot = msg['sender'] == 'bot';
                  final options =
                      List<String>.from((msg['options'] as List?) ?? []);
                  final protocol = msg['protocol']?.toString();
                  final showGuideButton = msg['showGuideButton'] == true;
                  final spoken =
                      (msg['spokenText'] ?? msg['text']).toString();

                  return Container(
                    margin: const EdgeInsets.only(bottom: 14),
                    alignment:
                        isBot ? Alignment.centerLeft : Alignment.centerRight,
                    child: Container(
                      constraints: const BoxConstraints(maxWidth: 680),
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: isBot
                            ? const Color(0xFF1E293B)
                            : const Color(0xFF2563EB),
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(
                          color: isBot ? Colors.white12 : Colors.transparent,
                        ),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          if (isBot)
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text(
                                  'DISPATCHER (${_selectedLang.toUpperCase()} • $_confidenceMode)',
                                  style: const TextStyle(
                                    color: Color(0xFFF87171),
                                    fontWeight: FontWeight.w900,
                                    fontSize: 11,
                                    letterSpacing: 0.8,
                                  ),
                                ),
                                InkWell(
                                  onTap: () =>
                                      _playBotVoice(spoken, _selectedLang),
                                  child: const Icon(Icons.volume_up_rounded,
                                      color: Colors.white70, size: 20),
                                ),
                              ],
                            ),
                          if (isBot) const SizedBox(height: 8),
                          Text(
                            msg['text'].toString(),
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 15.5,
                              height: 1.45,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                          if (isBot && showGuideButton && protocol != null) ...[
                            const SizedBox(height: 14),
                            SizedBox(
                              width: double.infinity,
                              height: 50,
                              child: ElevatedButton.icon(
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: const Color(0xFFDC2626),
                                  foregroundColor: Colors.white,
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                ),
                                icon: const Icon(Icons.play_circle_fill_rounded,
                                    size: 24),
                                label: Text(
                                  '${labels['open_guide']} ($protocol)',
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w900,
                                    fontSize: 13,
                                  ),
                                ),
                                onPressed: () =>
                                    _launchVisualProtocol(protocol),
                              ),
                            ),
                          ],
                          if (isBot && options.isNotEmpty) ...[
                            const SizedBox(height: 12),
                            Wrap(
                              spacing: 10,
                              runSpacing: 8,
                              children: options.map((opt) {
                                Color btnColor = const Color(0xFF334155);
                                if (opt.toUpperCase().contains('YES') ||
                                    opt.toUpperCase().contains('BLIND')) {
                                  btnColor = const Color(0xFF059669);
                                } else if (opt.toUpperCase().contains('NO') &&
                                    !opt.toUpperCase().contains('NOT')) {
                                  btnColor = const Color(0xFFDC2626);
                                }
                                return SizedBox(
                                  height: 48,
                                  child: ElevatedButton(
                                    style: ElevatedButton.styleFrom(
                                      backgroundColor: btnColor,
                                      foregroundColor: Colors.white,
                                      padding: const EdgeInsets.symmetric(
                                          horizontal: 20),
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(10),
                                      ),
                                    ),
                                    onPressed: () => _sendMessage(opt),
                                    child: Text(
                                      opt,
                                      style: const TextStyle(
                                        fontWeight: FontWeight.w800,
                                        fontSize: 13.5,
                                      ),
                                    ),
                                  ),
                                );
                              }).toList(),
                            ),
                          ],
                        ],
                      ),
                    ),
                  );
                }),
                if (_isLoading)
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 12),
                    child: Center(
                      child:
                          CircularProgressIndicator(color: Color(0xFFEF4444)),
                    ),
                  ),
              ],
            ),
          ),

          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            decoration: const BoxDecoration(
              color: Color(0xFF111827),
              border: Border(top: BorderSide(color: Colors.white12)),
            ),
            child: Row(
              children: [
                SizedBox(
                  height: 48,
                  child: OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(
                      foregroundColor: Colors.white,
                      side: const BorderSide(color: Colors.white24),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    icon: const Icon(Icons.medical_information_rounded,
                        color: Color(0xFFF87171), size: 20),
                    label: const Text('Emergencies'),
                    onPressed: () =>
                        setState(() => _showQuickGrid = !_showQuickGrid),
                  ),
                ),
                const SizedBox(width: 8),
                SizedBox(
                  height: 48,
                  child: ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: _isListening
                          ? const Color(0xFFD97706)
                          : const Color(0xFF1E293B),
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                        side: BorderSide(
                          color: _isListening
                              ? Colors.amberAccent
                              : Colors.white24,
                        ),
                      ),
                    ),
                    onPressed: _startVoiceRecorder,
                    icon: Icon(
                      _isListening ? Icons.mic_rounded : Icons.mic_none_rounded,
                      color: Colors.amberAccent,
                      size: 20,
                    ),
                    label: Text(
                      _isListening ? 'Listening...' : 'Voice',
                      style: const TextStyle(fontWeight: FontWeight.w800),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: TextField(
                    controller: _controller,
                    style: const TextStyle(color: Colors.white, fontSize: 15),
                    decoration: InputDecoration(
                      hintText: labels['hint']!,
                      hintStyle: const TextStyle(color: Colors.white38),
                      filled: true,
                      fillColor: const Color(0xFF1E293B),
                      contentPadding: const EdgeInsets.symmetric(
                          horizontal: 16, vertical: 14),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: BorderSide.none,
                      ),
                    ),
                    onSubmitted: (val) => _sendMessage(val),
                  ),
                ),
                const SizedBox(width: 8),
                SizedBox(
                  height: 48,
                  width: 52,
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFFDC2626),
                      foregroundColor: Colors.white,
                      padding: EdgeInsets.zero,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    onPressed: () => _sendMessage(_controller.text),
                    child: const Icon(Icons.send_rounded, size: 22),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPillChip({
    required String label,
    required bool selected,
    required Color activeColor,
    required VoidCallback onTap,
  }) {
    return InkWell(
      borderRadius: BorderRadius.circular(20),
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          color: selected ? activeColor : const Color(0xFF0F172A),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: selected ? Colors.white38 : Colors.white12,
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: selected ? Colors.white : Colors.white70,
            fontWeight: selected ? FontWeight.w800 : FontWeight.w500,
            fontSize: 12,
          ),
        ),
      ),
    );
  }
}