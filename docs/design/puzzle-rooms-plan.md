# Puzzle rooms, step 1: rooms, reset and the Crusher — Implementation Plan

<!-- project_check: future-paths (this plan names files that do not exist yet) -->

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development or superpowers:executing-plans
> to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** a test level with three rooms where the player pushes Crushers tile by tile, launches them with an Activator to
break cracked walls, and can reset only the room they are in.

**Architecture:** `Rooms` is a shared system next to `BossZones`: rectangles from the level JSON that remember their tiles
and their objects at the start. A reset puts the tiles back and creates the room's objects AGAIN from their placements
(`Entities.create`), instead of `resetToHome`, which leaves old state behind (routes, trampoline cooldowns). The Crusher
is a solid entity that moves cell by cell; `PlayerCollision` tells it about head bumps, and pushes and ground pounds use the
existing `pushBy` / `onPound`. `AdventureState` only adds the wipe, the UP prompt and the pause option.

**Tech Stack:** LÖVE 11 / LuaJIT; Python 3 + Pillow / numpy for assets; tests only through `tools/tests/run.sh`.

**Spec:** [puzzle-rooms.md](puzzle-rooms.md) §§ 4, 5, 9 (step 1) and 10. Approved by the user 2026-12-24.

## Global Constraints

- Simulation never touches `love.graphics`, the real `Input` or the real `Sound` outside render functions.
- Puzzle levels are single player: `"modes": []`. The reset is only connected in `AdventureState`.
- Where `level.canBreak == false` (online client) a Crusher never moves by itself.
- Push from the side: 0.2 s, feet on something. Slide: 0.15 s per tile. Launch warning: 0.4 s. Charge: 900 px/s.
- Reset: about 1 s in all, free, no life lost. Dying keeps the room as it is and returns to its `entry`.
- Pickups already taken stay taken; enemies that come back give no points, kills or stomp streak.
- `bomb_rock` is not broken by the Crusher (`TileTypes.hitBreaks`).
- Images and sounds are files; 16 px per tile at ×4, few flat colours. Player texts go in `translations.csv` (es, en).
- No layout from `WINDOW_W/H` at load time, no stencils. Comments and commits in Spanish.
- `Protocol.VERSION` 204 → 205, `version.txt` 0.6.60 → 0.6.61 (only in Task 7; if master moved, the next free ones).
- Commits: `git -c core.fileMode=false`, only the files of the task, with the session's `Co-Authored-By` line.

## Review Focus

1. The Crusher stops where the player is standing → it waits, not solid, until the player leaves; never crushes or
   teleports them (Task 3, `encima`).
2. Head bump or pound between two adjacent Crushers → only one moves (Task 2, `dos_juntos`).
3. Reset while the player carries a room object, or it was thrown into another room → exactly one exists afterwards, at
   its place, with empty hands (Task 4, `llevada`).
4. Reset with the Crusher in mid-charge or with its Activator ON → it comes back still and does not fire by itself
   (Task 4, `en_marcha`).
5. Reset at 20 FPS, twice in a row, or with the pause opened during the wipe → one reset, one wipe, control returns
   (Task 5, `doble`).

## Files

| File | Role |
|---|---|
| Create `src/world/systems/Rooms.lua` | room data, which room someone is in, capture and reset |
| Create `src/world/entities/types/mechanisms/crusher.lua` | the Crusher |
| Create `src/world/entities/types/mechanisms/roomreset.lua` | the reset button |
| Create `src/ui/RoomWipe.lua` | the transition |
| Create `tools/art/world/make_crusher.py`, `tools/sounds/crusher.py` | assets |
| Create `tools/levelgen/prueba_aplastador.py`, `assets/levels/prueba_aplastador.json` | the test level |
| Create `tools/tests/puzzle_rules/` | harness (`main.lua`, `conf.lua`; the same symlinks as `showcase_rules`) |
| Modify `mechanisms/crackwall.lua`, `base/Entity.lua` (`ramInto`) | walls broken in 4 directions, with width |
| Modify `src/player/PlayerCollision.lua` | head-bump notice to a solid body |
| Modify `Level.lua`, `Sim.lua`, `Entities.lua` (`TYPES`) | build rooms, their step, register types |
| Modify `AdventureState.lua`, `PauseState.lua`, `HintBubble.lua`, `hint.lua` | UP, wipe, pause, shared tag |
| Modify `src/editor/Editor{Model,Things,Canvas,Palette,Inspector,Selection,Brush,Hud}.lua` | rooms in the editor |

