# F3 — Test Case Specification (Child writing and reading screens)

| ID | Requirement / characteristic (ISO/IEC 25010) | Technique | Automated in |
| --- | --- | --- | --- |
| F3-TC-01 | Strokes recorded with x, y and rising time (functional suitability) | Use case | `test/features/capture_test.dart` |
| F3-TC-02 | Pressure kept only when the device reports a range; null on budget phones (compatibility) | Equivalence partitioning | `test/features/capture_test.dart` |
| F3-TC-03 | Second finger during a stroke ignored (palm rejection) | Use case | `test/features/capture_test.dart` |
| F3-TC-04 | "Again" clears the prompt | State transition | `test/features/capture_test.dart` |
| F3-TC-05 | Loud-enough reading is kept; meter follows the input level | Use case | `test/features/capture_test.dart` |
| F3-TC-06 | Too-quiet reading rejected; boundary at −45 dBFS (−46 rejected, −45 kept) | Boundary values | `test/features/capture_test.dart` |
| F3-TC-07 | Missing microphone permission reported, no crash (reliability) | Error guessing | `test/features/capture_test.dart` |
| F3-TC-08 | "Again" discards the recording | State transition | `test/features/capture_test.dart` |
| F3-TC-09 | Session payload matches `SessionUpload` in the API contract (flexibility) | Contract check | `test/features/capture_test.dart` |
| F3-TC-10 | Done disabled until the child writes; Again clears; Done advances | Use case | `test/features/journey_test.dart` |
| F3-TC-11 | A too-quiet reading cannot finish the session (safety of results) | Use case | `test/features/journey_test.dart` |
| F3-TC-12 | Writing and reading steps meet tap-target and label guidelines | Accessibility guideline | `test/features/journey_test.dart` |
| F2-TC-19 (updated) | Full session: hand-over → 5 writing prompts → reading → saved offline | Use case | `test/features/journey_test.dart` |

## Manual checks at the gate (need a phone)

| Check | Target | How |
| --- | --- | --- |
| Canvas input latency | < 50 ms, no visible lag | Flutter DevTools → Performance, on the cheapest test phone, while drawing fast |
| Recording quality | 16 kHz mono WAV, voice clearly audible | Record in a quiet corner; play the file back |
| Microphone permission flow | First recording asks for permission; "denied" shows the teacher message | Fresh install on Android |
| Usability (ISO 9241-11) | ≥ 90% of 3–5 teachers/classmates finish a session without help | Moderated session using `docs/testing/usability-kit.md` (F6) |

## Content review

The prompt set (`lib/features/child_session/prompts.dart`) is a first draft: Urdu ب / پ / ت (dot-confusion letters), English b / d (reversal) and one short Urdu passage. It must be reviewed by a teacher and the collaborating clinician before the pilot.

## Added: per-child prompts (feature/varied-prompts)

| ID | Requirement | Technique | Automated in |
| --- | --- | --- | --- |
| F3-TC-13 | A session is 3 Urdu + 2 English letters (each from a different confusion group), then one Urdu and one English passage | Structure check | `test/features/prompt_planner_test.dart` |
| F3-TC-14 | Same child + attempt → same plan (repeatable, auditable) | Determinism | `test/features/prompt_planner_test.dart` |
| F3-TC-15 | Classmates get different plans; passages spread across the bank | Distribution over a class of 30 | `test/features/prompt_planner_test.dart` |
| F3-TC-16 | A rescreen never repeats the child's previous passages | State transition over attempts 0–4 | `test/features/prompt_planner_test.dart` |
| F3-TC-17 | Consecutive children on one phone share no letter or passage | Sequence over a class of 30 | `test/features/prompt_planner_test.dart` |
| F3-TC-18 | Bank integrity: unique ids, right script, 10–25 words per passage | Exhaustive | `test/features/prompt_planner_test.dart` |
| F3-TC-19 | Bank text follows the language rules | Keyword scan | `test/features/prompt_planner_test.dart` |
| F3-TC-20 | In the app, the next child after Noor gets a plan with nothing in common with hers | Use case | `test/features/journey_test.dart` |
