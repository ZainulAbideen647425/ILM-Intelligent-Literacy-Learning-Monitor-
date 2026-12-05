# ADR 0003 — Jugnu mascot and the animated splash

**Status:** Accepted · **Date:** 2026-12-02

## Context
Teachers liked a playful mascot style (big eyes, soft shapes, a celebration after a lesson). Children in Grades 1–5 respond to a friendly guide, but a screening tool must never judge a child or distract from the writing and reading tasks. The app runs on low-end Android phones, offline.

## Decision
- **Jugnu (جگنو, "firefly")** is ILM's own mascot: a lavender buddy with a cream face window and a marigold antenna that glows. It was chosen over a book character (stiff expressions) and a yellow "laddoo" blob (weak contrast on cream; food reads as a reward).
- Drawn in code (`JugnuPainter`, a `CustomPainter`) with five poses: idle, wave, curious, cheer, sleep. No image files, no new packages, sharp at any size.
- Two decor-only colour tokens added: `lavender` (#D9CCF0), `lavenderDeep` (#9A80D8), plus `glow` (#FFD27A) for the antenna. They are never used for text.
- **Where Jugnu appears:** splash, welcome/sign-up/log-in, PIN, register header and tip, offline sheet, hand-over, practice, halfway cheer, quiet reminder, microphone-off, the "all done" celebration. **Never** on the writing canvas, the reading text, result screens or the web dashboard.
- **Splash (option D, chosen 2026-12-02):** Android shows a plain cream window (`launch_background.xml`, Android 12 `windowSplashScreenBackground`), then Flutter plays a 2 s animation: Jugnu springs out of an open book, sparks float up, "ILM · علم" rises.
- **Celebration:** after the last reading step, a 2.6 s one-shot animation (band, Jugnu cheering, confetti, praise, Continue). The same praise for every child: no score, no "perfect", no ranking. Back on this screen saves, like Continue.
- Every animation is one-shot (never loops forever) and is drawn in its final state when the phone's reduce-motion setting is on.

## Consequences
- Tests check every pose paints, the splash hands over to sign-in (also with reduce-motion), the celebration meets tap-target, label and text-contrast guidelines, and that no score words appear.
- A launcher icon with Jugnu still needs exporting to PNG for `mipmap-*` (follow-up).
