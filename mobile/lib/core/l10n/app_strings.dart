import 'package:flutter/widgets.dart';

/// All user-facing text in English and Urdu.
///
/// Language rules (from the Direction B design):
/// * Never label a child "dyslexic" or "weak".
/// * "Diagnosis" appears only in the screening disclaimer.
/// * No scores are shown to children.
///
/// `test/core/app_strings_test.dart` enforces these rules and checks that
/// both languages have the same keys.
class AppStrings {
  const AppStrings(this.locale);

  final Locale locale;

  static const List<Locale> supportedLocales = [Locale('en'), Locale('ur')];

  static const LocalizationsDelegate<AppStrings> delegate =
      _AppStringsDelegate();

  static AppStrings of(BuildContext context) {
    final strings = Localizations.of<AppStrings>(context, AppStrings);
    assert(strings != null, 'AppStrings.delegate is missing from the app.');
    return strings!;
  }

  /// Keys whose text may contain the word "diagnosis".
  static const Set<String> disclaimerKeys = {
    'screeningNotDiagnosis',
    'watchNote',
    'allClearNote',
  };

  static const Map<String, Map<String, String>> values = {
    'en': {
      'appName': 'ILM',
      'appTagline': 'Intelligent Literacy & Learning Monitor',
      'signalFollowUp': 'Follow up',
      'signalWatch': 'Watch',
      'signalAllClear': 'All clear',
      'signalNotYet': 'Not yet',
      'filterEveryone': 'Everyone',
      'needsConsent': 'Needs consent',
      'nextUp': 'Next up',
      'savedOffline': 'saved offline',
      'ofTotal': 'of',
      'startWith': 'Start with',
      'writeThis': 'Write this',
      'useYourFinger': 'Use your finger',
      'again': 'Again',
      'done': 'Done',
      'playSound': 'Play the sound',
      'teacherOnly': 'Teacher only',
      'screeningNotDiagnosis':
          'Worth a closer look by a specialist. A screening, not a diagnosis.',
      'writing': 'Writing',
      'reading': 'Reading',
      'levelMany': 'Many',
      'levelSome': 'Some',
      'levelFew': 'Few',
      'addToReferralList': 'Add to referral list',
      'rescreenLater': 'Rescreen later',
      'addNote': 'Add a note',
      'stepOf': 'Step {current} of {total}',
      'screenedProgress': '{done} of {total} screened',
      'componentGallery': 'Component gallery',
      'signIn': 'Sign in',
      'signOut': 'Sign out',
      'email': 'School email',
      'password': 'Password',
      'signInHint':
          'Demo build: any school email and a password of 8 or more characters.',
      'invalidEmail': 'Enter a valid email address.',
      'passwordTooShort': 'Password must be at least 8 characters.',
      'createPin': 'Create a 4-digit PIN',
      'createPinHelp':
          'You will use it to unlock the app and leave child mode.',
      'confirmPin': 'Enter the same PIN again',
      'enterPin': 'Enter your PIN',
      'pinMismatch': 'The PINs did not match. Try again.',
      'wrongPin': 'Wrong PIN. {left} tries left.',
      'pinLocked': 'Too many tries. Wait {seconds} seconds.',
      'deleteDigit': 'Delete',
      'pinDigitsEntered': '{count} of 4 digits entered',
      'handTo': 'Hand the phone to {name}',
      'teacherExit': 'Teacher exit',
      'exitChildMode': 'Enter your PIN to leave the exercise',
      'cancel': 'Cancel',
      'noChildrenInFilter': 'No children in this list.',
      'allScreened': 'Everyone with consent has been screened.',
      'sessionSaved': 'Saved on this phone. It will sync later.',
      'awaitingResult': 'Waiting for result',
      'begin': 'Start',
      'readThisAloud': 'Read this aloud',
      'tapToRecord': 'Tap the microphone, then read.',
      'listening': 'Listening…',
      'recorded': 'Recorded. Tap Done.',
      'tooQuiet': 'We could not hear well. Move closer and read again.',
      'micDenied': 'The microphone is off. Ask your teacher.',
      'record': 'Record',
      'stop': 'Stop',
      'writingArea': 'Writing area',
      'watchNote':
          'Keep an eye on this and screen again later. A screening, not a diagnosis.',
      'allClearNote':
          'Nothing that needs follow-up right now. A screening, not a diagnosis.',
      'whatWeNoticed': 'What we noticed',
      'nothingNoticed': 'Nothing stood out in this session.',
      'onReferralList': 'On the referral list',
      'rescreenPlanned': 'Rescreen planned',
      'teacherNote': 'Teacher note',
      'noteHint': 'A short note for the school team',
      'save': 'Save',
      'nextSteps': 'Next steps',
      'mascotName': 'Jugnu',
      'mascotHello': 'Jugnu, the ILM firefly, waving hello',
      'mascotCurious': 'Jugnu, ready to watch you write and read',
      'mascotCheer': 'Jugnu cheering',
      'splashLoading': 'Getting ready…',
      'celebrateTitle': 'Shabash! All done!',
      'celebrateBody': 'You finished every task. Jugnu is proud of you!',
      'celebrateContinue': 'Continue',
      'authWelcomeTitle': "Let's light up some reading!",
      'authWelcomeBody': "Hi, I'm Jugnu. Welcome to ILM.",
      'signUp': 'Sign up',
      'logIn': 'Log in',
      'welcomeBack': 'Welcome back!',
      'welcomeBackBody': 'Jugnu kept your classes safe.',
      'forgotPassword': 'Forgot password?',
      'forgotPasswordHelp': 'Ask your school admin to reset it.',
      'newHere': 'New here?',
      'haveAccount': 'Already have an account?',
      'signUpTitle': 'Ready to read together?',
      'yourName': 'Your name',
      'nameRequired': 'Enter your name.',
      'schoolLogin': 'School login',
      'smsCode': 'SMS code',
      'comingSoon': 'Coming soon. Use your email for now.',
      'signUpGo': "Let's go, Jugnu!",
      'back': 'Back',
      'mascotPeek': 'Jugnu peeking up to say hello',
      'mascotBigEyes': 'Jugnu looking at you with big eyes',
      'mascotWelcomeBack': 'Jugnu waving welcome back',
    },
    'ur': {
      'appName': 'علم',
      'appTagline': 'ذہین خواندگی اور تعلیمی نگرانی',
      'signalFollowUp': 'مزید جانچ تجویز',
      'signalWatch': 'نظر رکھیں',
      'signalAllClear': 'سب ٹھیک',
      'signalNotYet': 'ابھی نہیں',
      'filterEveryone': 'سب بچے',
      'needsConsent': 'اجازت درکار',
      'nextUp': 'اگلی باری',
      'savedOffline': 'آف لائن محفوظ',
      'ofTotal': 'میں سے',
      'startWith': 'شروع کریں:',
      'writeThis': 'یہ لکھیں',
      'useYourFinger': 'اپنی انگلی سے لکھیں',
      'again': 'دوبارہ',
      'done': 'مکمل',
      'playSound': 'آواز سنیں',
      'teacherOnly': 'صرف استاد کے لیے',
      'screeningNotDiagnosis':
          'ماہر سے مزید جانچ مناسب ہے۔ یہ اسکریننگ ہے، تشخیص نہیں۔',
      'writing': 'لکھائی',
      'reading': 'پڑھائی',
      'levelMany': 'زیادہ',
      'levelSome': 'کچھ',
      'levelFew': 'کم',
      'addToReferralList': 'ریفرل فہرست میں شامل کریں',
      'rescreenLater': 'بعد میں دوبارہ جانچ',
      'addNote': 'نوٹ لکھیں',
      'stepOf': 'مرحلہ {current} از {total}',
      'screenedProgress': '{total} میں سے {done} کی جانچ مکمل',
      'componentGallery': 'اجزاء کی نمائش',
      'signIn': 'سائن ان',
      'signOut': 'سائن آؤٹ',
      'email': 'اسکول ای میل',
      'password': 'پاس ورڈ',
      'signInHint':
          'ڈیمو ورژن: کوئی بھی اسکول ای میل اور کم از کم 8 حروف کا پاس ورڈ۔',
      'invalidEmail': 'درست ای میل لکھیں۔',
      'passwordTooShort': 'پاس ورڈ کم از کم 8 حروف کا ہو۔',
      'createPin': 'چار ہندسوں کا پن بنائیں',
      'createPinHelp': 'اس سے ایپ کھلے گی اور بچے کی مشق سے واپسی ہوگی۔',
      'confirmPin': 'وہی پن دوبارہ لکھیں',
      'enterPin': 'اپنا پن لکھیں',
      'pinMismatch': 'پن ایک جیسے نہیں۔ دوبارہ کوشش کریں۔',
      'wrongPin': 'غلط پن۔ {left} کوششیں باقی ہیں۔',
      'pinLocked': 'بہت زیادہ کوششیں۔ {seconds} سیکنڈ انتظار کریں۔',
      'deleteDigit': 'مٹائیں',
      'pinDigitsEntered': '4 میں سے {count} ہندسے درج',
      'handTo': '{name} کو فون دیں',
      'teacherExit': 'استاد کی واپسی',
      'exitChildMode': 'مشق سے نکلنے کے لیے اپنا پن لکھیں',
      'cancel': 'منسوخ',
      'noChildrenInFilter': 'اس فہرست میں کوئی بچہ نہیں۔',
      'allScreened': 'اجازت والے سب بچوں کی جانچ ہو چکی ہے۔',
      'sessionSaved': 'اس فون پر محفوظ ہو گیا۔ بعد میں سنک ہوگا۔',
      'awaitingResult': 'نتیجے کا انتظار',
      'begin': 'شروع',
      'readThisAloud': 'یہ بلند آواز سے پڑھیں',
      'tapToRecord': 'مائیک دبائیں، پھر پڑھیں۔',
      'listening': 'سن رہے ہیں…',
      'recorded': 'ریکارڈ ہو گیا۔ مکمل دبائیں۔',
      'tooQuiet': 'آواز صاف نہیں آئی۔ قریب ہو کر دوبارہ پڑھیں۔',
      'micDenied': 'مائیکروفون بند ہے۔ اپنے استاد سے کہیں۔',
      'record': 'ریکارڈ',
      'stop': 'روکیں',
      'writingArea': 'لکھنے کی جگہ',
      'watchNote':
          'اس پر نظر رکھیں اور بعد میں دوبارہ جانچ کریں۔ یہ اسکریننگ ہے، تشخیص نہیں۔',
      'allClearNote':
          'ابھی مزید جانچ کی ضرورت نہیں۔ یہ اسکریننگ ہے، تشخیص نہیں۔',
      'whatWeNoticed': 'ہم نے کیا دیکھا',
      'nothingNoticed': 'اس جانچ میں کوئی خاص بات سامنے نہیں آئی۔',
      'onReferralList': 'ریفرل فہرست میں شامل',
      'rescreenPlanned': 'دوبارہ جانچ طے ہے',
      'teacherNote': 'استاد کا نوٹ',
      'noteHint': 'اسکول ٹیم کے لیے مختصر نوٹ',
      'save': 'محفوظ کریں',
      'nextSteps': 'اگلے اقدامات',
      'mascotName': 'جگنو',
      'mascotHello': 'جگنو ہاتھ ہلا کر سلام کر رہا ہے',
      'mascotCurious': 'جگنو آپ کو لکھتے اور پڑھتے دیکھنے کو تیار ہے',
      'mascotCheer': 'جگنو خوشی منا رہا ہے',
      'splashLoading': 'تیاری ہو رہی ہے…',
      'celebrateTitle': 'شاباش! سب مکمل!',
      'celebrateBody': 'آپ نے سب کام مکمل کر لیے۔ جگنو کو آپ پر فخر ہے!',
      'celebrateContinue': 'آگے چلیں',
      'authWelcomeTitle': 'آئیے پڑھائی کو روشن کریں!',
      'authWelcomeBody': 'میں جگنو ہوں۔ علم میں خوش آمدید!',
      'signUp': 'سائن اپ',
      'logIn': 'لاگ ان',
      'welcomeBack': 'دوبارہ خوش آمدید!',
      'welcomeBackBody': 'جگنو نے آپ کی کلاسیں محفوظ رکھیں۔',
      'forgotPassword': 'پاس ورڈ بھول گئے؟',
      'forgotPasswordHelp': 'اپنے اسکول ایڈمن سے ری سیٹ کروائیں۔',
      'newHere': 'نئے ہیں؟',
      'haveAccount': 'پہلے سے اکاؤنٹ ہے؟',
      'signUpTitle': 'مل کر پڑھنے کو تیار؟',
      'yourName': 'آپ کا نام',
      'nameRequired': 'اپنا نام لکھیں۔',
      'schoolLogin': 'اسکول لاگ ان',
      'smsCode': 'ایس ایم ایس کوڈ',
      'comingSoon': 'جلد آ رہا ہے۔ ابھی ای میل استعمال کریں۔',
      'signUpGo': 'چلو جگنو!',
      'back': 'واپس',
      'mascotPeek': 'جگنو جھانک کر سلام کر رہا ہے',
      'mascotBigEyes': 'جگنو بڑی آنکھوں سے آپ کو دیکھ رہا ہے',
      'mascotWelcomeBack': 'جگنو ہاتھ ہلا کر خوش آمدید کہہ رہا ہے',
    },
  };

