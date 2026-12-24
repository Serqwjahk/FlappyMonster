# Puzzle rooms, step 3: the two Fortress levels in the story — Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development or superpowers:executing-plans
> to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** two secret puzzle levels of the Fortress, found through a hidden exit in the Dynamite Quarry, on the story map, each giving
one half of a picture kept in the Collection.

**Architecture:** no new object type: both levels are made with what steps 1 and 2 built. Each level comes from its own generator and
each room has its solution run by `puzzle_rules` with real input. The story part is data (`Worlds.lua`, the map generator,
`collectibles.json`); the only new screen code is one Collection tab and one line in the results.

**Tech Stack:** LÖVE 11 / LuaJIT; Python 3 + Pillow for generators; tests only through `tools/tests/run.sh`.

**Spec:** [puzzle-rooms.md](puzzle-rooms.md) §§ 8, 9 (step 3), 10 and 11. What exists: [puzzle rooms today](../gameplay/puzzle-rooms.md).

**To be decided by the user before Task 4: the prize** (spec § 11). This plan takes the spec's proposal: one puzzle piece per level, and
the two pieces of an island form a picture. Another answer changes Task 4 only.

## Global Constraints

- Never rename an id: `prensa_abandonada`, `linea_de_montaje`, `pieza_fortaleza_1`, `pieza_fortaleza_2` are final once released.
- Both levels: `"modes": []`, `background: fortress`, `timeLimit: 1800`, explicit `parTime` (the automatic one is 0.75 s per column, too
  short for a puzzle; without `timeLimit` the player dies at 600 s).
- 5 rooms each: the first teaches without danger, the last asks for everything. No enemies. A mistake costs time, never the level.
- A room cannot be skipped, and no solution depends on pixels or luck.
- If a cell turns out wrong, change the level, never the physics, and correct the table here.
- Nothing is saved until the level is finished. Pieces do not count for the Groove's gate.
- `cantera_dinamita.json` holds the user's edits: change only the cells named in Task 3, never with `build.py`.
- Images are files, 16 px per tile at ×4, few flat colours. Player texts in `translations.csv`, every language of the file.
- Comments and commits in Spanish. Commits: `git -c core.fileMode=false`, only the files of the task, with the session's `Co-Authored-By` line.
- `version.txt` 0.6.62 → 0.6.63 (Task 5; if master moved, the next free one). `Protocol.VERSION` stays 206: no new type or field.

## Review Focus

1. The player waits next to an exit whose plate is `hold`, or runs from the plate → the door is never crossed without the weight (Task 1, `atajo_prensa`).
2. The Activator is hit before anything is prepared → the room can still be solved, or its reset button can be reached (Tasks 1 and 2, `directo_*`).
3. The secret exit is used, then the game closed before finishing the new level → the node stays open and no piece is owned (Task 3, `secreto_puzle`).
4. A level is finished a second time, or with the piece already owned → it is not announced again and the count does not change (Task 4, `piezas_puzle`).
5. A save from before this version, with the Collection complete → it loads, the Groove stays open, the new tab shows 0/1 (Task 4, `piezas_puzle`).

## Files

| File | Role |
|---|---|
| Create `prensa_abandonada.py`, `linea_de_montaje.py` (in `tools/levelgen/`) | generators, same shape as `prueba_gummy_camino.py` |
| Create `prensa_abandonada.json`, `linea_de_montaje.json` (in `assets/levels/`) | the levels |
| Modify `src/story/Worlds.lua`, `tools/art/story/make_overworld.py` → `assets/story/overworld.json` | the two secret nodes |
| Modify `assets/levels/cantera_dinamita.json` | the secret exit |
| Modify `assets/story/collectibles.json`, `src/story/Collect.lua` | kind `puzzle` |
| Modify `StoryCollectionState.lua`, `StoryMapState.lua`, `StoryResultsState.lua` (in `src/states/story/`) | the tab; what was won |
| Modify `tools/art/story/make_collectibles.py`; create the folder `puzzles/` (in `assets/images/story/`) | icons and the picture |
| Modify `tools/tests/{puzzle_rules,story_flow,collection}/main.lua`, `tools/tests/battery.txt`, `tools/tests/README.md` | tests |

---

### Task 1: "La Prensa Abandonada" / "The Abandoned Press" (the Crusher)

**Files:** its generator and level, `Worlds.lua` (for now `MEMBERS.prensa_abandonada = 'fortaleza'`), `puzzle_rules`, `battery.txt`, texts.

**Interfaces**
- Consumes (in `puzzle_rules`): `testLevel(id)`, `placed`, `put`, `bump`, `pound`, `pushTo`, `openAt`.
- Produces: the level, 128 × 13. Room offsets 0, 22, 46, 72, 96; the goal at column 125, rows 9-11. `parTime` 300.

