"""Loads scored sessions from the ML pipeline.

    python manage.py import_results scores.json

`scores.json` is a list of:
    {"session_id": "<uuid>", "signal": "follow_up|watch|all_clear",
     "writing_level": "many|some|few", "reading_level": "many|some|few",
     "handwriting_note": false, "observations": [{"text_en", "text_ur", "signal"}],
     "model_version": "hw-cnnlstm-0.1+asr-0.1"}

The whole file is checked first; nothing is saved if any entry is wrong.
"""

import json
from pathlib import Path

from django.core.management.base import BaseCommand, CommandError
from django.db import transaction

from api.models import Referral, Result, ScreeningSession, Signal
from api.serializers import ScoreImportSerializer


class Command(BaseCommand):
    help = "Import scored screening results (JSON list) from the ML pipeline."

    def add_arguments(self, parser):
        parser.add_argument("path", type=Path)

    def handle(self, *args, path: Path, **options):
        try:
            entries = json.loads(path.read_text(encoding="utf-8"))
        except (OSError, ValueError) as exc:
            raise CommandError(f"Cannot read {path}: {exc}") from exc
        if not isinstance(entries, list):
            raise CommandError("Expected a JSON list.")
        serializer = ScoreImportSerializer(data=entries, many=True)
        if not serializer.is_valid():
            raise CommandError(f"Invalid entries: {serializer.errors}")
        rows = serializer.validated_data
        sessions = {
            s.public_id: s for s in ScreeningSession.objects.filter(public_id__in=[r["session_id"] for r in rows])
        }
        missing = [str(r["session_id"]) for r in rows if r["session_id"] not in sessions]
        if missing:
            raise CommandError(f"Unknown sessions: {', '.join(missing)}")
        with transaction.atomic():
            for row in rows:
                session = sessions[row["session_id"]]
                Result.objects.update_or_create(
                    session=session,
                    defaults={
                        "signal": row["signal"],
                        "writing_level": row["writing_level"],
                        "reading_level": row["reading_level"],
                        "handwriting_note": row["handwriting_note"],
                        "observations": row["observations"],
                        "model_version": row["model_version"],
                    },
                )
                session.status = ScreeningSession.Status.SCORED
                session.save(update_fields=["status"])
                # A follow-up puts the child on the school's referral list
                # (first step: meet the parents), once.
                if row["signal"] == Signal.FOLLOW_UP:
                    Referral.objects.get_or_create(child=session.child)
        self.stdout.write(self.style.SUCCESS(f"Imported {len(rows)} results."))
