# Test Completion Report — 2-Week Frontend Sprint

Follows ISO/IEC/IEEE 29119-3 (test completion report). Covers phases F1–F6 of the ILM frontend: the Flutter teacher/child app and the Django admin dashboard, on sample data.

**Status:** All automated gates passed. **Open before sign-off:** manual device checks, usability sessions, clinician wording review, supervisor walkthrough (`acceptance-checklist.md`).

## 1. Summary

| Product | Automated tests | Result | Coverage | Static analysis |
| --- | --- | --- | --- | --- |
| Mobile app (Flutter 3.50.1) | 115 unit, widget, accessibility-guideline and journey tests | ✅ 115/115 | 95.7% lines | `flutter analyze --fatal-infos`: 0 issues |
| Web dashboard (Django 6.1.3) | 26 unit/integration + 22 browser E2E (11 × Chromium and Firefox) | ✅ 48/48 | — | ruff clean; `check --deploy` passes |
| Shared | Design-token drift check, secret scan (gitleaks), debug APK build | ✅ | — | — |

Every push runs the full suite, and a nightly run catches breakage from new framework or package releases (regression).

## 2. Results by phase

| Phase | Scope | Tests at gate | Defects found and fixed | Gate report |
| --- | --- | --- | --- | --- |
| F1 | Setup, tokens, components, CI | 51 | Marigold text contrast (design fix) | [F1](F1-gate-report.md) |
| F2 | Sign-in, PIN, register, child-mode lock | 91 | 3 (tile overflow, header overflow, test data loading) | [F2](F2-gate-report.md) |
| F3 | Writing canvas, reading recorder | 104 | 1 (reading step stalled on Stop) | [F3](F3-gate-report.md) |
| F4 | Result screen, referral actions | 115 | 2 (missing repository method, test lookup) | [F4](F4-gate-report.md) |
| F5 | Admin web dashboard | 115 + 48 | 0 | [F5](F5-gate-report.md) |
| F6 | Regression, usability kit, acceptance | 115 + 48 | 0 | this report |

All defects were found by the automated tests before merge. None are open.

## 3. ISO/IEC 25010:2023 product quality — evidence

| Characteristic | Evidence | Status |
| --- | --- | --- |
| Functional suitability | All three Direction B mobile screens and the admin page work on contract-shaped mock data (journeys F2-TC-14..20, F3-TC-10..11, F4-TC-06..07, F5-E2E-01..02) | ✅ |
| Performance efficiency | Dashboard < 2 s for 1,000 children, server and browser (F5-TC-14, F5-E2E-06); canvas repaints in isolation | ✅ automated · ⏳ canvas < 50 ms and cold start < 3 s on a real phone |
| Compatibility | Android 6.0+ (minSdk 23); budget phones without pen pressure (F3-TC-02); Chromium + Firefox; 1366 / 768 px (F5-E2E-07) | ✅ |
| Interaction capability | WCAG 2.2 AA: 0 axe violations on every web page; tap-target, label and text-contrast guidelines on every mobile screen; keyboard-only web; full Urdu RTL | ✅ automated · ⏳ usability sessions, TalkBack/NVDA |
| Reliability | Offline sessions; microphone permission denied handled (F3-TC-07); nightly regression | ✅ |
| Security | PIN salted-hash in secure storage with lockout (F2-TC-01..07); RBAC (F5-TC-01..02); CSRF (F5-TC-09); security headers (F5-TC-12); secrets from environment; Android backups off; gitleaks | ✅ |
| Maintainability | One token source with drift check; lint/format enforced; 95.7% mobile coverage; ADRs 0001–0002 | ✅ |
| Flexibility | UI depends on repository interfaces; mock data and payloads follow `docs/api-contract.yaml` (F1-TC-09, F3-TC-09, F4-TC-01) | ✅ |
| Safety | No "dyslexic"/"weak" labels and "diagnosis" only in screening notes (F1-TC-08, F5-TC-13); no numbers shown to children; results teacher-only; disclaimer on result screen and PDF | ✅ |

## 4. Usability (ISO 9241-11) — to be filled after the sessions

| Product | Participants | Task completion | Median time, full child session | Mean SUS |
| --- | --- | --- | --- | --- |
| Mobile app | | % | min | |
| Web dashboard | | % | — | |

Pass marks: ≥ 90% completion, child session ≤ 10 min, SUS ≥ 70. Kit: [usability-kit.md](usability-kit.md).

## 5. Manual checks outstanding

| Check | How | Owner |
| --- | --- | --- |
| TalkBack pass on all mobile screens | Phone with the CI APK | Mobile & QA Lead |
| Font scale 200% | Phone settings | Mobile & QA Lead |
| Canvas latency < 50 ms, cold start < 3 s | Flutter DevTools on the cheapest phone | Mobile & QA Lead |
| Recording quality (16 kHz mono, audible) | Record and play back | Project & ML Lead |
| NVDA spot check on Overview and Referrals | Windows laptop | Backend & Web Lead |
| Design Review 4 with a school administrator | Dashboard walkthrough | Backend & Web Lead |
| Clinician review of result wording and prompts | Email | Project & ML Lead |

## 6. Known gaps and residual risks

| Item | Impact | Plan |
| --- | --- | --- |
| Prompt audio not recorded yet (audio button hidden) | Children who can't read the prompt rely on the teacher | Record Urdu/English prompts; add playback |
| Offline upload queue held in memory (WAV files are on disk) | Queue lost if the app is killed before sync | Persist the queue in encrypted storage with backend sync |
| Dashboard data is sample data; status changes kept per session | Not for real use yet | Replace `services.demo_school()` with database queries in the backend phase |
| Dashboard English-first (Urdu class names only) | Urdu-only administrators | Backlog: Urdu dashboard |
| HSTS subdomains / preload off | Minor, until hosting is chosen | Turn on with the school's domain |
| Prompt content is a first draft | Screening validity | Teacher + clinician review before the pilot |

## 7. Release

After the supervisor accepts, merge PRs #1 → #6 in order, then tag `main`:

```bash
git checkout main && git pull
git tag -a mobile-v1.0.0-ui -m "ILM mobile frontend: sprint complete"
git tag -a web-v1.0.0-ui -m "ILM web dashboard: sprint complete"
git push origin --tags
```

## 8. Sign-off

| Role | Name | Decision | Date |
| --- | --- | --- | --- |
| Supervisor | Ma'am Zobia Zafar | | |
| Project & ML Lead | Zain ul Abideen | | |
| Backend & Web Lead | | | |
| Mobile & QA Lead | | | |
