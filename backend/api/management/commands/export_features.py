"""Exports one row of features per session, for clinician labelling and
training (ml/train.py --data).

    python manage.py export_features features.csv

Columns: session_id, child_id, grade, hand, the features, current signal and
an empty `label` column. The clinician writes 1 (needs follow-up) or 0
(typical) in `label`; rows left empty are skipped by training.
No names are exported: children are identified by their random id only.
"""

import csv
from pathlib import Path

from django.core.management.base import BaseCommand

from api.models import ScreeningSession
from api.scoring import measure
from ilm_ml.features import FEATURES


class Command(BaseCommand):
    help = "Export session features (no names) to CSV for labelling and training."

    def add_arguments(self, parser):
        parser.add_argument("path", type=Path)

    def handle(self, *args, path: Path, **options):
        sessions = (
            ScreeningSession.objects.exclude(status=ScreeningSession.Status.REJECTED)
            .select_related("child__school_class", "result")
            .order_by("started_at")
        )
        n = 0
        with path.open("w", newline="", encoding="utf-8") as fh:
            out = csv.writer(fh)
            out.writerow(["session_id", "child_id", "hand", *FEATURES, "signal", "label"])
            for s in sessions.iterator():
                if not s.features:
                    s.features = measure(s)
                    s.save(update_fields=["features"])
                signal = getattr(getattr(s, "result", None), "signal", "")
                out.writerow(
                    [
                        s.public_id,
                        s.child.public_id,
                        s.child.writing_hand,
                        *("" if s.features.get(f) is None else s.features[f] for f in FEATURES),
                        signal,
                        "",
                    ]
                )
                n += 1
        self.stdout.write(self.style.SUCCESS(f"Wrote {n} sessions to {path}."))