Row 1 ceiling, rows 12-13 ground, exits in rows 9-11 of each room's last column, with stone above them. Entry (3, 11), reset (2, 11).
Columns are local to the room. P = one-way platform. Every Crusher and door not named as linked has no link.

| Room, width | Objects | Solution | Teaches |
|---|---|---|---|
| 1, 22 | Crusher → right (9, 8); P row 10, columns 3-7; pillar column 15, rows 2-8; Activator (5, 7) → Crusher; cracked wall = exit | pound once, hit the Activator | aim, then launch |
| 2, 24 | Crusher (6, 8), no Activator; P row 8, columns 3-13, and row 10, columns 2-3; lava (9-12, 12); plate `hold` (18, 11) → exit door | bump it to row 7, push it to column 14, pound it to row 11, push it to column 18 | it is also a weight |
| 3, 26 | Crusher → right (8, 8); P row 10, columns 3-6; Activator (5, 7); lava (10-17, 12); P row 10, columns 11, 14 and 17; stone (20, 11); plate `hold` (19, 11) → exit door | pound to row 11, launch: it crosses the lava and stops on the plate | the launch carries the weight where you cannot push |
| 4, 24 | slab row 5 with a cracked wall 3 × 1 at (11-13, 5); K1 → right (5, 8); K2 → up (9, 10); Activator Y (11, 9) → K2; Activator X (9, 2) → K1; lintel column 22, rows 6-9; P row 10, columns 2-3 and 15-17; row 9, columns 12-13; row 7, columns 11-13; cracked wall = exit | pound K1 twice; pound K2 to row 11, push it to column 12, hit Y; climb through the hole, hit X | one opens the way to the other |
| 5, 24 | slab row 6 from column 5, with a cracked wall 3 × 1 at (18-20, 6); P rows 10, 8 and 6, columns 2-4; K2 → down (15, 4); K3 → right (15, 8); Activator (5, 9) → both; lintel column 21, rows 7-8; cracked wall = exit | pound K2 to row 5, push it to column 19, hit; pound K3 to row 9 through the hole, hit again | one Activator, two Crushers, two uses |

Measured with the real physics while planning: the mechanics of rooms 2, 3 and 5, and the pushing of room 4. Limits that the rooms use:
a bump moves a Crusher with 2-4 free rows under it (not 1 or 5); a pound needs 2 free rows above; a 3-tile climb is the exact limit of the double jump, so no step is higher than 2.
Room 5 has no dead end: hitting first leaves K2 on the slab, where it can still be pushed. In room 3 a Crusher launched from row 8, 9 or
10 ends far from the plate: that is what the reset is for.

One important sign per room (`puzzle.press_1` … `puzzle.press_5`), 4 columns after the entry, that looks at the exit (room 4: at X) and does
not give the solution.

- [ ] **Step 1: failing tests** in `puzzle_rules`, data table `PRENSA` like `SOLUTION`:
  - `prensa_1` … `prensa_5`: the *Solution* column with real input → the exit is open (wall `broken` or `openAt`), player alive with 3 hearts.
  - `directo_prensa`: each room, its Activators hit with nothing prepared → exit closed; `Rooms.reset`; the solution works. In room 5,
    also without the reset.
  - `atajo_prensa`: rooms 2 and 3, the player stands on the plate for 1 s and runs to the exit jumping → its column stays under the door's.
  - `level_solve EXPECT=no MAXN=20000` with `prensa_abandonada.json` in the battery, whole and room by room (`START` = the entry,
    `GOALCOL` = one column past the exit).
- [ ] **Step 2:** `CASE=prensa_1 tools/tests/run.sh puzzle_rules` → FAIL, the level does not exist.
- [ ] **Step 3:** generator (`room(n, c0, w)` adds the offset, the reset button, the sign and the entry), level and texts.
- [ ] **Step 4:** `run.sh puzzle_rules` and the `level_solve` line → OK. Look at one capture per room.
- [ ] **Step 5:** `run.sh docs_reference`, `run.sh project_check` → OK; commit.

### Task 2: "Línea de Montaje" / "Assembly Line" (the Gummy)

**Files:** its generator and level, `MEMBERS.linea_de_montaje = 'fortaleza'`, `puzzle_rules`, `battery.txt`, texts.

**Interfaces**
- Consumes: the helpers of Task 1, and `runTrail(level, es, sol)`.
- Produces: the level, 138 × 15. Room offsets 0, 24, 50, 74, 100; the goal at column 135, rows 9-11. `parTime` 330.

