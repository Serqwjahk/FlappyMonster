# Boss balance test (`love . --bosstest`)

A developer mode that plays EVERY boss in EVERY difficulty in a row and records everything that happens, so the
balance of the bosses (tier by tier, difficulty by difficulty) can be analysed from real play. Asked by the user on
2026-12-19: "hard but never impossible or unfair, and the power scale must make sense — the final boss can never be
easier than an island-3 boss".

```
love . --bosstest                         every boss, from the first one in Easy
love . --bosstest <level> [difficulty]    starting at that boss level (and difficulty: easy normal hard extreme xtra)
python3 tools/bosstest/analyze.py         report of the latest session (report.md + summary.csv in its folder)
python3 tools/bosstest/analyze.py --all   every session merged (the latest attempt of each boss × difficulty)
```

## How it plays

- **Order**: the story order — each world's boss, then that world's secret bosses (a secret level without a boss that
  continues into one, the Mirror's Mind, adds the one it continues into), then the other boss levels (not `prueba_*`),
  Flappy ones last. Each boss is played in every difficulty of `Difficulty.ORDER`, easiest first.
- **Start**: inside the arena (`atBoss`, the Boss Rush rule), with no intro card (`noCard`); the boss intro still runs.
  Lives = the difficulty's `livesStart` (3 / 3 / 3 / 4 / 6); HP = its `playerHp`.
- **End of an attempt**: beating the boss (`endOnBoss`: the zone cleared; the Contraption, when he lands in the quarry) → `win`; losing every life → the Game Over
  screen, confirm → `gameover`. Then the next difficulty, then the next boss. **F8** skips this attempt (`skipped`),
  **F9** skips the rest of this boss (`skipped_boss`). Quitting from the pause menu ends the session (`quit`); closing
  the window, `closed`. Retrying from the pause menu stays in the same attempt (a new `attach`, same file).
- The event level (the Crab Mega Mashup) is played from its start to its exit (its own script); Flappy boss levels
  from their start (the fight does not start on its own there).
- A yellow line at the top says where the test is (attempt n / total, level, difficulty, keys).

## What is recorded

Files in the save folder (`~/.local/share/love/FlappyMonster/bosstest/<date>/`):
`NNN_<level>_<difficulty>.jsonl.gz` (one per attempt) and `session.json` (the plan and each attempt's summary,
rewritten after every attempt). JSON lines, each with `ev` and `t` = GAME seconds: only time in which the simulation
steps counts — the pause, the intro card, the hit-stop and the wait to respawn record nothing (`pause` / `resume`
events mark the pause).

| `ev` | What |
|---|---|
| `meta` | level, difficulty, version, the difficulty's modifiers, lives, player HP, sample rates |
| `attach` / `detach` | the level entered (each retry too): player HP and lives, zones / left |
| `p` | the player at 30 Hz: position, velocity, on ground, HP, lives, invulnerable time, ground-pound phase, facing, crouch, water, stun, control lock, dying, jumps left, charge, carrying, shield |
| `b` | every boss at 30 Hz: id, type, state, time in state, HP / max, invulnerable, position, velocity, phase, fury, attacking, opening, stunned, active, vulnerable, ghost, offstage |
| `z` | every boss zone at 30 Hz: state, phase, players inside |
| `m` | everything else alive in the zone (± 3 tiles) or summoned (minions, projectiles, traps, drops) at 15 Hz: id, type, state, time in state, position, velocity, HP, owner, and `d` when it has one (a scale's tilt) |
| `full` | every simple field (number, string, boolean) of the player, each boss and the drops director at 5 Hz |
| `in` | each change of a game button (move, jump, crouch, grab, run, special, light) in its frame |
| `spawn` / `st` / `gone` | a boss or zone entity appears / changes state (with the time it spent in the old one and its distance to the player) / goes |
| `zone` | a zone changes state (intro, fight, cleared) |
| `bhit` | a hit ON a boss (`Boss.damage`): kind (stomp, pound, special…), HP before / after, its state, whether it was open, refused by invulnerability |
| `phit` / `phazard` / `pdie` | a hit ON the player (`hurt`, `hazardHit`, `die`): what and which part (`DamageSource`), HP before / after, blocked by invulnerability, killed, shield / helmet broken, every boss's state at that moment; inner calls carry `nested` |
| `pbounce` | the player bounced off a boss that could not be hurt |
| `heal` / `life` / `death` / `respawn` | the player's HP goes up, a life gained, a death (its source), a respawn |
| `need` / `drop` | the food / lives director (`bossdrops`): what it thinks is needed when that changes, and each drop (kind, the player's HP and lives, its interval) |
| `end` | the attempt's summary (outcome, game time, hits each way, deaths, food, lives, drops) |

## Files

- `src/story/BossTest.lua` — the plan, the attempts, F8 / F9, the top line; installed by `game.lua` on `--bosstest`.
- `src/core/BossRecorder.lua` — the recording; its hooks wrap `Boss.damage`, `PlayerAdventure.hurt / die / hazardHit /
  bounce` and the director's `needOf / drop` once per launch (only `--bosstest` installs them).
- `src/states/adventure/AdventureState.lua` — `args.bossTest` (attach / step after `Sim.step` / detach, pause, resume)
  and `args.noCard`.
- `tools/bosstest/analyze.py` — the report: per attempt (hits taken by source and by the boss state that dealt them,
  per phase; boss hits by kind and state; time in each boss state; openings vs hits landed in them; minions; the
  director's needs and drops; inputs, air time, ground pounds, distance to the boss; time at each HP), and the scaling
  table with possible tier inversions.

Single player only (the server and the online client are untouched).

## Tests

`tools/tests/run.sh boss_test` (in the battery): every path of an attempt and the content of the recordings.

## History

- 0.5.302 (D2 of [boss-balance-2026-12-r2](../design/boss-balance-2026-12-r2.md)): each boss's five difficulties are played in a SHUFFLED order (`BossTest.plan`, a `love.math` generator seeded with the time; `rank` 1-5 per attempt in `session.json` and the meta line; `BossTest.FIXED_ORDER` / `FM_BOSSTEST_FIXED=1` keep Easy → Xtra, the `boss_test` harness uses it). Before, Easy was always the first contact and carried the learning (round 2: two Easy game overs, clean wins on Hard). The analyzer marks first contacts with ¹ in the report and adds `rank` and `open_src` to the CSV: a boss that never reports `open` has its hittable spells counted as openings (`vuln`). The recorder now reads `open` BEFORE the hit (after it, the boss had already left its opening: 0 hits in openings everywhere). `codeVersion` = the version of the code LOADED (read at start): round 2 ran 0.5.299 code while `version.txt` said 0.5.300; the game prints a warning and the report flags it.

- 2026-12-19: created (the user's request above). The analysis of the first full session goes to
  `docs/design/` as a balance proposal before any number changes.
- 2026-12-19, first session (36 attempts, it crashed in the Snowball's last phase): analysis and proposals in
  [boss-balance-2026-12](../design/boss-balance-2026-12.md). Recorder fixes: nothing is written after the attempt is
  closed (the level's exit came later and left a 1-line `.jsonl` next to every `.gz`); the analyzer reads a `.jsonl`
  without its `.gz` as an unfinished attempt (`crash`); `m` samples carry a scale's tilt `d`.
