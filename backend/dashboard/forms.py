from django import forms

from . import parents


class NotifyParentForm(forms.Form):
    """Parent contact + the message. Sending needs the consent tick."""

    parent_name = forms.CharField(label="Parent's name", required=False, max_length=80)
    phone = forms.CharField(
        label="Parent mobile (WhatsApp)",
        required=False,
        max_length=20,
        widget=forms.TextInput(attrs={"type": "tel", "autocomplete": "tel", "dir": "ltr"}),
    )
    email = forms.EmailField(
        label="Parent email (optional)",
        required=False,
        widget=forms.EmailInput(attrs={"autocomplete": "email", "dir": "ltr"}),
    )
    language = forms.ChoiceField(
        label="Message language", choices=[("ur", "اردو (Urdu)"), ("en", "English")], initial="ur"
    )
    day = forms.CharField(label="When to visit (optional)", required=False, max_length=60)
    may_contact = forms.BooleanField(label="The consent form says we may contact this parent", required=False)
    message = forms.CharField(
        label="Message (you can edit it)", widget=forms.Textarea(attrs={"rows": 7, "dir": "auto"})
    )

    def check_for(self, channel: str) -> str | None:
        """Returns the WhatsApp number (or '' for email) after adding any errors."""
        data = self.cleaned_data
        if not data.get("may_contact"):
            self.add_error("may_contact", "Tick consent first. Without it, do not contact the parent.")
            return None
        if channel == "whatsapp":
            mobile = parents.normalise_mobile(data.get("phone", ""))
            if mobile is None:
                self.add_error("phone", "Enter a Pakistani mobile number, like 0300 1234567.")
            return mobile
        if not data.get("email"):
            self.add_error("email", "Enter the parent's email address.")
            return None
        return ""
