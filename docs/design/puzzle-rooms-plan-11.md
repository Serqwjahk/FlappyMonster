# Puzzle rooms, step 4, island 8: the Starway's two levels — Implementation Plan

**Goal:** two secret puzzle levels in world 8, six rooms each, reached from The Observatory, each giving one half of a picture; with Crushers that go where the stardust goes and gravity zones an Activator can turn over.

**Architecture:** which way a zone pulls NOW has one owner, `systems/Gravity.lua` (`Gravity.now`): the player, the Gummy, the drawing, the sound and the Crusher all ask it. What the dust does to a block is one more reason to move in the
base that already does it for the magnets (`base/CellBlock.lua`, state `pulled`), switched on by a trait. Levels from a generator whose drawings are the ones of the design (`puzles_lib.Drawn`). The telescope is a decoration.

**Spec:** [puzzle-rooms-starway.md](puzzle-rooms-starway.md) (approved by the user, 2026-12-26, straight to building). Run natively, in this session.

## Global Constraints

- Ids, final once released: levels `esclusas_estelares`, `gummy_astronauta`; prizes `pieza_estelar_1`, `pieza_estelar_2`; texts `puzzle.locks_1..6`, `puzzle.astro_1..6`, `tut.telescope`.
- No new entity type and nothing new travels: `Protocol.VERSION` stays at 209. *(In the end 210: the two player fixes found on the way change the physics the client predicts.)* `version.txt` → 0.6.77.
- A zone without an Activator does exactly what it does today, and so does everything in it. No existing test is touched.
- `modes: []`, `timeLimit` 1800, `parTime` 330 both, no enemies, no stars, one important sign per room: it hints at the rule, never at the steps, and never covers a plate, an Activator or a zone.
- `observatorio_estelar.json`: only empty cells become the tube (columns 56-67, rows 2-5) and the exit's 2, plus the telescope and one `solo` sign, LAST in `entities`. Everything else stays as it is.
- `via_estelar.json` has an edit of the user's, not committed: not touched and not committed here.
- The rooms are the ones of the spec, cell by cell. If a cell turns out wrong, change the level, never the physics, and correct the spec. What you must do has a whole row to spare.

## Review Focus

1. The air turns over with a Crusher anywhere: resting, sliding, half a cell up, angry, charging, pressing a player, with a rider on top → it ends on a cell, moves only where the dust goes, and nobody is hurt or left inside a wall.
2. A player between a Crusher that the air moves and a floor, a ceiling, a wall or another Crusher, at 20, 60 and 144 FPS → pushed aside or it waits; never squashed, never trapped.
3. Two zones that touch or overlap, a zone and a magnet, a crystal that turns solid with a Crusher inside, twins with one of them in the dust → no shaking back and forth; it rests somewhere.
4. Other ways out of a room, sensible first tries that cost a heart, and places with no way back and no reset in reach.
5. 8-3: whoever climbs the tower never ends up in the exit by accident, the level still finishes, race bots and online do not notice the tube, and old saves keep their lives.

### Task 1: the rule

**Files:** `src/world/systems/Gravity.lua`, `types/mechanisms/gravityzone.lua`, `base/CellBlock.lua`, `types/mechanisms/crusher.lua`, `src/audio/GravityAudio.lua` if it reads the kind; sounds in `tools/sounds/`.

**Produces:** `Gravity.now(level, z)` → `k, kind` (the other one while its Activator is on: connecting it is enough, as with the conveyors); the zone's own `id`, 0 by default = no
Activator (so that the zones of today, saved without a number, never obey number 1); trait `CellBlock.dusty` (on in `Crusher`); `CellBlock:dustNow(level)` → 1 down, -1 up, 0 floats;
`CellBlock:calledNow(level)` → `gx, gy, magnet` or nil. A magnet goes first, then the dust. The state is still `pulled`. A launch wins; when it ends the dust takes it.

- [x] Tests in `puzzle_rules`: `polvo_va` (to the first cell outside, or against something solid; floats outside), `polvo_vuelta` (Review Focus 1, and the player's own jump), `polvo_empuja` (Review Focus 2, 20/60/144 FPS),
      `polvo_lanza` (launched through a zone, and taken where it stops), `polvo_dos` (Review Focus 3, magnets included), `polvo_reinicia` (reset with the air turned over; the Echo Bell, `ensayo_polvo`), `polvo_azar` (random rooms: `SEED`).
- [x] Code, denser dust in narrow columns, the grain of dust on the belly of a Crusher nobody launches, two sounds (`airTurn`, `crusherDust`), the editor's texts → OK: 24 random runs of 4 minutes, nobody hurt nor trapped; every case
      of every level already built (1,244 checks), `mechanics`, `sounds` and `editor_open` → OK.

### Task 2: "Las Esclusas Estelares" (`esclusas_estelares`; widths 24, 24, 28, 24, 26, 24)

- [x] Failing tests: `esclusas_1..6` (real input), `directo_esclusas` (every room sealed, flood fill), `momento_esclusas` (room 3's window), `seguido_`, `lento_` (20 FPS), `rapido_esclusas` (144 FPS), `azar_esclusas`, `boton_esclusas`
      (out of the shafts, or a button in reach); and `prueba_esclusas` (sensible first tries).
- [x] Random play found a way through a cracked wall from below, also in the Corral and the Press: fixed in the player (`roofOver`), test `tabla_muro`.
- [x] `puzles_estelar.py`, the decorations of both levels, level, texts → OK; captures looked at; commit.

### Task 3: "El Gummy Astronauta" (`gummy_astronauta`; widths 28, 34, 35, 28, 30, 35)

- [x] Failing tests: `astronauta_1..6`, `directo_astronauta` (released unprepared: it explodes and nothing is lost), `momento_astronauta` (the windows of 3, 4 and 6), `seguido_`, `lento_`, `rapido_`, `azar_`, `boton_`, `prueba_`, `solo_astronauta`.
- [x] Level, texts → OK; captures; commit.

### Task 4: the telescope, the story, the map and the prize

- [x] Failing tests: `gran_telescopio` (the way in, from the tower, and out again), `vida_observatorio` (lives keep their place), `showcase_rules` for the sign, `story_flow` `secreto_puzle_8`, `collection` with the new cards; `level_solve` of
      8-3 to the finish and to the secret exit.
- [x] Cells, the telescope (art, front layer, its inside shows when you are in it), sign `tut.telescope`, `secrets` of `estelar`, islet (map diff only there), picture in `make_puzzles.py`, texts → OK; captures; commit.

### Task 5: docs and release

- [x] Pages (`puzzle-rooms`, `gravity`, `traps-and-mechanisms`, `decorations`, `generators`, `sound`, `story-mode`, `world-map`, `generator-and-solver`, tests README), `docs_reference`, `project_check`, `run.sh all`, one independent
      review, `version.txt`, push, deploy, hand-off.
      The review's findings and what was done about each: `docs/gameplay/puzzle-rooms.md`, history.