  bool get isUrdu => locale.languageCode == 'ur';

  String text(String key, [Map<String, Object> args = const {}]) {
    final table = values[locale.languageCode] ?? values['en']!;
    var result = table[key] ?? values['en']![key] ?? key;
    args.forEach((name, value) {
      result = result.replaceAll('{$name}', '$value');
    });
    return result;
  }

  String get appName => text('appName');
  String get appTagline => text('appTagline');
  String get signalFollowUp => text('signalFollowUp');
  String get signalWatch => text('signalWatch');
  String get signalAllClear => text('signalAllClear');
  String get signalNotYet => text('signalNotYet');
  String get filterEveryone => text('filterEveryone');
  String get needsConsent => text('needsConsent');
  String get nextUp => text('nextUp');
  String get savedOffline => text('savedOffline');
  String get ofTotal => text('ofTotal');
  String get startWith => text('startWith');
  String get writeThis => text('writeThis');
  String get useYourFinger => text('useYourFinger');
  String get again => text('again');
  String get done => text('done');
  String get playSound => text('playSound');
  String get teacherOnly => text('teacherOnly');
  String get screeningNotDiagnosis => text('screeningNotDiagnosis');
  String get writing => text('writing');
  String get reading => text('reading');
  String get levelMany => text('levelMany');
  String get levelSome => text('levelSome');
  String get levelFew => text('levelFew');
  String get addToReferralList => text('addToReferralList');
  String get rescreenLater => text('rescreenLater');
  String get addNote => text('addNote');
  String get componentGallery => text('componentGallery');

