# Screening Prompt Bank (battery v2)

The battery follows the research brief "How dyslexia is identified: reading, speaking and writing patterns" (Claude Docs, Dec 2026). It measures what separates children who need follow-up: **spelling under dictation**, **letter-sound knowledge**, **rapid naming (RAN)**, **real vs made-up word reading** and **passage reading**. Copying single letters was dropped: it mainly tests hand control, which is not where reading difficulty shows.

Every child gets their own set from this bank, 17 steps, about 11–13 minutes. Before a child's first screening the teacher answers a six-question checklist (eyesight, hearing, missed school, new language, understanding speech, family history); it adds cautions to the result and never changes the signal.

| # | Task | Steps | What the child does | Id prefix |
| --- | --- | --- | --- | --- |
| 1 | Dictation | 6 | Teacher says a word twice; child writes it (2 Urdu + 1 Urdu made-up, 2 English + 1 English made-up) | `w-ur-`, `w-en-` (`x-` = made-up) |
| 2 | Sound games (phonological awareness) | 2 | Teacher asks 5 spoken questions: first sound, rhyme, take a part away, blend sounds, last sound (Urdu, then English) | `pa-` |
| 3 | Repeat after me (non-word repetition) | 2 | Teacher says 5 made-up words of growing length; the child repeats each (Urdu, then English) | `nwr-` |
| 4 | Letter sounds | 2 | Says the sound of 6 letters (Urdu, then English) | `ls-` |
| 5 | Rapid naming | 1 | Names 20 coloured circles as fast as possible | `ran-` |
| 6 | Word reading | 2 | Reads 5 real words, then 5 made-up words (Urdu, then English) | `wl-` |
| 7 | Passage | 2 | Reads a short paragraph (Urdu, then English) | `r-` |

The planner (`mobile/lib/features/child_session/prompts.dart`) picks them so that:

- classmates get different sets (the choice is seeded by the child's id);
- a rescreen never repeats the child's previous lists or passages;
- the child screened next on the same phone shares no item with the child before, where the bank allows;
- the same child and attempt always get the same set, so a session can be audited.

Every sample is saved with its prompt id, so the model compares each child against the same item for other children.

> **Review needed before the pilot.** This is a first draft. A teacher and the collaborating clinician should confirm that (1) all items suit Grades 1–5, (2) lists and passages in the same language are of **equal difficulty**, and (3) no made-up word is a real word, a name or rude in Urdu, Punjabi or English. Edit the lists in `prompts.dart`; ids must never be reused for different text.

## The phone does the talking

The teacher does not read words or questions aloud. The phone's voice (text-to-speech) says them:

- **Dictation:** the phone says the word when the step opens; the child can tap **Hear the word** again. The word is never shown to the child.
- **Sound games and Repeat after me:** one item at a time. The phone speaks with the **microphone off**, then the microphone turns on for the child's answer only, and each answer is saved as its own file (`item` in the upload). The child taps **Next** (or it moves on after 8 seconds); **Hear again** replays the item. Saying nothing is kept as a gap.

So teacher and child voices never mix, and each answer's start time is exact. If a phone has no voice for a language, the teacher can hold **"Teacher: hold to see"** and say the item instead.

**Before the pilot:** text-to-speech may say made-up Urdu words imperfectly. Record every item once with one native speaker and play those files instead, so every child hears the same sounds. Check that the pilot phones have an Urdu voice (Settings → Text-to-speech).

## 1. Dictation words

| Set | Items (id) |
| --- | --- |
| Urdu words | گھر `w-ur-ghar` · کتاب `w-ur-kitab` · پانی `w-ur-pani` · قلم `w-ur-qalam` · سیب `w-ur-saib` · مچھلی `w-ur-machhli` · دودھ `w-ur-doodh` · بستہ `w-ur-basta` |
| Urdu made-up | تَلُوپ `w-ur-x-taloop` · کَپُود `w-ur-x-kapood` · دَمُوک `w-ur-x-damook` · رَپَاٹ `w-ur-x-rapaat` · پِیلُوس `w-ur-x-peeloos` · جَبُون `w-ur-x-jaboon` |
| English words | cat · sun · bed · fish · hand · stop · frog · milk (`w-en-<word>`) |
| English made-up | vop · nid · tep · gub · fim · lod (`w-en-x-<word>`) |

## Sound games

Same question types in the same order in every set. The expected answers are stored with the prompt for scoring and never shown.

| Id | Questions (expected answer) |
| --- | --- |
| `pa-ur-1` | مچھلی کی پہلی آواز (م) · بال / گال ہم قافیہ؟ (ہاں) · کتاب بغیر کِ (تاب) · ب… ا… ل (بال) · سیب کی آخری آواز (ب) |
| `pa-ur-2` | گھر کی پہلی آواز (گھ) · رات / بات ہم قافیہ؟ (ہاں) · پانی بغیر پا (نی) · ن… ا… م (نام) · قلم کی آخری آواز (م) |
| `pa-en-1` | first sound in *fish* (f) · *sun* / *fun* rhyme? (yes) · *cupcake* without *cup* (cake) · c-a-t (cat) · last sound in *dog* (g) |
| `pa-en-2` | first sound in *map* (m) · *hat* / *pen* rhyme? (no) · *sunset* without *sun* (set) · s-i-t (sit) · last sound in *bus* (s) |

## Repeat after me

The phone says the words one at a time (see above).

| Id | Words (growing length) |
| --- | --- |
| `nwr-ur-1` | پَامُو · لِیکَا · تَمُوکَا · سَبِیلَانُو · کَمَارُوتِیلَا |
| `nwr-ur-2` | دُوپِی · نَاسُو · رَبُوکَا · جَمِیتَارُو · پَلُوسَانِیکَا |
| `nwr-en-1` | bep · tafo · mupal · dofisam · kipotalun |
| `nwr-en-2` | gop · lumo · fenap · darimol · nopelaskin |

## 2. Letter-sound sets

Each Urdu set takes letters from different shape families, so a dot mistake shows up as a wrong sound.

| Id | Letters |
| --- | --- |
| `ls-ur-1` | ب ت ج د س ک |
| `ls-ur-2` | پ ٹ چ ر ش گ |
| `ls-ur-3` | ث ح ڈ ز ف ل |
| `ls-en-1` | b m s t a d |
| `ls-en-2` | p n f g e q |
| `ls-en-3` | h k l r w i |

## 3. Rapid naming grids

Five colours (red, blue, green, yellow, black), each 4 times, 4 rows of 5, never the same colour twice in a row. Children may name them in Urdu or English. Two fixed versions: `ran-1`, `ran-2`. Score is total time, pauses between items and errors.

## 4. Word lists

Real Urdu words are printed without diacritics (as in books); made-up words carry them, so there is one right reading.

| Id | Real words | Made-up words |
| --- | --- | --- |
| `wl-ur-1` | ماں گھر نام پھول کتاب | مَلُوت سَنِیپ کُوبَار تِیمُو لَپَار |
| `wl-ur-2` | آم دن رات بلی پانی | دَپُول نِیسَار گَمُوت رِیپَا سُوبَک |
| `wl-ur-3` | سیب ہاتھ دوست چاند مکان | پَلُوم جَمِیک تُوسَار ہَپُوت بِیلَک |
| `wl-en-1` | dog sit red cup map | dep mub tav zim yat |
| `wl-en-2` | hat pen bus top leg | rop fid nup kep wim |
| `wl-en-3` | van kid mud fox web | lup ved rin jod pab |

The key feature is the **gap** between real-word and made-up-word accuracy and speed.

## 5. Passages — Urdu (one per session)

| Id | Passage | Words |
| --- | --- | --- |
| `r-ur-1` | میرا نام علی ہے۔ میں روز اسکول جاتا ہوں۔ مجھے کتابیں پڑھنا اچھا لگتا ہے۔ | 15 |
| `r-ur-2` | ہمارے گھر میں ایک سفید بلی ہے۔ وہ دودھ پیتی ہے اور دھوپ میں سوتی ہے۔ | 16 |
| `r-ur-3` | آج بارش ہو رہی ہے۔ بچے چھتری لے کر صحن میں کھیل رہے ہیں۔ | 14 |
| `r-ur-4` | میری امی باغ میں پھول لگاتی ہیں۔ سرخ اور پیلے پھول بہت خوبصورت ہیں۔ | 14 |
| `r-ur-5` | سارہ کے پاس ایک نیلی سائیکل ہے۔ وہ شام کو پارک میں سائیکل چلاتی ہے۔ | 15 |
| `r-ur-6` | ہم نے چڑیا گھر میں شیر اور ہاتھی دیکھے۔ ہاتھی کی سونڈ بہت لمبی تھی۔ | 15 |
| `r-ur-7` | دادا جان مجھے کہانی سناتے ہیں۔ کہانی میں ایک چالاک لومڑی تھی۔ | 12 |
| `r-ur-8` | صبح سورج نکلتا ہے تو پرندے گاتے ہیں۔ میں جلدی اٹھ کر ناشتہ کرتا ہوں۔ | 15 |

## 5. Passages — English (one per session)

| Id | Passage | Words |
| --- | --- | --- |
| `r-en-1` | Sam has a red ball. He kicks the ball to his dog. The dog runs fast. | 16 |
| `r-en-2` | It is a sunny day. We go to the park and sit under a big tree. | 16 |
| `r-en-3` | My sister likes to draw. She draws a cat, a fish and a green hill. | 15 |
| `r-en-4` | The bus stops near our school. Ali gets on the bus with his bag. | 14 |
| `r-en-5` | Mum makes hot rice for lunch. I help her wash the plates. | 12 |
| `r-en-6` | A little bird sits on the wall. It sings a song and flies away. | 14 |
| `r-en-7` | We plant a seed in a pot. We give it water and it grows tall. | 15 |
| `r-en-8` | Dad reads me a book at night. The book is about a brave fox. | 14 |

All passages are original text written for ILM.
