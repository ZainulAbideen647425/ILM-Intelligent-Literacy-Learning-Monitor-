"""Notify a parent about a referral, by WhatsApp or email.

Same wording as the mobile app (`mobile/lib/core/parents/parent_notice.dart`,
`docs/content/parent-message.md`): an invitation to talk, never a score,
label or diagnosis. The dashboard only fills in the message and opens
WhatsApp or the email app; a person reads it and presses send.
"""

from __future__ import annotations

import re
from urllib.parse import quote, urlencode

DEFAULT_DAY = {"en": "this week", "ur": "اس ہفتے"}


def message(*, language: str, parent: str, child: str, teacher: str, class_name: str, day: str = "") -> str:
    when = day.strip() or DEFAULT_DAY.get(language, DEFAULT_DAY["en"])
    p = parent.strip()
    if language == "ur":
        hello = f"السلام علیکم {p}۔" if p else "السلام علیکم۔"
        return (
            f"{hello} یہ پیغام {teacher} ({class_name}) کی طرف سے ہے۔ "
            f"ہم {child} کی پڑھائی کے بارے میں آپ سے مختصر ملاقات کرنا چاہتے ہیں۔ "
            f"براہ کرم {when} اسکول تشریف لائیں، یا وقت طے کرنے کے لیے اس پیغام کا جواب دیں۔ "
            "پریشانی کی کوئی بات نہیں۔ شکریہ۔"
        )
    hello = f"Assalam-o-Alaikum {p}." if p else "Assalam-o-Alaikum."
    return (
        f"{hello} This is {teacher} ({class_name}). "
        f"We would like to meet you briefly about {child}'s reading. "
        f"Please visit the school {when}, or reply to this message to choose a time. "
        "There is nothing to worry about. Thank you."
    )


def subject(*, language: str, child: str) -> str:
    return f"{child} کی پڑھائی کے بارے میں" if language == "ur" else f"About {child}'s reading"


def normalise_mobile(raw: str) -> str | None:
    """Pakistani mobile in international form without '+' ('0300 1234567' → '923001234567')."""
    digits = re.sub(r"\D", "", raw or "")
    if digits.startswith("0092"):
        digits = digits[2:]
    if len(digits) == 11 and digits.startswith("03"):
        digits = "92" + digits[1:]
    elif len(digits) == 10 and digits.startswith("3"):
        digits = "92" + digits
    return digits if re.fullmatch(r"923\d{9}", digits) else None


def whatsapp_url(mobile: str, text: str) -> str:
    return f"https://wa.me/{mobile}?{urlencode({'text': text}, quote_via=quote)}"


def mailto_url(to: str, subject_line: str, body: str) -> str:
    return f"mailto:{to.strip()}?subject={quote(subject_line)}&body={quote(body)}"
