"""Screening data: schools, staff, classes, children, sessions, results, referrals.

Privacy rules (see docs/security):
- A child is stored by display name only (no date of birth, address or ID).
- Audio and handwriting are only accepted with parent consent and child assent.
- Files get random names and are never served publicly.
- No field or value labels a child "dyslexic" or "weak": outputs are screening
  signals, not diagnoses.
"""

import uuid

from django.conf import settings
from django.db import models


class Signal(models.TextChoices):
    FOLLOW_UP = "follow_up", "Follow up"
    WATCH = "watch", "Watch"
    ALL_CLEAR = "all_clear", "All clear"
    NOT_YET = "not_yet", "Not yet"


class Level(models.TextChoices):
    MANY = "many", "Many"
    SOME = "some", "Some"
    FEW = "few", "Few"


class Role(models.TextChoices):
    TEACHER = "teacher", "Teacher"
    SCHOOL_ADMIN = "school_admin", "School administrator"


def _public_id(prefix: str) -> str:
    return f"{prefix}_{uuid.uuid4().hex[:12]}"


def new_class_id() -> str:
    return _public_id("cls")


def new_child_id() -> str:
    return _public_id("chd")


class School(models.Model):
    name = models.CharField(max_length=200)
    name_ur = models.CharField(max_length=200, blank=True)
    created_at = models.DateTimeField(auto_now_add=True)

    def __str__(self) -> str:
        return self.name


class StaffProfile(models.Model):
    """Links a login to a school and a role (RBAC)."""

    user = models.OneToOneField(settings.AUTH_USER_MODEL, on_delete=models.CASCADE, related_name="staff")
    school = models.ForeignKey(School, on_delete=models.PROTECT, related_name="staff")
    role = models.CharField(max_length=20, choices=Role.choices, default=Role.TEACHER)
    display_name = models.CharField(max_length=120)

    def __str__(self) -> str:
        return f"{self.display_name} ({self.get_role_display()})"

    @property
    def is_admin(self) -> bool:
        return self.role == Role.SCHOOL_ADMIN


class SchoolClass(models.Model):
    public_id = models.CharField(max_length=32, unique=True, default=new_class_id, editable=False)
    school = models.ForeignKey(School, on_delete=models.CASCADE, related_name="classes")
    teacher = models.ForeignKey(StaffProfile, on_delete=models.PROTECT, related_name="classes")
    name = models.CharField(max_length=60)
    name_ur = models.CharField(max_length=60, blank=True)
    grade = models.PositiveSmallIntegerField(null=True, blank=True)
    created_at = models.DateTimeField(auto_now_add=True)

    class Meta:
        verbose_name_plural = "classes"
        ordering = ["grade", "name"]

    def __str__(self) -> str:
        return self.name


class Child(models.Model):
    class Hand(models.TextChoices):
        RIGHT = "right", "Right"
        LEFT = "left", "Left"
        NOT_SURE = "not_sure", "Not sure yet"

    public_id = models.CharField(max_length=32, unique=True, default=new_child_id, editable=False)
    school_class = models.ForeignKey(SchoolClass, on_delete=models.CASCADE, related_name="children")
    display_name = models.CharField(max_length=80)
    writing_hand = models.CharField(max_length=8, choices=Hand.choices, default=Hand.NOT_SURE)
    parent_consent = models.BooleanField(default=False)
    child_assent = models.BooleanField(default=False)
    # In-app consent record (parent name, relation, language, time).
    consent_record = models.JSONField(null=True, blank=True)
    created_at = models.DateTimeField(auto_now_add=True)

    class Meta:
        verbose_name_plural = "children"
        ordering = ["display_name"]

    def __str__(self) -> str:
        return self.display_name

    @property
    def has_consent(self) -> bool:
        return self.parent_consent and self.child_assent


