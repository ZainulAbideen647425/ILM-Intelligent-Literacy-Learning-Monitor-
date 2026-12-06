# ILM backend (Django): API for the app + school dashboard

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

## Connect the phone to your laptop (same Wi-Fi)

1. Find the laptop's address: in PowerShell run `ipconfig` and copy the **IPv4 Address** of the Wi-Fi adapter (for example `192.168.1.5`).
2. Start the server so other devices can reach it:
   ```
   $env:ILM_DEBUG="1"
   python manage.py runserver 0.0.0.0:8000
   ```
   If Windows asks, allow Python through the firewall on **private networks**.
3. On the phone (same Wi-Fi), on the sign-in screen tap **No school server (demo)**, enter `192.168.1.5:8000`, **Save**, then sign in with a teacher account (`teacher@school.pk` / `classroom1` after `seed_demo`, or one added on the dashboard).
4. Screen a child: the session uploads by itself (check *Tools → Saved and uploads*). It appears on `/school-setup/` under *Screening sessions*, with its recordings in `ILM_MEDIA_ROOT`.

## REST API for the app (`/api/v1/`)

The app talks to `api/` (Django REST Framework). The full contract is `docs/api-contract.yaml`.

| Call | Who | What |
| --- | --- | --- |
| `POST auth/login` | anyone | email + password → token (10 tries a minute) |
| `POST auth/logout`, `GET me` | staff | sign out; who am I |
| `GET/POST classes` | teacher | my classes; create one |
| `GET/PATCH/DELETE classes/<id>` | teacher (admin can read) | the register in the contract shape |
| `POST classes/<id>/children`, `PATCH/DELETE children/<id>` | class teacher | add, edit (consent), remove with all data |
| `POST sessions` | class teacher | multipart upload; needs consent; retries with the same `client_id` stored once |
| `GET children/<id>/result` | teacher / admin | 200 result (with `previous`), 204 waiting for scoring, 404 never screened |
| `GET/POST referrals` | school admin | referral list; add or change status |

Try it after `seed_demo`:

```bash
curl -s -X POST localhost:8000/api/v1/auth/login -H 'Content-Type: application/json' \
  -d '{"email":"teacher@school.pk","password":"classroom1"}'
curl -s localhost:8000/api/v1/classes -H 'Authorization: Token <token>'
```

**Scoring:** sessions wait as "received" until the ML pipeline scores them. It writes a JSON list and loads it with `python manage.py import_results scores.json` (checked as a whole; nothing is saved if one entry is wrong). There are no made-up results.

**School set-up:** a school administrator does this on the dashboard: **Teachers** (add, edit, reset password, switch off), **Classes** (add, edit, choose the teacher, remove when empty) and **Children** (paste a list of names, edit consent and hand, move class, remove with all data). `/school-setup/` (Django admin, superuser only) is just for creating new schools and their first administrator.

**Real or sample data:** an administrator with a school account (staff profile, role *school admin*, like `admin@school.pk` after `seed_demo`) sees their real school. An account without one sees the generated sample school, marked "Sample data", and cannot change anything. A scored *follow up* adds the child to the referral list (first step: meet parents).

**Privacy:** children are stored by display name only; recordings get random file names under `ILM_MEDIA_ROOT`, which is never served; removing a child deletes their sessions and audio files.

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
| `DATABASE_URL` | PostgreSQL in production, e.g. `postgres://ilm:pw@db:5432/ilm` | SQLite |
| `ILM_DB_PATH` | SQLite file path (when no `DATABASE_URL`) | `backend/db.sqlite3` |
| `ILM_MEDIA_ROOT` | Private folder for recordings (back it up; never serve it) | `backend/private_media` |
