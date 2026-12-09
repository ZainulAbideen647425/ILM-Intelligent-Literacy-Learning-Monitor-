# Deploying the dashboard and API on Render

The school dashboard and the app's API are one Django service (`backend/`),
so they are deployed together. The Flutter app is not deployed: it is
installed on phones as an APK. The server address is built into the APK
(`--dart-define=ILM_SERVER_URL=...`, set in `.github/workflows/ci.yml`,
default `https://ilm-dashboard.onrender.com`), so teachers only sign in.
If the service URL changes, set the GitHub Actions variable
`ILM_SERVER_URL` (Settings → Secrets and variables → Actions → Variables)
and rebuild. A phone can still use another server, or none, from the
sign-in screen's server settings.

## Why Render (and not Vercel, Netlify or InfinityFree)

| Host | Fits ILM? | Why |
| --- | --- | --- |
| **Render** | Yes | Runs Django + gunicorn as a normal web service. Database on Neon (free PostgreSQL). |
| Vercel | Poorly | Serverless functions: no long-running Django process, no local files for uploads, cold starts; Postgres must come from elsewhere. |
| Netlify | No | Static sites and small functions only; cannot run Django. |
| InfinityFree | No | PHP + MySQL shared hosting; no Python. |

## Steps (about 15 minutes)

### 1. Database on Neon (free, does not expire)

1. Sign up at <https://neon.tech> (GitHub or Google sign-in).
2. **Create project**: name `ilm`, Postgres version as offered, region
   **AWS Asia Pacific (Singapore)** (closest to Pakistan).
3. On the project dashboard click **Connect**. Keep the default database,
   tick nothing else, and copy the **connection string**. It looks like
   `postgresql://neondb_owner:...@ep-...ap-southeast-1.aws.neon.tech/neondb?sslmode=require`.
   It contains the database password: paste it only into Render, never into
   the repository or a chat.

### 2. Web service on Render

1. Sign in to <https://render.com> with GitHub.
2. **New → Blueprint**, pick this repository (or **Manual sync** on an
   existing blueprint). Render reads `render.yaml` and creates
   `ilm-dashboard`.
3. Render asks for two values:
   - `DATABASE_URL`: the Neon connection string from step 1.
   - `ILM_DEMO_PASSWORD`: a strong password if you want the demo school
     (`admin@school.pk`, `teacher@school.pk`, Class 3-B with made-up scored
     screenings). Leave empty for a real school.
4. Wait for the first deploy (build runs `collectstatic`, `migrate` on Neon,
   and the demo seed). Open `https://ilm-dashboard.onrender.com` (your name
   may differ) and sign in.
5. Real school: run `python manage.py createsuperuser` on your computer with
   `DATABASE_URL` set to the Neon string, then add the school, staff and
   classes at `/school-setup/`.

## Keep the server next to the database

Every page and app request makes several database queries, and each one
travels between Render and Neon. `render.yaml` puts the service in
**Singapore**, the same place as the Neon database (AWS Asia Pacific,
Singapore) and close to Pakistan. A service first created in another region
(Oregon) is slow: Render cannot move a service, so delete `ilm-dashboard`
(Render → ilm-dashboard → Settings → Delete Web Service) and press
**Manual sync** on the blueprint. It is created again in Singapore; enter the
same `DATABASE_URL` and `ILM_DEMO_PASSWORD`. Data is in Neon, so nothing is
lost, and the address stays `https://ilm-dashboard.onrender.com`.

## Free plan limits (fine for the FYP demo, not for a real pilot)

- The service sleeps after 15 minutes without visits; the next visit takes
  about a minute to wake it.
- The disk is temporary: uploaded recordings are lost on restart or
  redeploy. Sessions are scored as soon as they arrive and their features
  are kept in PostgreSQL, so results survive; the audio does not.
- Neon's free database sleeps when idle too and wakes in about a second;
  it has a storage limit (enough for thousands of sessions without audio).

For the classroom pilot: Starter web service + a persistent disk mounted at
`ILM_MEDIA_ROOT` (or object storage), and a Neon plan sized for the data.

## Environment variables

| Name | Set by | Meaning |
| --- | --- | --- |
| `ILM_SECRET_KEY` | Render (generated) | Django secret key |
| `DATABASE_URL` | You (Neon connection string) | PostgreSQL connection |
| `RENDER_EXTERNAL_HOSTNAME` | Render | Added to allowed hosts and CSRF origins |
| `ILM_DEMO_PASSWORD` | You | Creates the demo school when set |
| `ILM_ALLOWED_HOSTS` | You (optional) | Extra host names, comma-separated (custom domain) |
| `ILM_AUTO_SCORE` | optional | `0` stops scoring on upload |
| `ILM_MODEL_PATH` | optional | Another `model.json` |
