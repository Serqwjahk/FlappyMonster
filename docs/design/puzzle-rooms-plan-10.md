# Puzzle rooms, step 4, island 7: the Caves' two levels — Implementation Plan

**Goal:** two secret puzzle levels in world 7, six and five rooms, reached from Crystal Caverns, each giving one half of a picture; with the Echo Bell turned into a rehearsal inside puzzle rooms.

**Architecture:** what goes back is a rule of the rooms (`systems/Rooms.lua`: `photo` and `rewind`, next to the reset); the bell (`mechanisms/echobell.lua`) only decides when. What the echo repeats on
a Crusher is noted by the base that moves it (`base/CellBlock.lua`), as Activators already are by `Level:playerHitTile`. Everything that touches the list of objects waits for the end of the step
(`Sim.step`). Levels from a generator whose drawings are the ones of the design (`puzles_lib.Drawn`).

**Spec:** [puzzle-rooms-caves.md](puzzle-rooms-caves.md) (approved by the user, 2026-12-25, straight to building). Run natively, in this session.

## Global Constraints

- Ids, final once released: levels `campanario_hundido`, `gummy_espeleologo`; prizes `pieza_cuevas_1`, `pieza_cuevas_2`; texts `puzzle.belfry_1..6`, `puzzle.caving_1..5`, `tut.drownedbell`.
- No new type and nothing new travels: `Protocol.VERSION` stays at 209. `version.txt` → 0.6.75.
- Outside puzzle rooms the bell does exactly what it does today (the Echo Temple); no existing test is touched.
- `modes: []`, `timeLimit` 1800, `parTime` 300 and 330, no enemies, no stars, one important sign per room: it hints at the rule, never at the steps, and never covers a plate or an Activator.
- `cavernas_cristal.json`: only the 24 cells of the spec (22 of water and the exit's 2), two decorations and one `solo` sign, LAST in `entities`. Everything else stays as it is.
- The rooms are the ones of the spec, cell by cell. If a cell turns out wrong, change the level, never the physics, and correct the spec. What you must do has a whole row to spare.
- Lives, stars and points taken during a rehearsal stay taken and are never given twice (golden rule 7).

## Review Focus

1. The bell rings, or the room is reset, or the player dies or leaves, with anything half done (Crushers sliding, charging or pulled, the Gummy walking or exploding, a gate closing, a box in the hands)
   → the room is exactly as at the touch, or as at the start; nobody inside a wall, nothing doubled, nothing lost.
2. A second bell touched while the first one listens, or while its echo is still at work → one rehearsal and one echo at a time, never two photos.
3. The echo and the player on the same Crusher at the same moment; the rider with a ceiling, a wall or a gap of one tile above → rides up or it does not move, never squashed.
4. Other ways out of a room: without the bell, with the echo doing both jobs, late double jumps at 20-240 FPS, ringing early on purpose.
5. 7-1: whoever goes for the switch never ends up in the exit by accident, the pit traps nobody, the level can still be finished (`level_solve`, race bots, hide-and-seek) and old saves keep their lives.

### Task 1: the rehearsal

**Files:** `src/world/systems/Rooms.lua`, `Sim.lua`; `types/mechanisms/echobell.lua`, `plate.lua`; `base/CellBlock.lua`, `src/player/PlayerCollision.lua`, `src/world/level/LevelTiles.lua` (`boxTaken`).

**Produces:** `Rooms.photo(level, rm, entities, except)` → `ph`; `Rooms.rewind(level, rm, entities, ph)`; `Rooms.still(pa, x, y)`; `Rooms.later(level, fn)` (runs once when the step ends: `Rooms.finish`);
`level.echoHear(how, e)` (`bump`, `pound`, `left`, `right`), only while a bell listens; `CellBlock:riderUp(level)` → player and px to centre them, false (no head room) or nil (nobody).

- [x] Failing tests in `puzzle_rules`: `ensayo_vuelve` (Review Focus 1, everything half done, 60/20/144 FPS), `ensayo_repite` (the echo lifts, pounds and pushes what is in that tile, and nothing if it
      is not there), `ensayo_sube` (Review Focus 3), `ensayo_placa` (plates and gates as always; the echo presses them), `ensayo_apunta` (an Activator only takes note), `ensayo_fuera` (dying, leaving, the
      reset), `ensayo_dos` (Review Focus 2), `ensayo_otra_vez` (ringing early, touching again only after stepping away), `ensayo_premios` (nothing given twice; hearts lost come back), `ensayo_azar`
      (random play around the bell). `mechanics` `eco` stays as it is.
- [x] Code, the blue frame, the editor's description → OK, and every case of every level already built → OK. Commit.

### Task 2: "El Campanario Hundido" (`campanario_hundido`; widths 24, 24, 24, 24, 26, 24)

- [x] Failing tests: `campanario_1..6` (real input), `directo_campanario` (each room without the bell), `seguido_campanario`, `lento_campanario` (20 FPS), `rapido_campanario` (144 FPS); `level_solve` lines.
- [x] `puzles_cuevas.py`, the drowned belfry (decorations), level, texts → OK; captures looked at; commit.

### Task 3: "El Gummy Espeleólogo" (`gummy_espeleologo`; widths 26, 28, 24, 26, 30)

- [x] Failing tests: `espeleologo_1..5`, `directo_espeleologo` (released unprepared: it explodes and nothing is lost), `prisa_espeleologo` (room 3, running from `B` to the bridge), `seguido_`, `lento_`,
      `rapido_espeleologo`; `level_solve` lines.
- [x] Level, texts → OK; captures; commit.

### Task 4: the flooded chamber, the story, the map and the prize

- [x] Failing tests: `campanario_ahogado` (the way in, from anywhere in the tank, and out again), `vida_cavernas` (lives keep their place), `showcase_rules` for the sign, `story_flow` `secreto_puzle_7`,
      `collection` with the new cards; `level_solve`, race bots and hide-and-seek of 7-1.
- [x] Cells, sign `tut.drownedbell`, `secrets` of `cuevas`, islet (map diff only there), picture in `make_puzzles.py`, texts → OK; captures; commit.

### Task 5: docs and release

- [x] Pages (`puzzle-rooms`, `traps-and-mechanisms`, `decorations`, `generators`, `story-mode`, `world-map`, `generator-and-solver`, tests README), `docs_reference`, `project_check`, `run.sh all`, one
      independent review, `version.txt`, push, deploy, hand-off.
