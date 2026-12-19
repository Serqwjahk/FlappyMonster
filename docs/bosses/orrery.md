# The Orrery (El Planetario) — `orrery`

The guardian of **El Santuario del Compás** (`santuario_del_compas`, world 8, the Star Island) since 0.5.305. It
replaces the Metronome Golem ([metrogolem](metrogolem.md)): the user, after the second boss test (2026-12-19), "so bad
I won't even try it… probably change it for a completely different boss, in concept and design, maybe keeping some
things but better balanced". Chosen option: C2 a of [boss-balance-2026-12-r2](../design/boss-balance-2026-12-r2.md).

## What it is

A star clockwork: a brass-and-crystal **core** hangs in the middle of the arena and **planets** circle around it to the
music. Everything visible comes from the level's beat clock (`src/world/systems/BeatClock.lua`), so single player, the
server and the client compute the same planets and the same cycle.

- **The planets.** A big ring of three STONE planets (rideable: moving one-way bodies, `bodyParts`, `moves`, so a
  player standing on one goes with it and keeps its momentum when leaving; `dropThrough`: crouch to drop) turns once
  every 48 beats (~175 px/s). The ring changes size every phrase (two sizes, sliding over 2 beats); the next orbit
  blinks during the last 2 beats of the phrase. From phase 2 a small ring turns the other way with EMBER planets (1 in
  phase 2, 2 in phase 3) that burn (1). At the top of its orbit a stone planet passes right over the core; at the
  bottom, low over the floor (walk under it or jump on it).
- **The core, in cycles of 16 beats** (two phrases) from the first phrase change of the fight:

| Beats | State | What |
|---|---|---|
| 0-3 | `chime` | crystal NOTES fall on the surface under the player (a mark warns; 1 of damage; phase 3, two) on beats 0 and 2 |
| 4-7 | `open_wind` | the TELL: the seams of its petals light up |
| 8-… | `open` | OPEN for `OPEN_BEATS` (Easy 6 · Normal 5 · Hard 4 · Extreme 4 · Xtra 3): its lens exposed, stars — its only opening: stomp 1, ground pound 2, one hit per opening |
| rest | `shut` | closed: SPIKES on top (a hazard: by difficulty like floor spikes); waiting on it does not work |
| 12-15 (phase 2+, odd cycles) | `slam_wind` → `slam` → `rise` | a red mark follows the player; on beat 0 — when the Beep Blocks switch — it falls onto that surface (crush 2) and sends two shockwaves (1); it goes back up in 2 beats |

How to hit it: ride a stone planet up; when it passes over the core, crouch to drop onto it while it is open (or
jump on it from a high ledge).

- **Layout** (`O:layout`, from the level): the floor is the lowest walkable surface at the centre (Beep Blocks count,
  the spike pit under them does not: spikes are subtiles); the core sits in the middle of the free space above it
  (under the high ledge); the orbits are centred on the core.
- **Phases** by health (2/3, 1/3): embers, slam, more notes. Health 9 (+3 per extra player), scaled by `bossHp`.
- **Difficulty:** it runs on the beat clock (`pace = false`): the difficulty changes how long it stays open, not its
  rhythm.
- **Entrance:** it comes down from the ceiling to its spot (`golemWake`). **Defeat:** the generic one of `Boss`.

## Network

`netPackExtra`: `{ phase, b0·100 (start of the cycle in beats), slam x, slam surface, opening already hit, nNotes,
{id, x0, y0, tx, ty, t0·100}… } + its waves (BossWaves)`. The planets, the orbits and the state come from the beat
clock (`bt` in the snapshot). Protocol 154.

## Files

- `src/world/entities/types/bosses/orrery.lua` — the boss (header = the design).
- Art: `tools/art/bosses/make_orrery.py` → `assets/images/bosses/orrery/` (core closed / lit / open, stone planet,
  ember planet ×2, orbit dot). The notes and shockwaves reuse the Golem's images; the sounds are the Golem's
  (`golem*`). Previews: `FlappyMonster_pruebas/orrery/`.
- Level: `assets/levels/santuario_del_compas.json` (the Golem's cell, now `orrery`). The world map shows its core next
  to the node (`tools/art/story/make_overworld.py` `BOSS_ART['estelar']`, `assets/story/overworld.json`).
- Texts: `boss.orrery`, `part.planet`.

## Tests

`run.sh orrery_rules`: `ciclo` (chime → tell → open → shut at the right beats), `planetas` (a player rides a stone
planet), `ascua` (no embers in phase 1, burning in phase 2), `abierto` (spikes when shut; stomp only open; one hit per
opening), `notas`, `golpe` (phase 2: lands on its mark, crushes 2, two waves), `dificultad`, `alcance` (dropping from a
stone planet at the top of its orbit lands on the core), `red`.
`run.sh boss_frames LEVEL=assets/levels/santuario_del_compas.json ZONE=1 STATES=shut,chime,open_wind,open,slam_wind,rise`.

## History

- 2026-12-19 (0.5.305): built (replaces the Golem in the level; the `metrogolem` type stays in the catalog, unused, with
  its harness on its own copy of the old level). Needs a person: how it feels to ride the planets to the beat, whether
  the tell and the opening read, the difficulty, the look (simple on purpose), the reused sounds.
