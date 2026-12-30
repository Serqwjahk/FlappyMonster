<!-- project_check: future-paths -->
# Signs and secret exits: the plan (2026-12-30)

**Goal:** no text gives a secret away, signs say only what cannot be seen, and four exits in plain sight get their own disguise.
**Spec:** [signs-and-secrets-audit](signs-and-secrets-audit.md), approach B, approved by the user (2026-12-30: "a different disguise per exit, and remove the 75 signs").
**Status: BUILT 0.6.81.** The cells below are the ones really built.
**How:** level data, one decoration (the hut) and texts. No new tile, entity or message: `Protocol.VERSION` stays; `version.txt` + 1.

## Rules for every task

- Only the cells named here change; the levels are the user's. Each level is patched line by line, never rebuilt.
- Extra lives are remembered by their position in `entities`. A sign removed BEFORE a life leaves its place to the last entity of the list.
- `tempanos_a_la_deriva` has an edit of the user in progress: only the line of the sign is committed.
- Nobody enters an exit by accident going forward, and whoever gets in can get out.

## Review focus (what could bite)

1. An old save keeps its lives where they were → `vidas_carteles` and the `vida_*` cases check every life's number.
2. A sealed exit that nobody can leave without taking it → `repisa_sale`, `casita_tronco`, and the way back of `campanario_ahogado`.
3. Somebody swims or jumps in by accident through a fake → `casita`, `cabana`, `repisa`.
4. A generator run again brings the signs back → `Puzzle.room` writes a sign only for the keys in `SIGNS`.
5. A key left without text, or a text nobody uses → `project_check`, plus a new case `carteles`.

## Tasks

- [x] **1. The checks** (`tools/tests/project_check`): case `carteles`: every sign has an existing text; no sign within 12 columns and 8 rows of a `secret_exit` is important or looks at it;
      every `tut.` / `puzzle.` / `via.` / `nubes.` row is used by a level.
- [x] **2. Signs and texts:** remove 105 + the 2 without text, trim 28 (`seals`, `bay_goal`, `coldgun` stop being important; `geode` looks only at the door), 8 Collection clues, `puzles_lib.py`, `showcase_rules`, the `vida_*` cases.
- [x] **3. 1-3, the hollow trunk:** the house is shut (right wall at col 87, solid floor at 83-84); a stump of FAKE bark hangs from it (85-86, row 6) over a leaf ledge (row 7) and leads up through its leaf floor (85-87, row 5). From the branch at 89-91 or the canopy below.
- [x] **4. 2-1, the shuttered hut:** decoration `lifeguard_hut` (front, `DecoFx.opened`) and a back wall (`bgTiles`); no solid cell changes.
- [x] **5. 3-2, the sealed ledge:** wall at (144, 16-17), the crack (145, 18) open again, bricks to break at (142-143, 14-15), way out through a drop-through platform at (143, 18).
- [x] **6. 7-1, the plugged steps:** fake rock under water at (166-168, 29) and (165-167, 30), so the way is as wide as it was; the rock around it waterlogged too, or the plug shows.
- [x] **7. Close:** docs of each system, `docs_reference`, `run.sh all`, review, version, push, deploy.
