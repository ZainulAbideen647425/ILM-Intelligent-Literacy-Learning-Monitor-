# ILM school dashboard (Django)

The administrator dashboard from the Direction B design: overview tiles, each grade at a glance, who needs a next step, referrals with status changes, a one-click referral list (PDF), classes and teachers.

During the frontend sprint it runs on **generated sample data** (`dashboard/services.py`) in the shape of `docs/api-contract.yaml`. The real backend replaces that data source; pages and templates stay the same.

## Run it locally

```bash
cd backend
python -m venv .venv
.venv\Scripts\activate          # Windows  (macOS/Linux: source .venv/bin/activate)
pip install -r requirements-dev.txt
set ILM_DEBUG=1                 # Windows  (macOS/Linux: export ILM_DEBUG=1)
python manage.py migrate
python manage.py seed_demo      # demo accounts
python manage.py runserver
```

Open <http://127.0.0.1:8000> and sign in with **admin@school.pk / classroom1**. The teacher account (teacher@school.pk) is refused on purpose: teachers use the app, not the dashboard.

## Tests

```bash
pytest                                              # unit + integration
python -m playwright install chromium firefox       # once
pytest e2e --browser chromium --browser firefox     # browser journeys + WCAG 2.2 AA (axe-core)
```

## Settings

| Variable | Purpose | Default |
| --- | --- | --- |
| `ILM_SECRET_KEY` | Django secret key (required in production) | — |
| `ILM_DEBUG` | `1` for local development | `0` |
| `ILM_ALLOWED_HOSTS` | Comma-separated host names | `localhost,127.0.0.1` |
| `ILM_HTTPS` | `0` to turn off secure cookies / HTTPS redirect (local only) | `1` |
| `ILM_DB_PATH` | SQLite file path | `backend/db.sqlite3` |
