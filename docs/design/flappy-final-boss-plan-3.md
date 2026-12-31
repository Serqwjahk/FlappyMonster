# The Flappy finale, release 3: the duel (plan)

Plan of the third and last release of [the reworked finale](flappy-final-boss-rework.md) (§ Part 2, approved). Built in one go; one independent review at the end; then 0.6.85.

| Step | What | Where | Proof |
|---|---|---|---|
| 1 | **Barrage**: hundreds of bullets worked out from a few numbers (pattern, start, origin, seed), the same in one player, server and client. Faint = harmless; inner box; a bullet that touches somebody breaks | `src/world/systems/Barrage.lua`, `orb-Sheet` | `armatoste_rules CASE=camino`: with the real flight, a path 1.5 bodies wide in every pattern × 5 difficulties × several seeds |
| 2 | He flies all over the arena; rests 0.5 / 0.3 s; thrusts in chains of 2 / 3; the umbrella leaves bullets; the scrap comes with something on top | `armatoste_duel.lua` | rule cases, captures |
| 3 | Spiral, curtain, cross | `armatoste_duel.lua` + Barrage | rule cases, captures |
| 4 | The storm at 50 % and 25 % and once per round below half; no hit skips it; then he always serves | same | rule cases |
| 5 | Network (`Protocol` 212), sounds, texts, docs, `bossPar`, pilot, perf scene | — | `online_flappy` with 2 and 8, `run.sh all` |

Decisions taken while planning:

- The clock of all his bullets is ONE plain number (`orbT`): what each player saw (`systems/Seen`) is judged by turning that number back.
- Bullets cut short (he is knocked out, he falls, the storm ends) fade and hurt nobody: every opening is a clean one.
- The bomb given back now chases him in the duel too: he no longer has to stand still to serve.
