# Deploying the dashboard and API on Render

The school dashboard and the app's API are one Django service (`backend/`),
so they are deployed together. The Flutter app is not deployed: it is
installed on phones as an APK and connects to this server
(Sign in → server settings → `https://<your-service>.onrender.com`).

## Why Render (and not Vercel, Netlify or InfinityFree)

| Host | Fits ILM? | Why |
| --- | --- | --- |
| **Render** | Yes | Runs Django + gunicorn as a normal web service and has managed PostgreSQL. |
| Vercel | Poorly | Serverless functions: no long-running Django process, no local files for uploads, cold starts; Postgres must come from elsewhere. |
| Netlify | No | Static sites and small functions only; cannot run Django. |
| InfinityFree | No | PHP + MySQL shared hosting; no Python. |

## Steps (about 10 minutes)

1. Sign in to <https://render.com> with GitHub.
2. **New → Blueprint**, pick this repository. Render reads `render.yaml` and
   creates `ilm-dashboard` (web service) and `ilm-db` (PostgreSQL).
3. When asked for `ILM_DEMO_PASSWORD`, type a strong password if you want the
   demo school (`admin@school.pk`, `teacher@school.pk`, Class 3-B with
   made-up scored screenings). Leave it empty for a real school.
4. Wait for the first deploy (build runs `collectstatic`, `migrate`, and the
   demo seed). Open `https://ilm-dashboard.onrender.com` (your name may differ).
5. Real school: open the Render **Shell** (paid) or run locally against the
   Render database URL: `python manage.py createsuperuser`, then add the
   school, staff and classes at `/school-setup/`.

## Free plan limits (fine for the FYP demo, not for a real pilot)

- The service sleeps after 15 minutes without visits; the next visit takes
  about a minute to wake it.
- The disk is temporary: uploaded recordings are lost on restart or
  redeploy. Sessions are scored as soon as they arrive and their features
  are kept in PostgreSQL, so results survive; the audio does not.
- Free PostgreSQL expires 30 days after it is created. Export first
  (`pg_dump`) or move to a paid database before then.

For the classroom pilot: Starter web service + a persistent disk mounted at
`ILM_MEDIA_ROOT` (or object storage), and a paid PostgreSQL.

## Environment variables

| Name | Set by | Meaning |
| --- | --- | --- |
| `ILM_SECRET_KEY` | Render (generated) | Django secret key |
| `DATABASE_URL` | Render (from `ilm-db`) | PostgreSQL connection |
| `RENDER_EXTERNAL_HOSTNAME` | Render | Added to allowed hosts and CSRF origins |
| `ILM_DEMO_PASSWORD` | You | Creates the demo school when set |
| `ILM_ALLOWED_HOSTS` | You (optional) | Extra host names, comma-separated (custom domain) |
| `ILM_AUTO_SCORE` | optional | `0` stops scoring on upload |
| `ILM_MODEL_PATH` | optional | Another `model.json` |
