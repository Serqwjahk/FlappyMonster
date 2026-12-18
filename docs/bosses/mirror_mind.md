# The Reflection (the last fight, inside the Mirror's mind) — `mirror_mind`

The user's choice among four options (2026-12-17, [design](../design/mente-del-espejo-jefe.md), option A "On the
other side"). It comes right after the Mirror's mind level (`nextLevel`), and **the mirror ends broken**. Free Play,
single player only (the level is a `mirror` level, never listed online).

**Files:**
- the boss: `src/world/entities/types/bosses/mirror_mind.lua`;
- the level: `assets/levels/mente_espejo_jefe.json`, from `tools/levelgen/mente_espejo_jefe.py`, which refuses to
  overwrite without `--force`;
- the art: `assets/images/fx/mirror/glass_crack-Sheet.png`, `glass_mark-Sheet.png` and `tear_tall-Sheet.png` (the
  hand), from `tools/art/fx/make_mirror_mind.py`; the body is the player's sprites with the invert shader;
- the sounds: the Mirror's own, plus `mirrorSkip` and `mirrorFake`;
- the music: `mente_espejo_jefe` "El Otro Lado" during the fight only (`musicOverride`). It is the tense version of
  the mind's theme, with the original Mirror fight's hero motif as its bridge (`tools/music/tema_him_jefe.py`). The
  level has none, so before and after there is silence.

**Harnesses:**
- `mirrormind_rules`;
- `sp_boss LEVEL=assets/levels/mente_espejo_jefe.json` (the real game);
- `hud_layout`, cases `espejo_intro` and `espejo_sigue` (the chain).

## How it works

- **The glass:** the arena's floor is a row of crystal tiles (`glassRow`). Above it is the player's world; below it
  is the Reflection's world, upside down.
- **It is the reflection** of the nearest player: same column, mirrored height
  (`y = glassTop + glassBottom − player.y`), the same facing and pose, drawn upside down with inverted colours. It does
  not move by itself, nothing touches it, and it is not a solid body.
- **It is hurt by the player's own moves.** Its half holds the spikes of the current phase (props `spots1..3`, points
  in the editor). A spike in the row right under the glass hangs from it; deeper ones stand on pedestals. When its
  body touches one, it loses 1 HP, that spike breaks, the glass cracks there, and it is invulnerable for 1.6 s. Depth
  maps to the player's height: standing on a platform k tiles above the glass puts it on the spikes of row
  `glass + k + 1`. Medium depths are reached by jumping in that column.
- **The hand** (its attack): a crack flickers in the glass under the player for 1 s, then a column of static three
  tiles tall rises for 0.7 s. It costs 1 HP plus a push, and the death message names the source `shock`. Every 4 /
  3 / 2.3 s by phase; in phase 3 they come in pairs.
- **Phases:** three hits each. On a phase change the remaining spikes dissolve and the next phase's appear. If a phase
  runs out of spikes before its hits are done (more HP on another difficulty), they come back after 1.2 s.
- **Intro:** the generic one (3.2 s), with the music silent. **Death** (`dying_shatter`, 3.2 s): cracks spread over
  the whole glass, shards fall, the Reflection dissolves, `level.mmUncovered` removes every black box in the room (the
  faces are uncovered), and the zone is released at 1.8 s. The glass stays broken.

## The arena (one screen tall)

The level is 46 × 15. The glass is row 8, with six rows of each world around it. The zone spans exactly one screen
(rows 3-13), so the zone camera centres it and **both halves are always fully visible**: the player has to see where
they are steering the Reflection. The platforms sit 2 and 4 tiles above the glass. The spikes of each phase, at
(col, row): P1 (12,9) hanging, (20,11) from the platform, (25,10) jumping. P2 (15,10), (29,13), (35,11). P3 (10,9),
(23,10), (28,13), (38,9). Memories (static, harmless enemies, censored) stand on both sides. The goal is behind the
right wall.

## Bugs found while building it (fixed in the base)

- `Entity:alwaysAwake` asked `def.boss == true`, but every boss defines `boss` as a TABLE, so no boss counted as
  always awake. One placed far from the start slept until the player came near. The Reflection, which does not move
  by itself, never woke and the fight never started.
- An entity placed so that it overlaps a solid block starts BURIED (`Sim.buryPlaced`). The boss is placed two rows
  under the glass for that reason.
- The zone decides where the player is put (Free Play's "start at the boss", respawn). It covers the player's half
  and the two rows under the glass, never the whole other side. `sp_boss` now places the player with
  `Level:findGround`, like the game, not at the zone's bottom edge.
