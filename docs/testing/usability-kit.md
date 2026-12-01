# Usability Session Kit (ISO 9241-11 / ISO 9241-210)

Use this kit for the moderated usability sessions at the F3 and F6 gates. It measures usability as ISO 9241-11 defines it: **effectiveness** (did they finish?), **efficiency** (how long did it take?) and **satisfaction** (what did they think?).

## Who and how many

| Product | Participants | Where |
| --- | --- | --- |
| Mobile app | 3–5 primary-school teachers (classmates only if teachers can't be reached; note it in the report) | Quiet room, low-end Android phone with the CI debug APK |
| Web dashboard | 1–2 school administrators or office staff | Laptop, Chrome |

No children take part in these sessions. Use the built-in sample data only.

## Before the session (5 min)

1. Explain: "We are testing the app, not you. Think aloud. You can stop at any time."
2. Get verbal consent to take notes. Don't record faces or voices.
3. Give a **one-minute** briefing at most. The pass mark assumes minimal training.

## Tasks — mobile app

Read each task aloud. Don't help unless the participant is stuck for 2 minutes (that counts as a fail).

| # | Task | Success when | Target time |
| --- | --- | --- | --- |
| M1 | Sign in with `teacher@school.pk` / `classroom1` and create a PIN | Class register is showing | 2 min |
| M2 | Find the children who still need screening | "Not yet" filter selected | 30 s |
| M3 | Start the next child's screening and hand over the phone | Hand-over screen, then the first prompt | 30 s |
| M4 | *(Acting as the child)* Complete all writing prompts and the reading | Back on the register, "saved" message | 5 min |
| M5 | Leave a screening halfway (the child has to go) | Back on the register using the PIN | 1 min |
| M6 | Open Areeba's result and add her to the referral list | Button shows "On the referral list" | 1 min |
| M7 | Switch the app to Urdu and back | Language changed both ways | 30 s |

## Tasks — web dashboard

| # | Task | Success when | Target time |
| --- | --- | --- | --- |
| W1 | Sign in with `admin@school.pk` / `classroom1` | Overview showing | 1 min |
| W2 | Say how many children need follow-up and which grade has the most | Correct answers | 1 min |
| W3 | Find who has waited longest for a next step | Correct child named | 1 min |
| W4 | Change that child's status to "Send referral" | Status saved | 1 min |
| W5 | Download the referral list | PDF opened | 1 min |

## Observation sheet (one per participant)

| Task | Completed? (Y / N / with help) | Time (mm:ss) | Errors / hesitations | Quote or note |
| --- | --- | --- | --- | --- |
| M1 | | | | |
| … | | | | |

Log each problem as a GitHub issue labelled `usability` with a P1–P4 priority.

## Satisfaction: System Usability Scale (SUS)

After the tasks, the participant rates each statement from 1 (strongly disagree) to 5 (strongly agree). SUS was created by John Brooke (1986) and is free to use with attribution. Read the statements in Urdu if that's easier for the participant.

1. I think that I would like to use this system frequently.
2. I found the system unnecessarily complex.
3. I thought the system was easy to use.
4. I think that I would need the support of a technical person to be able to use this system.
5. I found the various functions in this system were well integrated.
6. I thought there was too much inconsistency in this system.
7. I would imagine that most people would learn to use this system very quickly.
8. I found the system very cumbersome to use.
9. I felt very confident using the system.
10. I needed to learn a lot of things before I could get going with this system.

**Scoring:** odd items score (rating − 1); even items score (5 − rating). Add them and multiply by 2.5, giving 0–100.

## Pass marks (from the sprint plan)

| Measure | Pass |
| --- | --- |
| Task completion (effectiveness) | ≥ 90% of tasks completed without help |
| Time on task (efficiency) | Median within the target times above; full child session ≤ 10 min |
| SUS (satisfaction) | Mean ≥ 70 |

Record results in `docs/testing/test-completion-report.md`, section "Usability".