  String get signIn => text('signIn');
  String get signOut => text('signOut');
  String get email => text('email');
  String get password => text('password');
  String get signInHint => text('signInHint');
  String get createPin => text('createPin');
  String get createPinHelp => text('createPinHelp');
  String get confirmPin => text('confirmPin');
  String get enterPin => text('enterPin');
  String get pinMismatch => text('pinMismatch');
  String get deleteDigit => text('deleteDigit');
  String get teacherExit => text('teacherExit');
  String get exitChildMode => text('exitChildMode');
  String get cancel => text('cancel');
  String get noChildrenInFilter => text('noChildrenInFilter');
  String get allScreened => text('allScreened');
  String get sessionSaved => text('sessionSaved');
  String get awaitingResult => text('awaitingResult');
  String get begin => text('begin');
  String get readThisAloud => text('readThisAloud');
  String get tapToRecord => text('tapToRecord');
  String get listening => text('listening');
  String get recorded => text('recorded');
  String get tooQuiet => text('tooQuiet');
  String get micDenied => text('micDenied');
  String get record => text('record');
  String get stop => text('stop');
  String get writingArea => text('writingArea');
  String get watchNote => text('watchNote');
  String get allClearNote => text('allClearNote');
  String get whatWeNoticed => text('whatWeNoticed');
  String get nothingNoticed => text('nothingNoticed');
  String get onReferralList => text('onReferralList');
  String get rescreenPlanned => text('rescreenPlanned');
  String get teacherNote => text('teacherNote');
  String get noteHint => text('noteHint');
  String get save => text('save');
  String get nextSteps => text('nextSteps');