Gummy above (rows 2-7, its floor in row 8), player below (rows 9-11, ground from row 12). A **pit** is where the player's ground goes
down to row 14. Entry (3, 11), reset (2, 11). The Gummy starts at (3, 7), facing right; Activator R releases it. The burrow opens the exit
door (`stay`). Pop blocks replace their floor cell and hold a trampoline 1.5.

| Room, width | Objects | Solution | Teaches |
|---|---|---|---|
| 1, 24 | R (5, 9); pop (8, 8); gap (9-10, 8); gate (16, 7) ← Activator (14, 9), `stay`; burrow (21, 7) | bump the block, open the gate, release | prepare everything first |
| 2, 26 | R (5, 9); belt (8-13, 8), to the left, 160 px/s ← Activator (10, 9); gates (17, 7) and (18, 7), 1 × 2, not `stay` ← plates `hold` (17, 11) and (9, 11); small box (12, 11); burrow (24, 7) | flip the belt, put the box on (17, 11), release, stand on (9, 11) | a weight and you |
| 3, 24 | R (4, 9); pit columns 6-19; gap (13, 8); Crusher (8, 10), no Activator; P row 11, columns 6-12; burrow (20, 7) | push the Crusher to column 13, bump it twice from the pit, release | the Crusher is a bridge |
| 4, 26 | R (5, 9); spikes (9, 7) and (14, 7), out ← plates `hold` (9, 11) and (14, 11); spikes (17, 7), hidden ← plate `latch` (11, 11); burrow (23, 7) | release, stand on (9, 11), jump over (11, 11), stand on (14, 11) | walk with it |
| 5, 32 | R (4, 9); pit columns 7-17; gap (11, 8); Crusher (8, 10); P row 11, columns 7-10; shelf row 6, columns 14-25; belt (20-24, 8), to the left, 160 ← Activator (21, 9); pop (27, 8); arrow → right (31, 7) ← Activator (24, 9); spikes (19, 5), out ← plate `hold` (19, 11); burrow (15, 5) | bridge (Crusher to column 11, two bumps), belt, pop block, arrow, release, stand on (19, 11) | everything |

Measured while planning: room 3 whole (bridge missing → it explodes; a third bump changes nothing), the belt (against: it walks in place
without exploding, so flipping it late also works) and the two gates of room 2. Room 5's second half is the test level's room 3, moved.
In room 4 the Gummy takes 2.3 s between the two spikes and the player needs 1.3 s.

Signs `puzzle.line_1` … `puzzle.line_5`, that look at the burrow.

- [ ] **Step 1: failing tests**, data table `LINEA` like `TRAIL`:
  - `linea_1` … `linea_5`: the *Solution* column → burrow `'solved'`, exit open, player alive.
  - `directo_linea`: each room, only R → never `'solved'`, exit closed; `Rooms.reset`; the solution works.
  - `linea_2` without the box, `linea_4` stepping on (11, 11), `linea_5` without anyone on (19, 11) → `'boom'`.
  - `lento_linea`: `linea_2`, `linea_4` and `linea_5` at 20 FPS → the same results.
  - `level_solve EXPECT=no MAXN=20000` and `level_solve DOORS=all` for this level in the battery.
- [ ] **Step 2:** `CASE=linea_1 tools/tests/run.sh puzzle_rules` → FAIL. **Step 3:** generator, level, texts.
- [ ] **Step 4:** the same tests → OK; one capture per room. **Step 5:** `docs_reference`, `project_check`, commit.

### Task 3: the secret exit and the map

**Files:** `cantera_dinamita.json`, `Worlds.lua`, `make_overworld.py`, `overworld.json`, `story_flow`, `battery.txt`.

**Interfaces**
- Produces, in `Worlds.LIST[4].secrets`, AFTER Typhoon (the stop numbers of the others must not move):
  `{ level = 'prensa_abandonada', from = 'cantera_dinamita', exit = true }` and
  `{ level = 'linea_de_montaje', from = 'prensa_abandonada', after = { 'prensa_abandonada' } }`. Their `MEMBERS` lines go away.

**The exit:** the miners' tunnel of 4-2 (rows 23-25, under the bomb rock of columns 40-42) ends on the left in solid stone. Columns 38-39 of
rows 23-25 become `fake_solid`; columns 35-37, a chamber; column 35, `secret_exit` in the three rows. The hint: the fake patch shows the
quarry's other stone (`fakeLooks`), different from the wall around it. The cells are changed by a one-off script that checks they are solid
first and is not kept; no other cell of the file changes.

