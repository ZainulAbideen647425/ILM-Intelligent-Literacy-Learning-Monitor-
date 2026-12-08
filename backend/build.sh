#!/usr/bin/env bash
# Render build (render.yaml): install, static files, database, demo data.
set -o errexit

pip install -r requirements.txt
python manage.py collectstatic --no-input
python manage.py migrate --no-input

# Demo accounts + made-up scored sessions, only when a demo password is set
# in the Render dashboard (never the default password on the internet).
if [ -n "${ILM_DEMO_PASSWORD:-}" ]; then
  python manage.py seed_demo --with-screenings
fi