---

### Task 1: the cracked wall, from every side

**Files:** `src/world/entities/base/Entity.lua` (`ramInto`), `src/world/entities/types/mechanisms/crackwall.lua`,
`tools/art/world/make_crackwall_temple.py`; create `assets/images/world/crackwall_temple_h.png` (48×16: left, middle,
right) and `tools/tests/puzzle_rules/`; add `puzzle_rules` to `tools/tests/battery.txt`.

**Produces:**
- `Entity:ramInto(level, dir, ahead, axis) → boolean`; `axis` `'x'` (default, as today) or `'y'` (`dir` 1 = down).
- `crackwall` prop `cols` (int, default 1, 1-20): the wall grows right from its cell, as `rows` grows up.
- Harness helpers `room(W, H, ents, blocks, links, rooms) → level, es`, `player(level, x, y)`, `step(level, es, secs)`,
  `check(case, ok, msg)`: copied from `door_rules`, with `step` replaced by the real `Sim.step`.

- [ ] **Step 1: failing tests**
  - `muro_vertical`: a wall `{ rows = 1, cols = 3, breakBy = 'ram' }`; a stub entity one tile below calls
    `ramInto(level, -1, 8, 'y')` → returns `true`, wall state `'broken'`. The same from above with `dir = 1`.
  - `muro_ancho`: before breaking, `getOuterBounds()` is `3*T` × `T` and a player falling on its third column stands on it.
  - `muro_igual`: `cols` absent → same box as today; `ramInto(level, 1, 8)` still breaks it from the side.
- [ ] **Step 2:** `tools/tests/run.sh puzzle_rules` → the first two FAIL.
- [ ] **Step 3:** implement both. `shatter` emits one `block_break` per cell. A wall with `rows == 1 and cols > 1` draws the
  horizontal art; any other repeats today's column art per column. The type's `description` also names the Crusher.
- [ ] **Step 4:** `run.sh puzzle_rules` and `run.sh mechanics` → OK (`muro_embestida` and `templo_muros` unchanged).
- [ ] **Step 5:** commit.

### Task 2: the Crusher is pushed

**Files:** create `crusher.lua`, `make_crusher.py`, `tools/sounds/crusher.py`; modify `Entities.lua` (`TYPES`),
`PlayerCollision.lua` (the solid-body loop, `face = 'bottom'`), `assets/sounds/index.json`, `translations.csv`
(`enemy.crusher`: Aplastador / Crusher).

**Produces:**
- Type `crusher`, label `Aplastador`, category Mecanismos, `activatable = true`, `needsLink = true`, prop `dir` =
  `right` (default) | `left` | `up` | `down`. Class fields `solidFull`, `moves`; `flying = false` (`Level:boxTaken` skips
  flyers); not blown, frozen, launched, stomped, knocked nor carried by belts.
- `self.state`: `'rest' | 'slide' | 'angry' | 'charge' | 'settle'`; `self.cc, self.cr` = its current cell.
- `Crusher:tryMove(level, dc, dr) → boolean`; `Crusher:cellFree(level, c, r, charging) → boolean`.
- Generic hook `onHeadBump(pa, level)` on any solid body.

