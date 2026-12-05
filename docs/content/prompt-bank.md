# Screening Prompt Bank

Every child gets their own set from this bank: **5 writing prompts** (3 Urdu letters and 2 English letters, each from a different group) and **2 reading passages** (one Urdu, then one English). The app's planner (`mobile/lib/features/child_session/prompts.dart`) picks them so that:

- classmates get different sets (the choice is seeded by the child's id);
- a rescreen never repeats the child's previous passages;
- the child screened next on the same phone shares no letter or passage with the child before;
- the same child and attempt always get the same set, so a session can be audited.

Every sample is saved with its prompt id (for example `w-ur-be`, `r-en-5`), so the model compares each child's writing and reading against the same item for other children.

> **Review needed before the pilot.** This is a first draft. A teacher and the collaborating clinician should confirm that (1) the passages suit Grades 1–5 and (2) passages in the same language are of **equal difficulty**, because children now read different passages. Edit this list in `prompts.dart`; ids must never be reused for different text.

## Writing — Urdu letters (one letter from each of 3 groups)

Letters in a group share a body shape and differ by dots or marks, a common confusion for early readers.

| Group | Letters (id) |
| --- | --- |
| be-family | ب (`w-ur-be`) · پ (`w-ur-pe`) · ت (`w-ur-te`) · ٹ (`w-ur-tte`) · ث (`w-ur-se`) |
| jeem-family | ج (`w-ur-jeem`) · چ (`w-ur-che`) · ح (`w-ur-hay`) · خ (`w-ur-khay`) |
| daal-family | د (`w-ur-daal`) · ڈ (`w-ur-ddaal`) · ذ (`w-ur-zaal`) |
| ray-family | ر (`w-ur-ray`) · ڑ (`w-ur-rray`) · ز (`w-ur-zay`) · ژ (`w-ur-zhay`) |
| seen-family | س (`w-ur-seen`) · ش (`w-ur-sheen`) |
| suad-family | ص (`w-ur-suad`) · ض (`w-ur-zuad`) |
| toay-family | ط (`w-ur-toay`) · ظ (`w-ur-zoay`) |
| ain-family | ع (`w-ur-ain`) · غ (`w-ur-ghain`) |
| fay-family | ف (`w-ur-fay`) · ق (`w-ur-qaaf`) |
| kaaf-family | ک (`w-ur-kaaf`) · گ (`w-ur-gaaf`) |

## Writing — English letters (one letter from each of 2 groups)

Mirror or rotation images of each other (reversal, inversion).

| Group | Letters (id) |
| --- | --- |
| reversal-bd | b (`w-en-b`) · d (`w-en-d`) |
| reversal-pq | p (`w-en-p`) · q (`w-en-q`) |
| inversion-mw | m (`w-en-m`) · w (`w-en-w`) |
| inversion-nu | n (`w-en-n`) · u (`w-en-u`) |
| mirror | s (`w-en-s`) · z (`w-en-z`) · j (`w-en-j`) |

## Reading — Urdu passages (one per session)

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

## Reading — English passages (one per session)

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
