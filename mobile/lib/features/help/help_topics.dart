/// What Jugnu Help knows: the ILM user manual, split into short topics.
///
/// Keep this in step with the manual ("ILM User Manual — Teacher App and
/// School Dashboard"). Each topic has an English and an Urdu answer and the
/// words teachers are likely to type: English, Roman Urdu and Urdu.
class HelpTopic {
  const HelpTopic({
    required this.id,
    required this.title,
    required this.titleUr,
    required this.answer,
    required this.answerUr,
    required this.keywords,
  });

  final String id;
  final String title;
  final String titleUr;

  /// Plain text; lines starting with "1." or "•" show as steps.
  final String answer;
  final String answerUr;

  /// Extra words that point to this topic (beyond the title and answer).
  final List<String> keywords;
}

/// Questions shown as chips when the chat opens.
const helpStarters = ['start-session', 'pause', 'consent', 'server-asleep'];

const helpTopics = <HelpTopic>[
  HelpTopic(
    id: 'what-is-ilm',
    title: 'What is ILM?',
    titleUr: 'ILM کیا ہے؟',
    answer:
        'ILM helps teachers notice children in Grades 1–5 who may need extra help with reading and spelling, in Urdu and English. It is a screening, not a diagnosis: a flagged child should be seen by a qualified specialist.',
    answerUr:
        'ILM اساتذہ کو جماعت 1 سے 5 کے ان بچوں کو پہچاننے میں مدد دیتا ہے جنہیں اردو اور انگریزی پڑھنے اور ہجے میں اضافی مدد چاہیے ہو سکتی ہے۔ یہ اسکریننگ ہے، تشخیص نہیں: نشان زدہ بچے کو کسی ماہر کو دکھانا چاہیے۔',
    keywords: [
      'about',
      'purpose',
      'dyslexia',
      'diagnosis',
      'kya hai',
      'kia hai',
      'maqsad',
      'screening',
    ],
  ),
  HelpTopic(
    id: 'log-in',
    title: 'How do I log in?',
    titleUr: 'لاگ ان کیسے کروں؟',
    answer:
        '1. Tap Log in.\n2. Type the school email and password your admin gave you.\n3. Keep "Remember me on this phone" ticked to skip them next time.\n4. Create a 4-digit PIN and enter it again.\nThere is no sign-up in the app: only the school admin creates accounts.',
    answerUr:
        '1. لاگ ان دبائیں۔\n2. اسکول ایڈمن کی دی ہوئی ای میل اور پاس ورڈ لکھیں۔\n3. "اس فون پر یاد رکھیں" پر نشان رہنے دیں تاکہ اگلی بار صرف پن لگے۔\n4. 4 ہندسوں کا پن بنائیں اور دوبارہ لکھیں۔\nایپ میں سائن اپ نہیں ہے: اکاؤنٹ صرف اسکول ایڈمن بناتا ہے۔',
    keywords: [
      'login',
      'sign in',
      'signin',
      'account',
      'email',
      'password',
      'sign up',
      'signup',
      'register account',
      'kaise login',
      'account banana',
      'لاگ',
      'اکاؤنٹ',
    ],
  ),
  HelpTopic(
    id: 'remember-me',
    title: 'Remember me and the PIN',
    titleUr: 'یاد رکھیں اور پن',
    answer:
        'With "Remember me" ticked, the app opens at the PIN screen next time: enter your 4-digit PIN and your class opens, no email or password. Five wrong PINs lock it for a short wait. Forgot the PIN? Tap "Not <name>? Sign out" and log in again to make a new one.',
    answerUr:
        '"یاد رکھیں" پر نشان ہو تو اگلی بار ایپ پن اسکرین پر کھلتی ہے: 4 ہندسوں کا پن لکھیں اور کلاس کھل جائے گی۔ پانچ بار غلط پن پر تھوڑی دیر کا انتظار ہوتا ہے۔ پن بھول گئیں؟ "سائن آؤٹ" دبا کر دوبارہ لاگ ان کریں اور نیا پن بنائیں۔',
    keywords: [
      'pin',
      'remember',
      'forgot pin',
      'pin bhool',
      'locked',
      'lock',
      'nap',
      'pin locked',
      'یاد',
      'پن',
    ],
  ),
  HelpTopic(
    id: 'forgot-password',
    title: 'I forgot my password',
    titleUr: 'پاس ورڈ بھول گئی',
    answer:
        'Ask your school admin. They reset it on the dashboard: Teachers → Edit → New password. Then log in with the new password.',
    answerUr:
        'اسکول ایڈمن سے کہیں۔ وہ ڈیش بورڈ پر Teachers → Edit میں نیا پاس ورڈ رکھ دیں گے۔ پھر نئے پاس ورڈ سے لاگ ان کریں۔',
    keywords: [
      'forgot',
      'reset',
      'wrong password',
      'password bhool',
      'password ghalat',
      'not right',
      'پاس ورڈ',
    ],
  ),
  HelpTopic(
    id: 'sign-out',
    title: 'Sign out or change teacher',
    titleUr: 'سائن آؤٹ یا استاد بدلنا',
    answer:
        'On the PIN screen tap "Not <name>? Sign out". Signing out also makes the phone forget you, so the next teacher logs in with their own email and password.',
    answerUr:
        'پن اسکرین پر "سائن آؤٹ" دبائیں۔ سائن آؤٹ سے فون آپ کو بھول جاتا ہے، پھر اگلی استاد اپنی ای میل اور پاس ورڈ سے لاگ ان کرے۔',
    keywords: [
      'logout',
      'log out',
      'sign out',
      'signout',
      'another teacher',
      'switch teacher',
      'doosri teacher',
      'سائن آؤٹ',
    ],
  ),
  HelpTopic(
    id: 'server-asleep',
    title: "Can't reach the school server",
    titleUr: 'اسکول سرور تک رسائی نہیں',
    answer:
        'The free school server sleeps when nobody uses it and takes up to a minute to wake. Wait a minute and try again, and check mobile data or Wi-Fi. Screening still works without internet: sessions are saved on the phone and upload later.',
    answerUr:
        'مفت اسکول سرور استعمال نہ ہو تو سو جاتا ہے اور جاگنے میں ایک منٹ تک لگتا ہے۔ ایک منٹ رک کر دوبارہ کوشش کریں، اور موبائل ڈیٹا یا وائی فائی چیک کریں۔ انٹرنیٹ کے بغیر بھی اسکریننگ ہوتی ہے: سیشن فون میں محفوظ رہتے ہیں اور بعد میں اپ لوڈ ہوتے ہیں۔',
    keywords: [
      'server',
      'reach',
      'not reaching',
      'internet',
      'offline',
      'waking',
      'slow',
      'loading',
      'connect',
      'network',
      'wifi',
      'net nahi',
      'chal nahi',
      'سرور',
      'انٹرنیٹ',
    ],
  ),
  HelpTopic(
    id: 'could-not-open',
    title: 'Could not open the class',
    titleUr: 'کلاس نہیں کھل سکی',
    answer:
        'Tap Try again: the second try usually works once the server is awake. If it says "No class yet", your admin has not given you a class: ask them to choose you as teacher on the dashboard (Classes → Edit), then tap Try again.',
    answerUr:
        'دوبارہ کوشش کریں دبائیں: سرور جاگ جائے تو دوسری کوشش میں عموماً کھل جاتی ہے۔ اگر "ابھی کوئی کلاس نہیں" لکھا ہو تو ایڈمن نے آپ کو کلاس نہیں دی: ان سے کہیں ڈیش بورڈ پر (Classes → Edit) آپ کو استاد چنیں، پھر دوبارہ کوشش کریں۔',
    keywords: [
      'class',
      'open',
      'no class',
      'stuck',
      'try again',
      'class nahi',
      'class khul',
      'کلاس',
    ],
  ),
  HelpTopic(
    id: 'phone-check',
    title: 'Phone check (voices and microphone)',
    titleUr: 'فون چیک (آواز اور مائیک)',
    answer:
        'Once per phone: Tools → Phone check. Test the English voice, the Urdu voice and the microphone. If a voice is missing: Android Settings → Text-to-speech → Google → Install voice data. A wired headset helps in noisy rooms.',
    answerUr:
        'ہر فون پر ایک بار: Tools → Phone check۔ انگریزی آواز، اردو آواز اور مائیک ٹیسٹ کریں۔ آواز نہ ہو تو: اینڈرائیڈ Settings → Text-to-speech → Google → Install voice data۔ شور والے کمرے میں تار والا ہیڈسیٹ مدد کرتا ہے۔',
    keywords: [
      'phone check',
      'microphone',
      'mic',
      'voice',
      'sound',
      'headset',
      'tts',
      'speaker',
      'awaz',
      'aawaz',
      'mic test',
      'مائیک',
      'آواز',
    ],
  ),
  HelpTopic(
    id: 'record-voices',
    title: 'Record voices (Urdu voice is hard to understand)',
    titleUr: 'آوازیں ریکارڈ کریں',
    answer:
        'Tools → Record voices. A teacher who speaks clearly records every word once, in a quiet room:\n1. Choose Urdu or English.\n2. Tap the microphone next to a word, say it, tap again.\n3. Tap Listen to check; delete and record again if needed.\nChildren then hear your voice instead of the phone voice.',
    answerUr:
        'Tools → Record voices۔ صاف بولنے والی استاد پرسکون کمرے میں ہر لفظ ایک بار ریکارڈ کرے:\n1. اردو یا انگریزی چنیں۔\n2. لفظ کے ساتھ مائیک دبائیں، لفظ بولیں، پھر دبائیں۔\n3. سنیں دبا کر چیک کریں؛ ضرورت ہو تو مٹا کر دوبارہ ریکارڈ کریں۔\nپھر بچے فون کی آواز کی بجائے آپ کی آواز سنیں گے۔',
    keywords: [
      'record voices',
      'voice',
      'urdu voice',
      'robot voice',
      'understand',
      'samajh',
      'awaz record',
      'tts urdu',
      'ریکارڈ',
      'آواز',
    ],
  ),
  HelpTopic(
    id: 'consent',
    title: 'Parent consent',
    titleUr: 'والدین کی اجازت',
    answer:
        'A child marked "Needs consent" cannot be screened.\n1. Tap Get consent on this phone.\n2. Read the text to the parent or tap Listen.\n3. Fill in their name and relation, tick agreement, Save consent.\nThe admin can also tick consent on the dashboard (Children → Edit).',
    answerUr:
        '"اجازت درکار" والے بچے کی اسکریننگ نہیں ہو سکتی۔\n1. "اس فون پر اجازت لیں" دبائیں۔\n2. والدین کو متن سنائیں یا سنیں دبائیں۔\n3. ان کا نام اور رشتہ لکھیں، رضامندی پر نشان لگائیں، محفوظ کریں۔\nایڈمن ڈیش بورڈ پر بھی اجازت لگا سکتا ہے (Children → Edit)۔',
    keywords: [
      'consent',
      'permission',
      'parent',
      'needs consent',
      'ijazat',
      'waldain',
      'agree',
      'اجازت',
      'والدین',
    ],
  ),
  HelpTopic(
    id: 'checklist',
    title: 'Teacher checklist',
    titleUr: 'استاد کی چیک لسٹ',
    answer:
        'The first time you screen a child, answer six quick questions: eyesight, hearing, missed school, home language, understanding spoken stories, family reading difficulty. Only teachers see the answers; they add reminders to the result (for example: check eyesight and hearing before any referral).',
    answerUr:
        'کسی بچے کی پہلی اسکریننگ پر چھ مختصر سوال: نظر، سماعت، اسکول سے غیر حاضری، گھر کی زبان، کہانی سمجھنا، خاندان میں پڑھنے کی مشکل۔ جواب صرف استاد دیکھتے ہیں اور نتیجے میں یاد دہانی بنتے ہیں۔',
    keywords: [
      'checklist',
      'questions',
      'six questions',
      'eyesight',
      'hearing',
      'sawal',
      'چیک لسٹ',
    ],
  ),
  HelpTopic(
    id: 'room-check',
    title: 'Room check: too noisy',
    titleUr: 'کمرے کا شور',
    answer:
        'Before each child the phone listens for 3 seconds. "Too noisy": move to a quiet corner or plug in a headset, then Check again. You can Continue anyway; recordings may be harder to score.',
    answerUr:
        'ہر بچے سے پہلے فون 3 سیکنڈ سنتا ہے۔ "بہت شور": پرسکون کونے میں جائیں یا ہیڈسیٹ لگائیں، پھر دوبارہ چیک کریں۔ پھر بھی جاری رکھ سکتے ہیں، لیکن ریکارڈنگ کم واضح ہوگی۔',
    keywords: [
      'noise',
      'noisy',
      'room',
      'quiet',
      'shor',
      'too noisy',
      'room check',
      'شور',
      'کمرہ',
    ],
  ),
  HelpTopic(
    id: 'start-session',
    title: 'How do I start a screening?',
    titleUr: 'اسکریننگ کیسے شروع کریں؟',
    answer:
        '1. On the class register tap "Start with <child>" (or tap a child).\n2. First time: answer the teacher checklist.\n3. Do the room check.\n4. Hand the phone to the child. The phone speaks each task; help only if the child is stuck.\nA session takes about 15–20 minutes.',
    answerUr:
        '1. کلاس رجسٹر پر "شروع کریں" دبائیں (یا بچے کا نام دبائیں)۔\n2. پہلی بار: استاد کی چیک لسٹ کے جواب دیں۔\n3. کمرے کا شور چیک کریں۔\n4. فون بچے کو دیں۔ فون ہر کام خود بولتا ہے؛ ضرورت ہو تب ہی مدد کریں۔\nایک سیشن تقریباً 15 سے 20 منٹ کا ہے۔',
    keywords: [
      'start',
      'begin',
      'screen',
      'session',
      'test',
      'child',
      'shuru',
      'kaise karein',
      'شروع',
      'اسکریننگ',
    ],
  ),
  HelpTopic(
    id: 'tasks',
    title: 'What tasks are in a session?',
    titleUr: 'سیشن میں کون سے کام ہیں؟',
    answer:
        '1. Listen and write: 6 words (Grade 1: 4), one made-up word per language.\n2. Sound games (Urdu, English).\n3. Repeat after me: pretend words.\n4. Letter sounds.\n5. Rapid naming: say the colours fast.\n6. Read these words.\n7. Read the story (not in Grade 1).\n17 steps in all (Grade 1: 13), with a stretch break before letter sounds.',
    answerUr:
        '1. سن کر لکھیں: 6 الفاظ (جماعت 1: 4)، ہر زبان میں ایک بناوٹی لفظ۔\n2. آوازوں کے کھیل (اردو، انگریزی)۔\n3. میرے بعد دہرائیں۔\n4. حروف کی آوازیں۔\n5. رنگ جلدی جلدی بولیں۔\n6. یہ الفاظ پڑھیں۔\n7. کہانی پڑھیں (جماعت 1 میں نہیں)۔\nکل 17 مرحلے (جماعت 1: 13)، حروف کی آوازوں سے پہلے وقفہ۔',
    keywords: [
      'tasks',
      'steps',
      'dictation',
      'sound games',
      'repeat',
      'letter sounds',
      'colours',
      'rapid naming',
      'word list',
      'story',
      'passage',
      'kaam',
      'مرحلے',
    ],
  ),
  HelpTopic(
    id: 'child-cannot-hear',
    title: 'The child cannot hear the word',
    titleUr: 'بچہ لفظ نہیں سن پا رہا',
    answer:
        'Tap Hear the word again and turn up the volume. Still no sound? Hold "Hold to see the word" (teacher only) and say it twice yourself. For good: record voices (Tools → Record voices) and run the phone check.',
    answerUr:
        '"لفظ سنیں" دوبارہ دبائیں اور آواز اونچی کریں۔ پھر بھی آواز نہیں؟ "لفظ دیکھنے کے لیے دبائے رکھیں" (صرف استاد) دبا کر لفظ خود دو بار بولیں۔ مستقل حل: آوازیں ریکارڈ کریں اور فون چیک کریں۔',
    keywords: [
      'hear',
      'no sound',
      'cannot hear',
      'volume',
      'sunai',
      'awaz nahi',
      'hear the word',
      'سن',
    ],
  ),
  HelpTopic(
    id: 'mic-mix',
    title: 'Microphone and the phone voice',
    titleUr: 'مائیک اور فون کی آواز',
    answer:
        'In sound games and repeat-after-me the microphone is off while the phone speaks and turns on for the child, so voices do not mix. Each answer gets about 8 seconds, then the next item starts.',
    answerUr:
        'آوازوں کے کھیل اور دہرانے میں فون بولتے وقت مائیک بند رہتا ہے اور بچے کے جواب کے لیے کھلتا ہے، تاکہ آوازیں نہ ملیں۔ ہر جواب کے لیے تقریباً 8 سیکنڈ ملتے ہیں۔',
    keywords: [
      'mic',
      'mix',
      'off',
      'on',
      'teacher voice',
      'mic band',
      'mic on',
      'mic off',
      'مائیک',
    ],
  ),
  HelpTopic(
    id: 'pause',
    title: 'How do I pause or stop a session?',
    titleUr: 'سیشن کیسے روکیں؟',
    answer:
        '1. Tap Teacher exit and enter your PIN.\n2. Choose "Pause and continue later": the child continues from the same step next time.\n3. Or "Stop without saving" to throw the session away.',
    answerUr:
        '1. "استاد کا راستہ" دبائیں اور پن لکھیں۔\n2. "روکیں اور بعد میں جاری رکھیں": اگلی بار بچہ اسی مرحلے سے شروع کرے گا۔\n3. یا "محفوظ کیے بغیر روکیں"۔',
    keywords: [
      'pause',
      'stop',
      'exit',
      'leave',
      'continue later',
      'resume',
      'rokna',
      'band',
      'roken',
      'teacher exit',
      'روکیں',
    ],
  ),
  HelpTopic(
    id: 'break',
    title: 'Stretch break',
    titleUr: 'وقفہ',
    answer:
        'Before letter sounds the app shows "Stretch time!". Let the child stand, stretch and breathe, then tap "I\'m ready!".',
    answerUr:
        'حروف کی آوازوں سے پہلے ایپ وقفہ دکھاتی ہے۔ بچہ کھڑا ہو، بازو اوپر کرے اور سانس لے، پھر "میں تیار ہوں" دبائے۔',
    keywords: ['break', 'tired', 'stretch', 'rest', 'thak', 'waqfa', 'وقفہ'],
  ),
  HelpTopic(
    id: 'results',
    title: 'What do the results mean?',
    titleUr: 'نتائج کا مطلب',
    answer:
        '■ Follow up: worth a closer look by a specialist; meet the parents, then refer.\n◐ Watch: some signs; keep teaching and rescreen after 6–8 weeks.\n○ All clear: nothing needs follow-up now.\nNot yet: not screened or waiting for the result.\nIt is a screening, not a diagnosis. Results now come from a prototype model: use them to try the system, not to decide about a child.',
    answerUr:
        '■ فالو اپ: ماہر کو دکھانا بہتر ہے؛ پہلے والدین سے ملیں۔\n◐ نظر رکھیں: کچھ نشانیاں؛ پڑھاتے رہیں اور 6 سے 8 ہفتے بعد دوبارہ اسکریننگ کریں۔\n○ سب ٹھیک: ابھی کچھ کرنے کی ضرورت نہیں۔\nابھی نہیں: اسکریننگ نہیں ہوئی یا نتیجے کا انتظار ہے۔\nیہ تشخیص نہیں ہے۔ نتائج ابھی آزمائشی ماڈل سے ہیں۔',
    keywords: [
      'result',
      'signal',
      'follow up',
      'watch',
      'all clear',
      'meaning',
      'score',
      'natija',
      'matlab',
      'نتیجہ',
    ],
  ),
  HelpTopic(
    id: 'referral',
    title: 'Referral list and notify parent',
    titleUr: 'ریفرل اور والدین کو اطلاع',
    answer:
        'On a Follow up result tap "Add to referral list". "Notify parent" opens WhatsApp or email with a message inviting the parent to talk; it never shares results. Tick that the consent form allows contact first. The admin tracks referrals on the dashboard.',
    answerUr:
        'فالو اپ نتیجے پر "ریفرل لسٹ میں شامل کریں" دبائیں۔ "والدین کو اطلاع" واٹس ایپ یا ای میل پر ملاقات کا پیغام کھولتا ہے؛ اس میں نتیجہ نہیں ہوتا۔ پہلے رضامندی کا نشان لگائیں۔',
    keywords: [
      'referral',
      'refer',
      'notify',
      'parent',
      'whatsapp',
      'message',
      'meeting',
      'specialist',
      'ریفرل',
      'والدین',
    ],
  ),
  HelpTopic(
    id: 'uploads',
    title: 'Uploads and working offline',
    titleUr: 'اپ لوڈ اور انٹرنیٹ کے بغیر کام',
    answer:
        'Sessions stay in the app\'s private storage until the school server has them. Tools → Saved and uploads shows what is waiting; tap Upload now. No internet: keep screening, they upload later. "Sign in again": sign out and log in.',
    answerUr:
        'سیشن فون میں محفوظ رہتے ہیں جب تک اسکول سرور تک نہ پہنچ جائیں۔ Tools → Saved and uploads میں دیکھیں اور Upload now دبائیں۔ انٹرنیٹ نہ ہو تو اسکریننگ جاری رکھیں، بعد میں اپ لوڈ ہو جائیں گے۔',
    keywords: [
      'upload',
      'sync',
      'saved',
      'offline',
      'pending',
      'waiting',
      'send',
      'upload nahi',
      'data',
      'اپ لوڈ',
    ],
  ),
  HelpTopic(
    id: 'class-overview',
    title: 'Class overview',
    titleUr: 'کلاس کا جائزہ',
    answer:
        'Tools → Class overview lists who is screened, waiting for a result, paused, not yet screened or needs consent, and who is on Follow up or Watch.',
    answerUr:
        'Tools → Class overview میں دیکھیں کس کی اسکریننگ ہو گئی، کس کا نتیجہ باقی ہے، کون رکا ہوا ہے یا اجازت درکار ہے۔',
    keywords: [
      'overview',
      'progress',
      'who',
      'remaining',
      'left',
      'kitne',
      'baqi',
      'جائزہ',
    ],
  ),
  HelpTopic(
    id: 'add-students',
    title: 'Adding students and classes',
    titleUr: 'طلبہ اور کلاس شامل کرنا',
    answer:
        'With a school server, the admin adds classes and children on the dashboard (Classes → Add a class, Children → Add children) and chooses the teacher. In practice mode without a server, use Students on the register (Add a student, or Add many at once).',
    answerUr:
        'اسکول سرور کے ساتھ ایڈمن ڈیش بورڈ پر کلاس اور بچے شامل کرتا ہے اور استاد چنتا ہے۔ سرور کے بغیر پریکٹس میں رجسٹر پر Students سے بچے شامل کریں۔',
    keywords: [
      'add',
      'student',
      'students',
      'child',
      'children',
      'class',
      'new class',
      'bachay',
      'shamil',
      'طلبہ',
    ],
  ),
  HelpTopic(
    id: 'dashboard',
    title: 'The school dashboard',
    titleUr: 'اسکول ڈیش بورڈ',
    answer:
        'Head teachers and admins open ilm-dashboard.onrender.com in any browser. Overview (numbers and the referral PDF), Referrals (status and notify), Classes, Teachers (add teachers, reset passwords) and Children (add, consent, edit).',
    answerUr:
        'ہیڈ ٹیچر اور ایڈمن کسی بھی براؤزر میں ilm-dashboard.onrender.com کھولیں۔ Overview، Referrals، Classes، Teachers (استاد شامل کریں، پاس ورڈ بدلیں) اور Children۔',
    keywords: [
      'dashboard',
      'admin',
      'website',
      'web',
      'head teacher',
      'pdf',
      'report',
      'ڈیش بورڈ',
    ],
  ),
  HelpTopic(
    id: 'install',
    title: 'Installing or updating the app',
    titleUr: 'ایپ انسٹال کرنا',
    answer:
        'Open the APK link from your admin and install it; allow "Install unknown apps" for your browser or WhatsApp if Android asks. If it will not install, uninstall the old version first. Older 32-bit phones need the "old phones" APK.',
    answerUr:
        'ایڈمن کا دیا ہوا APK لنک کھول کر انسٹال کریں؛ اینڈرائیڈ پوچھے تو "Install unknown apps" کی اجازت دیں۔ انسٹال نہ ہو تو پرانی ایپ پہلے ہٹائیں۔',
    keywords: [
      'install',
      'apk',
      'update',
      'download',
      'not installing',
      'install nahi',
      'انسٹال',
    ],
  ),
  HelpTopic(
    id: 'privacy',
    title: 'Privacy and safety rules',
    titleUr: 'رازداری اور حفاظت',
    answer:
        '• Screen only with parent consent and the child\'s agreement; stop if the child is upset.\n• Never call a child "dyslexic"; results are for the school team.\n• Only names and roll numbers: no dates of birth, ID numbers or photos.\n• Keep your PIN private. Lost phone: tell the admin to change your password.',
    answerUr:
        '• صرف والدین کی اجازت اور بچے کی رضامندی سے اسکریننگ کریں؛ بچہ پریشان ہو تو روک دیں۔\n• کسی بچے کو "ڈسلیکسک" نہ کہیں؛ نتائج اسکول ٹیم کے لیے ہیں۔\n• صرف نام اور رول نمبر؛ تاریخ پیدائش، شناختی نمبر یا تصویر نہیں۔\n• پن کسی کو نہ بتائیں۔ فون گم ہو تو ایڈمن کو بتائیں۔',
    keywords: [
      'privacy',
      'safe',
      'safety',
      'data',
      'lost phone',
      'secret',
      'rules',
      'hifazat',
      'raazdari',
      'حفاظت',
    ],
  ),
];
