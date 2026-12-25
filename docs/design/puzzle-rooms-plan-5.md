# Puzzle rooms, step 4, island 2: the Coast's two levels — Implementation Plan

**Goal:** two secret puzzle levels in world 2, four rooms each, reached from Bounce Beach, each giving one half of a picture.

**Architecture:** as the Meadow's: no new object types, no new game code. The class `Puzzle` moves to `tools/levelgen/puzles_lib.py` with a
theme per island; data (`Worlds.lua`, map, `collectibles.json`), images, texts; each solution is run with real input by `puzzle_rules`.

**Spec:** [puzzle-rooms-coast.md](puzzle-rooms-coast.md) (approved by the user, 2026-12-25, straight to building). Run natively, in this session.

## Global Constraints

- Ids, final once released: `muelle_aplastador`, `rumbo_gummy`, `pieza_costa_1`, `pieza_costa_2`.
- `modes: []`, `timeLimit` 1800, `parTime` 200, no enemies, no stars, one important sign per room (never the solution).
- `playa_rebotes.json` holds the user's edits: only EMPTY cells of columns 85-94, rows 2-7, and one sign (`solo`). The Meadow's levels stay byte for byte.
- If a cell turns out wrong, change the level, never the physics, and correct the spec. `Protocol.VERSION` stays; `version.txt` → 0.6.69.

## Review Focus

1. The Crusher used as the weight of the gate's plate → impossible (post, or pit under a low roof).
2. The player stands on a `hold` plate and runs for the door → does not arrive.
3. The player climbs through the gap to the Gummy's floor and steps on its plate → out of reach.
4. The Activator is hit before anything is ready → recoverable, or the reset works.
5. Going right through Bounce Beach, jumping in any way → never touches the hut's exit (the Meadow's failure).

### Task 1: "El Muelle del Aplastador" (`muelle_aplastador`, 110 × 14; room offsets 0, 20, 44, 68; widths 20, 24, 24, 34)

| Room | Objects (columns local to the room; floor row 12) |
|---|---|
| 1 | box (8, 11), plate (14, 11) → door 20 |
| 2 | Activator (5, 9) → Crusher right (14, 10) on a post (14, 11); box (6, 11); plate (10, 11) → gate column 18; cracked wall column 24, rows 9-11 |
| 3 | Activator (5, 9) → Crusher up (6, 11); slab row 8, cracked 10-12, box (11, 7); low roof row 9, columns 14-20; pit (17, 12) with the plate → door 24 |
| 4 | Activator (5, 9) → Crusher right (10, 9) over a platform (10, 10); box (6, 11); low roof row 9, columns 13-19; pit (16, 12) with plate → gate column 19, two tiles high; water 20-24; plate (27, 11), stone (28, 11) → door 34 |

- [x] Failing tests: `muelle_1..4`, `directo_muelle` (too early, reset, solved), `peso_muelle` (Review Focus 1 and 2), `seguido_muelle`; `level_solve` lines.
- [x] Library, generator, level, texts → OK at 60 and 20 FPS; captures looked at; commit.

### Task 2: "El Rumbo del Gummy" (`rumbo_gummy`, 107 × 13; room offsets 0, 23, 52, 74; widths 23, 29, 22, 27)

| Room | Objects (Gummy's floor row 8, player's row 12) |
|---|---|
| 1 | burrow (3, 7); (9, 9) → Gummy right (8, 7); (15, 9) → arrow right (15, 7); spikes on the wall at the end |
| 2 | burrow (3, 7), gate column 5; (10, 9) → Gummy (9, 7); (16, 9) → arrow right (16, 7); plate `latch` (22, 7) → gate; arrow left (25, 7) |
| 3 | (5, 9) → Gummy (3, 7); pop block (8, 8); gap 9-10; (16, 9) → arrow right (16, 7); burrow (4, 11) |
| 4 | as 3, with arrow left (14, 7), plate `latch` (20, 7) → low gate (6, 11), arrow left (23, 7) |

- [x] Failing tests: `rumbo_1..4`, `directo_rumbo`, `seguido_rumbo`, `lento_costa` (both levels at 20 FPS); `level_solve`: the Gummy's floor is out of reach.
- [x] Level, texts → OK; captures; commit.

### Task 3: the hut, the story and the map

- [x] Failing tests: `level_solve GOAL=secret_exit` for 2-1, `casita` also for the hut, `story_flow` `secreto_puzle_2`.
- [x] Cells, sign `tut.hut`, `secrets` of `costa`, map islet (diff only in the Coast) → OK; captures; commit.

### Task 4: the prize

- [x] `collection` `piezas_puzle` with three cards, `piezas_premio_2`; catalog, `coast()` in `make_puzzles.py` (the others byte for byte), texts → OK; commit.

### Task 5: docs and release

- [ ] Pages, `docs_reference`, `project_check`, `run.sh all`, one independent review, `version.txt`, push, deploy, hand-off.
