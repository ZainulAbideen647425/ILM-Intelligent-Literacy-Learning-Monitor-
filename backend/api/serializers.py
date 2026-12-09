"""Request and response shapes from docs/api-contract.yaml."""

import re

from django.db.models import Prefetch
from rest_framework import serializers

from .models import Child, Level, Referral, Result, SchoolClass, ScreeningSession, Signal

# Prompt id prefixes of screening battery v2 (docs/content/prompt-bank.md).
WRITING_PROMPT = re.compile(r"^w-(ur|en)-(x-)?[a-z]+$")
READING_PROMPT = re.compile(r"^(pa|nwr|ls|wl)-(ur|en)-\d+$|^ran-\d+$|^r-(ur|en)-\d+$")
ITEM_TASKS = ("pa-", "nwr-")
CHECKLIST_QUESTIONS = {
    "vision",
    "hearing",
    "missed_school",
    "new_language",
    "understands_speech",
    "family_history",
}
CHECKLIST_ANSWERS = {"yes", "no", "unsure"}

MAX_WRITING = 6
MAX_READINGS = 31
MAX_STROKES = 60
MAX_POINTS = 4000


def with_sessions(children):
    """Children with their sessions and results loaded in two queries, so a
    class register costs a handful of queries whatever its size (each query
    is a round trip to the database server)."""
    return children.prefetch_related(
        Prefetch(
            "sessions",
            queryset=ScreeningSession.objects.select_related("result").defer("writing", "features"),
        )
    )


def _prefetched_sessions(child: Child):
    return getattr(child, "_prefetched_objects_cache", {}).get("sessions")


def latest_result(child: Child) -> Result | None:
    return (
        Result.objects.filter(session__child=child).select_related("session").order_by("-session__started_at").first()
    )


class ChildSerializer(serializers.ModelSerializer):
    """`Child` in the contract, plus the fields teachers edit."""

    id = serializers.CharField(source="public_id", read_only=True)
    signal = serializers.SerializerMethodField()
    has_consent = serializers.BooleanField(read_only=True)
    has_pending_session = serializers.SerializerMethodField()
    sessions_count = serializers.SerializerMethodField()

    class Meta:
        model = Child
        fields = [
            "id",
            "display_name",
            "signal",
            "has_consent",
            "has_pending_session",
            "sessions_count",
            "writing_hand",
            "parent_consent",
            "child_assent",
            "consent_record",
        ]

    # With `with_sessions` prefetched (class register), these use no queries;
    # otherwise one query each, as before.

    def get_signal(self, child: Child) -> str:
        sessions = _prefetched_sessions(child)
        if sessions is None:
            result = latest_result(child)
        else:
            scored = [s for s in sessions if hasattr(s, "result")]
            result = max(scored, key=lambda s: s.started_at).result if scored else None
        return result.signal if result else Signal.NOT_YET

    def get_has_pending_session(self, child: Child) -> bool:
        sessions = _prefetched_sessions(child)
        if sessions is None:
            return child.sessions.filter(status=ScreeningSession.Status.RECEIVED).exists()
        return any(s.status == ScreeningSession.Status.RECEIVED for s in sessions)

    def get_sessions_count(self, child: Child) -> int:
        sessions = _prefetched_sessions(child)
        if sessions is None:
            return child.sessions.exclude(status=ScreeningSession.Status.REJECTED).count()
        return sum(s.status != ScreeningSession.Status.REJECTED for s in sessions)

    def validate_display_name(self, value: str) -> str:
        value = " ".join(value.split())
        if not value:
            raise serializers.ValidationError("Enter the child's name.")
        return value

    def validate_consent_record(self, value):
        if value is None:
            return value
        required = {"parent_name", "relation", "language", "at"}
        if not isinstance(value, dict) or not required <= value.keys():
            raise serializers.ValidationError("Consent record needs parent_name, relation, language and at.")
        if value["relation"] not in {"mother", "father", "guardian"}:
            raise serializers.ValidationError("Relation must be mother, father or guardian.")
        return {k: value[k] for k in required}


class ClassSummarySerializer(serializers.ModelSerializer):
    id = serializers.CharField(source="public_id", read_only=True)
    children_count = serializers.IntegerField(source="children.count", read_only=True)

    class Meta:
        model = SchoolClass
        fields = ["id", "name", "name_ur", "grade", "children_count"]

    def validate_grade(self, value):
        if value is not None and not 1 <= value <= 5:
            raise serializers.ValidationError("Grade must be 1 to 5.")
        return value


class ClassRoomSerializer(serializers.ModelSerializer):
    """`ClassRoom` in the contract."""

    id = serializers.CharField(source="public_id", read_only=True)
    children = ChildSerializer(many=True, read_only=True)
    saved_offline_count = serializers.SerializerMethodField()

    class Meta:
        model = SchoolClass
        fields = ["id", "name", "name_ur", "grade", "saved_offline_count", "children"]

    def get_saved_offline_count(self, _obj) -> int:
        # Counted on the phone; the server only ever sees uploaded sessions.
        return 0


