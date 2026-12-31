# Bullet patterns (`Barrage`)

Hundreds of bullets that are NOT entities. Each pattern is a formula: where every bullet is comes from a few numbers (which pattern, when it started, from where, its seed). First used by the
[Contraption's duel](armatoste.md#the-fight-part-2-the-duel) (0.6.85); any boss can use it.

| File | What |
|---|---|
| `src/world/systems/Barrage.lua` | the patterns, their numbers (`Barrage.T`), the clock, hits, network and drawing |
| `tools/tests/lib/bullet_path.lua` | "is there a way through?" with the real flight |

## Rules

- **Faint = harmless.** A bullet is born faint and hurts nobody for its first 2 tiles (`SAFE`; in the curtain and the cross, until it starts to move). Cut short (`Barrage.cut`), all fade in 0.3 s and stop hurting at once.
- The owner asks with the box it wants: the duel uses the player's small INNER box, so a bullet that brushes you does nothing.
- A bullet that touches somebody breaks (`gone`): with the racket (rising) or the shield too. Nothing is sent back to the owner, and the player's burst passes through.
- A pattern never depends on where the players are, except where the cross is aimed.
- How many bullets: the difficulty modifier `bossOrbs` ([difficulty](../gameplay/difficulty.md)): 0.75 / 1 / 1.25 / 1.25 / 1.4. Arms and rings are multiplied by it; the rows of the curtain and the openings of the cross are one more above 1 and one less below 1 (`Barrage.times`), and the curtain's holes are wider below 1.
- They fly at an even speed whatever their owner does meanwhile (`Difficulty.even`: a boss runs slower in its warnings, faster at rest).

| Pattern | Rule |
|---|---|
| `spiral` | 6 arms turning at 0.5 rad/s, 165 px/s; two bullets in eight are missing: you can cross there |
| `curtain` | rows from wall to wall every 1.05 s, falling at 185 px/s; two holes per row, half an arena apart, that move 1-2 columns each row |
| `cross` | dropped along a line; 0.45 s later they open to both sides in groups of three; `n` = 2: again, the other way round |
| `storm` | 7 s: a ring, arms, three rings, arms the other way and another ring, all at the same slow speed |

## Data and network

The owner has `orbT`, ONE clock for all its patterns, and `orbs`, a list of up to 3. The clock is a plain field on purpose: `systems/Seen` turns it back to judge each hit with what that player saw. `Barrage.pack` / `Barrage.apply`
put in `netPackExtra` the clock, and per pattern 10 numbers and the ids of its broken bullets. The client works out the same bullets, also between two snapshots.

## How to extend

Add a function to `P` in `Barrage.lua` (`life`, `fill` with `put(id, x, y, live)`), its numbers to `T` and its name at the END of `Barrage.KINDS` (the number travels). In the owner: `Barrage.reset` in `initBoss`,
`Barrage.start`, `Barrage.step` every step, `Barrage.hit` through `Seen.by`, `Barrage.draw` in `renderOverlay`. Then add it to the case `camino`: a pattern without a proven way through is not finished.

## Tests

- `armatoste_rules CASE=camino` (`KIND=storm SEEDS=24`): backwards search with the real flight (gravity, flap, sideways speed) and a body 1.5 times the player's. In the four patterns, five difficulties and 24 seeds, the end is reached from anywhere
  in the arena; at the tightest moment of the storm 40 % of the places are still alive in Normal, 29 % in Xtra. It proves each pattern alone: its owner must not add attacks on top (the duel only adds the bomb). With five times the bullets it says no.
- `CASE=balas`: faint, inner box, breaking, racket, shield, cut, the client's bullets, what each player saw.
- `run.sh perf SCENES=tormenta`: 162 bullets, 0.39 ms of drawing and 0.19 ms of update per frame on the Mac, 30 draw calls. Not measured on a Switch or a phone.

## Decisions

- The bullets are drawn over everything (`renderOverlay`) and in a colour nothing else in the fight has: a hit must always be seen coming.
- Being faint near him made a safe place at his side: the duel blows a wind there while he spins (found by the negative check of `camino`).