**The map:** two entries after Typhoon in `SECRETS`, starting values to be adjusted by looking at the map:
`('prensa_abandonada', 'fortaleza', (2, 5), [(71.0, 44.9)], (71.2, 46.4), (71.4, 46.6, 1.7, 1.2), 'f')` and
`('linea_de_montaje', 'fortaleza', 'prensa_abandonada', [(72.8, 47.2)], (74.6, 46.6), (74.8, 46.8, 1.6, 1.2), 'f')`.

- [ ] **Step 1: failing tests**
  - `level_solve GOAL=secret_exit BREAK=1 -- assets/levels/cantera_dinamita.json` in the battery.
  - `story_flow` `secreto_puzle`: both nodes hidden; leaving 4-2 through the exit opens only the first; reloading the save keeps it open
    with no piece; finishing it opens the second; finishing the second opens nothing else. `Worlds.secretExitOf('taller_trampas')` is
    still Typhoon. Neither level is in any online list (`LevelCatalog.info`).
- [ ] **Step 2:** run → FAIL. **Step 3:** the cells, `Worlds.lua`, the map generator. **Step 4:** run → OK, and the normal goal of 4-2 is still
  reached. Look at a capture of the tunnel (the patch can be noticed, but does not shout) and of the map (no path over the jungle or
  over Typhoon's islet; the diff of `overworld.json` touches only that sea).
- [ ] **Step 5:** `project_check`, commit.

### Task 4: the prize (only after the user's answer)

**Files:** `collectibles.json`, `Collect.lua`, the three story states, `make_collectibles.py`, images, texts, `collection`, `story_flow`.

**Interfaces**
- Catalog entries `pieza_fortaleza_1` (level `prensa_abandonada`) and `pieza_fortaleza_2` (`linea_de_montaje`):
  `kind = 'puzzle'`, no `source.boss`, `puzzle = { world = 'fortaleza', index = 1 | 2 }`, `keys = 'story.collect.<id>'`.
- `Collect.puzzles() → { { world, pieces = { entry, … } }, … }`, in `Worlds` order, only islands with pieces.
- `Collect.count(data)` without a kind leaves `puzzle` out, so today's totals do not change; `Collect.count(data, 'puzzle')` counts pieces.
- `StoryResultsState` receives `collected = { ids }`: what `onFinish` really added, a boss's drops included.

**Decisions**
- New tab `puzzles` ("PUZLES" / "PUZZLES") between shards and films, one card per island, counted in finished pictures (0/1 today). The tab
  row takes its width from the number of tabs and fits at 960. Pieces do not appear in the first tab.
- A picture is `<world>.png` in that `puzzles/` folder, 64 × 48, cut in two by `piece_1.png` and `piece_2.png` (jigsaw edge, shared by all
  islands). Missing pieces are a dark silhouette. The Fortress picture: the Crusher and the trail Gummy side by side on a belt.
- Map node and results use a 17 × 13 piece icon per entry, in `assets/images/story/collectibles/`.
- Results: under the grade, icon + "¡Conseguido: <name>!" / "You got: <name>!", from the moment the grade is stamped.

- [ ] **Step 1: failing tests**
  - `collection` `piezas_puzle`: with 0, 1 and 2 pieces → 1 card, count 0/1, 0/1, 1/1; the first tab and the Groove's gate do not change;
    an old save loads; four tabs inside the screen at 960; images and texts exist in every language.
  - `story_flow` `secreto_puzle` (extended): finishing each level adds its piece, only on finishing; the results receive it; the second
    time `collected` is empty.
- [ ] **Step 2:** run → FAIL. **Step 3:** catalog, code, images, texts. **Step 4:** run → OK; look at captures of the tab with 0, 1 and 2 pieces, the
  results and the map node. **Step 5:** `project_check`, commit.

### Task 5: docs and release

- [ ] **Step 1: docs.** `docs/gameplay/puzzle-rooms.md` (the two levels, room by room), story-mode (the exit under "Where they are", the
  secrets, the tab), world-map, generators, tests README; spec: status, § 9 step 3 → built, § 11 → the user's answer; `docs_reference`.
- [ ] **Step 2:** `run.sh project_check` → OK; `run.sh all` → `TODO OK`, with no `FALLA` line.
- [ ] **Step 3:** final Opus review of the whole diff, if the user chooses it; its critical and important findings fixed with a failing test first.
- [ ] **Step 4:** `version.txt`, commit, `git fetch`, `git log HEAD..origin/master`, push, `tools/deploy_server.sh`; report the version and commit it prints.
- [ ] **Step 5: hand-off.** For the user to judge: whether the puzzles are fun and clear, their order of difficulty, `parTime`, whether the fake wall is
  fair, the map, the picture. How to see them: the tunnel of 4-2, or Free Play (debug menu).
