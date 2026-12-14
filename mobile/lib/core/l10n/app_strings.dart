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
    'tour4Body',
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
      'rememberMe': 'Remember me on this phone (next time, only your PIN)',
      'notYouSignOut': 'Not {name}? Sign out',
      'loginFromAdmin': 'Your school admin gives you your email and password.',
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
      'serverWrongLogin': 'Email or password is not right.',
      'serverProblem':
          'The school server had a problem. Try again in a minute.',
      'serverOffline':
          'Can\'t reach the school server. Check the internet and try again.',
      'serverWaking':
          'Waking up the school server… The first sign-in of the day can take up to a minute.',
      'serverBadAddress':
          'Enter an address like 192.168.1.5:8000, or one starting with https://',
      'serverNotSet': 'No school server (demo)',
      'serverConnectedTo': 'School server: {url}',
      'schoolServer': 'School server',
      'serverExplain':
          'Type the address your school gave you. On a laptop over Wi-Fi it looks like 192.168.1.5:8000. Leave it empty to try ILM without a server.',
      'serverAddress': 'Server address',
      'serverSave': 'Save',
      'serverClear': 'Use without a server',
      'serverSignInHint':
          'Use the email and password your school admin made for you.',
      'serverNoSignUp':
          'Your school admin creates teacher accounts on the dashboard. Sign in with the details they gave you.',
      'syncNow': 'Upload now',
      'syncUploading': 'Uploading…',
      'syncUploaded': 'Uploaded {n} sessions.',
      'syncOfflineNow':
          'Can\'t reach the school server. Sessions stay on this phone and upload later.',
      'syncSignInAgain': 'Sign in again to upload.',
      'syncNotConnected':
          'Not connected to a school server. Sessions stay on this phone.',
      'syncRefused': 'Not accepted: {why}',
      'sessionPaused': 'Paused. Continue later from the same step.',
      'breakTitle': 'Stretch time!',
      'breakBody':
          'Stand up, stretch your arms up high, and take a deep breath.',
      'breakReady': 'I\'m ready!',
      'pauseOrStop': 'Pause or stop?',
      'pauseLater': 'Pause and continue later',
      'stopNoSave': 'Stop without saving',
      'resumeNote': '{name} will continue from where they stopped.',
      'continueWith': 'Continue with {name}',
      'roomCheckTitle': 'Check the room',
      'roomCheckBody':
          'Before {name} starts: keep quiet for 3 seconds while the phone listens.',
      'roomCheckButton': 'Check the room',
      'roomCheckAgain': 'Check again',
      'roomChecking': 'Listening to the room…',
      'roomQuiet': 'Quiet enough. Ready to start.',
      'roomNoisy': 'Too noisy. Move somewhere quieter, or use a headset.',
      'roomContinue': 'Continue',
      'roomContinueAnyway': 'Continue anyway',
      'roomLevel': 'room {db} dB',
      'tools': 'Tools',
      'toolPhoneCheck': 'Phone check',
      'toolPhoneCheckSub': 'Voices, microphone and headset',
      'toolOverview': 'Class overview',
      'toolOverviewSub': 'Who is screened, waiting or due',
      'toolSync': 'Saved and uploads',
      'toolSyncSub': 'What is kept on this phone',
      'toolTour': 'How ILM works',
      'toolTourSub': 'A 1-minute tour',
      'askJugnu': 'Ask Jugnu',
      'menu': 'Menu',
      'pickChildResult': 'Tap a screened child to see their result here.',
      'helpButton': 'Help',
      'toolHelpSub': 'Answers from the ILM manual, even offline',
      'helpHello':
          'Salaam! I am Jugnu. Ask me how to use ILM, in English or Urdu. Or tap a question:',
      'helpNoAnswer':
          'I could not find that in the ILM manual. Try other words, or ask your school admin. These may help:',
      'helpHint': 'Type your question',
      'helpSend': 'Send',
      'helpAlsoSee': 'Also see',
      'toolVoices': 'Record voices',
      'toolVoicesSub': 'A real voice for the words children hear',
      'voicesTitle': 'Record voices',
      'voicesIntro':
          'Children follow a real voice better than the phone voice. A teacher who speaks clearly records each word once, in a quiet room. Children then hear these recordings.',
      'voicesProgress': '{n} of {total} recorded',
      'voicesUrdu': 'Urdu',
      'voicesEnglish': 'English',
      'voicesRecord': 'Record',
      'voicesStop': 'Stop',
      'voicesPlay': 'Listen',
      'voicesDelete': 'Delete recording',
      'voicesRecorded': 'Recorded',
      'voicesNoMic': 'Allow the microphone to record voices.',
      'phoneCheckTitle': 'Phone check',
      'phoneCheckIntro':
          'Do this once on each phone before screening, with the headset plugged in if you use one.',
      'voiceEnglish': 'English voice',
      'voiceUrdu': 'Urdu voice',
      'microphone': 'Microphone',
      'testButton': 'Test',
      'heardIt': 'I heard it',
      'notHeard': 'Not heard',
      'noVoiceHelp':
          'No voice for this language on this phone. Open Settings, Text-to-speech, Google, Install voice data, and add it. Until then, the teacher can say the words.',
      'checkPassed': 'Works',
      'checkFailed': 'Not working',
      'micSay': 'Tap Test and say "Assalam-o-Alaikum" in a normal voice.',
      'micOk': 'The microphone hears you.',
      'micQuiet': 'Too quiet. Check the headset, or hold the phone closer.',
      'overviewTitle': 'Class overview',
      'ovScreened': 'Screened',
      'ovWaiting': 'Waiting for result',
      'ovPaused': 'Paused',
      'ovNotYet': 'Not yet screened',
      'ovNeedsConsent': 'Needs consent',
      'ovFollowUp': 'Follow up',
      'ovWatch': 'Watch',
      'ovRescreen': 'Rescreen planned',
      'ovNone': 'Nobody',
      'syncTitle': 'Saved and uploads',
      'syncWaiting': '{n} sessions saved on this phone',
      'syncNone': 'Nothing waiting. Everything is uploaded.',
      'syncServerNote':
          'Sessions stay in ILM\'s private storage on this phone until the school server has them.',
      'syncCounts': '{w} writing, {r} recordings',
      'syncEarlier': '{n} earlier sessions are also saved on this phone.',
      'tourSkip': 'Skip',
      'tourDone': 'Got it',
      'tour1Title': 'Pick a child',
      'tour1Body':
          'Tap Start with… The first time, answer six quick questions about the child.',
      'tour2Title': 'Check the room',
      'tour2Body':
          'The phone listens for 3 seconds. Find a quiet corner; a wired headset helps.',
      'tour3Title': 'Hand over the phone',
      'tour3Body':
          'The phone says the words and the child answers. Help only if needed. Your PIN pauses or stops.',
      'tour4Title': 'Read the result',
      'tour4Body':
          'It is a screening, not a diagnosis. Screen again after 6 to 8 weeks; refer when the sign lasts.',
      'consentTitle': 'Parent consent',
      'consentFor': 'For {name}',
      'consentText':
          'ILM is a short reading and writing activity on a phone. It helps teachers notice children who may need extra help with reading. It is not a medical test. Your child will write a few words and say some sounds and words out loud, and this is recorded. Recordings are kept private and used only for this screening and, with names removed, to improve it. Taking part is your choice. You can say no or stop at any time, and your child\'s schooling will not change.',
      'consentListen': 'Listen',
      'consentParentName': 'Parent or guardian name',
      'consentRelation': 'Relation to the child',
      'relMother': 'Mother',
      'relFather': 'Father',
      'relGuardian': 'Guardian',
      'consentAgree': 'I agree that my child can take part.',
      'consentSave': 'Save consent',
      'consentGiven': 'Consent given by {name} on {date}',
      'consentOpen': 'Get consent on this phone',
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
      'registerOpening':
          'Opening the class… The first sign-in of the day can take up to a minute.',
      'registerNoClassTitle': 'No class yet',
      'registerNoClassBody':
          'Your school admin has not added you to a class yet. Ask them to choose you as the teacher of your class on the dashboard (Classes → Edit), then tap Try again.',
      'registerLoadFailedTitle': 'Could not open the class',
      'registerLoadFailedBody':
          'Check the internet and try again. If the server was asleep, the second try usually works.',
      'tryAgain': 'Try again',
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
      'rememberMe': 'اس فون پر یاد رکھیں (اگلی بار صرف پن)',
      'notYouSignOut': '{name} نہیں؟ سائن آؤٹ کریں',
      'loginFromAdmin': 'ای میل اور پاس ورڈ آپ کو اسکول ایڈمن دیں گے۔',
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
      'serverWrongLogin': 'ای میل یا پاس ورڈ درست نہیں۔',
      'serverProblem': 'اسکول سرور میں مسئلہ ہے۔ ایک منٹ بعد دوبارہ کوشش کریں۔',
      'serverOffline':
          'اسکول سرور تک رسائی نہیں ہو رہی۔ انٹرنیٹ چیک کر کے دوبارہ کوشش کریں۔',
      'serverWaking':
          'اسکول سرور جاگ رہا ہے… دن کی پہلی سائن اِن میں ایک منٹ تک لگ سکتا ہے۔',
      'serverBadAddress':
          '192.168.1.5:8000 جیسا پتا لکھیں، یا https:// سے شروع ہونے والا۔',
      'serverNotSet': 'اسکول سرور نہیں (ڈیمو)',
      'serverConnectedTo': 'اسکول سرور: {url}',
      'schoolServer': 'اسکول سرور',
      'serverExplain':
          'اسکول کا دیا ہوا پتا لکھیں۔ وائی فائی پر لیپ ٹاپ کا پتا 192.168.1.5:8000 جیسا ہوتا ہے۔ سرور کے بغیر آزمانے کے لیے خالی چھوڑ دیں۔',
      'serverAddress': 'سرور کا پتا',
      'serverSave': 'محفوظ کریں',
      'serverClear': 'سرور کے بغیر استعمال کریں',
      'serverSignInHint':
          'اسکول ایڈمن کا بنایا ہوا ای میل اور پاس ورڈ استعمال کریں۔',
      'serverNoSignUp':
          'اساتذہ کے اکاؤنٹ اسکول ایڈمن ڈیش بورڈ پر بناتے ہیں۔ ان کی دی ہوئی تفصیلات سے سائن ان کریں۔',
      'syncNow': 'ابھی اپ لوڈ کریں',
      'syncUploading': 'اپ لوڈ ہو رہا ہے…',
      'syncUploaded': '{n} سیشن اپ لوڈ ہو گئے۔',
      'syncOfflineNow':
          'اسکول سرور تک رسائی نہیں۔ سیشن اسی فون پر رہیں گے اور بعد میں اپ لوڈ ہوں گے۔',
      'syncSignInAgain': 'اپ لوڈ کے لیے دوبارہ سائن ان کریں۔',
      'syncNotConnected': 'اسکول سرور سے جڑا نہیں۔ سیشن اسی فون پر رہیں گے۔',
      'syncRefused': 'قبول نہیں ہوا: {why}',
      'sessionPaused': 'روک دیا گیا۔ بعد میں اسی مرحلے سے جاری رکھیں۔',
      'breakTitle': 'تھوڑا آرام!',
      'breakBody':
          'کھڑے ہو جائیں، بازو اوپر کر کے انگڑائی لیں، اور گہری سانس لیں۔',
      'breakReady': 'میں تیار ہوں!',
      'pauseOrStop': 'روکیں یا ختم کریں؟',
      'pauseLater': 'روکیں اور بعد میں جاری رکھیں',
      'stopNoSave': 'محفوظ کیے بغیر ختم کریں',
      'resumeNote': '{name} وہیں سے جاری رکھے گا جہاں رکا تھا۔',
      'continueWith': '{name} کے ساتھ جاری رکھیں',
      'roomCheckTitle': 'کمرہ چیک کریں',
      'roomCheckBody':
          '{name} کے شروع کرنے سے پہلے: 3 سیکنڈ خاموش رہیں، فون سن رہا ہے۔',
      'roomCheckButton': 'کمرہ چیک کریں',
      'roomCheckAgain': 'دوبارہ چیک کریں',
      'roomChecking': 'کمرے کی آواز سن رہے ہیں…',
      'roomQuiet': 'کافی خاموشی ہے۔ شروع کر سکتے ہیں۔',
      'roomNoisy': 'بہت شور ہے۔ کسی خاموش جگہ جائیں، یا ہیڈسیٹ استعمال کریں۔',
      'roomContinue': 'آگے',
      'roomContinueAnyway': 'پھر بھی آگے بڑھیں',
      'roomLevel': 'کمرہ {db} ڈی بی',
      'tools': 'اوزار',
      'toolPhoneCheck': 'فون چیک',
      'toolPhoneCheckSub': 'آوازیں، مائیکروفون اور ہیڈسیٹ',
      'toolOverview': 'جماعت کا خلاصہ',
      'toolOverviewSub': 'کون اسکرین ہوا، کون منتظر ہے',
      'toolSync': 'محفوظ اور اپ لوڈ',
      'toolSyncSub': 'اس فون پر کیا محفوظ ہے',
      'toolTour': 'علم کیسے کام کرتا ہے',
      'toolTourSub': '1 منٹ کا تعارف',
      'askJugnu': 'جگنو سے پوچھیں',
      'menu': 'مینو',
      'pickChildResult':
          'نتیجہ یہاں دیکھنے کے لیے کسی اسکرین شدہ بچے کو دبائیں۔',
      'helpButton': 'مدد',
      'toolHelpSub': 'ILM کی گائیڈ سے جواب، انٹرنیٹ کے بغیر بھی',
      'helpHello':
          'السلام علیکم! میں جگنو ہوں۔ ILM چلانے کے بارے میں اردو یا انگریزی میں پوچھیں، یا کوئی سوال دبائیں:',
      'helpNoAnswer':
          'یہ مجھے ILM کی گائیڈ میں نہیں ملا۔ دوسرے الفاظ آزمائیں یا اسکول ایڈمن سے پوچھیں۔ یہ مدد کر سکتے ہیں:',
      'helpHint': 'اپنا سوال لکھیں',
      'helpSend': 'بھیجیں',
      'helpAlsoSee': 'یہ بھی دیکھیں',
      'toolVoices': 'آوازیں ریکارڈ کریں',
      'toolVoicesSub': 'بچوں کے لیے الفاظ اصل آواز میں',
      'voicesTitle': 'آوازیں ریکارڈ کریں',
      'voicesIntro':
          'بچے فون کی آواز کے بجائے اصل آواز بہتر سمجھتے ہیں۔ صاف بولنے والی استاد ہر لفظ ایک بار پرسکون کمرے میں ریکارڈ کریں۔ پھر بچے یہی ریکارڈنگ سنیں گے۔',
      'voicesProgress': '{total} میں سے {n} ریکارڈ ہو گئیں',
      'voicesUrdu': 'اردو',
      'voicesEnglish': 'انگریزی',
      'voicesRecord': 'ریکارڈ',
      'voicesStop': 'روکیں',
      'voicesPlay': 'سنیں',
      'voicesDelete': 'ریکارڈنگ مٹائیں',
      'voicesRecorded': 'ریکارڈ ہو گئی',
      'voicesNoMic': 'آوازیں ریکارڈ کرنے کے لیے مائیک کی اجازت دیں۔',
      'phoneCheckTitle': 'فون چیک',
      'phoneCheckIntro':
          'اسکریننگ سے پہلے ہر فون پر ایک بار کریں، اگر ہیڈسیٹ استعمال کرتے ہیں تو اسے لگا کر۔',
      'voiceEnglish': 'انگریزی آواز',
      'voiceUrdu': 'اردو آواز',
      'microphone': 'مائیکروفون',
      'testButton': 'آزمائیں',
      'heardIt': 'سن لیا',
      'notHeard': 'نہیں سنا',
      'noVoiceHelp':
          'اس فون پر اس زبان کی آواز نہیں ہے۔ سیٹنگز، ٹیکسٹ ٹو اسپیچ، گوگل، وائس ڈیٹا انسٹال کریں میں جا کر شامل کریں۔ تب تک استاد الفاظ بول سکتے ہیں۔',
      'checkPassed': 'ٹھیک ہے',
      'checkFailed': 'کام نہیں کر رہا',
      'micSay': 'آزمائیں دبائیں اور عام آواز میں "السلام علیکم" کہیں۔',
      'micOk': 'مائیکروفون آپ کو سن رہا ہے۔',
      'micQuiet': 'آواز بہت کم ہے۔ ہیڈسیٹ چیک کریں، یا فون قریب رکھیں۔',
      'overviewTitle': 'جماعت کا خلاصہ',
      'ovScreened': 'اسکرین ہو چکے',
      'ovWaiting': 'نتیجے کے منتظر',
      'ovPaused': 'رکے ہوئے',
      'ovNotYet': 'ابھی اسکرین نہیں ہوئے',
      'ovNeedsConsent': 'اجازت درکار',
      'ovFollowUp': 'مزید جانچ',
      'ovWatch': 'نظر رکھیں',
      'ovRescreen': 'دوبارہ اسکریننگ طے',
      'ovNone': 'کوئی نہیں',
      'syncTitle': 'محفوظ اور اپ لوڈ',
      'syncWaiting': 'اس فون پر {n} سیشن محفوظ ہیں',
      'syncNone': 'کچھ باقی نہیں۔ سب اپ لوڈ ہو چکا۔',
      'syncServerNote':
          'سیشن اس فون پر علم کی نجی جگہ میں رہیں گے جب تک اسکول سرور انہیں وصول نہ کر لے۔',
      'syncCounts': '{w} لکھائی، {r} ریکارڈنگ',
      'syncEarlier': '{n} پرانے سیشن بھی اس فون پر محفوظ ہیں۔',
      'tourSkip': 'چھوڑیں',
      'tourDone': 'سمجھ گیا',
      'tour1Title': 'بچہ منتخب کریں',
      'tour1Body':
          'شروع کریں… دبائیں۔ پہلی بار بچے کے بارے میں چھ مختصر سوالوں کے جواب دیں۔',
      'tour2Title': 'کمرہ چیک کریں',
      'tour2Body':
          'فون 3 سیکنڈ سنتا ہے۔ خاموش کونا ڈھونڈیں؛ تار والا ہیڈسیٹ مدد کرتا ہے۔',
      'tour3Title': 'فون بچے کو دیں',
      'tour3Body':
          'فون الفاظ بولتا ہے اور بچہ جواب دیتا ہے۔ ضرورت ہو تو ہی مدد کریں۔ آپ کا پن روکتا یا ختم کرتا ہے۔',
      'tour4Title': 'نتیجہ پڑھیں',
      'tour4Body':
          'یہ اسکریننگ ہے، تشخیص نہیں۔ 6 سے 8 ہفتے بعد دوبارہ اسکرین کریں؛ علامت برقرار رہے تو ریفر کریں۔',
      'consentTitle': 'والدین کی اجازت',
      'consentFor': '{name} کے لیے',
      'consentText':
          'علم فون پر پڑھنے اور لکھنے کی ایک مختصر سرگرمی ہے۔ یہ اساتذہ کو ان بچوں کو پہچاننے میں مدد دیتی ہے جنہیں پڑھنے میں اضافی مدد کی ضرورت ہو سکتی ہے۔ یہ طبی ٹیسٹ نہیں ہے۔ آپ کا بچہ چند الفاظ لکھے گا اور کچھ آوازیں اور الفاظ بلند آواز سے بولے گا، جو ریکارڈ ہوں گے۔ ریکارڈنگ خفیہ رکھی جائیں گی اور صرف اس اسکریننگ کے لیے، اور نام ہٹا کر اسے بہتر بنانے کے لیے استعمال ہوں گی۔ شرکت آپ کی مرضی ہے۔ آپ کسی بھی وقت انکار کر سکتے ہیں یا روک سکتے ہیں، اور آپ کے بچے کی تعلیم پر کوئی اثر نہیں پڑے گا۔',
      'consentListen': 'سنیں',
      'consentParentName': 'والدین یا سرپرست کا نام',
      'consentRelation': 'بچے سے رشتہ',
      'relMother': 'والدہ',
      'relFather': 'والد',
      'relGuardian': 'سرپرست',
      'consentAgree': 'میں اجازت دیتا/دیتی ہوں کہ میرا بچہ حصہ لے۔',
      'consentSave': 'اجازت محفوظ کریں',
      'consentGiven': '{name} نے {date} کو اجازت دی',
      'consentOpen': 'اسی فون پر اجازت لیں',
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
      'registerOpening':
          'کلاس کھل رہی ہے… دن کی پہلی سائن اِن میں ایک منٹ تک لگ سکتا ہے۔',
      'registerNoClassTitle': 'ابھی کوئی کلاس نہیں',
      'registerNoClassBody':
          'اسکول ایڈمن نے ابھی آپ کو کسی کلاس میں شامل نہیں کیا۔ ان سے کہیں کہ ڈیش بورڈ پر (Classes → Edit) آپ کو کلاس کی استاد چنیں، پھر دوبارہ کوشش کریں دبائیں۔',
      'registerLoadFailedTitle': 'کلاس نہیں کھل سکی',
      'registerLoadFailedBody':
          'انٹرنیٹ چیک کر کے دوبارہ کوشش کریں۔ اگر سرور سویا ہوا تھا تو دوسری کوشش میں عموماً کھل جاتی ہے۔',
      'tryAgain': 'دوبارہ کوشش کریں',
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
  String get rememberMe => text('rememberMe');
  String notYouSignOut(String name) => text('notYouSignOut', {'name': name});
  String get loginFromAdmin => text('loginFromAdmin');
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
  String get serverWrongLogin => text('serverWrongLogin');
  String get serverProblem => text('serverProblem');
  String get serverOffline => text('serverOffline');
  String get serverWaking => text('serverWaking');
  String get serverBadAddress => text('serverBadAddress');
  String get serverNotSet => text('serverNotSet');
  String serverConnectedTo(String url) =>
      text('serverConnectedTo', {'url': url});
  String get schoolServer => text('schoolServer');
  String get serverExplain => text('serverExplain');
  String get serverAddress => text('serverAddress');
  String get serverSave => text('serverSave');
  String get serverClear => text('serverClear');
  String get serverSignInHint => text('serverSignInHint');
  String get serverNoSignUp => text('serverNoSignUp');
  String get syncNow => text('syncNow');
  String get syncUploading => text('syncUploading');
  String syncUploaded(int n) => text('syncUploaded', {'n': n});
  String get syncOfflineNow => text('syncOfflineNow');
  String get syncSignInAgain => text('syncSignInAgain');
  String get syncNotConnected => text('syncNotConnected');
  String syncRefused(String why) => text('syncRefused', {'why': why});
  String get sessionPaused => text('sessionPaused');
  String get breakTitle => text('breakTitle');
  String get breakBody => text('breakBody');
  String get breakReady => text('breakReady');
  String get pauseOrStop => text('pauseOrStop');
  String get pauseLater => text('pauseLater');
  String get stopNoSave => text('stopNoSave');
  String resumeNote(String name) => text('resumeNote', {'name': name});
  String continueWith(String name) => text('continueWith', {'name': name});
  String get roomCheckTitle => text('roomCheckTitle');
  String roomCheckBody(String name) => text('roomCheckBody', {'name': name});
  String get roomCheckButton => text('roomCheckButton');
  String get roomCheckAgain => text('roomCheckAgain');
  String get roomChecking => text('roomChecking');
  String get roomQuiet => text('roomQuiet');
  String get roomNoisy => text('roomNoisy');
  String get roomContinue => text('roomContinue');
  String get roomContinueAnyway => text('roomContinueAnyway');
  String roomLevel(int db) => text('roomLevel', {'db': db});
  String get tools => text('tools');
  String get toolPhoneCheck => text('toolPhoneCheck');
  String get toolPhoneCheckSub => text('toolPhoneCheckSub');
  String get toolOverview => text('toolOverview');
  String get toolOverviewSub => text('toolOverviewSub');
  String get toolSync => text('toolSync');
  String get toolSyncSub => text('toolSyncSub');
  String get toolTour => text('toolTour');
  String get toolTourSub => text('toolTourSub');
  String get askJugnu => text('askJugnu');
  String get menu => text('menu');
  String get pickChildResult => text('pickChildResult');
  String get helpButton => text('helpButton');
  String get toolHelpSub => text('toolHelpSub');
  String get helpHello => text('helpHello');
  String get helpNoAnswer => text('helpNoAnswer');
  String get helpHint => text('helpHint');
  String get helpSend => text('helpSend');
  String get helpAlsoSee => text('helpAlsoSee');
  String get toolVoices => text('toolVoices');
  String get toolVoicesSub => text('toolVoicesSub');
  String get voicesTitle => text('voicesTitle');
  String get voicesIntro => text('voicesIntro');
  String voicesProgress(int n, int total) =>
      text('voicesProgress', {'n': n, 'total': total});
  String get voicesUrdu => text('voicesUrdu');
  String get voicesEnglish => text('voicesEnglish');
  String get voicesRecord => text('voicesRecord');
  String get voicesStop => text('voicesStop');
  String get voicesPlay => text('voicesPlay');
  String get voicesDelete => text('voicesDelete');
  String get voicesRecorded => text('voicesRecorded');
  String get voicesNoMic => text('voicesNoMic');
  String get phoneCheckTitle => text('phoneCheckTitle');
  String get phoneCheckIntro => text('phoneCheckIntro');
  String get voiceEnglish => text('voiceEnglish');
  String get voiceUrdu => text('voiceUrdu');
  String get microphone => text('microphone');
  String get testButton => text('testButton');
  String get heardIt => text('heardIt');
  String get notHeard => text('notHeard');
  String get noVoiceHelp => text('noVoiceHelp');
  String get checkPassed => text('checkPassed');
  String get checkFailed => text('checkFailed');
  String get micSay => text('micSay');
  String get micOk => text('micOk');
  String get micQuiet => text('micQuiet');
  String get overviewTitle => text('overviewTitle');
  String get ovScreened => text('ovScreened');
  String get ovWaiting => text('ovWaiting');
  String get ovPaused => text('ovPaused');
  String get ovNotYet => text('ovNotYet');
  String get ovNeedsConsent => text('ovNeedsConsent');
  String get ovFollowUp => text('ovFollowUp');
  String get ovWatch => text('ovWatch');
  String get ovRescreen => text('ovRescreen');
  String get ovNone => text('ovNone');
  String get syncTitle => text('syncTitle');
  String syncWaiting(int n) => text('syncWaiting', {'n': n});
  String get syncNone => text('syncNone');
  String get syncServerNote => text('syncServerNote');
  String syncCounts(int w, int r) => text('syncCounts', {'w': w, 'r': r});
  String syncEarlier(int n) => text('syncEarlier', {'n': n});
  String get tourSkip => text('tourSkip');
  String get tourDone => text('tourDone');
  String get tour1Title => text('tour1Title');
  String get tour1Body => text('tour1Body');
  String get tour2Title => text('tour2Title');
  String get tour2Body => text('tour2Body');
  String get tour3Title => text('tour3Title');
  String get tour3Body => text('tour3Body');
  String get tour4Title => text('tour4Title');
  String get tour4Body => text('tour4Body');
  String get consentTitle => text('consentTitle');
  String consentFor(String name) => text('consentFor', {'name': name});
  String get consentText => text('consentText');
  String get consentListen => text('consentListen');
  String get consentParentName => text('consentParentName');
  String get consentRelation => text('consentRelation');
  String get relMother => text('relMother');
  String get relFather => text('relFather');
  String get relGuardian => text('relGuardian');
  String get consentAgree => text('consentAgree');
  String get consentSave => text('consentSave');
  String consentGiven(String name, String date) =>
      text('consentGiven', {'name': name, 'date': date});
  String get consentOpen => text('consentOpen');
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
  String get registerOpening => text('registerOpening');
  String get registerNoClassTitle => text('registerNoClassTitle');
  String get registerNoClassBody => text('registerNoClassBody');
  String get registerLoadFailedTitle => text('registerLoadFailedTitle');
  String get registerLoadFailedBody => text('registerLoadFailedBody');
  String get tryAgain => text('tryAgain');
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
