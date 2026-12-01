# F3 Gate Report — Child writing and reading screens

**Phase:** F3 (Days 5–7) · **Branch:** `phase/f3-capture` · **Result:** ✅ Automated gate passed; device checks pending

## Exit criteria

| Criterion | Evidence | Status |
| --- | --- | --- |
| Both exercises work end to end offline | F2-TC-19 (full session → saved offline), F3-TC-10..11 | ✅ |
| Strokes and audio recorded in the agreed format | F3-TC-01..03, F3-TC-09 (payload = `SessionUpload` in the API contract) | ✅ |
| Too-quiet recordings rejected (proposal risk: classroom noise) | F3-TC-06 boundary −45 dBFS, F3-TC-11 in the UI | ✅ |
| No score or number shown to the child | Beads only; covered by F1-TC-21 and the session journeys | ✅ |
| Canvas latency < 50 ms on the cheapest phone | Needs a physical device + DevTools | ⏳ |
| Usability: ≥ 90% of 3–5 testers finish a session unaided | Needs testers (kit in F6) | ⏳ |

## Test results (CI, Flutter 3.50.1 stable)

**104/104** tests pass. Line coverage **95.2%** (1434/1507). `flutter analyze --fatal-infos`: 0 issues. Debug APK builds.

## Defects found and fixed during the gate

| ID | Found by | Description | Fix |
| --- | --- | --- | --- |
| F3-D1 | Journey tests (F2-TC-19, F3-TC-11) | Reading step stayed on "Listening…" after Stop: awaiting the level-stream cancel can stall | Cancel without awaiting |

## Known gaps (tracked, not blocking)

- **Prompt audio:** the design shows an audio button on the letter prompt. No recorded prompt audio exists yet, so the button is not shown. The team should record each prompt (Urdu and English) and add playback in F6 or the backend phase.
- **Offline queue persistence:** finished sessions are queued in memory with their WAV files on disk. Writing the queue to encrypted storage lands with backend sync.
- **Prompt content** is a first draft and needs teacher and clinician review before the pilot.