  String wrongPin(int left) => text('wrongPin', {'left': left});
  String pinLocked(int seconds) => text('pinLocked', {'seconds': seconds});
  String pinDigitsEntered(int count) =>
      text('pinDigitsEntered', {'count': count});
  String handTo(String name) => text('handTo', {'name': name});
  String get mascotName => text('mascotName');
  String get mascotHello => text('mascotHello');
  String get mascotCurious => text('mascotCurious');
  String get mascotCheer => text('mascotCheer');
  String get splashLoading => text('splashLoading');
  String get celebrateTitle => text('celebrateTitle');
  String get celebrateBody => text('celebrateBody');
  String get celebrateContinue => text('celebrateContinue');
  String get authWelcomeTitle => text('authWelcomeTitle');
  String get authWelcomeBody => text('authWelcomeBody');
  String get signUp => text('signUp');
  String get logIn => text('logIn');
  String get welcomeBack => text('welcomeBack');
  String get welcomeBackBody => text('welcomeBackBody');
  String get forgotPassword => text('forgotPassword');
  String get forgotPasswordHelp => text('forgotPasswordHelp');
  String get newHere => text('newHere');
  String get haveAccount => text('haveAccount');
  String get signUpTitle => text('signUpTitle');
  String get yourName => text('yourName');
  String get nameRequired => text('nameRequired');
  String get schoolLogin => text('schoolLogin');
  String get smsCode => text('smsCode');
  String get comingSoon => text('comingSoon');
  String get signUpGo => text('signUpGo');
  String get back => text('back');
  String get mascotPeek => text('mascotPeek');
  String get mascotBigEyes => text('mascotBigEyes');
  String get mascotWelcomeBack => text('mascotWelcomeBack');

  String stepOf(int current, int total) =>
      text('stepOf', {'current': current, 'total': total});

  String screenedProgress(int done, int total) =>
      text('screenedProgress', {'done': done, 'total': total});
}

class _AppStringsDelegate extends LocalizationsDelegate<AppStrings> {
  const _AppStringsDelegate();

  @override
  bool isSupported(Locale locale) => AppStrings.supportedLocales.any(
    (l) => l.languageCode == locale.languageCode,
  );

  @override
  Future<AppStrings> load(Locale locale) async => AppStrings(locale);

  @override
  bool shouldReload(_AppStringsDelegate old) => false;
}
