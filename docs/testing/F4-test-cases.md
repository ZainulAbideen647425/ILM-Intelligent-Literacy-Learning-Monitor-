# F4 — Test Case Specification (Result screen, referral actions, Urdu/English)

| ID | Requirement / characteristic (ISO/IEC 25010) | Technique | Automated in |
| --- | --- | --- | --- |
| F4-TC-01 | Results parse from the contract shape; at most 3 observations | Contract check, boundary | `test/features/result_test.dart` |
| F4-TC-02 | Each signal (follow up / watch / all clear) shows its label, its screening note and word-only gauges (safety) | Equivalence partitioning | `test/features/result_test.dart` |
| F4-TC-03 | "Add to referral list" adds once (status *meet parents*) and then shows the state | State transition | `test/features/result_test.dart` |
| F4-TC-04 | "Rescreen later" toggles on and off | State transition | `test/features/result_test.dart` |
| F4-TC-05 | Teacher note saved (trimmed), shown, and cleared when emptied | Equivalence partitioning | `test/features/result_test.dart` |
| F4-TC-06 | Teacher opens a result from the register and adds a referral | Use case | `test/features/journey_test.dart` |
| F4-TC-07 | Children not yet scored have no result to open; no route to results from child mode (safety) | Use case | `test/features/journey_test.dart` |
| F4-TC-08 | Result screen in Urdu: right-to-left, Urdu observations | Use case | `test/features/result_test.dart` |
| F4-TC-09 | Result screen meets tap-target, label and contrast guidelines | Accessibility guideline | `test/features/result_test.dart` |
| F1-TC-05..08 (re-run) | Every new string in both languages; "diagnosis" only in the three screening notes | Exhaustive / keyword scan | `test/core/app_strings_test.dart` |

Clinician review: every result string (screening notes and sample observations) is sent to the collaborating clinician; feedback is logged in the F4 gate report. This review does not block the gate.
