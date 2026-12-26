# Tiles, terrain and special blocks

The level is a grid of 64-px cells. Each cell stores one raw number = tile id + water bit + spikes
(`src/world/tiles/TileCodec.lua`). A tile type is one file in `src/world/tiles/types/` registered in
`src/world/tiles/Tiles.lua`; its physical behaviour comes from its `collision` (`none` / `solid` / `oneway`), its
`hitbox` and its material (`src/world/tiles/materials/`: friction, liquid, deadly contact, debris colours, `breakSound`
— the sound of it breaking, 0.5.79 —, `shatter` — how it falls apart: amounts of chunks, crumbs and dust, 0.6.65,
[breaking](../art/fx-and-particles.md#breaking-and-dying-0665) —, `diggable` — soft soil the Mole digs through: dirt, grass and jungle
grass, sand, snow and packed snow, ash, mud; not stone, deep stone, basalt, ice, wood, temple brick or lava, 0.5.96). The full
list is generated: [reference/tiles](../reference/tiles.md).

**Files:** `src/world/tiles/` (catalog), `src/world/level/Level.lua` (queries: `collisionAt`, `getDefAt`,
`liquidAt`, `landingCross`, `onewayCellAt`, `isStandable`…), `src/world/level/LevelTiles.lua` (tiles that CHANGE
during play: breakable, ON/OFF, thin ice, invisible blocks), `src/world/level/SubTiles.lua` (quarter-cell blocks),
`src/world/level/SpikeSkins.lua`, `src/world/systems/PhaseBlocks.lua` (blocks that appear with a boss phase),
`src/world/level/LevelRender.lua` (drawing).

**Rule for anything that changes a tile during play:** only single player and the server change tiles; they queue the
change (`brokenQueue`) and clients apply `tile` events. A block never becomes solid with a player inside.

**To add a tile:** a file in `types/` + its name in `Tiles.lua` `TYPES`; give it a `texture` (an image in
`assets/images/world/tiles/`) — for a block that must read as ONE mass when stacked, a layered `skin` (below) — and,
if it should exist as a mini block, add it to `SubTiles.KINDS`. Then
`tools/tests/run.sh docs_reference`. **Harnesses:** `mechanics` (ice, thin ice, switches, helmet…), `subtiles`,
`flood_control switchblocks`.

**Drawing is cached (0.5.348):** tiles are recorded once per chunk and replayed (`src/world/level/TileCache.lua`,
[performance](../testing/performance.md) § Tile cache). A tile's `draw` may look at its cell, its neighbours, `ctx.time`
and the clock (animated tiles are detected and stay live by themselves); if its look depends on any OTHER level state
(who touches it, a timer, a mode), give the type `live = true` (the invisible block does). Check a new tile with
`level_shots FIXED=1 SCALE=1` and `FM_TILECACHE=0` / `1`: the two pictures must match.

## Terrain and how blocks join

- Terrain tiles: `solid` (label **Piedra**, grey), `dirt` (**Tierra** 16, brown with
  pebbles), `grass` (**Césped** 17, green; blades drawn ABOVE the cell when its top is
  exposed), `border`. All `joinGroup='ground'`. Materials `dirt`, `grass`.

- **Block joining = ONE rule** (`TileTypes.joinsCell` / `sideExposure` / `half`): big tiles,
  subtiles and boss walls of the same `joinGroup` never draw a border between them. An edge
  is `true` / `false` / `{a, b}` (half edges, when the neighbour cell has subtiles covering
  only half the side; `drawEdges` and grass blades honour halves). Entities that draw as
  blocks expose `e:joinsCell(c, r, group)` and are registered by `BossZones.link` in
  `level.joinOverlay` (boss walls, only while 'solid'). Harness `subtiles` case `union`.
  `joinAlso = { 'group' or 'tile name', ... }` (2026-10-29): extra groups / tiles a type also joins with, draw only
  (snow ↔ ice: snow `joinAlso = {'ice'}`, ice `joinAlso = {'snow', 'packed_snow', 'snow_brick'}`); big tiles and mini
  blocks honour it (`TileTypes.joinsDef`). Harness `subtiles` case `helado`.

- **Layered skins** (`def.skin`, `TileTypes.drawSkin`, 2026-10-29) — the generic way to draw a block that must read
  as one continuous mass: a seamless `body` (`span = 2` → the drawing covers 2x2 cells), and overlays `top` /
  `bottom` / `left` / `right` (16x16 art, transparent outside their band) drawn ONLY on the faces exposed to the air
  (or on the exposed half of a face; on a mini block, its quarter), `over` (always: a window on a wall), `alpha`,
  `blend` (dithered bands towards neighbours, below), per-side 2-px `edges` colours and `capEdge` (side edge colour
  next to the top layer). A tile with `skin` and no `draw` needs no code. Before, snow and ice baked a light top band
  and a dark bottom band into EVERY cell, so a snow wall or an ice wall showed horizontal stripes, one per block
  (the user's report, 2026-10-29). Grass, ash and temple brick still draw their cap by code (same idea, older).
- **Blends** (`TileTypes.drawBlend(spec, ctx)`): the sand's dithered transitions, now in the base. `spec = { image,
  of = { <neighbour tile name> = frame } }`, each frame 16x16 art with the band on the LEFT (5 columns), rotated per
  side, per half cell (towards big blocks and mini blocks). Users: sand (`sand_blend.png`), ice and the opaque ice
  blocks towards snow (`ice_blend.png`, frost). Snow towards dirt / stone: NOT a blend — tried, the dirt dither under
  the snow read as spiky grass (kept in `FlappyMonster_pruebas/tiles_helados/opciones/`); snow uses a spill instead.
- **Spills** (`def.spill = { image, frame, onto = { <tile>, … } }`, `TileTypes.drawSpill`, 2026-10-29): the inverse of
  a blend — a type leaves its seam ON the neighbours listed in `onto`, drawn by the RECEIVING block inside its own cell
  at the end of `TileTypes.drawTile` (so it never covers the spilling block), per half cell like the blends: every side
  (snow above, below, beside), mini blocks, boss walls, fakes (by `mimics`) and the background plane. Only blocks in
  `TileTypes.spillTargets` look at their neighbours (4 `getDef` per cell; per half cell only when a neighbour spills
  or there are mini blocks). Snow spills `snow_spill.png` onto the terrain that is neither snow nor ice (dirt, grass,
  stone, border, deep stone, sand, basalt, ash, mud, jungle grass, temple brick, frost brick, ice rock, frost window,
  breakable).

- Tiles: **Basalto** `basalt` 38 (dark volcanic rock, 2x2 drawing like stone, very few marks) and **Ceniza** `ash` 39
  (ash cap with embers over basalt when its top is in the air, like grass over dirt); materials `basalt` / `ash`
  (debris), sub-tile kinds, thumbnails 'V' / 'H', sand blends, boss-wall `material` options.
- Jungle island (0.5.83, `tools/art/world/make_jungle_sky.py`): **Barro** `mud` 40 (like dirt, darker and wet;
  material `mud`), **Césped de la jungla** `jungle_grass` 41 (moss + grass cap with roots over mud when its top is in
  the air, its own blades `jungle_blades.png`; material `grass`), **Sillar del templo** `temple_brick` 42 (big mossy
  carved blocks, drawing over 4x4 cells — `span = 4` — with a moss cap `temple_moss.png` on top faces; material
  `temple_stone`, grey-green debris) and **Plataforma traspasable (jungla)** `jungle_platform` 43 (the drop-through
  platform as planks tied with liana — option A chosen by the user; material `wood`). Sub-tile kinds, thumbnails
  'M' / 'J' / 'T', sand blends and boss-wall materials include them. `retheme.py` theme `jungle`: jungle grass / mud /
  temple brick, and drop-through platforms → `jungle_platform`.

## Mini blocks (subtiles)

- **Subtiles** (`src/world/level/SubTiles.lua`): quarter-cell versions of the tiles in
  `SubTiles.KINDS` (every plain solid block, since 0.6.59: 12 were missing — border, ice / crystal / cave pillars, frost / star / cave windows, bark, foliage, rubble, mirror glass —; a new one = one name + `Protocol.VERSION` + 1). No mini: platforms, liquids and blocks that DO something (breakable, ON/OFF, thin ice). JSON
  `"subtiles": [{col,row,sub 1..4,kind[,solid=false]}]` (solid by default; the editor
  only writes `solid:false`). Physics: `Level:getDefAt` returns the quarter's def
  (`SubTiles.def(kind,q)` = the tile def with that quarter as hitbox) in cells without
  collision, so collisionAt/entitySolidAt/landingCross (samples both halves of such
  cells) and everything built on them (player, entities, server, prediction, solver)
  see them. With subtiles `Level:samples(a,b)` gives denser probe points (≤ 24 px; a
  quarter is 32) and the player keeps the MOST restrictive face of all hits.
  `level.subCells` (draw) / `level.subSolid` (physics, nil when none). Editor: **M** with
  any block that has one (and **T** for one that is not solid); non-solid ones show a dotted frame in the editor. Thumbnails: 'D' dirt, 'G' grass, 'm' mini blocks.

## Hitting blocks: breakable, ON/OFF Activators and ON/OFF Blocks

- `Level:hitTile(col,row)` = the ONE entry for "head bump from below / ground pound
  on top": breaks `breakable` tiles, turns `toggle` tiles into their other state
  (`toggle = '<tile name>'`, keeps water/spikes bits). Returns 'break'|'toggle'|nil;
  changes go to `brokenQueue {c, r, raw, kind}` → server event `tile` (+`k='toggle'`)
  → clients `setTileRaw` + fx/sound (online clients never change tiles themselves:
  `canBreak = false`). A GP toggles each block once and lands normally.
  `hitTile(c, r, from)`: `from` = 'head' | 'pound' → `Level:tileBump` (render-only,
  `level.tileAnim`, advanced in `Level:update`): head = hop up, pound = the same hop
  DOWN (0.22 s, 0.22 tile). Online: tile event field `from`.

- **Cracked rock** (`bomb_rock`, id 71, 2026-12-16, the user): a breakable block that ONLY explosions break (bombs,
  the Thunder Crate: `Explosions.blast` breaks every `breakable`). Head bumps, ground pounds and the Evil Ship's dive
  leave it, and the timer button does not turn it into stars. The rule is one flag in the base: `blastOnly = true`,
  read through `TileTypes.hitBreaks(def)` (`breakable and not blastOnly`) by `Level:hitTile`, the ground pound's online
  prediction, the Evil Ship and the bot. Why: with plain bricks the player could open every bomb puzzle with the head
  and never use a bomb. Art: `assets/images/world/tiles/bomb_rock.png` (`tools/art/world/make_bomb_rock.py`: a warm
  grey boulder with black cracks bursting from the centre, unlike the dark stone and the brown brick). First used in
  `pradera_explosiva`. Test: `mechanics roca_bomba`.

- **Mirror glass** (`glass`, id 82, 2026-12-22): solid; night-blue glass panels with a light frame and diagonal
  reflections, a light rim on top (skin: `glass.png` 2x2 + `glass_top.png`, `tools/art/world/make_mirror_glass.py
  --apply`; sounds like `frost_stone`). The floor and back wall (background plane) of the Mirror's phase-2 glass arena
  under `ruta_del_espejo` ([mirror](../bosses/mirror.md)).
- **Glass platform** (`glass_platform`, id 83, 2026-12-22): drop-through (`oneway` + `dropThrough`, box 0.36 like the
  wooden one), a thin slab of the same glass, lighter than the glass back wall (`glass_platform.png`, same generator).
  The two platforms of that arena (the user: with solid glass ones the monster almost never got up).
- **Suspicious sand** (`sus_sand`, id 75, 2026-12-16): breakable sand with dug marks that hides what is placed in its
  cell (`buries = true`); breaking it pops the thing out. See [carry-and-push](carry-and-push.md#the-key-suspicious-sand-and-the-key-door-2026-12-16-the-user).
- **Packed snow hides things too** (`packed_snow`, id 37, `buries = true`, 2026-12-16, world 5 of the rework): what is
  placed in its cell starts buried and comes out when it breaks, like the suspicious sand. Frost Peaks hides its key in
  a snow pile. Test: `run.sh mechanics` case `nieve_esconde`. Its look (2026-12-17, the user): the snow with the dig marks
  of the suspicious sand (`tools/art/items/make_key.py`), not a breakable-looking snow brick. It also wears the SNOW'S
  SKIN (same day: in game it stood out "very clearly" without snow's rim and layers): `joinGroup = 'ground'`, joins ice,
  and reuses snow's top pad, bottom shadow, edges and seam (`spill`); only the body texture differs.

- **Timer button** (2026-12-07, the user; [design](../design/new-objects-2026-12.md#3-timer-button-the-users-words)):
  item `timerswitch` ("Botón temporizador", Mecanismos; `entities/types/mechanisms/timerswitch.lua`, art
  `make_timer_switch.py`, sound `timerPress`). Carried like the small box; pressed by JUMPING ON IT or a GROUND POUND
  (enemies and throwing it do not); pressed, it is used up for good (state `used`). For `time` s (10, 3-30) every
  `breakable` tile — the brick and packed snow — becomes a star tile (`timer_star` 69 / `timer_star_snow` 70, one per
  origin so it goes back to the SAME block; non-solid, drawn as the spinning star, blinking the last 2 s). Touching one
  takes it: +25 points like a star, NOT counted in the level's stars (story grade); the cell stays empty. When time runs
  out the untaken ones turn back (`pushOutOfCell` for whatever is inside). Another press while running restarts the
  count. Only blocks → stars: level stars never become blocks (the user). System `src/world/systems/TimerSwitch.lua`:
  `activate` / `update` / `collect` run in `Sim.step` (step 5b, hook `h.timerStars(pa, list)` for the points: single
  player and server), tile changes go through `brokenQueue` (`set`, `star`), the time left travels as `ts`. Music: the
  level music stops and `timer_switch` ("¡Corre, Corre!", `tools/music/temporizador.py`, a 5.7 s loop) plays, sped up
  from ×1 to ×1.35 over the last 4 s (on top of the hurry-up rate if it was on); at the end the level music starts again
  from the top. Tests: `mechanics boton_timer`, `online_helmet` phase F. Built 0.5.251, not played; the music and sound
  were not listened to.

- **ON/OFF Activators** (`switch_on` 13 / `switch_off` 14, labels "Activador ON/OFF",
  Mecanismos; textures `assets/images/world/tiles/switch_*.png`; fx `switch_hit`, sounds
  switchOn/switchOff). They drive linked activatable entities (floods, Freezers, Doors — `links`,
  [traps-and-mechanisms](../entities/traps-and-mechanisms.md#door-puerta-2026-10-29) —) and
  **ON/OFF Blocks** (`switchblock_on.lua`, 4 tiles: `switchblock_on` 18 / `_on_x` 19,
  `switchblock_off` 27 / `_off_x` 28; `switchBlock = {kind, active, other}`; inactive
  variants `editorHide`): ON Block solid while its activator is ON, OFF Block while it's
  OFF; inactive = passable + outline texture. Source = level JSON `"blockLinks":
  [{col,row,from=[c,r]}]` or the NEAREST activator. `Level:updateSwitchBlocks` (after
  every toggle; swaps tile ids, queues `tile` events with `k='set'` = no fx) — a block
  ALWAYS switches: whoever is inside one that turns solid (players, moving entities) is PUSHED OUT by the smallest move
  to a free side — free of tiles and, since 0.6.77, of solid bodies too —, up winning ties (`Level:pushOutOfCell`; the online client pushes its predicted player the same way
  when the `set` event arrives). Until 0.5.228 it WAITED for the cell to be empty (`pending`); the user (2026-11-14):
  "it must switch whether or not there is an entity; just push it out". Editor: Conectar tool → pick an activator,
  then click/drag ON/OFF Blocks to (un)link; cyan lines = links, faint = nearest.
  An activator can drive **several** objects (one `links` row each; the inspector's buttons toggle them, 2026-11-10).
  Harness `flood_control` case `switchblocks`. Protocol v27.

## Beep blocks (0.5.221)

- **Crystal Beep Blocks** (`beepblock.lua`: `beepblock_pink` 45 / `_pink_x` 46, `beepblock_cyan` 47 / `_cyan_x` 48,
  "Bloque de cristal rosa / cian", Mecanismos; art `tools/art/world/make_beep_blocks.py` design A "gema" → 
  `assets/images/world/tiles/beep_*.png`; colour-blind symbols `cb_pink` triangle / `cb_cyan` diamond, from
  `tools/art/ui/make_cb_symbols.py`). They SWAP ON THEIR OWN every `period` s of music (4 s = a 2-bar phrase at 120 BPM):
  pink solid ↔ cyan solid. Same base as the ON/OFF Blocks (`switchBlock` with `beat = true`, `kind = 'beep_pink' |
  'beep_cyan'`): `Level:updateSwitchBlocks` asks `BeatClock.wants` instead of an activator; the tile swap, the `set`
  events and the push-out of whoever is inside (`Level:pushOutOfCell`) are the shared code. No links in the editor (the Conectar
  tool ignores them).
- **The beat clock** `src/world/systems/BeatClock.lua` (`level.beat`, built by `Level.fromData` only when the level has
  Beep Blocks; JSON optional `"beat": {"period": 4, "start": "pink"|"cyan"}`; `period` = the music's phrase of 8 beats,
  8 × 60 / BPM: 4 for `via_estelar`, 3.4285714 for `estelar_pulsar`, 3.8095238 for `estelar_bonus`, 3.2 for
  `estelar_boss` — the Starway music family, [music-catalog](../audio/music-catalog.md)). Its `t` IS the level music's position:
  it starts with the music (single player: entering the level; online: tick 0, as the clients' synced music), keeps
  running in the intro card, countdown and hit-stop, goes ×`Hurry.RATE` once the hurry jingle ends (`Hurry.rateAt`:
  a pure function of the time left, so the server computes the same), and goes back to 0 when the music restarts from
  the beginning (single player: `Sound.musicStartCount` changes — after drowning). Single player: `AdventureState:_beatStep`
  at the top of `update`; server: every tick in `stepRoom` before the start freeze; client: its own dt + `bt` from the
  snapshot (protocol v121).
- **Sound** (single player and client only): `BeatClock.audio` plays `beepWarn` on beats 6, 7, 8 of each phrase and
  `beepSwitch` on beat 1 (pitch × the hurry rate), and ties the level music to the clock (`Sound.syncMusic`, 0.05 s
  tolerance every 0.5 s; online this replaces the generic tick-based sync). Sounds: `tools/sounds/beep_blocks.py`
  (2290 Hz sine, 70 ms; a crystal clink).
- **Audio delay** (0.6.16): on a device whose sound arrives late (Bluetooth), the beeps and the level music play AHEAD by
  `Settings.rhythmOffset` (the RHYTHM SYNC option, or measured with CALIBRATE RHYTHM), so they are heard with the switch
  that is seen. The clock itself never moves: collisions and the online game are identical. Harness `rhythm_duel`, case
  `compas`. Never checked by ear.
- **The warning** (the user, 2026-11-14): on each warning beep, for `BLINK` (0.18 s of music) every Beep Block is drawn
  with its WARNING look (`warnLook` in the tile def: `beep_<colour>_warn.png` / `beep_<colour>_x_warn.png`, from
  `make_beep_blocks.py`): a MIX of the two states — the solid one keeps its full dark frame with a light checker on
  the face (still reads solid), the passable one keeps its dashed outline with a faint dotted fill (still reads
  passable). First version (same day) drew the other state; the user: a solid must never look passable nor the
  reverse. Collision does not change until the switch.
- Harness `mechanics` case `beep`. Design and the user's decisions: [beep-blocks](../design/beep-blocks.md). The level
  that uses them: Starway / Vía Estelar (`via_estelar`, Free Play), not built yet.


**Tempo of a boss fight (0.5.232):** while a boss zone with its OWN track is fighting, the beat clock runs at that
track's tempo (`bpm` in `assets/music/index.json`; `BeatClock.periodNow`) and restarts at 0 with each change of track
(start and end of the fight). The Sanctuary of the Beat: level 140 (`estelar_pulsar`), fight 150 (`estelar_boss`).
## The Starway pack (0.5.226)

Themed blocks of the Starway level (`starway_pack.lua`, tiles 61-68; textures `tools/art/world/make_starway_tiles.py`,
preview `FlappyMonster_pruebas/via_estelar/bloques/`), layered skins like the frozen pack, all allowed on the
background plane: `star_crystal` 61 (the road: lavender facets with tiny stars, a starlight rim on top), `nebula_rock`
62 (the dark rock under it), `cloud_block` 63 (solid cloud, cotton top; material snow; own join group), `star_brick` 64
(walls: bricks with a gold star now and then), `crystal_pillar` 65 (shaft + capital + base), `star_window` 66 (the
brick with a starry porthole: for the background plane), `cloud_platform` 67 and `crystal_ledge` 68 (drop-through).
Cold light colours, never pink / cyan (the Beep Blocks) nor bright gold (the rhythm objects). The nebula rock was redrawn in 0.5.231 (the user: "too noisy and detailed for the game's style, something simpler but
effective"): a flat colour with two wavy strata, two pebbles and three star specks; the per-pixel-noise original is in
`FlappyMonster_originals/world/tiles/nebula_rock.png`, before / after in `FlappyMonster_pruebas/via_estelar/bloques/roca_nebular_antes_despues.png`. Star crystal, nebula
rock, cloud block and star brick are also MINI BLOCK kinds (0.5.230: the relief of the new Starway levels, `tools/levelgen/geo.py`).

## The forest pack (tiles 72-74, 2026-12-16)

There was no wood or leaf block (trees were only 5-8 tile decorations), and the three-tier forest of
`bosque_interruptores` did not read as a forest. `src/world/tiles/types/forest_pack.lua`, art
`tools/art/world/make_forest_tiles.py` (`--preview` → `~/FlappyMonster_pruebas/bosque/`):
- `bark` 72 "Corteza (tronco)": solid wood, vertical grain, tiles both ways; trunks, the hollow tree, arches; on the
  background plane, the trunks behind the walkways.
- `foliage` 73 "Follaje (seto)": a full leaf block, solid (the background plane only takes blocks with collision:
  `BackPlane.allows`); crowns on the plane, a hedge in front.
- `leaf_platform` 74 "Plataforma de hojas": a drop-through branch with leaves (hitbox like the wooden one), the treetops.
Not judged by the user yet (looks).

## Secret exit

- **Secret exit** (`secret_exit` 44, "Salida secreta", Objetivos; 2026-10-29): no collision; touching it ends the level
  like the finish (`trigger = 'secret_exit'`, `AdventureState` → `win()` with `result.secretExit`). In the story it also
  opens the secret level of that level (`Worlds` `secrets` with `exit`:
  [story-mode](../story/story-mode.md#the-secrets-secret-exits-splinters-the-groove-and-the-mashup)). Art: a red plate
  with a keyhole (`tools/art/world/make_secret_exit.py`) with a soft pulse of light drawn on top. It may be waterlogged.
  Online modes do not use it (`ModeTypes.hiddenTriggers`: hidden and inert). `level_solve GOAL=secret_exit` checks it
  can be reached without touching the finish.

## Fake blocks and how a fake wall looks

The trap tiles (`Tiles.lua` `FAKES`, ids 20-26) look like another tile (`mimics`) but have no collision: fake wall,
platform, drop-through platform, lava, border, breakable block and spike base. Until 2026-11-03 a fake WALL always drew as
plain stone, which clashed in temple, snow, volcano… levels (the user). Now `src/world/level/FakeLooks.lua` gives every
connected GROUP of fake walls a look, computed when the level loads (drawing only; `level.fakeLook`):
- **Auto** (default): the real solid block that surrounds the group the most. Levels that already used fake walls match
  without being edited. A group with no solid neighbour stays stone.
- **Chosen** in the editor: **T** with a block picked paints its fake version, already with that look; selecting a fake
  shows «Se ve como» (Auto or any plain solid block, `FakeLooks.choices()`). Saved in the level as `fakeLooks = [ { col, row, look } ]` (one cell per group).
`LevelRender` draws the look instead of the fake, and `TileTypes.joinsCell` treats the fake as its look, so a real temple
brick and a fake one draw no edge between them. The other fakes keep their own look. Harness `mechanics paredes_falsas`.

## Invisible block

- **Invisible block** (`hidden_block` 15, Plataformas): FULL-cell hitbox but
  `collision='oneway', dropThrough=false` (pass through going up / sideways, stand on
  top, can't drop); enemySolid for entities. Visibility is RENDER-ONLY per client:
  `Level:updateHiddenBlocks(dt, boxes)` (SP: the player; online: own predicted box +
  remote players via `PlayerAdventure.outerBoxAt`) → `level.hiddenVis[row*65536+col]
  = {age, left, hold, blink}`: appear anim while touched (box +1 px, standing on it
  counts), then hold 0.25 s, blink 0.9 s, gone. Editor/thumbnails draw a dashed ghost.

## Snow, ice and thin ice

- **Snow / ice** (`snow` 29, material snow, joinGroup ground; `ice` 30, drawn at 0.78 alpha, SLIPPERY: material `friction = 0.2` scales the player's ground friction, ice + thin ice; harness `mechanics hielo_resbala`;
  joinGroup ice; they join each other). Layered skins since 2026-10-29 (`tools/art/world/make_frozen_tiles.py`,
  the user's colours): snow = `snow.png` body (plain, 64x64 — other tools read it) + `snow_top.png` (a snow cushion
  with a wavy lower edge, only on top faces in the air) + `snow_under.png` (shade, only on bottom faces in the air);
  ice = `ice.png` body 2x2 cells (long diagonal shines that cross blocks) + `ice_top.png` frost rim + `ice_under.png`
  + `ice_blend.png` frost band towards snow; snow's seam on other blocks = `snow_spill.png` (spill, above). The user's originals and the per-cell versions of before are outside
  the repo (`snow-orig.png`, `snow-antes_capas.png`, same for ice). Thin ice still comes from
  `tools/art/world/make_snow_sprites.py`.

- **Thin ice** (`thin_ice.lua`, 4 tiles 31-34: normal → `_1` damaged → `_2` → `_3` about to
  break; later stages `editorHide`): SOLID on every side, half a cell tall (hitbox top half),
  0.8 alpha, textures `thin_ice_0..3.png`. `Level:crackIce(c, r, n, from)` advances n stages
  (≥4 → breaks to empty/water): LANDING on it after `Level.THIN_ICE_LAND_AIR` (0.2 s) in the air
  1 at once, standing on it `Level.THIN_ICE_WEAR` (0.4 s) per stage (`Level:updateThinIce`, SP/server only), head
  bump 1, GP 3 (the player keeps falling if it breaks; a GP landing does not add the landing crack), explosion 4.
  **It grows back** (`Level:updateIceRegrow`): every broken cell becomes whole thin ice again after
  `Level.THIN_ICE_REGROW` (4 s), waiting while a player or an entity with a body is in the cell; it reaches clients as a
  `set` tile event, with the `ice_freeze` fx. The cells of a boss's lake (`level.iceManaged`, the Giant Snowball's
  `findLake`) are left to the boss's own rules. 0.5.186, the user: "make thin ice easier to break: landing and even
  standing a long time did not crack it" and "like they break, they must all come back, as in the Giant Snowball
  fight" (before: 0.8 s per stage, no landing crack, broken for good outside that fight). Harness `mechanics`
  `hielo_desgaste`, `hielo_nivel` (in a real level, lago_de_cristal), `hielo_vuelve`. Tile events `k='crack'|'icebreak'` → client `tileBump('crack')` (shake),
  fx `ice_crack` / `ice_break`, sounds iceCrack / iceBreak (`tools/sounds/ice.py`); SP gets the
  same through the `level.tileFx(kind, c, r, from)` hook. Head bumps crack the same cell at most once every
  `Level.HEAD_ICE_GAP` (0.3 s): pushed up by a bubble column or the wind, the head touched it every step and broke it
  at once (the user, 2026-12-18; `mechanics hielo_empuje`). Thin ice can also be made from water for a while by a
  Freezer with `iceTime` (it melts back instead of growing back: [traps-and-mechanisms](../entities/traps-and-mechanisms.md#freezer-congelador-and-being-frozen)).

- **Ice drips** (`src/fx/IceDrips.lua`, render-only, per client): tiles with `iceDrip` and air
  below grow drops (`fx/ice_drop.png`) that fall and splash. **Snowfall** (`src/fx/Snowfall.lua`):
  level JSON `"snow": true` (editor Nivel → Clima → "Nieve cayendo"), 3 depth layers of
  `fx/snowflakes.png`, visual only. Decoration `icicle` (Carámbano, `decorations/ice/icicle.png`,
  hangs from the top of its cell). Test arena `tools/levelgen/arenas/hielo.json`.

## The frozen pack (tiles 50-58)

Construction blocks for the frozen islands (2026-10-29, `src/world/tiles/types/frozen_pack.lua`, art
`tools/art/world/make_frozen_tiles.py`, all layered skins, all allowed on the background plane). Material
`frost_stone` = stone (normal friction, not diggable) with blue-grey debris. Showcase arena
`tools/levelgen/arenas/hielo_paquete.json` (`make_hielo_paquete.py`).

| Id | Name | Label | Behaviour | Look |
|---|---|---|---|---|
| 50 | `frost_brick` | Ladrillo helado | solid, frost_stone, ground | running-bond bricks (2x2), thin snow on top |
| 51 | `ice_rock` | Roca helada | solid, frost_stone, ground | blue-grey rock (2x2), frost in the cracks, thin snow on top |
| 52 | `ice_brick` | Sillar de hielo | solid, ice (SLIPPERY), group ice | opaque bevelled ice blocks (2x2), frost rim |
| 53 | `glacier_ice` | Hielo glaciar | solid, ice (SLIPPERY), group ice | opaque ice in strata (2x2): the glacier wall that does not look ghostly on the plane |
| 54 | `snow_brick` | Bloque de nieve (iglú) | solid, snow (the Mole digs it), ground | snow bricks (2x2), snow cushion on top |
| 55 | `ice_pillar` | Columna de hielo | solid, ice (SLIPPERY), own group | fluted shaft; capital where the top is free of pillar, base where the bottom is |
| 56 | `frost_window` | Ventana helada | solid, frost_stone, ground | a frost brick with an arched ice window (meant for the plane) |
| 57 | `frost_platform` | Plataforma helada (traspasable) | one-way, drop-through, wood, h 0.36 | frozen planks, snow on top, icicles under |
| 58 | `ice_ledge` | Repisa de hielo (traspasable) | one-way, drop-through, ice (SLIPPERY), h 0.36, drips | translucent ice slab |

Mini blocks: snow, ice, frost brick, ice rock, snow brick, glacier ice, ice brick. Boss walls: frost brick, ice
rock, ice brick. `retheme.py`: the snow theme turns `platform_drop` into `frost_platform` (`PLATFORM_OF`) and its
plane gets frozen-brick ruins (`frostwall`) — see [levels/retheme](../levels/retheme.md).

History (2026-10-29): the user asked to make snow and ice walls continuous and for a pack of frozen bricks / rock
walls for structures and backdrops. The user was away: applied option A (snow cushion with a wavy edge, ice with
diagonal shines) — B (thin straight snow layer, ice in strata) is `make_frozen_tiles.py --snow B --ice B`; previews
in `FlappyMonster_pruebas/tiles_helados/`. Rejected while making it: the snow→dirt dither (looked like spiky grass),
diagonal ice veins on the ice rock (looked like rain). Not placed in any existing level (the user places them by hand).
The user approved the result ("perfectamente bien") and asked for one more thing: «Añadir la costura de nieve con otros
bloques: así como el hielo / la arena tiene costura con otros bloques, la nieve también debe» → the spill (snow lip 1
art px into the neighbour + ROUND clumps with a shaded tip, so it does not read as grass). Option A (lip + clumps) applied;
B (frost dither) = `make_frozen_tiles.py --apply --seam B`; A/B captures of the real frozen levels in
`FlappyMonster_pruebas/tiles_helados/costura_nieve/`.

## The cave pack (tiles 76-81, 2026-12-19)

The user: the Echo Temple used the JUNGLE's bricks; caves need their own, similar but worn, with pillars.
`src/world/tiles/types/cave_pack.lua`, art `tools/art/world/make_cave_tiles.py` (`--apply`; sheet in
`~/FlappyMonster_pruebas/cuevas_paquete/`). Violet-grey stone, lighter than the plain stone so it reads in front of it;
chipped corners, a few cracks, no moss. Layered skins, all allowed on the background plane; `cave_brick` is also a mini
block and a boss-wall material.
- `cave_brick` 76 (4x4 drawing) and `cave_rubble` 77 (the same with missing bricks).
- `cave_pillar` 78 (shaft + capital + base) and `cave_pillar_broken` 79 (splintered top); they join each other.
- `cave_window` 80: the brick with an arched niche, meant for the plane. `cave_ledge` 81: drop-through worn ledge.
Used in `templo_del_eco` and `cripta_del_silencio`, with ruined walls on the plane (`ruin()` in their modules). Not
judged by the user yet (looks).

## Lava (tile `danger`; swimmable since 0.5.315)

The user: "pseudo solid, like water but super viscous, so you can swim in it and, with luck, swim out". The tile uses the
material `lava` (`src/world/tiles/materials/lava.lua`, last in the list: its index travels in the own state): `contact =
'kill'` + `viscous = true`, low gravity, heavy drag, and a weak stroke (`swim`).

- **Only for the player.** It is NOT `liquid`: fish, drowning, freezing, floods and everything that asks `liquidAt` ignore
  it. Ask `Level:lavaAt` / `lavaInBox`, or `fluidAt` (water, else lava). Enemies still burst; boxes still break.
- **In it** the player sinks slowly (~40 px/s), each jump press is a stroke, and it burns (`pa:lavaBurn`): `hazardDmg` per
  invulnerability window, without bounce or push; `hazardDmg` 0 (Xtra Extreme) kills at once. Leaving it always leaves
  one jump. From a 4-cell pit on Normal: out in about 2 s with 1 HP lost; standing still, dead in about 3.5 s (3 HP).
- **Who still bounces** (`pa:swimsLava()` = false, the old `hazardHit`): immortal bots (their navigation maps count on it),
  boss bodies and Flappy flight.
- **Fire resistance** ([powerups](powerups.md)): with the effect `fire_resist` lava does not burn and the view effect drops
  to 35 %; the player still sinks and swims.
- **Looks:** [fx-and-particles](../art/fx-and-particles.md) (`LavaView`, `LavaFx.cover`). Tests: `mechanics` cases
  `lava_nadar`, `lava`; `edge_look` case `bajo_lava`.

## Spikes and their skins

- Spikes are images too: assets/images/traps/spikes/spike.png (tile spikes, rotated/flipped for the 4 directions; falling spike) — SPIKE SKINS: level JSON `"spikeSkin": "ice"` (editor Nivel → Fondo y clima → Pinchos; `src/world/level/SpikeSkins.lua` LIST = id + PNG, new skin = PNG + one line) → `spike_ice.png` (`tools/art/world/make_ice_spikes.py`) for tile AND falling spikes (spikefall/rainspike `wantsLevel` → `levelRef.spikeSkin`); render only. Set in the snowy levels (lago_helado, torre_viento, icy arenas; retheme 'snow' theme + make_jefe_nieve write it; their Crabbies are Icy Crabbies too: retheme `ICY_CRABS` swaps crabby/crabbytramp), crabby/spike.png and bosses/miniboss1/spike.png (stretched in height while they grow)

## Flappy pillar (tile 59) and Flappy-only tiles

0.5.164 ([flappy-prequel](../design/flappy-prequel.md)). `pillar` (59, category Flappy): the hollow columns of the
Valley of the Pillars, the old Flappy pipes. `collision = 'none'`, material `hurtful` (`contact = 'hurt'`), hitbox 12/16
wide: touching it with the inner hitbox costs 1 HP and the invulnerability lets the player through
([player](player.md#flight-flappy-levels)); enemies treat it as solid (`enemySolid`). It draws a CAP on a face open to
air (top or bottom; another pillar, a solid block or the map edge closes it). Art: `pillar.png`, `pillar_cap.png` from
`tools/art/world/make_flappy_pillars.py`.

`mount` (60, category Flappy, Plan 5d): the riveted iron POST a net-launcher stands on, now that Flappy levels have no
floor; solid, it rises from the level's bottom edge (`flappy_lib.launcher` puts it from the launcher's row + 1 to the
last row). It draws its rusty top plate where the cell above is not another mount, the post below. Art: `mount.png`,
`mount_top.png` from `tools/art/enemies/make_netlauncher.py`. In a level with no floor (`openBottom`, every Flappy level)
`Level:render` draws the last row once more below it (the 720-px screen shows 16 px under the 11 rows): pillars and
mounts reach the bottom of the screen; the pillar treats the map edge as closed (no cap at the bottom).

**Flappy-only** (`flappyOnly = true` in a tile def): the editor's palette offers it only in a Flappy level (Nivel →
"Nivel Flappy (se vuela)"), and `Model:validate` reports an ERROR when a normal level uses one (so `level_check` fails).
The user's condition on the design: Flappy content never leaks into Adventure levels.

## Tile textures (what the art is and where it comes from)

- Tile textures: assets/images/world/tiles/ (breakable, platform, platform_drop via the tile def's `texture`; finish.png = the checkerboard, its wave + gold frame stay in finish.lua). Stone, border (very hard compact rock) and deep stone are 2x2-cell drawings (`texture.span = 2`: each cell draws its part by column/row, so marks continue across blocks) kept VERY simple (flat colour + a few short marks away from the edges; the user rejected busy Voronoi cracks). **Lava** = tile `danger` (id 3, label "Lava"): lava.png / lava_top.png (exposed top), 4 frames of a hand-drawn pattern shifted 4 px = flowing; `src/fx/LavaFx.lua` (render-only bubbles that pop + droplets + glow, like IceDrips). **Deep stone** (`deep_stone` 36, "Roca abisal", also a mini block). Platform (non pass-through) = riveted steel girder. All these + mortar and checkpoint sprites + sand_blend from `tools/art/world/make_world_art.py` (originals outside the repo). Terrain: dirt.png, grass.png (grass cap over dirt, only when the top is in the air; covered grass = dirt.png), grass_blades.png (3 variants of 16x4 above exposed tops) from `tools/art/world/make_terrain.py`; the light edges on faces in the air are still drawn by code (neighbour-dependent). Mini blocks (ctx.quarter) draw THEIR quarter of the texture at the same scale (seamless with big blocks). **Sand** (`sand` 35, material sand, also a mini block): sand.png + `sand_blend.png` (dithered band in the neighbour's colours, frame 1 dirt/grass, 2 stone, 3 deep stone, 4 border), drawn per HALF cell (big sand = 4 halves; sand mini blocks too) towards any neighbour half cell — big block or mini block, `SubTiles.kindAt(level, gx, gy)` — so the change is never abrupt. A mini block inside a block is NOT a validator warning.

## Tile hitboxes as seen by entities

- Tile hitboxes are REAL for entities: platforms are slabs (`platform` h 0.72,
  `platform_drop` h 0.36). `Entity.moveAndCollide` snaps to the hit face of the
  tile hitbox (and of `solidFull` bodies via `Level:bodyAt`), in ≤16 px
  vertical sub-steps. `collisionAt` always uses the real shape. The PLAYER's
  landing also accepts `Level:onewayCellAt` (a one-way tile counts from its top
  face down to the cell bottom; with its prevFoot check a fast fall/GP can't
  skip a thin plank). Anything else that FALLS (Crabby/Crabby-trampolín drop,
  falling spikes, mortar fire) uses `Level:landingCross(x, y0, y1)`: hit only if
  it crossed a top face FROM ABOVE this step (never catches the slab it hung
  from, never tunnels). Walkers' edge probe is 4 px past the surface (half a
  tile fell out of thin slabs → turned every frame).

## Tests

- Harness: `tools/tests/run.sh mechanics` (also covers the Gummy helmet, the
  pufferfish and thin ice: `hielo_*`). Protocol v22 (ON/OFF + invisible blocks + helmet + pufferfish).
