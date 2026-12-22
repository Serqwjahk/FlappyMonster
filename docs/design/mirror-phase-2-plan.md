# Mirror phase 2 — implementation plan, milestone 1 (the Mirror in single player)

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or
> superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** the Mirror's fake death and victory, the twist, the floor that breaks into a glass arena, the shard shield,
its new look and the retry from phase 2, playable in single player so the user can try it with `love .`.

**Architecture:** the same `mirror` entity goes on into phase 2 (a new part file adds the methods). Small GENERIC hooks
in `Boss.lua` / `BossZones.lua` / `bossdrops.lua` (rule 2): a boss can hold its death (fake defeat), ask for a fake
"boss defeated" event, belong to a second zone, take its HP from a hook, and ask the drops director for a rain. The
glass arena is a second boss zone right below the first one in `ruta_del_espejo`.

**Tech stack:** LÖVE 11 / LuaJIT; Python generators (`~/.venvs/fm-music/bin/python` on the Mac) for the tile, the
sprites and the sounds; harnesses through `tools/tests/run.sh`.

**Spec:** [mirror-phase-2.md](mirror-phase-2.md) (read it first).

## Global constraints

- Shared simulation code never touches `love.graphics`, the real `Input` or the real `Sound` outside render functions
  (sounds through `Sound.play`, which the server turns into events, as the Mirror already does).
- Everything a client will draw must come from fields that can be packed (milestone 3 packs them): keep the phase-2
  state in plain fields (`p2`, `p2State`, `p2T`, `orbitA`, `shards[i]`).
- Every image and sound is a committed file from a generator; pixel art, integer positions.
- Player-facing text only through `assets/lang/translations.csv`.
- Ids never renamed; `ruta_del_espejo` keeps its name. Only rows are ADDED under the level; nothing above changes.
- Code comments and commit messages in Spanish; docs in English.
- Phase 1 behaviour unchanged (the existing `boss_sim LEVEL=assets/levels/ruta_del_espejo.json` must still pass).
- Rule 7: the fake victory's food and lives are normal pickups (saved only when the level ends).
- Not pushed / deployed at the end of this milestone: the online client cannot draw phase 2 yet (milestone 3).

## Review focus

