# The magnets, reworked: a real magnet — Implementation Plan

**Goal:** on, a magnet pulls; off, it lets go; nothing else ever stops or moves a Crusher. Six rooms of the Frozen Coast redrawn or retouched around it.

**Architecture:** the rule stays where it is, in the base of what moves tile by tile (`base/CellBlock.lua`), behind the trait `magnetic`; the magnet still only says where it looks and whether it is on.
Pushing a player with their own physics, which the Box already does, goes to the base (`Entity.shove`) for both. The rooms are drawings of `puzles_costa_helada.py`.

**Spec:** [magnets-rework.md](magnets-rework.md) (approved by the user, 2026-12-25, straight to building). Run natively, in this session.

## Global Constraints

- Speeds: from 40 to 320 px/s at 250 px/s² (one tile in 0.55 s); the same distance at any frame rate. Antennae: 16 px. No warning shiver.
- No id, level file, text key or protocol changes (`Protocol.VERSION` stays 209). `version.txt` → 0.6.76.
- A room without magnets behaves exactly as today: no test of theirs is touched. The Box behaves exactly as today.
- The rooms are the ones of the spec, cell by cell. If a cell turns out wrong, change the level, never the physics, and correct the spec.
- Shipyard 2 and Stowaway 1, 3 and 4 do not change; nor do prizes, exits, or the length of the levels.
- `Save.RETIMED`: `astillero_helado`, `gummy_polizon` = 2.
- Signs hint at the rule, never at the steps.

## Review Focus

1. A player squeezed between a Crusher and a wall, a magnet, another Crusher or a ceiling, from any side, riding or not → never hurt, never inside, never stuck for good; it goes on or lets go by itself.
2. Switching on and off at any moment, or the room reset then → always on a whole tile, or everything back.
3. Two Crushers in a row, two magnets, a closer one on the way, a turn → the same result at 20, 60 and 144 FPS and in any order of the list.
4. Something that is not a player in the way (the Gummy, a box, an enemy, a door that shuts) → as solid as today, and it goes on by itself when it leaves.
5. Other ways out of the redrawn rooms: launching from anywhere it can be parked, mashing, pushing or riding a Crusher where it was not meant to be, being carried across a pit.

### Task 1: the rule

**Files:** `src/world/entities/base/CellBlock.lua`, `base/Entity.lua` (+ `items/box.lua`), `mechanisms/crusher.lua`, `mechanisms/magnet.lua` (text), `src/player/PlayerCollision.lua` (antennae),
`LevelTiles.lua` (`boxTaken` without players); art: a "pressing" frame in `make_crusher.py`; sound `crusherStrain` in `tools/sounds/crusher.py`.

**Produces:** `CellBlock:magnetNow(level)` → the closest magnet that is on and sees it (a tie: the one that had it); `CellBlock:sweep(level, dx, dy, d)` → px it can really move, having pushed the
players in its way; `Entity.shove(pa, level, dx)` → px the player moved; states: `rest` → `pulled` → `rest`; `self.pressing` while somebody holds it back.

- [x] Tests first, in `puzzle_rules`: `iman_apaga` (off at any moment: at most one tile more, whole tile), `iman_toque` (a real double hit = one tile), `iman_empuja` (pushes the player, any distance, no
      damage; squeezed against a wall it waits, then goes on; switched off, backs away), `iman_antenas` (one row below never stops it), `iman_dos` (the closest wins, also on the way and in any order),
      `iman_gordo` (a Gummy, a box: waits and goes on), `iman_ritmo` (same tile at the same second at 20, 60, 144 FPS), `iman_lanza` (launched while moving: thuds and goes on). The old
      `iman_llama`, `iman_monta`, `iman_fila`, `iman_reinicia`, `iman_estorbo` say the new rule; `iman_sigue`, `iman_tope` and `iman_tarde` go.
- [x] Code, art, sound → OK, and every case of every room without magnets → OK. Commit.

### Task 2: the rooms

**Files:** `tools/levelgen/puzles_lib.py` (`Drawn`: a door that needs every cell of its letter), `puzles_costa_helada.py`, both levels, `translations.csv` (signs), `src/story/Save.lua`, `tools/tests/battery.txt`.

- [x] Tests first: `astillero_1..5`, `polizon_1..5` (real input), `golpe_astillero` (every tile it can be parked on), `trampa_iman` (the wrong ways of the spec), `loco_astillero_3`, `_4`, `loco_polizon_2`, `_5` (mashing), `palancas_polizon`
      (levers in turns), `momento_polizon` (when `A` works), `seguido_*`, `lento_*`, `rapido_*`, `foso_astillero`; `sin_tope_astillero` and `tiovivo_astillero` go.
- [x] Drawings, levels, texts, best times → OK; the levels of the other islands come out identical; captures looked at; commit.

### Task 3: docs and release

- [x] Pages (`puzzle-rooms` with its history, `traps-and-mechanisms`, `editor`, `sound`, `generators`, the old design's status, tests README), `docs_reference`, `project_check`, `run.sh all`, one
      independent review of the whole diff, its fixes, release 0.6.76.
