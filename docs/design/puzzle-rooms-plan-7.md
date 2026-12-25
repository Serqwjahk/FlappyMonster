# Puzzle rooms, step 4, island 4: the longer Fortress — Implementation Plan

**Goal:** rooms 6 and 7 in The Abandoned Press and in Assembly Line, with one new object (the corner block, which turns a launched Crusher).

**Architecture:** what "moved tile by tile" means leaves `crusher.lua` for a base, `base/CellBlock.lua`; the Crusher adds the charge and the corner adds
its two mouths. The rooms are appended by a script that reads the level as it is and writes only from the column after room 5.

**Spec:** [puzzle-rooms-fortress.md](puzzle-rooms-fortress.md) (approved by the user, 2026-12-25, with the two best times erased; straight to building).
Run natively, in this session.

## Global Constraints

- Ids, final once released: type `corner`, its prop `open` = `up-right` (default) | `up-left` | `down-left` | `down-right`; texts `puzzle.press_6`, `_7`, `puzzle.line_6`, `_7`.
- `Protocol.VERSION` → 208 (new type). `version.txt` → 0.6.71.
- Rooms 1 to 5 of both levels stay cell by cell and object by object as they are today; the Line is edited by hand by the user.
- `parTime`: the Press 300 → 420, the Line 330 → 450. `timeLimit` 1800, `modes` empty, no enemies, no stars, one important sign per room on the exit or
  the burrow, never under an Activator.
- Only the best TIME of `prensa_abandonada` and `linea_de_montaje` is forgotten, once (and their Free Play ghost); grade, points, piece and progress stay.
- The Crusher behaves exactly as today where there is no corner: its tests are not touched.
- `ruinas_aplastador.json` as the user saved it on 2026-12-25 goes in this release; its generator must not run again on it.

## Review Focus

1. The way out of a corner closes while the Crusher is inside it → it waits there and goes on; it never ends inside another solid.
2. Pushing, bumping or pounding a corner with a Crusher inside → it does not move.
3. Two Crushers for the same corner at once, or two corners side by side with the second one blocked → nobody stops where it blocks the room for good.
4. A save from before, with both levels finished → still finished, same grade, points and piece; a brand new save keeps its first times.
5. Leaving Line 6 or 7 half done, dying in them, or the Gummy exploding → a second try works without the reset.
6. The player inside the hole of Line 7's upper floor, or on top of any corner → cannot reach the exit nor get locked in.

### Task 1: the base and the corner block

**Files:** new `src/world/entities/base/CellBlock.lua`, new `types/mechanisms/corner.lua`; `crusher.lua`, `Entities.lua`, `Protocol.lua`; art
`tools/art/world/make_corner.py` → `assets/images/mechanisms/corner/corner-Sheet.png`; sound `cornerTurn` in `tools/sounds/crusher.py`;
`translations.csv` `enemy.corner`; `level_solve` (solid for the player).

**Produces:** `CellBlock` { `cc`, `cr`, `cellFree(level, c, r, swept)` → free, what blocks; `tryMove(level, dc, dr)`; `onHeadBump`, `onPound`, `pushBy`,
`stepPush`, `stepSlide`; hook `canMove(level)` }; `Corner:turn(run)` → the direction it leaves in, or nil.

- [x] Failing tests in `puzzle_rules`: `esq_giros` (4 shapes × 2 mouths, 60 and 20 FPS), `esq_pared` (closed sides, blocked way out), `esq_corro` (loop),
      `esq_mover` (pushed, bumped, pounded like a Crusher; not with a Crusher inside), `esq_espera` (way out closed halfway), `esq_dos` (Review Focus 3).
- [x] Base, corner, art, sound, text → OK, and all the Crusher cases of every level untouched → OK. Commit.

### Task 2: the Press, rooms 6 and 7 (widths 24 and 30)

**Files:** new `tools/levelgen/puzles_fortaleza.py <level>` (rooms 6 and 7 only; refuses when room 5 does not end where expected); delete
`prensa_abandonada.py`, the generator of the first five; the level; `translations.csv`.

- [x] Failing tests: `prensa_6`, `prensa_7` (the solution, and each near miss of the spec's table stays shut), `PRENSA` with 7 entries so that
      `directo_prensa`, `seguido_prensa` and `lento_prensa` include them; `level_solve` lines. (Rooms 1 to 5: compared once with the released
      ones, and by the script each time it runs; a test for ever would fail as soon as the user edits them.)
- [x] Level, signs → OK at 60 and 20 FPS; captures looked at; commit.

### Task 3: the Line, rooms 6 and 7 (widths 30 and 36)

- [x] Failing tests: `linea_6`, `linea_7` (solution; without box, trampoline or player on the plate it explodes), `reintento_linea` (Review Focus 5),
      `tunel_linea` (crouched, jumping: never past the grate), `hueco_linea` (Review Focus 6), margins of the spikes ≥ 0.2 s; `LINEA` with 7 entries; `level_solve` lines.
- [x] Level, signs → OK at 60 and 20 FPS; captures looked at; commit.

### Task 4: the records

**Files:** `src/story/Save.lua` (`Save.RETIMED`, inside `forgetRebuilt`; a new save is born with its `rebuilt` up to date), `src/story/Ghost.lua` (`rev`, from `Save.RETIMED`).

- [x] Failing test in `story_flow` (`tiempos`): an old save loses only the two times, once; a new save keeps its own; an old ghost of the two levels is
      ignored and replaced, any other is kept. → OK; commit.

### Task 5: docs and release

- [ ] Pages (`puzzle-rooms`, `traps-and-mechanisms`, `netcode`, `generators`, `sound`, `save-data`, `generator-and-solver`, tests README), `docs_reference`,
      `project_check`, `run.sh all`, one independent review, `version.txt`, push, deploy, hand-off.
