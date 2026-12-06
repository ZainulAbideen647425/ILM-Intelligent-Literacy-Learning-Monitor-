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


# ---- School set-up (administrators, real school only) ----------------------

GRADE_CHOICES = [("", "Choose a grade")] + [(str(g), f"Grade {g}") for g in range(1, 6)]
HAND_CHOICES = [("right", "Right"), ("left", "Left"), ("not_sure", "Not sure yet")]


def _check_password(value: str, user=None) -> str:
    from django.contrib.auth.password_validation import validate_password

    validate_password(value, user)
    return value


class TeacherForm(forms.Form):
    display_name = forms.CharField(label="Teacher's name", max_length=120)
    email = forms.EmailField(
        label="Email (used to sign in)",
        widget=forms.EmailInput(attrs={"autocomplete": "off", "dir": "ltr"}),
    )
    password = forms.CharField(
        label="Password",
        required=False,
        strip=False,
        help_text="At least 8 characters, not only numbers. Give it to the teacher in person.",
        widget=forms.PasswordInput(attrs={"autocomplete": "new-password"}),
    )
    is_active = forms.BooleanField(label="Can sign in", required=False, initial=True)

    def __init__(self, *args, user=None, **kwargs):
        self.user = user
        super().__init__(*args, **kwargs)
        if user is None:
            self.fields["password"].required = True
            del self.fields["is_active"]
        else:
            self.fields["password"].label = "New password (leave empty to keep the current one)"

    def clean_display_name(self):
        return " ".join(self.cleaned_data["display_name"].split())

    def clean_email(self):
        from django.contrib.auth import get_user_model

        email = self.cleaned_data["email"].strip().lower()
        taken = get_user_model().objects.filter(username__iexact=email)
        if self.user is not None:
            taken = taken.exclude(pk=self.user.pk)
        if taken.exists():
            raise forms.ValidationError("Another account already uses this email.")
        return email

    def clean_password(self):
        value = self.cleaned_data.get("password", "")
        return _check_password(value, self.user) if value else value


class ClassForm(forms.Form):
    name = forms.CharField(label="Class name", max_length=60, help_text="For example: Class 2-A")
    name_ur = forms.CharField(label="Class name in Urdu (optional)", max_length=60, required=False)
    grade = forms.TypedChoiceField(label="Grade", choices=GRADE_CHOICES, coerce=int)
    teacher = forms.ModelChoiceField(label="Class teacher", queryset=None, empty_label="Choose a teacher")

    def __init__(self, *args, school, instance=None, **kwargs):
        from api.models import StaffProfile

        self.school = school
        self.instance = instance
        super().__init__(*args, **kwargs)
        self.fields["teacher"].queryset = StaffProfile.objects.filter(school=school, user__is_active=True).order_by(
            "display_name"
        )
        self.fields["teacher"].label_from_instance = lambda s: s.display_name
        self.fields["name_ur"].widget.attrs.update({"dir": "rtl", "lang": "ur", "class": "urdu-input"})

    def clean_name(self):
        from api.models import SchoolClass

        name = " ".join(self.cleaned_data["name"].split())
        same = SchoolClass.objects.filter(school=self.school, name__iexact=name)
        if self.instance is not None:
            same = same.exclude(pk=self.instance.pk)
        if same.exists():
            raise forms.ValidationError("The school already has a class with this name.")
        return name


class AddChildrenForm(forms.Form):
    school_class = forms.ModelChoiceField(label="Class", queryset=None, empty_label="Choose a class")
    names = forms.CharField(
        label="Children's names, one per line",
        widget=forms.Textarea(attrs={"rows": 8, "dir": "auto"}),
        help_text="You can paste a list. Use the name the teacher uses in class; no other details are needed.",
    )
    writing_hand = forms.ChoiceField(label="Writing hand", choices=HAND_CHOICES, initial="right")
    consent = forms.BooleanField(
        label="Parent consent and the child's agreement are already recorded for all of these children",
        required=False,
    )

    def __init__(self, *args, school, **kwargs):
        from api.models import SchoolClass

        super().__init__(*args, **kwargs)
        self.fields["school_class"].queryset = SchoolClass.objects.filter(school=school)
        self.fields["school_class"].label_from_instance = lambda c: c.name

    def clean_names(self):
        names = []
        for line in self.cleaned_data["names"].replace(",", "\n").splitlines():
            name = " ".join(line.split())
            if name and name.lower() not in {n.lower() for n in names}:
                names.append(name)
        if not names:
            raise forms.ValidationError("Enter at least one name.")
        if len(names) > 60:
            raise forms.ValidationError("Add at most 60 children at a time.")
        if any(len(n) > 80 for n in names):
            raise forms.ValidationError("A name is longer than 80 characters.")
        return names


class ChildForm(forms.Form):
    display_name = forms.CharField(label="Name", max_length=80)
    school_class = forms.ModelChoiceField(label="Class", queryset=None, empty_label=None)
    writing_hand = forms.ChoiceField(label="Writing hand", choices=HAND_CHOICES)
    parent_consent = forms.BooleanField(label="Parent consent is recorded", required=False)
    child_assent = forms.BooleanField(label="The child agreed to take part", required=False)

    def __init__(self, *args, school, **kwargs):
        from api.models import SchoolClass

        super().__init__(*args, **kwargs)
        self.fields["school_class"].queryset = SchoolClass.objects.filter(school=school)
        self.fields["school_class"].label_from_instance = lambda c: c.name

    def clean_display_name(self):
        name = " ".join(self.cleaned_data["display_name"].split())
        if not name:
            raise forms.ValidationError("Enter the child's name.")
        return name
