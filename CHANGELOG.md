# Changelog

All notable changes to ILM. Format: [Keep a Changelog](https://keepachangelog.com/en/1.1.0/); versions follow [SemVer](https://semver.org/).

## [1.0.0-ui] — 2-week frontend sprint (unreleased, pending supervisor sign-off)

### Added
- **F1** Design tokens from Rangeen Direction B (single JSON source → Dart + CSS), Urdu/English with RTL and bundled fonts, Direction B component library, CI (format, analyze, tests, secret scan). Migrated to the standalone `material_ui` package (Flutter 3.47+).
- **F2** Teacher sign-in, 4-digit PIN (salted hash in secure storage, lockout), class register (screen 1), locked child mode, Android project (minSdk 23, backups off), debug APK in CI.
- **F3** Child writing canvas with per-point capture (x, y, time, optional pressure) and reading-aloud recorder (16 kHz mono WAV, too-quiet check) (screen 2); session payload per the API contract.
- **F4** Teacher-only result screen (screen 3) with referral, rescreen and note actions.
- **F5** Django 6.1 school dashboard: tiles, grade bars, next-step cards, referrals, classes, teachers, referral PDF; RBAC; Playwright + axe-core WCAG 2.2 AA tests in Chromium and Firefox.
- **F6** Nightly regression run, usability kit (ISO 9241-11, SUS), acceptance checklist, test completion report (ISO/IEC/IEEE 29119-3, ISO/IEC 25010:2023 evidence).

- **Jugnu mascot and splash:** ILM's own mascot (جگنو, a lavender firefly) drawn in code with five poses; animated splash after a plain aubergine Android launch window; Jugnu on sign-in and the hand-over screen; a one-shot "Shabash! All done!" celebration after the last task (no score, honours reduce-motion). New decor tokens `lavender`, `lavenderDeep`, `glow`. See ADR 0003 and `docs/content/mascot.md`.

- **Jugnu sign up and log in:** signed-out teachers now start on a welcome screen (circles, "Let's light up some reading!", Sign up / Log in, Jugnu peeking from the bottom). New sign-up screen (lavender, Jugnu's big eyes, name/email/password, school login and SMS code marked "coming soon") and a redesigned log-in screen (lavender arch, Jugnu waving, forgot-password help). Both continue to PIN set-up. Demo accounts only until the Django auth API is connected.

- **Jugnu everywhere + teacher name:** the teacher's name is saved on the phone (sign-up name, or a readable name from the email) and shown on the PIN screens ("Salaam, Saima!"), the register header, Jugnu's tip ("Saima, 3 children left. Start with Noor?"), the hand-over ("Saima is right here with you.") and the log-in screen ("Welcome back, Saima!" with "Not you?"). Jugnu covers its eyes while a PIN is typed (antenna fills per digit), tilts its head on a wrong PIN and naps during lockout; the register Jugnu glows with class progress and bounces when tapped (14 August badge); the saved-offline count opens a sleeping-Jugnu sheet; a practice circle comes before the real tasks; progress beads are glowing fireflies; Jugnu peeks in halfway with a thumbs-up; "Story time! Shhh…" comes before the first reading; Jugnu cups its ear when the microphone is off; the class-done card cheers the teacher.
- **Splash D:** Jugnu springs out of an open book on cream, sparks float up, "ILM · علم" rises; Android launch window is now cream to match.

- **Notify parent (app + dashboard):** for children on the referral list, a teacher (app, result screen) or admin (dashboard, referrals) can invite the parent to talk. The message is an invitation only (no results or labels), in Urdu or English, editable, and opens in WhatsApp (`wa.me`) or the email app for a person to send. Needs the consent tick; Pakistani mobile numbers are checked. Contacts are kept encrypted on the phone (session on the dashboard until the database lands); "Parent notified on … via …" is recorded and shown. Same wording on both, tested against one shared sentence (`docs/content/parent-message.md`). New package: `url_launcher`.

- **Teachers add their own classes and students:** "Change class" in the register opens *My classes* (own classes + the sample class) and **Add a class** (grade 1–5, section A–F, Urdu/English medium; duplicates refused). New classes open on an empty state with **Add a student**. *Students* lets the teacher add one student (name, optional roll number, writing hand, parent consent, child agreement) or many at once (one name per line), edit, or remove; and remove the class. A child can be screened only with both consent ticks. Everything is saved encrypted on the phone (`Roster`, `RosterAwareRepository`) until it syncs; only names and roll numbers are kept. Each class keeps its own register state, so switching classes never drops sessions waiting to sync.

- **Screening battery v2 (from the dyslexia research brief):** the child session is now 13 steps in five tasks. **Dictation** replaces letter copying: the teacher holds "Hold to see the word" and says it, and the child writes 2 Urdu words, 1 Urdu made-up word, 2 English words and 1 English made-up word. New spoken tasks: **letter sounds** (6 Urdu, then 6 English letters), **rapid naming** (20 coloured circles), **word lists** (5 real then 5 made-up words, Urdu then English), then the two **passages**. The result screen shows the writing gauge as **Spelling** and a separate **Handwriting note** (`handwriting_note`) when handwriting is hard to read but spelling is fine, so a messy writer is not flagged for reading. Jugnu's halfway cheer now plays at the first spoken task. Contract and `docs/content/prompt-bank.md` updated; all new items need teacher and clinician review.

- **Battery checks (research gaps 1–4):** two new spoken tasks after dictation: **Sound games** (phonological awareness: first sound, rhyme, take a part away, blend, last sound; answers stored for scoring, never shown) and **Repeat after me** (non-word repetition, 5 made-up words of growing length, hidden until the teacher holds the button), each in Urdu then English; the session is now 17 steps. A six-question **teacher checklist** (eyesight, hearing, missed school, new language, understanding speech, family history) opens once per child before the first screening and is editable from the result; it adds "Keep in mind" cautions and travels with the session (`teacher_checklist`), never changing the signal. The result shows **since the last screening** (levels before → now) with advice: first screening → screen again after 6–8 weeks; still showing → referral suggested; improving → keep teaching. Contract: `Result.previous`, `SessionUpload.teacher_checklist`.

- **The phone does the talking:** dictation words, sound-game questions and repeat-after-me words are spoken by the phone (text-to-speech, `flutter_tts`), not the teacher. Sound games and repeat after me run one item at a time: the phone speaks with the microphone off, then records only the child's answer (one file per item, `item` in the upload), with Next, Hear again and an 8-second auto-advance. Voices never mix and the teacher no longer reads aloud. Teacher fallback: hold to see the item if the phone has no voice.

- **Pilot readiness:**
  - **Room check** before every sitting: the phone listens for 3 s and says "Quiet enough" or "Too noisy, move or use a headset"; the level is saved with the session (`room_noise_db`).
  - **Phone check** (Tools): test the English and Urdu voices (with help to install a missing Urdu voice) and the microphone/headset.
  - **Pause and continue later**: after the teacher PIN, choose Pause (finished steps kept; "Continue with Noor" resumes from the same step, no practice) or Stop without saving.
  - **Recorded voices**: the app plays `assets/audio/<id>.mp3` when present (`audioplayers`) and falls back to the phone's voice. The 68 files to record are listed in `docs/content/voice-recordings.md`.
  - **Stretch break** before the letter sounds: Jugnu, a 20-second ring, "I'm ready!".
  - **Class overview** (Tools): screened, waiting, paused, not yet, needs consent, follow up, watch, rescreen planned.
  - **Saved and uploads** (Tools): sessions kept on the phone, with recordings and room level.
  - **Grade-based length**: Grade 1 writes 4 words and reads no passages (13 steps); Grades 2–5 get all 17. Classes carry `grade`.
  - **Parent consent on the phone**: plain-language form in Urdu or English, read aloud on request, parent name and relation, agree tick; stored with the student and ticks parent consent.
  - **1-minute tour**: four Jugnu pages, offered by a banner on the register until opened or closed, and always in Tools.

- **Backend API v1 (`backend/api`, Django REST Framework):** database models (schools, staff with roles, classes, children with consent, screening sessions, recordings, results, referrals); token login; teachers see only their own classes, administrators their school, nobody another school; class and child management; multipart session upload (consent required, WAV checks, retry-safe `client_id`, private random file names); results with `previous` (204 while waiting); referrals for administrators; `import_results` command for the ML pipeline; PostgreSQL via `DATABASE_URL`; Django admin at `/school-setup/`; 15 API tests.

- **Dashboard on real data + school set-up:** administrators with a school account now see their real school (overview, referrals with saved status changes, PDF, classes, teachers) instead of sample data. New set-up pages: **Teachers** (add with password, edit, reset password, switch off and sign out of the app), **Classes** (add, edit, change teacher, remove when empty), **Children** (new tab: paste a list of names, edit consent/hand, move class, remove with all screening data, confirm tick). A scored follow-up joins the referral list automatically. Django admin can no longer add or edit results. 10 new tests and axe checks for every set-up page.

- **App ↔ school server:** a *School server* setting on the sign-in screen (a laptop on the school Wi-Fi such as `192.168.1.5:8000`, or an `https://` server; plain http only on private networks). With a server: real sign-in (token in encrypted storage), classes and children from the server (adding or editing them in the app saves to the server), sessions upload automatically with retries (same `client_id`), "Upload now" and reasons for refused sessions on *Saved and uploads*, results from the server, and the register still opens without Wi-Fi from the last copy. The same teacher can sign in offline on the phone they last used. Without a server the app works as before (demo).
- **Nothing lost when the app closes:** finished and paused sessions, and their recordings, are kept in the app's private storage until the server has them.
- **App icon:** Jugnu (`tools/gen_icon.py`).
- Backend: writing hand "not sure yet"; any host allowed in local testing (`ILM_DEBUG=1`) so phones can reach a laptop.

### Changed
- **Per-child screening content:** a prompt bank (10 Urdu and 5 English letter groups, 8 Urdu and 8 English passages). Each child gets 3 Urdu + 2 English letters and **one Urdu and one English passage**, different from classmates, from their previous screening, and from the child before them on the same phone. Payload now carries `readings[]`; `Child.sessions_count` added to the contract. Content listed for review in `docs/content/prompt-bank.md`.
- Small "Watch" text uses `marigoldText` (#8A5A00, 5.4:1) because the design's marigold is 2.1:1 on cream (WCAG AA fix).

### Known gaps
- Prompt audio not recorded yet; offline upload queue not yet persisted; dashboard on sample data. See `docs/testing/test-completion-report.md` §6.
