# Rhythm duel: a new input and judgement engine (design, 2026-12-22)

**Status: built (0.6.14), not played by the user yet.** Plan: [rhythm-input-engine-plan](rhythm-input-engine-plan.md). The system today: [groovecrab § the rhythm duel](../bosses/groovecrab.md#the-rhythm-duel-the-users-idea-2026-11-01), `src/ui/RhythmDuel.lua`.

## Why

The user: the duel is "incredibly uncomfortable and incredibly hard" without a semi-professional mechanical keyboard. The
goal is that it plays well on a laptop keyboard, a phone, a gamepad and the Switch, modelled on Friday Night Funkin'
([FunkinCrew/Funkin](https://github.com/FunkinCrew/Funkin)), with full credit.

## Found in our code (by reading it, not reproduced yet)

1. A lane with several keys counts as one button (baton): with one held, another gives no press.
2. WASD: `d` is bound to **left** (`input.lua`).
3. The "swap A / B" option also swaps down and right in the duel.
4. Input is polled once per frame: a tap shorter than a frame is lost, and presses are judged late.
5. Touch zones are screen quarters, the arrows are in the middle of the screen.

## Approaches

| | What | Trade-off | |
|---|---|---|---|
| A | Fix 1–5 only | small; timing as strict as now | |
| **B** | **Funkin's model, written in Lua** | all of A plus forgiving timing; touch layout changes | **picked by the user** |
| C | Literal port | Haxe / Flixel, and needs OS key timestamps LÖVE does not give | |

## Design

**Input.** The duel stops using `Input.pressed`. It takes the events themselves (`love.keypressed`, `gamepadpressed`,
`gamepadaxis`, `touchpressed`) into its own queue: one press per key, button or finger, whatever else is held.
- Keyboard: arrows and WASD (Funkin's defaults). *Claude's call:* **DFJK is dropped**, its `d` clashes with WASD.
- Gamepad: d-pad, face buttons by position (never swapped by "A / B"), left stick with hysteresis.
- Timing: a press is judged half a frame before the clock of the frame that reads it (LÖVE has no event timestamps).

**Judgement.** ±160 ms on **every** difficulty. A press takes the oldest unjudged note of its lane inside the window.

| Rating (screen text ES / EN) | Error | Counts as |
|---|---|---|
| ¡PERFECTO! / SICK! | ≤ 45 ms | 1 |
| BIEN / GOOD | ≤ 90 ms | 1 |
| MAL / BAD | ≤ 135 ms | 0.5 (1 on Easy and Normal: the user, 0.6.15) |
| FATAL / AWFUL | ≤ 160 ms | 0.25 |

- *Claude's call:* "accuracy" is the sum of those values over the notes. `failAt` and `koAt` do not change, so the hard
  difficulties still ask for precision (Xtra: 92 % = almost everything within 90 ms), but a slightly late press is no
  longer a lost note.
- The meter moves `value × gain − (1 − value) × loss` per note, so the break-even stays at `failAt`.
- *Claude's call:* **a stray press now costs half a miss**, only while some note is inside the window (free in rests).
  Today it is free; with a ±160 ms window, mashing all four lanes would win.

**Touch.** *Claude's call:* on touch devices the four arrows spread so each sits in its own quarter of the screen, and
the whole height of the quarter taps it (Funkin's "Four Lanes"). The dancers stay behind them. PC and Switch keep
today's layout. The level's on-screen controls are hidden during the duel; pause stays.

**Delay calibration.** A screen reached from Settings → Audio, next to the delay number: a steady click (a real sound
file with its generator), the player taps along, about 16 taps, the typical error is saved as the delay (±300 ms). If
the taps are too uneven it asks to repeat. The number can still be set by hand.

**Credits.** A line in the credits film and in the header of `RhythmDuel.lua`: timing windows and judgement based on
Friday Night Funkin' © The Funkin' Crew Inc., Apache License 2.0, with the license text shipped in the game. Only their
rules and numbers: none of their art, music, charts or name in our UI.

## Goals, non-goals, anti-goals

- **Goal:** every press registers, and a player on a laptop or phone can pass Normal.
- **Non-goals:** new charts, hold notes, combo or score counter, changing the boss's rewards, keyboard ghosting (hardware).
- **Anti-goal:** the duel becoming winnable by mashing.

## Constraints

- Same in single player and online. The result message (`rhythm_result`: bar, accuracy, failed) keeps its shape: no
  `Protocol.VERSION` change.
- `love.graphics` only in draw; texts in `assets/lang/translations.csv`.
- Tests: extend `rhythm_duel` (two keys on one lane, tap inside one frame, mashing fails, the four ratings, swap A / B,
  calibration maths) and report its new simulated-player table; then `run.sh all`.
- Cannot be judged without a person: the feel, on real keyboard, phone, gamepad and Switch.

## Left to the builder

Module split, the exact calibration layout, where the credit line sits in the film.
