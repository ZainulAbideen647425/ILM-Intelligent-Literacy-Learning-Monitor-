# F4 Gate Report — Result screen, referral actions, Urdu/English

**Phase:** F4 (Days 8–9) · **Branch:** `phase/f4-results` · **Result:** ✅ Automated gate passed · mobile frontend feature-complete

## Exit criteria

| Criterion | Evidence | Status |
| --- | --- | --- |
| Result screen (teacher only) for every signal | F4-TC-02, F4-TC-06; only reachable from the register behind the PIN (F4-TC-07) | ✅ |
| Next steps: referral list, rescreen, note | F4-TC-03..05 | ✅ |
| No "dyslexic"/"weak"; "diagnosis" only in screening notes | F1-TC-08 re-run over all new strings | ✅ |
| Every string in Urdu and English; RTL correct | F1-TC-05..07, F4-TC-08 | ✅ |
| Signal readable without colour (shape + word) | Medallion + signal label; F1-TC-12 | ✅ |
| Full mobile E2E suite green | 115/115 | ✅ |
| Result wording reviewed by the clinician | Sent for review (does not block the gate) | ⏳ |

## Test results (CI, Flutter 3.50.1 stable)

**115/115** tests pass. Line coverage **95.7%** (1607/1680). `flutter analyze --fatal-infos`: 0 issues. Debug APK builds.

## Defects found and fixed during the gate

| ID | Found by | Description | Fix |
| --- | --- | --- | --- |
| F4-D1 | Analyzer | In-memory repository missed `getResult` after a formatter reflow | Implemented `getResult` with results |
| F4-D2 | F4-TC-02 | Test looked for the label *inside* its own keyed `Text` | Read the keyed `Text` directly |

## Mobile scope frozen

With F4 the mobile frontend matches all three Direction B screens. From F5 on, mobile changes are bug fixes only. Tag after merge: `mobile-v0.9.0`.