**Decisions**
- `cellFree`: sample 3×3 points inset 4 px with `level:collisionAt` (no one-way platforms) and `level:bodyAt(x, y, self)`,
  skipping `oneway` bodies; when not charging, also `level:boxTaken` with the same inset. Outside its room = not free
  (Task 4 adds that check through `Rooms.of(level, self)`; until then only the level's edge).
- `onHeadBump` is called ONCE per step, after the loop, for the body bumped with the greatest horizontal overlap.
- `onPound` accepts only if `pa.x` is inside its box and the feet are within 4 px of its top; if the player's centre is over
  no Crusher, the one that is `pa.standBody`.
- `pushBy(pa, dx)` always returns 0, notes the direction for this step and sets `pa.pushPoseT = 0.15`. `updateCustom` adds up
  the time while it is noted every step with the same direction; at 0.2 s it calls `tryMove`. A step without it → 0.
- Blocked: `stuckT = 0.25` (a 2 px shake, render only) and sound `crusherStuck`, at most once per bump, pound or
  push held.

- [ ] **Step 1: failing tests** (`T` = 64; the Crusher at rest at column 8, row 6, in a 16 × 10 room)
  - `cabezazo`: the real player jumps under it → after 0.5 s `cr == 5`, `cc == 8`, `y` exactly at the cell's centre.
  - `culetazo`: a ground pound on top → `cr == 7`, and the player is still standing on it (`standBody`).
  - `lado`: walking against it from a platform for 0.15 s → does not move; from 0.2 s → `cc == 9`; in the air → never.
  - `una_a_una`: 1 s of pushing → always at cell centres when at rest; no cell is skipped.
  - `atraviesa`: a drop-through platform above → it passes through. Stone, a door, a box or another Crusher → `cr` unchanged,
    state `'rest'`, `crusherStuck` played once.
  - `dos_juntos`: Crushers at columns 8 and 9; a bump and a pound with the player centred on the join → exactly one moved.
  - `quieto`: 5 s with a Gust and a belt next to it → same cell.
- [ ] **Step 2:** run → FAIL (unknown type `crusher`).
- [ ] **Step 3: assets.** `assets/images/mechanisms/crusher/crusher-Sheet.png`, 5 frames of 16×16 (happy, pushed, angry A,
  angry B, stuck) and `arrow-Sheet.png`, 4 frames of 8×8 (right, left, up, down). Sounds in `mechanics/`: `crusher_push`,
  `crusher_stuck`, `crusher_angry` (0.4 s), `crusher_slam`, `room_reset` (1 s), with ids `crusherPush`, `crusherStuck`,
  `crusherAngry`, `crusherSlam`, `roomReset`. Preview in `~/FlappyMonster_pruebas/aplastador/vista_previa.png`.
- [ ] **Step 4:** implement; look at the preview and at a capture (`SHOT=1` → `puzzle_rules.png`).
- [ ] **Step 5:** run `puzzle_rules`, `mechanics` and `door_rules` → OK. Commit.

### Task 3: the Crusher charges

**Files:** `crusher.lua`, `puzzle_rules/main.lua`.
**Consumes:** `Entity:ramInto` with `axis` (Task 1), `cellFree` (Task 2).

**Decisions**
- Fires when `level:signal(props.id)` CHANGES, at rest only; `lastSig` is set on its first step and is nil after `init`.
- `'angry'` 0.4 s (solid, faces A / B alternating) → `'charge'`. While charging it is NOT a solid body.
- It charges cell by cell. Before entering the next one: `ramInto`, then `level:breakTile` if `TileTypes.hitBreaks` (with
  `block_break` and `blockBreak`, like `Explosions`), then `cellFree(…, true)`. Not free → stop at the centre of its cell,
  `crusherSlam`, `shake_small`. Activators, `bomb_rock`, doors and boxes stop it and are not hit.
- Enemies ahead: `sweepAhead`. Player: own `interact(pa)`; in `'charge'` and overlapping →
  `return 'hurt', 1, 'hazard', { part = 'dash' }`, otherwise nil. Once per player and charge.
- On stopping: `'settle'` (not solid, harmless) while it overlaps a player; then `'rest'`.

- [ ] **Step 1: failing tests**
  - `lanza_4`: for each `dir`, a cracked wall 4 cells away and stone at 7 → wall `'broken'`, the Crusher rests at cell 6.
  - `otra_vez`: a second hit on the Activator, in both directions of change (ON → OFF too) → it launches again.
  - `ladrillos`: three bricks in a row → all broken; `bomb_rock` → intact and the Crusher beside it.
  - `golpe`: a player in its way loses exactly 1 hp, is not pushed more than 1 tile, and the Crusher does not stop.
  - `encima`: the player stands in the cell where it stops → `'settle'`, no more hp lost, `x` does not jump; on leaving,
    `'rest'` and solid.
  - `dos`: Crusher B in A's line → A stops beside B; with B launched upwards first, A reaches the wall.
  - `lento`: `lanza_4` with steps of 1/20 s → the same final cells.
- [ ] **Step 2:** run → FAIL. **Step 3:** implement. **Step 4:** run → OK. **Step 5:** commit.

### Task 4: rooms and their reset

**Files:** create `Rooms.lua`; modify `Level.lua` (`self.rooms = Rooms.build(lvl.rooms, self)`), `Sim.lua`, `crusher.lua`
(room edge), `puzzle_rules/main.lua`.

**Produces**
- JSON `rooms: [{ id, col, row, w, h, entry: [col, row] }]`; `entry` missing = the first standable cell from the left.
- `Rooms.normalize(raw, i) → room | nil`, `Rooms.serialize(room) → table`, `Rooms.build(list, level) → list`.
- `Rooms.at(level, x, y) → room | nil`; `Rooms.of(level, e) → room | nil` (by the cell where `e` was PLACED).
- `Rooms.capture(level, entities)`: raw tiles of each room and its objects `{ placeIdx, placement }`, reserves included.
- `Rooms.step(level, players, entities, onEnter)`: called by `Sim.step` after `Carry.step`. On entering: `pa.room`,
  `pa.spawnX/Y` = the entry, the room's objects awake, `onEnter(pa, room)` (hook `h.roomEnter`).
- `Rooms.reset(level, room, entities, players, opts)`; `opts.prepare(e, placeIdx)` lets the state set its own marks.
- `Sim.buryOne(level, e)`, extracted from `Sim.buryPlaced`.

**What `Rooms.reset` does, in this order**
1. `Carry.drop` for any player holding an object of the room.
2. End a running timer button first: its stars go back to blocks (`TimerSwitch.update(level, math.huge)`). The timer
   belongs to the whole level, so this is the only thing a reset can end outside its room.
3. `setTileRaw` on every changed cell; clear that cell's `iceWear`, `iceRegrow`, `iceMelt`, `iceHeadAt`, `iceBrokeAt` and
   `tileAnim`; then `level:updateSwitchBlocks(true)`.
4. Remove from `entities` everything WITHOUT `placeIdx` that is inside the rectangle (projectiles, what was born in play).
5. For each captured object: a checkpoint, or a pickup already taken (not in the list, or state `'dead'`), is left alone.
   Any other is created again with `Entities.create(placement)` (which already puts reserves in reserve), gets its
   `placeIdx`, `levelRef` if `wantsLevel`, `opts.prepare`, and `Sim.buryOne`. It takes the old one's place in the list or, if
   the old one was removed, goes before the first object with a greater `placeIdx`.
6. An enemy that had already been defeated gets `counted = true`. A defeat is noted in the room by placement when the
   object is found dead or missing, and is never forgotten.
7. Players of the room: to `entry`, speed 0, and `standBody`, `rideBody`, `bodyHit`, `trampOwed`, `sepDir`, ground pound and
   launch state cleared. `hp`, lives and power-ups do not change.
8. `Sim.bodies(level, entities)`, so nobody collides with the old objects.

- [ ] **Step 1: failing tests** (two rooms side by side)
  - `restaura`: room 1 with a brick, an Activator, an ON block, thin ice, a box, a Crusher, a cracked wall, a door and a
    dispenser; break, hit, push and use everything, reset → tiles identical to the capture and each object with the same
    type, `x`, `y` and `state` as a freshly created one.
  - `vecina`: room 2, altered in the same way, keeps every tile and the SAME entity instances after resetting room 1.
  - `llevada`: a small box of room 1 in the hands, and in another run thrown into room 2 → after the reset there is exactly
    one, at its place, and `pa.carrying == nil`.
  - `en_marcha`: reset in `'angry'`, in `'charge'` and with its Activator ON → 2 s later it is still at rest in its cell.
  - `una_vez`: a star taken does not come back, one not taken is there; a stomped Gummy comes back with `counted`.
  - `enterrada`: something hidden in packed snow, taken out → after the reset it is buried again.
  - `muerte`: the player dies → respawns at `entry` and the pushed Crusher is still where it was left.
  - `borde`: a Crusher launched towards the edge of its room with no wall → stops in its last cell.
- [ ] **Step 2:** run → FAIL. **Step 3:** implement. **Step 4:** run → OK, and `mechanics` → OK. **Step 5:** commit.

### Task 5: the button, the wipe and the pause

**Files:** create `roomreset.lua`, `RoomWipe.lua`; modify `AdventureState.lua`, `PauseState.lua`, `HintBubble.lua`, `hint.lua`,
`Entities.lua`, `translations.csv`, `make_crusher.py` (button and wipe art).

**Produces**
- Type `roomreset`, label `Botón de reinicio de sala`, Mecanismos, no props: it resets the room it is IN (the spec's optional
  `room = id` is dropped: a button outside its room would break "a room is solved from inside"). `RoomReset.usable(list, pa) → e | nil`: the closest
  within 1 tile sideways and 1.2 up or down.
- `Bubble.drawTag(x, top, alpha, mark)`: the tag with the UP button, moved from `Hint:renderOverlay`; `mark` = `'!'` or
  an image. The sign looks the same as before.
- `RoomWipe.new(onCovered) → w`; `w:update(dt)`, `w:draw()`, `w.done`. 0.4 s closing, 0.2 s closed (`onCovered` once, at
  the start), 0.4 s opening. Crusher blocks of 64 px close in from both sides, column by column, to cover the CURRENT
  screen width (`assets/images/ui/transition/crushers.png`). `resetRoom` plays `roomReset` when it starts.
- `AdventureState:canResetRoom() → boolean`; `AdventureState:resetRoom()`.

**Decisions**
- While `self.roomWipe` exists, the world and the level clock stop, as with a sign's `showcase`. The wipe is checked
  BEFORE the pause input. It is drawn above the HUD and below the game-over window.
- `canResetRoom`: in a room, and not demo, won, ending, dying, respawning or already in a wipe.
- UP: first `RoomReset.usable`, then `Hint.readable`, both only if nothing can be picked up.
- `prepare` sets `taken` / `freed` as `enter` does and calls `onSoloStart`. Shared with `enter`: `AdventureState:_mark(e, i)`.
- `counted` enemies: `onKill` and the `stomp` handler skip kills, points, streak and popup; the bounce stays.
- `h.roomEnter` drops the current checkpoint, so touching it again works.
- Pause: `pause.reset_room` (REINICIAR SALA / RESET ROOM), blue, right after RESUME and only if `canResetRoom`; it does not
  stop the music nor ask. LEAVE is still the last option (other harnesses rely on it).

- [ ] **Step 1: failing tests** with the real state, as in `showcase_rules`, on a level written by the test
  - `boton`: UP beside the button → `roomWipe`; after 1.1 s the room is restored, the player at `entry`, lives equal, and
    `levelTime` advanced less than 0.1 s. Two tiles away → nothing.
  - `pausa`: inside a room the options are resume, reset, retry, leave; outside, without reset. Choosing it resets.
  - `doble`: UP and pause pressed on every frame of the wipe, at 60 and 20 FPS → one single reset, no pause, control back.
  - `puntos`: stomping the same Gummy before and after a reset → score and kills count once.
- [ ] **Step 2:** run → FAIL. **Step 3:** implement. **Step 4:** run `puzzle_rules`, `showcase_rules` and `menu_flow` → OK; look at
  the capture of the tag, the half-closed wipe at 1280 and at 1600 px wide, and the pause.
- [ ] **Step 5:** commit.

### Task 6: rooms in the editor

**Files:** the eight editor files, `tools/tests/editor_open/main.lua`.
**Consumes:** `Rooms.normalize`, `Rooms.serialize`.

**Produces:** thing kind `room` (list `m.rooms`), parallel to `zone`: `Model:roomAt(c, r)`, `Model:roomById(id)`,
`Model:addRoom(c0, r0, c1, r1)`. Palette `Sala de puzle` in Mecanismos; blue frame; drag to create, click = 20×11.

**Decisions**
- The entry is a point dragged on the map; it moves with the room when moving, copying, or growing the level. `rooms` joins
  `KNOWN`, saving, undo, resizing and `shiftObjects`.
- Warnings, exact texts:
  - error `La sala #N se solapa con la sala #M`
  - error `La entrada de la sala #N no es un sitio donde se pueda estar de pie`
  - error `Botón de reinicio (c,r) fuera de toda sala`
  - warn `La sala #N no tiene botón de reinicio`
  - warn `Aplastador (c,r) fuera de toda sala: no se podrá recolocar`
  - warn `Conexión entre salas: el Activador (c,r) está en la sala #N y mueve algo de la sala #M`
  - warn `La sala #N tiene un jefe o una inundación dentro: el reinicio no los restaura`

- [ ] **Step 1: failing test** `salas` in `editor_open`: create a room by dragging, save, load → identical; undo and redo; grow
  the level 3 columns to the left → room and entry moved 3; duplicate → new id; each warning appears in its own case and
  in none of the others.
- [ ] **Step 2:** run → FAIL. **Step 3:** implement. **Step 4:** `run.sh editor_open` → OK; look at its capture. **Step 5:** commit.

### Task 7: the test level, docs and release

**Files:** `prueba_aplastador.py`, the level, `Worlds.lua` (`MEMBERS.prueba_aplastador = 'fortaleza'`), docs, versions.

**The level:** 70 × 13, `background: fortress`, `modes: []`, name `Prueba: el Aplastador` / `Test: the Crusher`. Row 1 is ceiling, rows
12-13 floor, columns 1 and 70 wall. Everything not listed is empty. `X` = `crackwall`, `breakBy = ram`; platforms are
`platform_drop`; Activators start OFF. The player starts at (3, 11).

| | Room 1, columns 1-23 | Room 2, columns 24-46 | Room 3, columns 47-70 |
|---|---|---|---|
| Teaches | bump and launch | platforms, side push and pound | one Crusher in the way of another |
| Entry · reset | (3, 11) · (2, 11) | (25, 11) · (24, 11) | (48, 11) · (47, 11) |
| Crusher | right (8, 8) | right (28, 4) | A right (51, 8); B up (58, 8) |
| Activator | (5, 9) | (37, 9) | for B (62, 9); for A (52, 3) |
| Stone | col 17 rows 2-6; cols 17-23 rows 10-11; col 23 rows 2-7; (13, 8) | cols 27-28 row 5; (34, 9), (34, 10); col 40 rows 2-7; cols 40-46 row 11; col 46 rows 2-8 | cols 47-56 and 60-63 row 6; cols 49-53 rows 7 and 9; (49, 8); col 64 rows 2-6; cols 64-69 rows 10-11 |
| X | col 17 rows 7-9 | col 40 rows 8-10 | cols 57-59 row 6; col 64 rows 7-9 |
| Platforms | none | cols 24-26 row 9; cols 24-26 row 7 | cols 60-61 row 10; cols 55-56 row 8 |
| Solution | bump ×1, launch | right ×1 (×2 also works), pound ×4, launch | launch B, climb through the hole, launch A |
| Crusher ends at | (22, 7) | (45, 8) | B (58, 2); A (69, 8) |

The goal is column 66, rows 7-9. One important sign per room, on the entry's side, that looks at the wall and does not
give the solution (`puzzle.test_1` … `puzzle.test_3`).

- [ ] **Step 1: failing tests**
  - `solucion_1` … `solucion_3`: the harness carries out the row *Solution* with the real player. It may place the player on a
    standable cell, but every bump, push and pound is real input → the Crusher ends in its cell, the wall is `'broken'`.
  - `sin_atajo`: `level_solve` on the original level → the goal is NOT reached. With each `X` taken out and the Crushers
    where they end → it is.
  - `estropeado`: in each room, a wrong launch, then a reset → the solution works.
- [ ] **Step 2:** run → FAIL. **Step 3:** write the generator and the level. If a position turns out unreachable, change the
  platforms, never the player's physics, and correct this table. **Step 4:** run → OK.
- [ ] **Step 5: docs.** New `docs/gameplay/puzzle-rooms.md` (usual skeleton) + its line in `docs/README.md` and in `CLAUDE.md`'s
  table; level-format (`rooms`, wall `cols`), editor, traps-and-mechanisms, menus (pause), showcase (shared tag), netcode
  (v205), README row of `puzzle_rules`; spec § 9 step 1 → built; `run.sh docs_reference`.
- [ ] **Step 6:** `run.sh project_check` → OK; `run.sh all` → `TODO OK`, and no `FALLA` line in its output.
- [ ] **Step 7:** versions, commit, `git fetch`, push, `tools/deploy_server.sh`; report the version and commit it prints.
- [ ] **Step 8: hand-off.** To be judged by the user: the 0.2 s push, the speed, whether the arrow is understood, the
  looks, the sounds (not listened to), the UP prompt on a phone. How to open it: Free Play, "Aplastador".
