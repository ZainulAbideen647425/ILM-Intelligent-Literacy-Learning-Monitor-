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
      'greetTeacher': 'Salaam, {name}!',
      'welcomeBackName': 'Welcome back, {name}!',
      'notYou': 'Not you?',
      'teacherWithYou': '{name} is right here with you.',
      'pinNotLooking': "I'm not looking!",
      'pinHmm': "Hmm? Let's try again.",
      'pinNap': 'Jugnu is taking a short nap. Try again soon.',
      'tipStartWith': '{name}, {count} children left. Start with {child}?',
      'classDoneTitle': 'Great work, {name}!',
      'offlineTitle': '{count} sessions safe on this phone',
      'offlineBody':
          'Jugnu is guarding them. They will go to your school when the app is connected.',
      'practiceBadge': 'Practice · not saved',
      'practiceTitle': 'Draw a circle with me!',
      'practiceHint': 'Follow the dots with your finger.',
      'practiceReady': "I'm ready!",
      'halfwayCheer': "You're doing great!",
      'quietTitle': 'Story time! Shhh…',
      'quietBody':
          'Find a quiet corner. Hold the phone close and read out loud.',
      'quietReady': "I'm in a quiet place",
      'listenAndWrite': 'Listen and write',
      'teacherSayWord':
          'No sound? Teacher: hold the button to see the word, then say it twice.',
      'holdToSeeWord': 'Hold to see the word',
      'madeUpWord': 'Made-up word',
      'sayLetterSounds': 'Say the sound of each letter',
      'nameColours': 'Say the colours, as fast as you can',
      'readTheseWords': 'Read these words',
      'madeUpWords': 'Pretend words',
      'colourRed': 'red',
      'colourBlue': 'blue',
      'colourGreen': 'green',
      'colourYellow': 'yellow',
      'colourBlack': 'black',
      'spelling': 'Spelling',
      'hearWord': 'Hear the word',
      'listenAndAnswer': 'Listen to each question and answer out loud.',
      'listenAndRepeat': 'Listen to each word and say it back.',
      'itemsStart': 'Tap Start. Listen, then answer out loud.',
      'itemsListen': 'Listen…',
      'itemsYourTurn': 'Your turn! Say it out loud.',
      'itemsDone': 'All done! Tap Done.',
      'hearAgain': 'Hear again',
      'next': 'Next',
      'itemOf': '{n} of {total}',
      'teacherSeeItem': 'Teacher: hold to see',
      'soundGames': 'Sound games',
      'repeatAfterMe': 'Repeat after me',
      'checklistTitle': 'Before we start',
      'checklistIntro':
          'Six quick questions about {name}. Only teachers see the answers.',
      'checkVision':
          'Does {name} seem to have trouble seeing the board or a book?',
      'checkHearing': 'Does {name} seem to have trouble hearing you?',
      'checkMissedSchool':
          'Has {name} missed a lot of school this year (a month or more)?',
      'checkNewLanguage':
          'Is Urdu or English new for {name} (not spoken at home)?',
      'checkUnderstands':
          'Does {name} understand spoken stories and instructions well?',
      'checkFamily':
          'Does anyone in the family have known reading or spelling difficulty?',
      'answerYes': 'Yes',
      'answerNo': 'No',
      'answerUnsure': 'Not sure',
      'checklistContinue': 'Continue',
      'checklistEdit': 'Teacher checklist',
      'checklistMissing': 'Answer the teacher checklist',
      'keepInMind': 'Keep in mind',
      'cautionSenses': 'Check eyesight and hearing before any referral.',
      'cautionMissedSchool':
          'Missed school can explain slow reading. Screen again after a term of teaching.',
      'cautionNewLanguage':
          'This language is new at home. Compare with the other language before deciding.',
      'cautionBroader':
          'Understanding spoken language is also hard. Mention this to the specialist.',
      'cautionFamily':
          'Reading difficulty runs in the family. Follow up closely.',
      'sinceLast': 'Since the last screening ({date})',
      'trendFirstTime':
          'First screening. Screen again after 6 to 8 weeks of teaching: a sign that lasts is the reason to refer.',
      'trendStill': 'Still showing after teaching. A referral is suggested.',
      'trendImproving':
          'Better than last time. Keep teaching and screen again.',
      'trendSteady':
          'About the same as last time. Screen again after more teaching.',
      'handwritingNoteTitle': 'Handwriting note',
      'handwritingNoteBody':
          'Handwriting was slow or hard to read, but spelling was fine. This points to hand control, not reading. Share it with the parents; it does not add to the reading signal.',
      'mascotCover': 'Jugnu covering its eyes so it cannot see your PIN',
      'mascotHmm': 'Jugnu tilting its head',
      'mascotNap': 'Jugnu taking a short nap',
      'mascotEar': 'Jugnu cupping its ear',
      'mascotThumbs': 'Jugnu giving a thumbs-up',
      'mascotQuiet': 'Jugnu with a finger on its lips',
      'mascotPoint': 'Jugnu pointing at the practice area',
      'mascotBook': 'Jugnu popping out of an open book',
      'mascotGlow': 'Jugnu, glowing brighter as the class is screened',
      'mascotTap': 'Jugnu. Tap to say hi',
      'notifyParent': 'Notify parent',
      'notifyParentIntro':
          'Invite the parent to talk. The message never shares results or labels.',
      'parentName': "Parent's name",
      'parentMobile': 'Parent mobile (WhatsApp)',
      'parentEmail': 'Parent email (optional)',
      'messageLanguage': 'Message language',
      'meetingWhen': 'When to visit (optional)',
      'mayContact': 'The consent form says we may contact this parent',
      'mayContactNeeded':
          'Tick consent first. Without it, do not contact the parent.',
      'messageLabel': 'Message (you can edit it)',
      'sendWhatsApp': 'Send on WhatsApp',
      'sendEmail': 'Send email',
      'invalidMobile': 'Enter a Pakistani mobile number, like 0300 1234567.',
      'invalidParentEmail': 'Enter a valid email address.',
      'openFailed': 'Could not open the app. Is it installed on this phone?',
      'openedPressSend': 'Opened. Press send there to deliver the message.',
      'resetMessage': 'Reset message',
      'parentNotified': 'Parent notified on {date} via {channel}',
      'channelWhatsApp': 'WhatsApp',
      'channelEmail': 'email',
      'switchClass': 'Change class',
      'manageStudents': 'Students',
      'myClasses': 'My classes',
      'sampleClassTag': 'Sample class',
      'addClass': 'Add a class',
      'grade': 'Grade',
      'section': 'Section',
      'medium': 'Medium',
      'mediumUrdu': 'Urdu',
      'mediumEnglish': 'English',
      'saveClass': 'Create class',
      'classExists': 'This class is already on your phone.',
      'addStudent': 'Add a student',
      'studentName': "Student's name",
      'rollNumber': 'Roll number (optional)',
      'writingHand': 'Writes with',
      'handRight': 'Right hand',
      'handLeft': 'Left hand',
      'handNotSure': 'Not sure',
      'parentConsent': 'Parent consent form received',
      'childAssent': 'Child agreed to take part',
      'addStudentButton': 'Add student',
      'studentNameRequired': "Enter the student's name.",
      'addMany': 'Add many at once',
      'addManyHint': 'One name per line',
      'addManyButton': 'Add all',
      'readyToScreen': 'Ready to screen',
      'editStudent': 'Edit student',
      'removeStudent': 'Remove student',
      'removeClass': 'Remove this class',
      'remove': 'Remove',
      'emptyClassTitle': 'No students yet',
      'emptyClassBody': 'Add your class list to start screening.',
      'privacyNote':
          'Only names and roll numbers. No date of birth, ID numbers or photos.',
      'consentForAll':
          'Consent and agreement received for everyone in the list',
      'studentsCount': '{count} students',
      'studentsTitle': 'Students · {name}',
      'addedCount': 'Added {count} students',
      'inThisClass': 'In this class ({count})',
      'rollShort': 'Roll {roll}',
      'removeClassConfirm': 'Remove {name} and its students from this phone?',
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
      'greetTeacher': 'السلام علیکم، {name}!',
      'welcomeBackName': 'دوبارہ خوش آمدید، {name}!',
      'notYou': 'آپ نہیں؟',
      'teacherWithYou': '{name} آپ کے ساتھ ہیں۔',
      'pinNotLooking': 'میں نہیں دیکھ رہا!',
      'pinHmm': 'ہمم؟ دوبارہ کوشش کریں۔',
      'pinNap': 'جگنو تھوڑی دیر آرام کر رہا ہے۔ کچھ دیر بعد کوشش کریں۔',
      'tipStartWith':
          '{name}، ابھی {count} بچے باقی ہیں۔ {child} سے شروع کریں؟',
      'classDoneTitle': 'زبردست، {name}!',
      'offlineTitle': '{count} جانچیں اس فون پر محفوظ ہیں',
      'offlineBody':
          'جگنو ان کی حفاظت کر رہا ہے۔ ایپ کے جڑنے پر یہ اسکول کو بھیج دی جائیں گی۔',
      'practiceBadge': 'مشق · محفوظ نہیں',
      'practiceTitle': 'میرے ساتھ دائرہ بنائیں!',
      'practiceHint': 'انگلی سے نقطوں پر چلیں۔',
      'practiceReady': 'میں تیار ہوں!',
      'halfwayCheer': 'آپ بہت اچھا کر رہے ہیں!',
      'quietTitle': 'کہانی کا وقت! شش…',
      'quietBody':
          'خاموش جگہ ڈھونڈیں۔ فون قریب رکھیں اور اونچی آواز میں پڑھیں۔',
      'quietReady': 'میں خاموش جگہ پر ہوں',
      'listenAndWrite': 'سنیں اور لکھیں',
      'teacherSayWord':
          'آواز نہیں آئی؟ استاد: لفظ دیکھنے کے لیے بٹن دبائے رکھیں، پھر اسے دو بار بولیں۔',
      'holdToSeeWord': 'لفظ دیکھنے کے لیے دبائے رکھیں',
      'madeUpWord': 'فرضی لفظ',
      'sayLetterSounds': 'ہر حرف کی آواز بولیں',
      'nameColours': 'رنگوں کے نام جتنی جلدی ہو سکے بولیں',
      'readTheseWords': 'یہ الفاظ پڑھیں',
      'madeUpWords': 'فرضی الفاظ',
      'colourRed': 'لال',
      'colourBlue': 'نیلا',
      'colourGreen': 'ہرا',
      'colourYellow': 'پیلا',
      'colourBlack': 'کالا',
      'spelling': 'ہجے',
      'hearWord': 'لفظ سنیں',
      'listenAndAnswer': 'ہر سوال سنیں اور بلند آواز سے جواب دیں۔',
      'listenAndRepeat': 'ہر لفظ سنیں اور اسے دہرائیں۔',
      'itemsStart': 'شروع دبائیں۔ سنیں، پھر بلند آواز سے جواب دیں۔',
      'itemsListen': 'سنیں…',
      'itemsYourTurn': 'آپ کی باری! بلند آواز سے بولیں۔',
      'itemsDone': 'سب ہو گیا! مکمل دبائیں۔',
      'hearAgain': 'دوبارہ سنیں',
      'next': 'اگلا',
      'itemOf': '{n} از {total}',
      'teacherSeeItem': 'استاد: دیکھنے کے لیے دبائیں',
      'soundGames': 'آوازوں کے کھیل',
      'repeatAfterMe': 'میرے بعد دہرائیں',
      'checklistTitle': 'شروع کرنے سے پہلے',
      'checklistIntro':
          '{name} کے بارے میں چھ مختصر سوال۔ جواب صرف اساتذہ دیکھتے ہیں۔',
      'checkVision': 'کیا {name} کو تختہ یا کتاب دیکھنے میں مشکل لگتی ہے؟',
      'checkHearing': 'کیا {name} کو آپ کی بات سننے میں مشکل لگتی ہے؟',
      'checkMissedSchool':
          'کیا {name} اس سال بہت دن اسکول سے غیر حاضر رہا (ایک مہینہ یا زیادہ)؟',
      'checkNewLanguage':
          'کیا اردو یا انگریزی {name} کے لیے نئی ہے (گھر میں نہیں بولی جاتی)؟',
      'checkUnderstands':
          'کیا {name} زبانی کہانیاں اور ہدایات اچھی طرح سمجھتا ہے؟',
      'checkFamily': 'کیا خاندان میں کسی کو پڑھنے یا ہجے میں معلوم مشکل ہے؟',
      'answerYes': 'ہاں',
      'answerNo': 'نہیں',
      'answerUnsure': 'معلوم نہیں',
      'checklistContinue': 'آگے',
      'checklistEdit': 'استاد کی چیک لسٹ',
      'checklistMissing': 'استاد کی چیک لسٹ کے جواب دیں',
      'keepInMind': 'دھیان میں رکھیں',
      'cautionSenses': 'ریفرل سے پہلے نظر اور سماعت چیک کروائیں۔',
      'cautionMissedSchool':
          'اسکول سے غیر حاضری آہستہ پڑھنے کی وجہ ہو سکتی ہے۔ ایک ٹرم پڑھانے کے بعد دوبارہ اسکرین کریں۔',
      'cautionNewLanguage':
          'یہ زبان گھر میں نئی ہے۔ فیصلے سے پہلے دوسری زبان سے موازنہ کریں۔',
      'cautionBroader': 'زبانی بات سمجھنا بھی مشکل ہے۔ ماہر کو یہ بھی بتائیں۔',
      'cautionFamily': 'خاندان میں پڑھنے کی مشکل ہے۔ قریب سے دیکھتے رہیں۔',
      'sinceLast': 'پچھلی اسکریننگ سے ({date})',
      'trendFirstTime':
          'پہلی اسکریننگ۔ 6 سے 8 ہفتے پڑھانے کے بعد دوبارہ اسکرین کریں: جو علامت برقرار رہے وہی ریفرل کی وجہ ہے۔',
      'trendStill': 'پڑھانے کے بعد بھی موجود ہے۔ ریفرل تجویز کیا جاتا ہے۔',
      'trendImproving':
          'پچھلی بار سے بہتر۔ پڑھاتے رہیں اور دوبارہ اسکرین کریں۔',
      'trendSteady': 'پچھلی بار جیسا۔ مزید پڑھانے کے بعد دوبارہ اسکرین کریں۔',
      'handwritingNoteTitle': 'لکھائی کا نوٹ',
      'handwritingNoteBody':
          'لکھائی آہستہ یا مشکل سے پڑھنے والی تھی، لیکن ہجے ٹھیک تھے۔ یہ ہاتھ کے کنٹرول کی علامت ہے، پڑھنے کی نہیں۔ والدین کو بتائیں؛ یہ پڑھنے کے سگنل میں شامل نہیں ہوتا۔',
      'mascotCover': 'جگنو نے آنکھیں ڈھانپ لیں تاکہ آپ کا پن نہ دیکھے',
      'mascotHmm': 'جگنو سر جھکا کر سوچ رہا ہے',
      'mascotNap': 'جگنو تھوڑا سا آرام کر رہا ہے',
      'mascotEar': 'جگنو کان پر ہاتھ رکھ کر سن رہا ہے',
      'mascotThumbs': 'جگنو شاباش دے رہا ہے',
      'mascotQuiet': 'جگنو ہونٹوں پر انگلی رکھے ہوئے',
      'mascotPoint': 'جگنو مشق کی جگہ کی طرف اشارہ کر رہا ہے',
      'mascotBook': 'جگنو کھلی کتاب سے نکل رہا ہے',
      'mascotGlow': 'جگنو، کلاس کی جانچ کے ساتھ اور چمکتا ہوا',
      'mascotTap': 'جگنو۔ سلام کے لیے دبائیں',
      'notifyParent': 'والدین کو اطلاع دیں',
      'notifyParentIntro':
          'والدین کو بات کرنے کے لیے بلائیں۔ پیغام میں کبھی نتائج یا لیبل نہیں ہوتے۔',
      'parentName': 'والدین کا نام',
      'parentMobile': 'والدین کا موبائل (واٹس ایپ)',
      'parentEmail': 'والدین کی ای میل (اختیاری)',
      'messageLanguage': 'پیغام کی زبان',
      'meetingWhen': 'کب تشریف لائیں (اختیاری)',
      'mayContact': 'رضامندی فارم کے مطابق ہم ان والدین سے رابطہ کر سکتے ہیں',
      'mayContactNeeded':
          'پہلے رضامندی پر نشان لگائیں۔ اس کے بغیر والدین سے رابطہ نہ کریں۔',
      'messageLabel': 'پیغام (آپ اسے بدل سکتے ہیں)',
      'sendWhatsApp': 'واٹس ایپ پر بھیجیں',
      'sendEmail': 'ای میل بھیجیں',
      'invalidMobile': 'پاکستانی موبائل نمبر لکھیں، جیسے 0300 1234567۔',
      'invalidParentEmail': 'درست ای میل لکھیں۔',
      'openFailed': 'ایپ نہیں کھل سکی۔ کیا یہ اس فون میں موجود ہے؟',
      'openedPressSend': 'کھل گیا۔ پیغام بھیجنے کے لیے وہاں سینڈ دبائیں۔',
      'resetMessage': 'پیغام دوبارہ بنائیں',
      'parentNotified': 'والدین کو {date} کو {channel} سے اطلاع دی گئی',
      'channelWhatsApp': 'واٹس ایپ',
      'channelEmail': 'ای میل',
      'switchClass': 'کلاس بدلیں',
      'manageStudents': 'طلبہ',
      'myClasses': 'میری کلاسیں',
      'sampleClassTag': 'نمونہ کلاس',
      'addClass': 'نئی کلاس بنائیں',
      'grade': 'جماعت',
      'section': 'سیکشن',
      'medium': 'ذریعہ تعلیم',
      'mediumUrdu': 'اردو',
      'mediumEnglish': 'انگریزی',
      'saveClass': 'کلاس بنائیں',
      'classExists': 'یہ کلاس پہلے سے فون میں موجود ہے۔',
      'addStudent': 'طالب علم شامل کریں',
      'studentName': 'طالب علم کا نام',
      'rollNumber': 'رول نمبر (اختیاری)',
      'writingHand': 'کس ہاتھ سے لکھتا ہے',
      'handRight': 'دایاں ہاتھ',
      'handLeft': 'بایاں ہاتھ',
      'handNotSure': 'معلوم نہیں',
      'parentConsent': 'والدین کا رضامندی فارم مل گیا',
      'childAssent': 'بچے نے حصہ لینے پر رضامندی دی',
      'addStudentButton': 'شامل کریں',
      'studentNameRequired': 'طالب علم کا نام لکھیں۔',
      'addMany': 'ایک ساتھ کئی شامل کریں',
      'addManyHint': 'ہر سطر میں ایک نام',
      'addManyButton': 'سب شامل کریں',
      'readyToScreen': 'جانچ کے لیے تیار',
      'editStudent': 'طالب علم میں ترمیم',
      'removeStudent': 'طالب علم نکالیں',
      'removeClass': 'یہ کلاس ختم کریں',
      'remove': 'ہٹائیں',
      'emptyClassTitle': 'ابھی کوئی طالب علم نہیں',
      'emptyClassBody': 'جانچ شروع کرنے کے لیے کلاس کی فہرست شامل کریں۔',
      'privacyNote':
          'صرف نام اور رول نمبر۔ تاریخ پیدائش، شناختی نمبر یا تصویر نہیں۔',
      'consentForAll': 'فہرست میں سب کے لیے رضامندی اور اجازت مل گئی',
      'studentsCount': '{count} طلبہ',
      'studentsTitle': 'طلبہ · {name}',
      'addedCount': '{count} طلبہ شامل ہو گئے',
      'inThisClass': 'اس کلاس میں ({count})',
      'rollShort': 'رول {roll}',
      'removeClassConfirm': '{name} اور اس کے طلبہ اس فون سے ہٹائیں؟',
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
  String get notYou => text('notYou');
  String get pinNotLooking => text('pinNotLooking');
  String get pinHmm => text('pinHmm');
  String get pinNap => text('pinNap');
  String get offlineBody => text('offlineBody');
  String get practiceBadge => text('practiceBadge');
  String get practiceTitle => text('practiceTitle');
  String get practiceHint => text('practiceHint');
  String get practiceReady => text('practiceReady');
  String get halfwayCheer => text('halfwayCheer');
  String get quietTitle => text('quietTitle');
  String get quietBody => text('quietBody');
  String get quietReady => text('quietReady');
  String get listenAndWrite => text('listenAndWrite');
  String get teacherSayWord => text('teacherSayWord');
  String get holdToSeeWord => text('holdToSeeWord');
  String get madeUpWord => text('madeUpWord');
  String get sayLetterSounds => text('sayLetterSounds');
  String get nameColours => text('nameColours');
  String get readTheseWords => text('readTheseWords');
  String get madeUpWords => text('madeUpWords');
  String get colourRed => text('colourRed');
  String get colourBlue => text('colourBlue');
  String get colourGreen => text('colourGreen');
  String get colourYellow => text('colourYellow');
  String get colourBlack => text('colourBlack');
  String get spelling => text('spelling');
  String get hearWord => text('hearWord');
  String get listenAndAnswer => text('listenAndAnswer');
  String get listenAndRepeat => text('listenAndRepeat');
  String get itemsStart => text('itemsStart');
  String get itemsListen => text('itemsListen');
  String get itemsYourTurn => text('itemsYourTurn');
  String get itemsDone => text('itemsDone');
  String get hearAgain => text('hearAgain');
  String get next => text('next');
  String itemOf(int n, int total) => text('itemOf', {'n': n, 'total': total});
  String get teacherSeeItem => text('teacherSeeItem');
  String get soundGames => text('soundGames');
  String get repeatAfterMe => text('repeatAfterMe');
  String get checklistTitle => text('checklistTitle');
  String checklistIntro(String name) => text('checklistIntro', {'name': name});
  String checkVision(String name) => text('checkVision', {'name': name});
  String checkHearing(String name) => text('checkHearing', {'name': name});
  String checkMissedSchool(String name) =>
      text('checkMissedSchool', {'name': name});
  String checkNewLanguage(String name) =>
      text('checkNewLanguage', {'name': name});
  String checkUnderstands(String name) =>
      text('checkUnderstands', {'name': name});
  String get checkFamily => text('checkFamily');
  String get answerYes => text('answerYes');
  String get answerNo => text('answerNo');
  String get answerUnsure => text('answerUnsure');
  String get checklistContinue => text('checklistContinue');
  String get checklistEdit => text('checklistEdit');
  String get checklistMissing => text('checklistMissing');
  String get keepInMind => text('keepInMind');
  String get cautionSenses => text('cautionSenses');
  String get cautionMissedSchool => text('cautionMissedSchool');
  String get cautionNewLanguage => text('cautionNewLanguage');
  String get cautionBroader => text('cautionBroader');
  String get cautionFamily => text('cautionFamily');
  String sinceLast(String date) => text('sinceLast', {'date': date});
  String get trendFirstTime => text('trendFirstTime');
  String get trendStill => text('trendStill');
  String get trendImproving => text('trendImproving');
  String get trendSteady => text('trendSteady');
  String get handwritingNoteTitle => text('handwritingNoteTitle');
  String get handwritingNoteBody => text('handwritingNoteBody');
  String get mascotCover => text('mascotCover');
  String get mascotHmm => text('mascotHmm');
  String get mascotNap => text('mascotNap');
  String get mascotEar => text('mascotEar');
  String get mascotThumbs => text('mascotThumbs');
  String get mascotQuiet => text('mascotQuiet');
  String get mascotPoint => text('mascotPoint');
  String get mascotBook => text('mascotBook');
  String get mascotGlow => text('mascotGlow');
  String get mascotTap => text('mascotTap');
  String greetTeacher(String name) => text('greetTeacher', {'name': name});
  String welcomeBackName(String name) =>
      text('welcomeBackName', {'name': name});
  String teacherWithYou(String name) => text('teacherWithYou', {'name': name});
  String tipStartWith(String name, int count, String child) =>
      text('tipStartWith', {'name': name, 'count': '$count', 'child': child});
  String classDoneTitle(String name) => text('classDoneTitle', {'name': name});
  String offlineTitle(int count) => text('offlineTitle', {'count': '$count'});
  String get notifyParent => text('notifyParent');
  String get notifyParentIntro => text('notifyParentIntro');
  String get parentName => text('parentName');
  String get parentMobile => text('parentMobile');
  String get parentEmail => text('parentEmail');
  String get messageLanguage => text('messageLanguage');
  String get meetingWhen => text('meetingWhen');
  String get mayContact => text('mayContact');
  String get mayContactNeeded => text('mayContactNeeded');
  String get messageLabel => text('messageLabel');
  String get sendWhatsApp => text('sendWhatsApp');
  String get sendEmail => text('sendEmail');
  String get invalidMobile => text('invalidMobile');
  String get invalidParentEmail => text('invalidParentEmail');
  String get openFailed => text('openFailed');
  String get openedPressSend => text('openedPressSend');
  String get resetMessage => text('resetMessage');
  String get channelWhatsApp => text('channelWhatsApp');
  String get channelEmail => text('channelEmail');
  String get switchClass => text('switchClass');
  String get manageStudents => text('manageStudents');
  String get myClasses => text('myClasses');
  String get sampleClassTag => text('sampleClassTag');
  String get addClass => text('addClass');
  String get grade => text('grade');
  String get section => text('section');
  String get medium => text('medium');
  String get mediumUrdu => text('mediumUrdu');
  String get mediumEnglish => text('mediumEnglish');
  String get saveClass => text('saveClass');
  String get classExists => text('classExists');
  String get addStudent => text('addStudent');
  String get studentName => text('studentName');
  String get rollNumber => text('rollNumber');
  String get writingHand => text('writingHand');
  String get handRight => text('handRight');
  String get handLeft => text('handLeft');
  String get handNotSure => text('handNotSure');
  String get parentConsent => text('parentConsent');
  String get childAssent => text('childAssent');
  String get addStudentButton => text('addStudentButton');
  String get studentNameRequired => text('studentNameRequired');
  String get addMany => text('addMany');
  String get addManyHint => text('addManyHint');
  String get addManyButton => text('addManyButton');
  String get readyToScreen => text('readyToScreen');
  String get editStudent => text('editStudent');
  String get removeStudent => text('removeStudent');
  String get removeClass => text('removeClass');
  String get remove => text('remove');
  String get emptyClassTitle => text('emptyClassTitle');
  String get emptyClassBody => text('emptyClassBody');
  String get privacyNote => text('privacyNote');
  String get consentForAll => text('consentForAll');
  String studentsCount(int count) => text('studentsCount', {'count': '$count'});
  String studentsTitle(String name) => text('studentsTitle', {'name': name});
  String addedCount(int count) => text('addedCount', {'count': '$count'});
  String inThisClass(int count) => text('inThisClass', {'count': '$count'});
  String rollShort(String roll) => text('rollShort', {'roll': roll});
  String removeClassConfirm(String name) =>
      text('removeClassConfirm', {'name': name});
  String parentNotified(String date, String channel) =>
      text('parentNotified', {'date': date, 'channel': channel});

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
