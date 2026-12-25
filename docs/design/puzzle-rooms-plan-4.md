# Puzzle rooms, step 4, island 1: the Meadow's two levels — Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development or superpowers:executing-plans
> to implement this plan task-by-task. Steps use checkbox (`- [x]`) syntax for tracking.

**Goal:** two easy secret puzzle levels in world 1, reached from Switch Woods, each giving one half of a picture.

**Architecture:** no new object types and no new code in the game: levels from two generators, data (`Worlds.lua`, the map,
`collectibles.json`), images and texts. Each room's solution is run with real input by `puzzle_rules`.

**Tech Stack:** LÖVE 11 / LuaJIT; Python 3 + Pillow for generators; tests only through `tools/tests/run.sh`.

**Spec:** [puzzle-rooms-meadow.md](puzzle-rooms-meadow.md) (approved by the user, 2026-12-25). Rules: [puzzle rooms today](../gameplay/puzzle-rooms.md).
The user asked to go straight from plan to building; run natively, in this session.

## Global Constraints

- Ids are final once released: `corral_aplastador`, `paseo_gummy`, `pieza_pradera_1`, `pieza_pradera_2`.
- `modes: []`, `timeLimit` 1800, `parTime` 150, no enemies, no stars, one important sign per room (it shows the exit or the burrow, never the solution).
- `bosque_interruptores.json` holds the user's edits: only EMPTY cells of columns 80-88, rows 2-7, and one sign. Never with `build.py`.
- Every mechanism has its own `id` (without one it obeys number 1). If a cell turns out wrong, change the level, never the physics, and correct the spec.
- Player texts in `translations.csv`, every language. Comments and commits in Spanish.
- `version.txt` 0.6.66 → 0.6.67; `Protocol.VERSION` stays.

## Review Focus

1. The Activator is hit before anything is ready → solvable, or the reset works (`directo_corral`, `directo_paseo`).
2. The Crusher is pushed one tile too far, under a hole three wide → any of the three columns works (`corral_2`).
3. The middle pop block is out by mistake → the Gummy explodes; bumping it back solves the room without a reset (`paseo_3`).
4. A save with worlds 1-9 finished, from before → loads, no new node is open, nothing already open closes (`secreto_puzle_1`).
5. The tree house in the online modes of Switch Woods → the exit is neither drawn nor works; the level is still offered (`secreto_puzle_1`).

### Task 1: "El Corral del Aplastador" (`corral_aplastador`, 68 × 13)

**Files:** create `puzles_pradera.py` (in `tools/levelgen/`, one function per level) and its level; `Worlds.MEMBERS`; `puzzle_rules`, `battery.txt`, texts `puzzle.pen_1..3`.

**Interfaces:** consumes `testLevel`, `placed`, `put`, `bump`, `pushTo`, `S.route`. Produces the level: room offsets 0, 18, 38; widths 18, 20, 22.

| Room | Objects (columns local to the room) |
|---|---|
| 1 | Activator (5, 9) → Crusher right (8, 11); cracked wall (18, 9-11) |
| 2 | slab row 6, columns 1-16, cracked 11-13; wall column 16, rows 6-11; platforms 11-13 in rows 8 and 10; Activator (4, 9) → Crusher up (7, 11) |
| 3 | pillar column 7, rows 2-7; stone (9, 9); platforms row 10, columns 3-6 and 17-18, row 8, columns 18-21; Activator (4, 7) → Crusher right (7, 9); column 22 solid except the cracked wall in rows 6-7 |

- [x] Failing tests: `corral_1..3` (the spec's solution; wall broken, 3 hearts, room 2 with 4, 5 and 6 pushes), `directo_corral`, `seguido_corral`;
  `level_solve EXPECT=no` whole and per room, `level_solve RAM=1 CRUSHERS=no`.
- [x] Generator, level, texts → tests OK; one capture per room looked at; commit.

### Task 2: "El Paseo del Gummy" (`paseo_gummy`, 80 × 13)

**Files:** the same set; texts `puzzle.stroll_1..3`. **Interfaces:** consumes `runTrail`, `steps`. Produces room offsets 0, 20, 42; widths 20, 22, 32.

| Room | Objects |
|---|---|
| 1 | Activator (5, 9) → Gummy (3, 7); (10, 9) → gate (12, 6-7); burrow (17, 7) |
| 2 | (5, 9) → Gummy; pop block (9, 8), trampoline 1.5; step rows 6-8 from column 11; burrow (18, 5) |
| 3 | (5, 9) → Gummy; pop blocks (9, 8), (16, 8), (24, 8); gap (10-11, 8); spikes (15-20, 5) under stone (row 4); (20, 9) → gate (21, 6-7); step from column 26; burrow (30, 5) |

- [x] **First, measure the step of room 2** (calculated only): the Gummy lands on it at 60 and at 20 FPS.
- [x] Failing tests: `paseo_1..3`, room 3 also with the middle block out (`boom`), then bumped back in (solved); `directo_paseo`, `seguido_paseo`, `lento_paseo`;
  the `level_solve` lines. Generator, level, texts → OK; captures; commit.

### Task 3: the tree house, the story and the map

**Files:** `bosque_interruptores.json`, `Worlds.lua` (`secrets` of `pradera`: first with `from = 'bosque_interruptores', exit = true`; second `after` the first; the
`MEMBERS` lines go away), `make_overworld.py` → `overworld.json`, `story_flow`, `battery.txt`, text `tut.treehouse`.

- [x] Failing tests: `level_solve GOAL=secret_exit` for the woods; `story_flow` `secreto_puzle_1`, the same checks as `secreto_puzle` with the Meadow's names.
- [x] Cells, sign, data, map → OK; the normal goal of 1-3 and `level_check` as before; the diff of `overworld.json` touches only the Meadow; captures; commit.

### Task 4: the prize

**Files:** `collectibles.json`, `make_puzzles.py` (function `meadow()`; the picture and icons of the Fortress must come out identical), images, texts, `collection`, `story_flow`.

- [x] Failing tests: `collection` `piezas_puzle` expects two cards, the Meadow first; `story_flow` `piezas_premio` also for the Meadow.
- [x] Catalog, images, texts → OK; captures of the tab; commit.

### Task 5: docs and release

- [x] `puzzle-rooms.md` (the two levels), story-mode (exit, secrets, tab), world-map, generators, tests README, spec status, `docs_reference`, `project_check`.
- [x] `run.sh all` → `TODO OK`. One independent review of the whole diff; its important findings fixed, failing test first.
- [ ] `version.t t`, commit, fetch, push, `tools/deploy_server.sh`; hand-off with what only the user can judge.
