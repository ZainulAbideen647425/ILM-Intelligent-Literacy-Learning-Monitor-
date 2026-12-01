# Acceptance Checklist — Supervisor Walkthrough (F6)

The supervisor walks through every Direction B screen with the team, using the debug APK on a phone and the dashboard in a browser. Tick each line or note what failed.

**Date:** ____________ · **Supervisor:** Ma'am Zobia Zafar · **Team present:** ____________

## Mobile app (Direction B, screens 1–3)

- [ ] Sign-in screen in English and Urdu; validation messages make sense
- [ ] PIN set-up (enter + confirm) and unlock; lockout after 5 wrong tries
- [ ] **Screen 1, class register:** class name in English and Urdu, progress ring, saved-offline count, filters with counts, child tiles (follow up / next up / needs consent / waiting for result), "Start with <child>"
- [ ] Children without consent cannot be started
- [ ] **Screen 2, child writing:** hand-over screen, letter prompt, patterned frame around a plain white canvas, Again / Done, beads, no score anywhere
- [ ] Reading step: record, level meter, too-quiet message, re-record
- [ ] Back button and gestures cannot leave child mode; teacher exit needs the PIN
- [ ] **Screen 3, result (teacher only):** medallion, signal word, screening note, writing and reading gauges in words, observations, next-step buttons
- [ ] No screen uses "dyslexic", "weak" or a diagnosis; no number is shown to a child
- [ ] Whole app in Urdu (right-to-left, Nastaliq) and English

## Web dashboard (Direction B, admin page)

- [ ] Sign-in; a teacher account is refused
- [ ] Colour tiles: follow up, screened of total, getting specialist help
- [ ] Stacked bar per grade with legend
- [ ] "Who needs a next step" cards with their statuses
- [ ] Referral status change saved
- [ ] One-click referral list PDF: only the right children, with the disclaimer
- [ ] Classes and Teachers pages
- [ ] Usable with the keyboard alone

## Evidence reviewed

- [ ] CI green on the final commit (mobile, web, E2E + axe, APK, secret scan)
- [ ] Gate reports F1–F5 and the test completion report
- [ ] Usability results (see `usability-kit.md`)

## Decision

- [ ] **Accepted** — frontend sprint complete
- [ ] **Accepted with conditions:** ________________________________
- [ ] **Not accepted:** ________________________________

Signature: ____________________
