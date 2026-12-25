# Puzzle rooms, step 4, island 3: the Jungle's two levels — Implementation Plan

**Goal:** two secret puzzle levels in world 3, four rooms each, reached from The Churning River, each giving one half of a picture; with a new rule (a
launched Crusher hits Activators) and two new objects (launcher block, grate).

**Architecture:** the rule is a few lines in `crusher.lua`; each object is one file in `types/mechanisms/` using hooks that already exist (`interact` →
`'launch'`, `passes`). Levels from a generator on `puzles_lib.Puzzle`, which learns rooms at different heights. Data, map, prize and texts as in the Coast.

**Spec:** [puzzle-rooms-jungle.md](puzzle-rooms-jungle.md) (approved by the user, 2026-12-25, straight to building). Run natively, in this session.

## Global Constraints

- Ids, final once released: types `launcher`, `grate`; levels `ruinas_aplastador`, `safari_gummy`; prizes `pieza_jungla_1`, `pieza_jungla_2`.
- `Protocol.VERSION` → 207 (new types). `version.txt` → 0.6.70.
- Only a CHARGING Crusher that moved at least one tile hits an Activator, and only inside its room. Hitting its own does not launch it again.
- The launcher throws players only, when its signal changes, about 10 tiles; the grate stops players only.
- `modes: []`, `timeLimit` 1800, `parTime` 200, no enemies, no stars, one important sign per room (never the solution, never under an Activator).
- `rio_revuelto.json` holds the user's edits: only EMPTY cells (row 18, columns 139-145; column 139, rows 16-17; the exit at column 140) and one `solo`
  sign, LAST in `entities`. The levels of the Meadow and the Coast stay byte for byte.
- If a cell turns out wrong, change the level, never the physics, and correct the spec.

## Review Focus

1. Two Crushers whose Activators face each other → they stop, they do not launch each other for ever.
2. A Crusher at rest used as a step to jump over what the launcher is for → impossible (memory: no bypass of the new mechanic).
3. The player misses the launcher, or the Gummy dies halfway → the reset or a second try works, nobody is locked in.
4. The launcher at 20 FPS, crouched, or with two players on it → fires each of them once.
5. A box, a bomb or a walking enemy at the grate → goes through; the player pushing it does not.
6. Going left along the upper path of 3-2 → never falls onto the ledge without wanting to; whoever falls can get out.

### Task 1: the rule and the two objects

**Files:** `crusher.lua`, new `launcher.lua`, `grate.lua`, `Entities.lua`, `Protocol.lua`; art `tools/art/world/make_jungle_puzzle.py` →
`assets/images/mechanisms/launcher/`, `grate/`; sound `launcherFire` in `tools/sounds/crusher.py`; `translations.csv` `enemy.launcher`, `enemy.grate`;
`level_solve` (both are solid for the player).

**Produces:** `launcher` { `id`, `power` = 2.55 (× the jump), states `rest` → `fire` 0.1 s → `spent` 0.3 s }; `grate` { `height` = 3, from its cell upwards }.

- [x] Failing tests in `puzzle_rules`: `golpea` (charging hits; pushed, pounded or launched already against it does not; another room's is not touched; its own does
      not relaunch it; two facing each other stop), `lanzador` (fires once whoever stands on it, 60 and 20 FPS, crouched, 9.5-11 tiles, no damage, two jumps
      left; nobody on it, a box on it: nothing), `reja` (player walking, running and jumping: no; Gummy, Crusher pushed and charging, thrown box, walker: yes).
- [x] Code, art, sound → OK. The Crusher cases of both test levels, the Press, the Line, the Pen and the Pier → OK. Commit.

### Task 2: "Las Ruinas del Aplastador" (`ruinas_aplastador`; widths 22, 26, 28, 30; rooms 1-3 nine rows lower than room 4)

- [x] Failing tests: `ruinas_1..4`, `directo_ruinas` (unprepared, reset, solved), `peldano_ruinas` (Review Focus 2, with `level_solve` and `CRUSHERS`), `seguido_ruinas`.
- [x] `puzles_lib` (rooms with their own height; other islands' output identical), `puzles_jungla.py`, level, texts → OK at 60 and 20 FPS; captures looked at; commit.

### Task 3: "El Safari del Gummy" (`safari_gummy`; widths 24, 26, 32, 39)

- [x] Failing tests: `safari_1..4`, `directo_safari`, `alreves_safari` (room 3 backwards, and undone with `B`), `seguido_safari`, `lento_jungla`; `level_solve` lines.
- [x] Level, texts → OK; captures; commit.

### Task 4: the ledge, the story, the map and the prize

- [x] Failing tests: `level_solve GOAL=secret_exit` for 3-2, `repisa` (forward 0; on purpose; out by the platform), `vida_rio` (not written: that level has no extra lives), `showcase_rules`
      for the sign, `story_flow` `secreto_puzle_3`, `collection` with four cards.
- [x] Cells, sign `tut.ledge`, `secrets` of `jungla`, islet (map diff only in the Jungle), `jungle()` in `make_puzzles.py`, texts → OK; captures; commit.

### Task 5: docs and release

- [x] Pages (`puzzle-rooms`, `traps-and-mechanisms`, `netcode`, `generators`, `sound`, tests README), `docs_reference`, `project_check`, `run.sh all`, one independent
      review, `version.txt`, push, deploy, hand-off.
