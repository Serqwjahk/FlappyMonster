# Puzzle rooms, step 4, island 6: the Frozen Coast's two levels — Implementation Plan

**Goal:** two secret puzzle levels in world 6, five rooms each, reached from Drifting Floes, each giving one half of a picture; with one new object, the magnet.

**Architecture:** the magnet is a type of its own (`mechanisms/magnet.lua`): solid, bolted, it only says where it looks and whether it is on. Being called is a rule of what is moved tile by
tile (`base/CellBlock.lua`), switched on by the trait `magnetic`, which only the Crusher has. Levels from a generator whose drawings are the ones of the design; what the Mountains' generator
and this one share goes to `puzles_lib.Drawn`.

**Spec:** [puzzle-rooms-frozen-coast.md](puzzle-rooms-frozen-coast.md) (approved by the user, 2026-12-25, straight to building). Run natively, in this session.

## Global Constraints

- Ids, final once released: type `magnet` (props `dir`, `on`, `id`); levels `astillero_helado`, `gummy_polizon`; prizes `pieza_costa_helada_1`, `pieza_costa_helada_2`; texts `enemy.magnet`,
  `puzzle.shipyard_1..5`, `puzzle.stowaway_1..5`, `tut.gustguard`; sounds `magnetOn`, `magnetOff`, `magnetClank`, `magnetLoop`.
- `Protocol.VERSION` → 209 (new type). `version.txt` → 0.6.74.
- Without a magnet in the level a Crusher behaves exactly as today: no existing test is touched.
- `modes: []`, `timeLimit` 1800, `parTime` 270 and 300, no enemies, no stars, one important sign per room: it hints at the rule, never at the steps, and is never under an Activator.
- `tempanos_a_la_deriva.json`: only solid rock becomes empty (15 tiles and the exit, listed in the spec) and one `solo` sign, LAST in `entities`. Everything else stays as it is.
- The rooms are the ones of the spec, cell by cell. If a cell turns out wrong, change the level, never the physics, and correct the spec.

## Review Focus

1. A player who jumps, pushes or stands anywhere while a Crusher is being pulled → never inside it, never hurt, never carried through a wall.
2. A magnet switched on and off while the Crusher is on its way, or the room reset at that moment → it arrives, or everything is back; no Crusher off its cell.
3. Two magnets on one Crusher, two Crushers on one magnet, a magnet and a twin → always the same result, whatever the order of the list and the frame rate.
4. Other ways out of a room (the lesson of the Press, room 7): late double jumps at 20-240 FPS, launching without having been the stop, levers in turns.
5. 6-2: going forward never touches the exit, the water next to the cave traps nobody, the level can still be finished (`level_solve`, race bots) and old saves keep their lives.

### Task 1: the magnet

**Files:** `src/world/entities/types/mechanisms/magnet.lua` (new), `base/CellBlock.lua`, `crusher.lua`, `Entities.lua`, `Protocol.lua`, `EditorModel.lua` (warnings); art
`tools/art/world/make_magnet.py` → `assets/images/mechanisms/magnet/`; sounds in `tools/sounds/crusher.py`.

**Produces:** `Magnet:pulls(level)` → is it on; `CellBlock:seenBy(level, m)` → distance in tiles or nil; `CellBlock:magnetNow(level)` → the one that has it; `CellBlock.magnetic`.

- [x] Failing tests in `puzzle_rules`: `iman_llama` (four ways, 60 and 20 FPS), `iman_sujeta`, `iman_sigue` (Review Focus 2), `iman_tope` (stops before a player and a Gummy), `iman_monta` (rides),
      `iman_linea` (wall, door, grate, another Crusher in between), `iman_dos` (Review Focus 3), `iman_lanza`, `iman_palanca`, `iman_reinicia`, `iman_tarde` (somebody steps in halfway through a tile), `iman_estorbo` (Review Focus 1, at random).
- [x] Code, editor, art, sound → OK, and every case of every level already built → OK. Commit.

### Task 2: "El Astillero Helado" (`astillero_helado`; widths 24, 28, 24, 24, 35)

- [x] Failing tests: `astillero_1..5` (real input), `directo_astillero`, `seguido_astillero`, `lento_astillero`, `sin_tope_astillero` (rooms 3 and 5 without being the stop), `tiovivo_astillero` (room 4:
      levers in turns), `foso_astillero` (late double jumps over the pits, and out of them); `level_solve` lines.
- [x] `puzles_lib.Drawn` (the Mountains' levels come out identical), `puzles_costa_helada.py`, level, texts → OK; captures looked at; commit.

### Task 3: "El Gummy Polizón" (`gummy_polizon`; widths 24, 24, 26, 34, 34)

- [x] Failing tests: `polizon_1..5`, `directo_polizon` (released unprepared: it explodes and nothing is lost), `momento_polizon` (rooms 3, 4 and 5: when `A` works), `palancas_polizon` (room 2: levers in
      turns), `seguido_polizon`, `lento_polizon`; `level_solve` lines.
- [x] Level, texts → OK; captures; commit.

### Task 4: the hollow iceberg, the story, the map and the prize

- [ ] Failing tests: `iceberg_hueco` (from the floe, from the top, from the water, out again), `vida_tempanos` (lives keep their place), `showcase_rules` for the sign, `story_flow` `secreto_puzle_6`,
      `collection` with the new cards; `level_solve` and the race bots of 6-2.
- [ ] Cells, sign `tut.gustguard`, `secrets` of `costa_helada`, islet (map diff only there), picture in `make_puzzles.py`, texts → OK; captures; commit.

### Task 5: docs and release

- [ ] Pages (`puzzle-rooms`, `traps-and-mechanisms`, `editor`, `generators`, `sound`, `netcode`, `story-mode`, `world-map`, tests README), `docs_reference`, `project_check`, `run.sh all`, one independent
      review, `version.txt`, push, deploy, hand-off.
