# Puzzle rooms, step 4, island 5: the Mountains' two levels — Implementation Plan

**Goal:** two secret puzzle levels in world 5, five rooms each, reached from The Cable Car Pass, each giving one half of a picture; with one new rule (twin
Crushers: move one and its brother makes the mirrored move).

**Architecture:** the rule lives in `base/CellBlock.lua`, switched on by a pair number (`twin`) on the Crusher: no new type, nothing new in the network. The
launch needs no code: both obey the same Activator. Levels from a generator on `puzles_lib.Puzzle`. Data, map, prize and texts as in the Jungle.

**Spec:** [puzzle-rooms-mountains.md](puzzle-rooms-mountains.md) (approved by the user, 2026-12-25, straight to building). Run natively, in this session.

## Global Constraints

- Ids, final once released: prop `twin` (0 = none, 1-9); levels `glaciar_gemelos`, `expedicion_gummy`; prizes `pieza_nieve_1`, `pieza_nieve_2`; texts
  `puzzle.twins_1..5`, `puzzle.expedition_1..5`, `tut.oldcabin`.
- `Protocol.VERSION` stays 208 (no type, no packed field). `version.txt` → 0.6.73.
- A Crusher with `twin` 0 behaves exactly as today: no existing test is touched.
- `modes: []`, `timeLimit` 1800, `parTime` 250 and 300, no enemies, no stars, one important sign per room: it hints at the rule, never at the steps, and is never under
  an Activator.
- `el_teleferico.json`: only solid rock becomes empty (columns 62-69, rows 14-23), one new block at (73, 18), the old cabin, and one `solo` sign, both LAST in
  `entities`. Everything else stays as it is.
- The rooms are the ones of the spec, cell by cell. If a cell turns out wrong, change the level, never the physics, and correct the spec.

## Review Focus

1. Yours is moved while the brother is still sliding or charging → neither moves: the distance never changes by accident.
2. One of the two exploded, or a pair number with one or three Crushers → an ordinary Crusher; the editor warns. No crash.
3. The brother comes down on the Gummy, or on the player inside a crevasse → he stays; nobody ends inside a block.
4. A room half done, then reset → both back; the plate that works once works again.
5. Other ways out of a room (the lesson of the Press, room 7) → every placement of the pair tried in the rooms with a launch; the Gummy's rooms with the bridge missing.
6. 5-2: going forward never touches the exit, falling down the hole traps nobody, and the extra life there is still remembered by old saves.

### Task 1: the twins

**Files:** `src/world/entities/base/CellBlock.lua`, `crusher.lua`; the editor's warnings; art in `tools/art/world/make_crusher.py` →
`assets/images/mechanisms/crusher/twin-Sheet.png` (scarf and hat, one colour per pair); sound `twinStuck` in `tools/sounds/crusher.py`.

**Produces:** `CellBlock:brother(level)` → the other one of its pair in its room, or nil; `CellBlock:slideBy(dc, dr)`; prop `twin`.

- [ ] Failing tests in `puzzle_rules`: `gemelo_mueve` (bump, pound and push, both ways round, 60 and 20 FPS), `gemelo_solo` (brother blocked: yours moves alone; yours
      blocked: nobody), `gemelo_espera` (Review Focus 1), `gemelo_viudo` (Review Focus 2), `gemelo_encima` (Review Focus 3), `gemelo_lanza` (one Activator, both leave,
      arrows mirrored), `gemelo_reinicia` (Review Focus 4).
- [ ] Code, editor, art, sound → OK, and every Crusher case of every level untouched → OK. Commit.

### Task 2: "El Glaciar de los Gemelos" (`glaciar_gemelos`; widths 22, 26, 26, 30, 35)

- [ ] Failing tests: `glaciar_1..5` (real input), `directo_glaciar` (unprepared, reset, solved), `seguido_glaciar`, `lento_glaciar`, `unica_glaciar` (rooms 1, 3, 4 and 5: every
      placement of the pair, launched; only those that use the idea open), `grieta_glaciar` (falling in: climb out on the left, never on the right); `level_solve` lines.
- [ ] `puzles_montana.py`, level, texts → OK; captures looked at; commit.

### Task 3: "La Expedición del Gummy" (`expedicion_gummy`; widths 24, 24, 26, 30, 32)

- [ ] Failing tests: `expedicion_1..5`, `directo_expedicion` (released unprepared: it explodes and nothing is lost), `prisa_expedicion` (room 4 without the arrows: too late),
      `seguido_expedicion`, `lento_expedicion`; `level_solve` lines.
- [ ] Level, texts → OK; captures; commit.

### Task 4: the old cable car, the story, the map and the prize

- [ ] Failing tests: `cabina_vieja` (from the other cabin and close to the wall, walking, 60 and 20 FPS; down to the exit; up again after falling), `vida_teleferico` (the life
      keeps its place), `showcase_rules` for the sign, `story_flow` `secreto_puzle_5`, `collection` with the new cards.
- [ ] Cells, cabin, sign `tut.oldcabin`, `secrets` of `nieve`, islet (map diff only in the Mountains), picture in `make_puzzles.py`, texts → OK; captures; commit.

### Task 5: docs and release

- [ ] Pages (`puzzle-rooms`, `traps-and-mechanisms`, `editor`, `generators`, `sound`, `story-mode`, tests README), `docs_reference`, `project_check`, `run.sh all`, one
      independent review, `version.txt`, push, deploy, hand-off.