class StrokePointSerializer(serializers.Serializer):
    x = serializers.FloatField()
    y = serializers.FloatField()
    t = serializers.IntegerField(min_value=0)
    p = serializers.FloatField(required=False, allow_null=True, min_value=0, max_value=1)


class WritingSampleSerializer(serializers.Serializer):
    prompt_id = serializers.RegexField(WRITING_PROMPT)
    canvas_width = serializers.FloatField(min_value=1)
    canvas_height = serializers.FloatField(min_value=1)
    strokes = serializers.ListField(
        child=serializers.ListField(child=StrokePointSerializer(), max_length=MAX_POINTS),
        max_length=MAX_STROKES,
    )


class ReadingSampleSerializer(serializers.Serializer):
    prompt_id = serializers.RegexField(READING_PROMPT)
    item = serializers.IntegerField(required=False, min_value=1, max_value=10)

    def validate(self, data):
        is_item_task = data["prompt_id"].startswith(ITEM_TASKS)
        if is_item_task != ("item" in data):
            raise serializers.ValidationError("Only sound games and repeat after me send an item number.")
        return data


class SessionUploadSerializer(serializers.Serializer):
    """The `session` JSON part of `POST /sessions` (files come separately)."""

    child_id = serializers.CharField()
    client_id = serializers.CharField(required=False, allow_blank=True, max_length=64)
    started_at = serializers.DateTimeField()
    writing = WritingSampleSerializer(many=True, max_length=MAX_WRITING)
    readings = ReadingSampleSerializer(many=True, max_length=MAX_READINGS)
    room_noise_db = serializers.FloatField(required=False, allow_null=True, min_value=-120, max_value=0)
    teacher_checklist = serializers.DictField(child=serializers.CharField(), required=False)

    def validate_teacher_checklist(self, value):
        if not set(value) <= CHECKLIST_QUESTIONS:
            raise serializers.ValidationError("Unknown checklist question.")
        if not set(value.values()) <= CHECKLIST_ANSWERS:
            raise serializers.ValidationError("Answers must be yes, no or unsure.")
        return value

    def validate(self, data):
        keys = [(r["prompt_id"], r.get("item")) for r in data["readings"]]
        if len(keys) != len(set(keys)):
            raise serializers.ValidationError("A recording is listed twice.")
        if not data["writing"] and not data["readings"]:
            raise serializers.ValidationError("The session is empty.")
        return data


class ResultSerializer(serializers.ModelSerializer):
    """`Result` in the contract."""

    child_id = serializers.CharField(source="session.child.public_id", read_only=True)
    previous = serializers.SerializerMethodField()

    class Meta:
        model = Result
        fields = [
            "child_id",
            "signal",
            "writing_level",
            "reading_level",
            "handwriting_note",
            "observations",
            "previous",
        ]

    def get_previous(self, result: Result):
        before = (
            Result.objects.filter(
                session__child=result.session.child,
                session__started_at__lt=result.session.started_at,
            )
            .select_related("session")
            .order_by("-session__started_at")
            .first()
        )
        if before is None:
            return None
        return {
            "signal": before.signal,
            "writing_level": before.writing_level,
            "reading_level": before.reading_level,
            "screened_on": before.session.started_at.date().isoformat(),
        }

    def to_representation(self, instance):
        data = super().to_representation(instance)
        if data["previous"] is None:
            data.pop("previous")
        return data


class ObservationSerializer(serializers.Serializer):
    text_en = serializers.CharField(max_length=200)
    text_ur = serializers.CharField(max_length=200)
    signal = serializers.ChoiceField(choices=Signal.choices)


class ScoreImportSerializer(serializers.Serializer):
    """One scored session from the ML pipeline (management command)."""

    session_id = serializers.UUIDField()
    signal = serializers.ChoiceField(choices=[c for c in Signal.values if c != Signal.NOT_YET])
    writing_level = serializers.ChoiceField(choices=Level.choices)
    reading_level = serializers.ChoiceField(choices=Level.choices)
    handwriting_note = serializers.BooleanField(default=False)
    observations = ObservationSerializer(many=True, max_length=3, default=list)
    model_version = serializers.CharField(max_length=40)


class ReferralSerializer(serializers.ModelSerializer):
    """`Referral` in the contract."""

    child_id = serializers.CharField()
    updated_at = serializers.DateTimeField(read_only=True)

    class Meta:
        model = Referral
        fields = ["child_id", "status", "note", "updated_at"]

    def to_representation(self, instance):
        data = super().to_representation(instance)
        data["child_id"] = instance.child.public_id
        return data
