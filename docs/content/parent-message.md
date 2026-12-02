# Message to parents

Used by the mobile app (`mobile/lib/core/parents/parent_notice.dart`) and the
web dashboard (`backend/dashboard/parents.py`). Both are tested against the
same English sentence, so they never drift apart.

## Rules
- **Invite, never inform.** No scores, signals, "dyslexia", "risk", "follow-up" or diagnosis. Details are explained in person, with the printed letter.
- **Consent first.** Nothing is sent unless the consent form says the parent may be contacted (the "may contact" tick).
- **A person presses send.** ILM only fills in the message and opens WhatsApp or the email app.
- **Teacher or admin decides.** Only children already on the referral list (reviewed by a person, never straight from the model).
- **Recorded.** "Parent notified on [date] via WhatsApp/email" is kept and shown on the referral list.

## Wording

English (placeholders in braces; greeting drops the name when it is empty):

> Assalam-o-Alaikum {parent}. This is {teacher} ({class}). We would like to meet you briefly about {child}'s reading. Please visit the school {day}, or reply to this message to choose a time. There is nothing to worry about. Thank you.

Urdu:

> السلام علیکم {parent}۔ یہ پیغام {teacher} ({class}) کی طرف سے ہے۔ ہم {child} کی پڑھائی کے بارے میں آپ سے مختصر ملاقات کرنا چاہتے ہیں۔ براہ کرم {day} اسکول تشریف لائیں، یا وقت طے کرنے کے لیے اس پیغام کا جواب دیں۔ پریشانی کی کوئی بات نہیں۔ شکریہ۔

`{day}` defaults to "this week" / "اس ہفتے". Email subject: "About {child}'s reading" / "{child} کی پڑھائی کے بارے میں".

## Channels
- **WhatsApp:** `https://wa.me/92XXXXXXXXXX?text=…` (Pakistani mobile numbers only, normalised from `0300 1234567`, `+92 300…`, `0092…`).
- **Email:** `mailto:` with subject and body.
- **Future work:** SMS gateway; WhatsApp Business API with approved templates; a parent portal (deliberately out of scope).
