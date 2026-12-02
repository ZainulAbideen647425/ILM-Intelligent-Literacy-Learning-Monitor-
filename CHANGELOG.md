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

### Changed
- **Per-child screening content:** a prompt bank (10 Urdu and 5 English letter groups, 8 Urdu and 8 English passages). Each child gets 3 Urdu + 2 English letters and **one Urdu and one English passage**, different from classmates, from their previous screening, and from the child before them on the same phone. Payload now carries `readings[]`; `Child.sessions_count` added to the contract. Content listed for review in `docs/content/prompt-bank.md`.
- Small "Watch" text uses `marigoldText` (#8A5A00, 5.4:1) because the design's marigold is 2.1:1 on cream (WCAG AA fix).

### Known gaps
- Prompt audio not recorded yet; offline upload queue not yet persisted; dashboard on sample data. See `docs/testing/test-completion-report.md` §6.