class ScreeningSession(models.Model):
    class Status(models.TextChoices):
        RECEIVED = "received", "Received, waiting for scoring"
        SCORED = "scored", "Scored"
        REJECTED = "rejected", "Not usable"

    public_id = models.UUIDField(default=uuid.uuid4, unique=True, editable=False)
    # Sent by the phone so a retried upload is not stored twice.
    client_id = models.CharField(max_length=64, blank=True)
    child = models.ForeignKey(Child, on_delete=models.CASCADE, related_name="sessions")
    uploaded_by = models.ForeignKey(StaffProfile, on_delete=models.PROTECT, related_name="uploads")
    started_at = models.DateTimeField()
    received_at = models.DateTimeField(auto_now_add=True)
    status = models.CharField(max_length=10, choices=Status.choices, default=Status.RECEIVED)
    room_noise_db = models.FloatField(null=True, blank=True)
    teacher_checklist = models.JSONField(default=dict, blank=True)
    # Dictation strokes, exactly as uploaded (WritingSample[] in the contract).
    writing = models.JSONField(default=list)
    # Timing and fluency measures (ilm_ml.features), kept so the session can
    # be re-scored or used for training after the audio files are gone.
    features = models.JSONField(default=dict, blank=True)
    expected_items = models.PositiveSmallIntegerField(default=0)

    class Meta:
        ordering = ["-started_at"]
        constraints = [
            models.UniqueConstraint(
                fields=["child", "client_id"],
                condition=~models.Q(client_id=""),
                name="unique_session_per_client_id",
            )
        ]

    def __str__(self) -> str:
        return f"Session {self.public_id} ({self.get_status_display()})"


def recording_path(instance: "Recording", filename: str) -> str:
    return f"sessions/{instance.session.public_id}/{uuid.uuid4().hex}.wav"


class Recording(models.Model):
    session = models.ForeignKey(ScreeningSession, on_delete=models.CASCADE, related_name="recordings")
    prompt_id = models.CharField(max_length=40)
    item = models.PositiveSmallIntegerField(null=True, blank=True)
    audio = models.FileField(upload_to=recording_path)
    size_bytes = models.PositiveIntegerField(default=0)

    class Meta:
        ordering = ["id"]

    def __str__(self) -> str:
        return self.prompt_id + (f" #{self.item}" if self.item else "")


class Result(models.Model):
    """A scored screening. Written by the scoring pipeline, never by teachers."""

    session = models.OneToOneField(ScreeningSession, on_delete=models.CASCADE, related_name="result")
    signal = models.CharField(max_length=10, choices=Signal.choices)
    writing_level = models.CharField(max_length=4, choices=Level.choices)
    reading_level = models.CharField(max_length=4, choices=Level.choices)
    handwriting_note = models.BooleanField(default=False)
    # Up to three {text_en, text_ur, signal}.
    observations = models.JSONField(default=list)
    model_version = models.CharField(max_length=40, blank=True)
    scored_at = models.DateTimeField(auto_now_add=True)

    def __str__(self) -> str:
        return f"{self.get_signal_display()} ({self.model_version})"

    @property
    def child(self) -> Child:
        return self.session.child


class Referral(models.Model):
    class Status(models.TextChoices):
        MEET_PARENTS = "meet_parents", "Meet parents"
        SEND_REFERRAL = "send_referral", "Send referral"
        CHASE_CLINIC = "chase_clinic", "Chase clinic"
        GETTING_HELP = "getting_help", "Getting help"
        CLOSED = "closed", "Closed"

    child = models.OneToOneField(Child, on_delete=models.CASCADE, related_name="referral")
    status = models.CharField(max_length=16, choices=Status.choices, default=Status.MEET_PARENTS)
    note = models.TextField(blank=True, max_length=500)
    # Empty when the scoring pipeline added the child to the list.
    updated_by = models.ForeignKey(StaffProfile, on_delete=models.PROTECT, related_name="+", null=True, blank=True)
    created_at = models.DateTimeField(auto_now_add=True)
    updated_at = models.DateTimeField(auto_now=True)

    def __str__(self) -> str:
        return self.get_status_display()