1. The player dies during the fake victory, the twist or the fall → respawns in a sensible place (zone 2 once it is
   fighting; never in zone 1's hole) and the fight goes on. Test: `mirror2_rules caida_muerte`.
2. A player hits the Mirror during `fake_down` / twist (it is on the floor, looks dead) → no damage, no crash, no
   second defeat. Test: `mirror2_rules falsa_inmune`.
3. A stuck shard lands somewhere the Mirror cannot recall it from (outside the zone, in a wall) → it still returns.
   Test: `mirror2_rules recall_siempre` (shards forced into a wall and outside the zone).
4. The real defeat must drop the REAL story shard exactly once (not during the fake). Test: `mirror2_rules derrota`
   checks `shardDrop()` false during the fake and true after the real death.
5. Pause-retry and game-over retry in phase 2 restart in phase 2, with zone 1 already cleared and no fake victory.
   Test: `mirror2_rules reintento`.

---

### Task 1: generic hooks in the boss base, the zones and the drops director

**Files:**
- Modify: `src/world/entities/base/Boss.lua` (`startFight`, `damage`, `shardDrop`)
- Modify: `src/world/systems/BossZones.lua` (`link`, `Controller:update`)
- Modify: `src/world/entities/types/directors/bossdrops.lua` (a rain on request)
- Create: `tools/tests/mirror2_rules/` (same layout as `tools/tests/mirrorhero_rules/`: symlinks + `conf.lua` +
  `main.lua`), row in `tools/tests/README.md`, line in `tools/tests/battery.txt`
- Docs: `docs/bosses/system.md` (a short "Fake defeat and second zone" paragraph)

**Interfaces (produces):**
- `Boss:fightHp() → hp, hpPerPlayer` (default `self.props.hp, self.props.hpPerPlayer`); `startFight` uses it.
- `Boss:holdsDeath() → bool` (default false). In `Boss:damage`, when hp reaches 0 and `holdsDeath()` is true:
  `self:onFakeDefeat()` instead of `defeat()` (the boss stays alive; the type decides what follows).
- `Boss.fakeClear` field: when a boss sets `self.fakeClear = true`, the controller emits
  `{ type = 'boss_clear', zone = z.id, fake = true }` once and clears the field. AdventureState and the online client
  already show the banner and play `fanfare` for `boss_clear`: no change there.
- Boss prop `zone2` (number, default 0 = none; in `Boss.props` shared list, hidden in the editor unless the type shows
  it): `BossZones.link` ALSO inserts the boss into the zone with that id, so that zone waits instead of clearing.
- `level.helpRain = { zone = id, food = n, lives = n }`: `bossdrops` drops that much now (its pool grows to cover
  `food = 3, lives = 2`), ignoring its "when it is needed" rules, then clears the field.
- `Boss:shardDrop()` unchanged in meaning; the Mirror overrides it in Task 3.

- [ ] **Step 1:** in `mirror2_rules/main.lua` write cases `ganchos_hp` (a boss with `fightHp` overridden → `hpMax`
  from it), `ganchos_falsa` (with `holdsDeath` true, a killing hit leaves `alive == true`, state not `dying_hold`, and
  `onFakeDefeat` was called once), `ganchos_evento` (setting `fakeClear` yields exactly one `boss_clear` with
  `fake == true` and the zone stays `fight`), `ganchos_zona2` (a boss with `zone2 = 2` is in both zones' `bosses`;
  zone 2 does not clear on its first update), `ganchos_lluvia` (`helpRain` food 3 lives 2 → 3 apples and 2
  `extralife` falling in that zone within 1 s). Use the real `ruta_del_espejo.json` once Task 2 exists; until then
  build a level in code with two zones.
- [ ] **Step 2:** `tools/tests/run.sh mirror2_rules` → the five cases FAIL.
- [ ] **Step 3:** implement the hooks above.
- [ ] **Step 4:** `tools/tests/run.sh mirror2_rules` → five OK; `tools/tests/run.sh boss_sim LEVEL=assets/levels/ruta_del_espejo.json` still `TODO OK`.
- [ ] **Step 5:** commit ("Jefes: ganchos genéricos para una fase 2 — muerte retenida, falso «jefe derrotado», segunda zona, lluvia de ayudas").

### Task 2: the glass tile and the glass arena under `ruta_del_espejo`

**Files:**
- Create: `src/world/tiles/types/glass.lua` (solid, material `default`, its sprite; next free tile id — check
  `TileTypes` — and the name `glass`), its sprite from a generator in `tools/art/` (follow the tiles' generator
  pattern; translucent pale-blue pixel glass with a highlight, edges like the other tiles), lang row `tile.glass`
  if tiles have names there.
- Create: `tools/levelgen/mirror_phase2_arena.py` — adds rows under `ruta_del_espejo.json` and writes the arena;
  refuses to run twice (detects the zone with id 2).
- Modify: `assets/levels/ruta_del_espejo.json` (by that script only).
- Docs: `docs/gameplay/tiles-and-blocks.md` (the tile), `docs/bosses/mirror.md` (the arena), `run.sh docs_reference`.

**What the script writes (values):** height 15 → 28 (rows 15-27 added; every row of `tiles` / `bgTiles` padded with the
same width; new rows basalt `262150` outside the arena). Zone 2 `{ id = 2, col = 92, row = 15, w = 18, h = 10, music =
'mirror_boss_2' }` (cols 92-109, rows 15-24). Inside: air rows 15-24; glass floor rows 25-27 cols 92-109; two glass
platforms of 4 cells at row 21 (cols 95-98 and 103-106); side walls basalt cols 89-91 and 110-112 rows 14-27.
The Mirror's props gain `zone2 = 2`, `hp2 = 10`, `hp2PerPlayer = 2`. Until `mirror_boss_2` exists the zone falls back
to `mirror_boss` (catalog lookup by the builder: use `mirror_boss` if the track is missing).

- [ ] **Step 1:** `mirror2_rules` case `arena2`: the level loads, zone 2 exists with those bounds, its floor cells are
  `glass`, the Mirror has `zone2 = 2`, and cols 92-109 rows 12-14 are still the old floor (broken only by the twist).
- [ ] **Step 2:** run → FAIL. **Step 3:** tile + generator + script; run the script once.
- [ ] **Step 4:** `run.sh mirror2_rules CASE=arena2` OK; `run.sh project_check` OK; `run.sh docs_reference`;
  `run.sh level_check` OK; a capture of the arena (`run.sh level_shots`, the level) looked at.
- [ ] **Step 5:** commit.

### Task 3: the fake death, the fake victory, the twist and the fall

**Files:**
- Create: `src/world/entities/types/bosses/mirror_phase2.lua` — a part file that adds methods to `Mirror` (pattern of
  `docs/architecture/project-structure.md`); `mirror.lua` requires it and calls its hooks.
- Modify: `src/world/entities/types/bosses/mirror.lua` (dispatch in `updateBoss`, `render`, props `zone2`, `hp2`,
  `hp2PerPlayer` in its editor list, group 'Fase 2').
- Sounds: `tools/sounds/mirror.py` gains `mirrorTwist` (the jingle breaking: a glass crack), `mirrorFloorBreak`
  (big glass shatter); catalogued like the other Mirror sounds.

**Interfaces (produces):**
- `Mirror:holdsDeath()` → true while not `self.p2` and `self.props.zone2 > 0`.
- `Mirror:onFakeDefeat()` → state `fake_down` (draw: `dying_hold` look, then lying with dead eyes, never leaves the
  screen); sets `self.fakeClear = true`; `level.helpRain = { zone = zone1, food = 3, lives = 1 }`.
- States and timings (`P2` table at the top of the part file): `fake_down` 1.6 s (blasts) → `fake_rest` 3.0 s (lying;
  the show shard rises from the body over the first 0.8 s and floats) → `twist` 2.0 s (`mirrorTwist`; stands up;
  the show shard flies into it 0.4 s; then 7 shards fly from each player into it 0.8 s; laughs) → `break` (it jumps
  and ground-pounds; on landing: cols `zone.col .. zone.col+w-1`, rows 12-14 → `TILE_EMPTY` with `setTileRaw` +
  `brokenQueue 'set'`, fx `mirror_shards` per cell, `mirrorFloorBreak`) → falls with everyone.
- `Mirror:musicOverride()` → `BossZones.SILENCE` from `fake_down` until zone 2 fights.
- `Mirror:hasIntro()` → false once `self.p2State` is set (zone 2 must not replay the intro).
- When zone 2 enters `fight` (its `startFight`): `self.p2 = true`; zone 1 → `state = 'cleared'` directly (no event);
  `self.zone = zone2`; `fightHp()` → `props.hp2, props.hp2PerPlayer`; `level.eventCheckpointNow = 2`.
- `Mirror:shardDrop()` → `not self.alive and self.p2` (never during the fake; the Mirror's real death in phase 2).
- While `fake_down` / `fake_rest` / `twist` / `break`: `isVulnerable()` false, `isSolidBody()` false, `hitPlayers` off.

- [ ] **Step 1:** cases `falsa` (killing hit in phase 1 → `fake_down`, alive, one fake `boss_clear`, `helpRain` set,
  music SILENCE), `falsa_inmune` (stomp and pound during `fake_rest` → hp unchanged, no state change), `giro` (after
  `fake_down + fake_rest + twist` the state is `break`), `suelo` (after `break` lands, rows 12-14 of the arena are
  empty and `brokenQueue` has those cells as 'set'), `caida` (player and Mirror end inside zone 2, zone 2 `fight`,
  zone 1 `cleared` with no `boss_clear` event, `p2` true, `hpMax` from `hp2`), `caida_muerte` (player killed during
  `twist` respawns standing inside zone 1 before the break or inside zone 2 after; never below the level),
  `derrota` (shardDrop false through the fake; after the phase-2 HP reaches 0 the usual death runs and shardDrop
  becomes true once).
- [ ] **Step 2:** run → FAIL. **Step 3:** implement. **Step 4:** cases OK; `boss_sim` (phase 1) still OK.
- [ ] **Step 5:** commit.

### Task 4: the shard shield (orbit, firing, sticking, the gap hit, the recall)

**Files:**
- Modify: `src/world/entities/types/bosses/mirror_phase2.lua`.

**Interfaces / values (`P2` table):**
- `self.shards[1..8] = { st = 'orbit'|'aim'|'fly'|'stuck'|'back', x, y, vx, vy, a }`; `self.orbitA` (radians),
  `ORBIT_R = 1.6 * body half-height`, `ORBIT_SPD = 1.6` rad/s, +0.35 per hit.
- Contact with an orbiting / aiming / flying shard (8×8 art px box at `PLAYER_SCALE`) → `pa:hurt(1, DamageSource.of(self,
  'shard'))` + knockback away from the boss (lang row for the death message `death.mirror.shard`).
- Volley every `VOLLEY_EVERY = 2.6` s (−0.25 per hit, min 1.4): 1, then 2, then 3 shards per volley by HP thirds;
  each `aim` 0.4 s (flashing, still in orbit), then `fly` at `SHOT_SPD = 900` px/s towards the target's position at
  launch; on hitting a solid tile or the zone's edge → `stuck` at that point (harmless).
- `Mirror:interact(pa)` in phase 2 (override, falls back to the Mirror's / Boss's otherwise): a stomp / pound reaches
  the body only if NO shard in `orbit` or `aim` is within `GAP_ANGLE = 0.5` rad of `atan2(pa.y - self.y, pa.x - self.x)`;
  otherwise it is a shard contact (above). Stomp 1 / pound 2 through `Boss.damage` as always.
- On a hit (`onDamaged` with `self.p2`): every non-orbit shard → `back` (flies to its orbit slot at 1100 px/s, no
  contact damage); `inv` as `Boss.INV_TIME`; the volley clock restarts. If no hit lands within `RECALL_AFTER = 6` s of
  the last volley, recall anyway.
- Copying continues in phase 2 with `delay × 0.6`; portal dive kept (`attackEvery` ×0.8); the broken glass event is
  NOT used in zone 2.

- [ ] **Step 1:** cases `orbita` (8 shards in orbit, equally spaced, rotating), `escudo` (a stomp from straight
  above with a shard over the head → player hurt, boss hp unchanged), `disparo` (a volley: shards aim, fly, stick on
  the floor; each stuck shard leaves its orbit slot), `hueco` (with the shard above fired away, a stomp lands: −1),
  `recall` (after the hit all shards return to `orbit` and returning shards never hurt the player standing in their
  path), `recall_siempre` (shards forced into a wall / outside the zone return in ≤ 2 s; recall after 6 s without a
  hit).
- [ ] **Step 2:** run → FAIL. **Step 3:** implement. **Step 4:** OK. **Step 5:** commit.

### Task 5: the phase-2 look and the shards' art

**Files:**
- Create: `tools/art/bosses/make_mirror_phase2.py` → `assets/images/bosses/mirror/p2_cracks.png` (crack overlay
  in the body's frame size, glowing lines in the 8 shards' colours, drawn over the inverted body, frames matching
  the player sprite's canvas so it fits every pose: if per-pose overlays are needed, one per `PS` record the Mirror
  uses), `orbit_shard-Sheet.png` (8 small shard shapes, 2 frames: normal / flash) and `orbit_shard_glow.png`.
- Modify: `mirror_phase2.lua` render functions (`Mirror:renderP2(camX, camY)` called from `Mirror:render`): body with
  outline + cracks, the orbit, flying / stuck / returning shards, the show shard and the 7 incoming shards during the
  twist (drawn from fields only).
- Preview: `~/FlappyMonster_pruebas/espejo_fase2/vista_previa.png`.

- [ ] **Step 1:** generator + images; `mirror2_rules` case `aspecto` writes a capture (`LOOK=1`) of fake rest, twist,
  phase 2 with an open gap.
- [ ] **Step 2:** look at the capture; syntax check (`luajit -bl` or the battery's check) of the touched files.
- [ ] **Step 3:** commit.

### Task 6: retry from phase 2

**Files:**
- Modify: `mirror_phase2.lua` (`Mirror:onLevelStart` / first update), `src/states/adventure/AdventureState.lua` only
  if the existing `eventCheckpoint` path needs a generic touch (it already passes `level.eventCheckpointNow`).

**Behaviour:** level loaded with `eventCheckpoint >= 2`: zone 1 `cleared` (walls never rise), its floor cells
empty, the players placed standing in zone 2 (centre-left), the Mirror in zone 2 with `p2State = 'ready2'`; zone 2
starts its fight when the players are inside (at once), and the Mirror opens with its laugh (`LAUGH_DUR`), no fake
victory. `eventCheckpointNow = 2` keeps the next retry in phase 2.

- [ ] **Step 1:** case `reintento` (load with `eventCheckpoint = 2` → zone 1 cleared, player and Mirror in zone 2,
  zone 2 fights within 1 s, `p2` true, `hpMax` from `hp2`, no `boss_clear` event).
- [ ] **Step 2:** FAIL → implement → OK. **Step 3:** commit.

### Task 7: close the milestone

- [ ] `tools/tests/run.sh all` → ends `TODO OK`.
- [ ] `docs/bosses/mirror.md`: a "Phase 2" section (what · files · data · SP / server / client — client: milestone 3 ·
  tests · decisions), the user's decisions from the spec; `docs/design/README.md` row updated ("milestone 1 built").
- [ ] Commit (not pushed). Tell the user: run `love .`, Free Play → Ruta del Espejo (or the story slot), and what to
  judge (the twist, the shield's fairness, the arena, restart from phase 2, the look); the music is still the old one.

## Later milestones (separate plans)

2. The user's changes + the hall of mirrors (wall mirror panels in zone 2, 3 reflections, only the real one's shards
   give light). 3. Online: `netPackExtra` for `p2`, `p2State`, `p2T`, `orbitA`, the shards' mask and positions,
   the reflections; `Protocol.VERSION` + 1, `version.txt`; `online_boss espejo` extended; then release + deploy.
4. El Monstruo (`mirror_hero`): the same flow in `mente_espejo_jefe` (glass arena under it, its let-go only after the
   real defeat). 5. Music `mirror_boss_2` (fresh agent; `tools/music/levels.py`; told it was not listened to) and the
   Monster's phase-2 track once the user confirms its motif.
