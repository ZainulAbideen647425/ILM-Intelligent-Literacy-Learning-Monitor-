"""Scores sessions with the current model (backend/ilm_ml/model.json).

python manage.py score_sessions          # sessions still waiting
python manage.py score_sessions --all    # re-score everything (new model)
"""

from django.core.management.base import BaseCommand

from api.models import ScreeningSession
from api.scoring import model, score


class Command(BaseCommand):
    help = "Score waiting screening sessions with the trained model."

    def add_arguments(self, parser):
        parser.add_argument("--all", action="store_true", help="re-score every session, not only waiting ones")
        parser.add_argument("--remeasure", action="store_true", help="recompute features from the audio files")

    def handle(self, *args, all: bool, remeasure: bool, **options):
        sessions = ScreeningSession.objects.exclude(status=ScreeningSession.Status.REJECTED)
        if not all:
            sessions = sessions.filter(status=ScreeningSession.Status.RECEIVED)
        sessions = sessions.select_related("child__school_class")
        done = 0
        for session in sessions.iterator():
            score(session, remeasure=remeasure)
            done += 1
        self.stdout.write(self.style.SUCCESS(f"Scored {done} sessions with {model().version}."))
