# Performance and memory

**What:** how the game's cost is measured (frame time, garbage, GPU resources, leaks, the server's tick) and the
rules that keep it low. The game is small, but it runs on Switch and Android: Lua garbage turns into GC pauses,
GPU memory is only freed when Lua's collector runs, and OpenAL voices are few.

**Files**

| File | Role |
|---|---|
| `tools/tests/perf/main.lua` | the harness (`run.sh perf`): real scenes at fixed 1/60 s steps — menu, levels, boss, Flappy, reloads |
| `src/core/Prof.lua` | the meter's BREAKDOWN (§ Breakdown): ms per frame of each part of update and draw; off unless the meter is shown (always off on the server) |
| `src/fx/Atlas.lua` | the DRAW ATLAS (§ Atlas below): while a scene draws, small images and filled rectangles are drawn from one texture, so they batch; it also RECORDS draws for the tile cache |
| `src/world/level/TileCache.lua` | the TILE CACHE (§ Tile cache): static tiles are recorded once per chunk into a SpriteBatch and replayed in one call, with no Lua per cell |
| `tools/tests/lib/batch_profile.lua` | WHO BREAKS THE BATCHES (`perf BATCH=1`): wraps `love.graphics` and lists the game lines where the draw-call counter goes up, with two callers |
| `tools/tests/lib/garbage_profile.lua` | garbage BY FUNCTION: wraps every function of the loaded `src/` modules and counts the KB each one creates, without its callees (allocation-free wrapper) |
| `src/core/FramePacer.lua` | 60 fps locked on consoles (§ The 60 fps pacer) |
| `src/world/level/ViewCells.lua` | the visible cells that match something (lava, dripping ice, hot, liquid), kept until the window or the tiles change |
| `tools/tests/lib/instr_counter.lua` | CPU INSTRUCTIONS of the game thread (`perf INSTR=1`, Linux): steady on a loaded machine, where ms are not |
| `src/ui/PerfOverlay.lua` | the on-screen meter for real devices (Settings → Performance, or F3; saved as `showPerf`): real FPS, the longest frame and how many were LATE (> 19.5 ms: a missed 60 Hz refresh, the stutters), update / draw CPU ms (average, worst), Lua and texture memory, draw calls. Low FPS with low CPU ms means the GPU |
| `src/ui/PerfLog.lua` | with the meter on, one line per level in `perf.log` (save folder), written when the level is LEFT: worst half second and the player's column there, late frames, CPU ms. Closing the game in the middle of a level loses that line; loading and pause do not count |
| `src/ui/PerfNet.lua`, `tools/perf_monitor.py` | the NETWORK MONITOR: secret debug menu → MONITOR (or `perfMonitor = true` in `options.cfg`). The console listens on UDP 7991; while a PC on the same network says `hola` it answers one JSON every half second. Measurements only: no commands, no port open when it is off, nothing goes through the game server. It also writes `perf.log`, and needs no on-screen panel. `tools/perf_monitor.py [IP] [--csv file]` prints it live, with a summary per level at the end |
| `server/main.lua` (`FM_PERF=1` / `2`) | the server logs every 10 s: ms per room step and per snapshot, KB created per step, Lua memory; `2` adds garbage by function |

**What the harness reports, per scene:** update / draw CPU ms (avg, p95, max); **garbage** KB per frame (collector
stopped in 60-frame windows); draw calls and texture/shader switches; texture memory; **resources created after
load** (`newImage`, `newQuad`, `newCanvas`, `newSource`, `filesystem.read`... with the call site); Lua memory after a
full collect; a `jit.profile` profile. `fugas`: the same level entered `RELOADS` times in a row; Lua growth per reload
(after the 4th) and texture memory must stay flat. Options: `SCENES=`, `N=`, `WARM=`, `TOP=`, `PROFILE=0`, `GARB=1`,
`CALLERS=module:function` (who calls it, how often), `BATCH=1` (draw calls per frame by the line that breaks the
batch; its own wrapper makes garbage, so ignore the garbage numbers with it), `EDGE=simple` (the outline mode of Switch /
Android: measure in it for those devices), `LEAKS=1` (census of the tables that grow, also inside closures'
upvalues), `INSTR=1` / `2` (instructions per frame / by function), `GPUT=1` (ms of drawing INCLUDING the GPU: waits for it every frame; only to compare levels on the same machine), `SEED=n` (fixed random and clocks), `DUMP=n` (fingerprint of the image and of every entity's state every n frames: compare two versions), `SHOTS=1` (a screenshot per scene, to compare before / after a change). Fails on > `LIMIT_KB` (64) KB of
garbage per frame, a call site creating resources 3 or more times in a fixed scene (once or twice = a lazy load), or > `LIMIT_LEAK` (16) KB per reload.

**Reading the numbers:** the test machine renders in SOFTWARE (llvmpipe). Drawing ms are mostly rasterisation, and
`jit.profile` charges it to the first function that waits for the GPU (e.g. `TitleLogo.draw` at 50 % with a dozen
sprites). Judge drawing by draw calls and full-screen passes; judge Lua by update ms, garbage and the profile of
update.

**Rules (what the round of 0.5.2 fixed and must not come back)**

- No tables per tile, per entity or per call in per-frame paths: reuse a module-level scratch table (documented as
  read-only / valid until the next call), or accept an `into` table: `Entity:getOuterBounds(into)`,
  `getInnerBounds(into)`, `PlayerAdventure:getOuterBounds(into)`, `Entity.box(into, x, y, w, h)`.
  `TileCodec.decode` returns a cached, READ-ONLY spikes table per tile value; `TileTypes.edges` a reused one.
- No closures created per entity per step when a function reference will do (`Interactions.run`'s `rewind(i, e,
  check)`).
- GPU resources: never one per state or per level when one shared object will do (`src/fx/SceneCanvas.lua`: the
  scene canvas of every level state and the menu background); release caches that are dropped
  (`ModeSelectMenu.clearPreviews`).
- Draw calls: many identical pieces go in ONE mesh or as sprites of the same image (autobatch): the water
  distortion is one mesh of every liquid cell (it was a full-screen draw per cell); the lights of the darkness canvas
  are sprites of `assets/images/fx/light_*.png` (they were 5 circles of hundreds of vertices each). Skip full-screen
  passes that do nothing (`Darkness` restores the glowing background only if `Sky.punched`).
- Sounds: `Sound.play` reuses a pool of at most 6 voices per sound (it cloned a new OpenAL source each time).
- Lazy caches are fine (quads per art row, previews) as long as they are bounded by the content.

**Numbers (1280×720, this machine; before → after 0.5.2)**

| | before | after |
|---|---|---|
| garbage per frame, level (laberinto_submarino / caldera_roja / boss) | 188 / 193 / 218 KB | 13 / 25 / 54 KB |
| garbage per frame, menu | 201 KB | 16–23 KB |
| server: ms per room step · KB created per step | 1.5 ms · 190 KB | 0.7 ms · 25 KB |
| texture memory after 8 reloads of a level | +3.5 MB per stale scene canvas | flat |
| draw calls, menu | 164 | 102 |

**Why one core, and why the devices suffer (2026-11-02, the user: "all at 100 % on one core, others idle")**

This is how LÖVE works, not a bug: all Lua and all GL calls run on one thread, and Lua states share nothing, so gameplay
cannot be spread over cores without rewriting the simulation. What hurts is the cost per frame on devices WITHOUT THE
JIT: `love-nx` (Switch) is built with no JIT at all (no trace or assembler symbols in `resources/switch/love.elf`) and
LÖVE's `jitsetup` runs `jit.off()` on ARM. Never turn it on: `perf JIT=1` on an ARM Mac was much worse (`caldera_roja`:
update 0.71 → 4.70 ms, garbage 38 → 377 KB per frame). Work that can leave the main thread does:
`CatalogWorker`, see [free-play](../gameplay/free-play.md). Switch 2 specifics (Zink, the CPU boost that halves the GPU clock, kaiHEN's JIT API): [switch2](../architecture/switch2.md). Budget per frame with this in mind: every Lua call counts.

Fixes of that round (this Mac, JIT off, before → after; device numbers are still to be read from the meter):

| | before | after |
|---|---|---|
| Free Play first visit: frames over 16.7 ms · worst update + worst draw | 16 · 67 ms | 0 · 15 ms |
| Free Play textures, all thumbnails (`PREVIEW_CELL` 6 → 4) | 26 MB total | 23 MB total, about 8 MB of it thumbnails (computed) |
| `laberinto_submarino` draw calls (cells of a row merged in the water mesh) | 351–441 | 163 |
| `caldera_roja` garbage per frame (`getOuterBounds(into)` in Gummy, Crabby, Crawler) | 37 KB | 26 KB |
| `caldera_roja` draw CPU | 2.04 ms | 1.79 ms |

Also: `Level:render` skips air cells, `liquidOfRaw` is a table lookup per raw value, `Level:bodyAt` rejects by x before
the bounds call (about 1000 calls per frame in `caldera_roja`), vent bubbles off screen are not drawn. Not attempted without device
numbers: caching tile chunks in canvases (GPU memory for CPU, every animated tile needs a flag), pre-compiling shaders.

## The 60 fps pacer

**Consoles only** (`love.system.getOS()` = `NX`; `FM_PACER=1/0` forces it). The game only asked for vsync. On Switch 2
that does not hold it: as soon as a frame had time to spare it ran at 60, 70, 80… changing all the time, and a short frame
followed by a long one is seen as judder however high the average is (the user, 2026-12-31). `game.lua` installs its own
`love.run` (LÖVE 11's loop), so it reaches consoles by auto-update:

- **Rhythm:** no frame starts earlier than 1/60 s after the previous one, on a grid. When a real 60 Hz vsync leads (less than
  0.8 ms left) it never waits. The wait goes before reading the input, so it adds no lag.
- **Cushion (0.6.91, the user's idea: "other games run at 61, so a drop still shows 60"):** a frame that is late by less than
  one frame does NOT move the grid, so the next one starts early and wins the time back. The screen has images in a queue: an
  isolated 20-30 ms spike is not seen if the frames after it make up for it. Before, the grid restarted after every late frame,
  the queue stayed empty and each spike was a repeated refresh. Simulated (3 images in the queue, a 24 ms spike every 20 frames,
  3000 frames): 66 repeated refreshes → 1. Later than one frame: the grid restarts (never more than one frame of rush).
- **Step:** the game receives exactly 1/60 s (or 2/60, 3/60) when the clock is within 2.5 ms of it; the rounding is kept
  and given back 0.2 ms at a time. If it piles up over 6 ms the console is NOT at 60 (18 ms per frame, always) and the
  real time is delivered: the game never runs slow. A single late frame and the short one that pays for it also get 1/60
  each (on the screen both last the same); two late frames in a row are not a spike and get the real time.

PC and Android keep their screen's rate (90, 120, 144 Hz exist). **Test:** `run.sh frame_pacer`. **Not tested on a console:**
how `present` behaves there; read the meter's first line: `60.0 FPS (fijo 60)  peor … ms  tarde n`.

## 60 fps at stock clocks: what each zone costs (0.6.91, 2026-12-31)

The user wants a steady 60 on a Switch 1 **without overclock**. `perf SCENES=zonas:<level> INSTR=1` walks a level every 16
columns and prints the CPU instructions per frame of each spot and what is awake there; `INSTR=2 ZCOL=<col>` the functions of one
spot, `GARB=1 ZCOL=` its garbage. Worst spot of each heavy level, in millions per frame (update + draw, no JIT, simple edge):

| Level (average / worst spot) | 0.6.90 | 0.6.91 |
|---|---|---|
| mente_espejo | 12.0 / 21.7 | 6.0 / 9.7 |
| glaciar_cangrejo | 11.2 / 16.6 | 2.7 / 3.0 |
| ruta_del_espejo | 10.5 / 14.7 | 3.7 / 4.4 |
| fabrica_criogenica | 11.0 / 14.5 | 6.4 / 7.0 |
| lluvia_pinchos | 12.2 / 14.0 | 5.5 / 6.5 |
| bahia_de_las_mareas | 7.9 / 12.6 | 4.7 / 7.5 |
| cavernas_cristal | 8.9 / 11.6 | 4.4 / 5.4 |
| via_estelar | 7.8 / 11.1 | 3.6 / 5.4 |
| arrecife_globo | 10.2 / 10.9 | 4.6 / 5.1 |
| cala_resaca | 8.4 / 10.5 | 3.4 / 5.6 |
| guarida_cangrejo_rey | 7.8 / 10.1 | 2.7 / 3.1 |
| jungla_colgante | 9.3 / 9.9 | 3.7 / 4.1 |
| mashup_cangrejos | 9.1 / 9.6 | 4.6 / 4.7 |
| oceano_1 | 7.6 / 9.3 | 4.5 / 5.3 |
| oceano_3 | 6.8 / 8.1 | 4.8 / 6.0 |
| tempanos_a_la_deriva | 7.2 / 9.1 | 4.8 / 6.0 |

All 121 levels: average 4.6 → 2.8 M; levels with a spot over 6 M: **42 → 4** (`mente_espejo`,
`bahia_de_las_mareas`, `fabrica_criogenica`, `lluvia_pinchos`; those have their own line in `level_cost/limits.txt`).

What made those spots heavier than the rest of their level, and what was done:

- **Everything already passed kept running.** Entities woke up and never slept again, so the cost grew towards the end of the
  level. Calm enemies and pickups left far behind now sleep again, frozen where they are (`Sim.NAP_X`,
  [entities/overview](../entities/overview.md) § Waking up).
- **Hundreds of resting spikes** (Lluvia de Pinchos: 276): `Entity:stepSkip(level)` → true = nothing to do this step
  (`SpikeFall`: hanging, nobody below). A new type with many idle copies can define it.
- **Far things were asked about every frame.** `Interactions.run` skips by x what is over 768 px away (`cullDraw` types);
  `Level:bodyAt` rejects with the boxes of its index; `Level:bodyNear` + half-cell checks in `Entity:freeRoom`; the player only
  looks at solid bodies within 256 px (`PlayerCollision`, `NEAR_BODY`); `Weight.stack` rejects by x and creates nothing.
- **Lists rebuilt every step** (`Entity.newStep`, `capCols`): kept while the live entities are the same.
  They live in `level.capLists`: in a module table with weak keys they never went away (in LuaJIT a value that reaches its own key
  keeps it alive), and every level loaded left 29 KB behind (`perf SCENES=fugas`).
- **Drawing off the screen**: cable car cables and towers, bubbles and gravity-zone particles only compute what is visible.
- **Atlas quads**: a quad that nobody changes with `setViewport` keeps its ready-made atlas quad (`r.qs`), instead of reading
  and writing a viewport per sprite. `Quad:setViewport` is hooked to notice the ones that do change.
- **PNG decoding in the middle of a level**: at most `Atlas.UPLOAD_TIME` (2 ms) after the first image of each frame.
- **Garbage collector**: the previous level is collected while loading (`LoadingScreen.wrap`), not seconds later in one 35-40 ms
  frame.

**On a real Switch 1** (the user's, overclocked; average fps in the start / middle / end thirds, 0.6.89 → 0.6.90, before this batch):
Lluvia de Pinchos middle 45.0 → 56.7, Cavernas de Cristal middle 54.3 → 59.4 and end 52.5 → 59.8, El Teleférico 56.6 → 59.7,
Senda del Dosel 59.9, Vía Estelar 58-59 (no gain), Caldera Roja 59, Océano 60. 0.6.91 has not been measured there yet, and
nothing has been measured at stock clocks.

How it was checked: `DUMP=40 NAPS=0` in both versions gives the same picture and the same state of every entity in the seven
heavy levels (`NAPS=0` turns off the sleeping and resting, which change what far entities do on purpose).

**Trap:** a quick reject must be looser than the exact test it saves (`Weight.stack`: 1 px). `x + w/2 > a` and `x - w/2 + w > a`
differ in the last decimal, and a snowball pressed against a cabin stopped weighing on it.

**Changes of the whole engine, not of single levels** (user: "in general, not as a patch"):

- **Walkers cost 30 % less.** `Entity:isBoxedIn` had just checked ground and obstacles ahead, and the step checked them again
  (`clear`); the free room ahead is remembered while the walker stays at the same height and no cell changes (`roomAhead`);
  the spikes of a cell value are looked up once (`Level:hasSpikeCellInBox`).
- **Naps for more types:** a class says in which state it may sleep with `napState` (the box, the monster's shadow), and levels
  with `mirror` nap too.
- **Boss walls no longer turn the tile cache off.** Those levels drew every block one by one, every frame (glaciar_cangrejo,
  ruta_del_espejo, mashup).
- **Many small draws in one batch** (`src/fx/RectBatch.lua`): particles and debris, stars, snow, mud sea, gravity motes, the
  searchlight beam. A loose draw costs about 2 500 instructions in Lua, one in a batch a fifth. Repeated sky pieces are recorded
  once (`drawTiled` in Sky.lua). Censor squares are ready-made images (`censor_sizes.png`).
- Debris far from the screen stops, and debris that has settled looks at its floor every 8 steps. Bubbles look at the water
  when they enter a cell. Icebergs, cable cars and scales ask by column what is on top (`Weight`).

**How it was checked:** `DUMP=40 STEP=24 NAPS=0 SEED=7` in both versions: the state of every entity is the same to the last
decimal; images equal except rounding of single pixel rows.

**Reading `zonas`:** the number is the MEDIAN of 16 frames, 40 frames after arriving. The harness jumps from spot to spot and
the tile cache records a whole screen at once, which adds up to 3 M for half a second; when playing, blocks enter column by
column. The worst single frame is printed apart (`TIRON=1` says what loads, plus `INSTR=2` which functions). On a PC it also
contains the driver compiling shaders; the game compiles them on the start screen.

**Real Switch 1** (user's console, his overclock, bench of 10 s per spot; 0.6.91 before the changes of this list), FPS start / middle / end:
via_estelar 59.5 / 58.8 / 59.9, cavernas_cristal 59.7 / 59.7 / 60.0, lluvia_pinchos middle 59.9 (0.6.89: 45.0, 0.6.90: 56.7),
el_teleferico 59.9 / 59.9 / 60.0, caldera_roja 59.8 / 60 / 60, senda_del_dosel 59.8 / 60 / 60, oceano_1 60 / 60 / 60. CPU p95 7-12 ms
(up to 33 in 0.6.89). In this bench everything is awake only at the start, so far entities nap: not the same load as the
earlier runs. **Stock clocks not measured yet**: estimated at about twice the CPU time.

## The budget: every new level and enemy must fit (0.6.91)

A Switch 1 at stock clocks needs about 2.5-3 ms per million instructions, so a frame (16.7 ms) holds **6 M** with nothing left
over. That is the limit of the worst spot of a level; one awake copy of an enemy or trap may cost **0.15 M** on average.

```
tools/tests/run.sh level_cost -- assets/levels/x.json      a level, every 16 columns
tools/tests/run.sh level_cost ENT=mortar,crabby            what each awake copy of an enemy costs, and how many fit
tools/tests/run.sh level_cost ZCOL=180 INSTR=2 -- assets/levels/x.json     the functions that weigh in that spot (GARB=1: garbage)
```

`run.sh changed` and `run.sh release` add it by themselves for every level, enemy and trap that changed. It is measured like
the console runs: no JIT, simple contrast edge. Instructions do not depend on how busy the PC is. **Mac and Windows have no
counter**: the cost comes from the time against a known loop, is approximate and only warns (`APROX=1` tries that on Linux).
Levels that were already over have their own line in `tools/tests/level_cost/limits.txt` (entities: `copia_<type>`) and may not
get worse; a new level is made lighter instead of being added there. Projectiles and types that only live in a Flappy level cannot
be measured alone: it says so and goes on.

**When a level fails** (the report says the column and what is awake there):

- What costs is what is **awake at once**, not the size of the level. Spread the crowd: one encounter per screen.
- Prefer many still things over many walking ones; walkers, flyers that follow the player and physics boxes cost most.
- Long rooms seen whole (big caves with water, foliage, lights) add drawing: fewer decorations with animation there.

**When an enemy fails, or before writing one:**

- No tables, closures or strings per frame: keep them in the entity (`GARB=1` shows them).
- Do nothing while nobody is near or nothing changes: `Entity:stepSkip(level)` → true skips the step.
- Do not walk `level.liveEntities` every frame: ask `Level:bodyNear` / `Entity:freeRoom`, or look every few frames.
- Ask the map only when the cell changed. Reject by x before the exact test.
- Particles, cables, chains, areas: compute only what is on the screen.
- A field that is often absent must exist with `false` in the class: a missing field walks the whole inheritance chain
  (`MISSES=1`).

## Hitches: load with the level, never during play (0.6.91)

**What:** a level at a steady 60 fps still stuttered once in a while. On the Switch 1 (test build of 0.6.91, 6 levels) the
average was 59–60 fps with single frames of 25–180 ms, always in drawing. Cause: almost all art was loaded the FIRST TIME
it was seen. 0.3 ms on the PC; 10–40 ms on the console, and over 100 ms for the sky of a new zone (each layer was scanned
pixel by pixel in Lua for incandescent pixels).

**How:** `src/world/level/LevelWarm.lua` prepares everything while the level loads: `LoadingScreen.wrap` calls it in single
player, `OnlineAdventureState:_buildWorld` online; never on the server. It is general: a level or a type declares nothing.

| Step | What it prepares |
|---|---|
| skies | every layer of the level's sky and of all its `scenes` (`Sky.warm`) |
| tiles | the textures of the tiles in the level and in its BACK PLANE and of what they can turn into (`toggle`, `switchBlock.other`, `thinIce.next`); a type with its own `draw` is drawn once, clipped to one pixel; debris of breakable ones |
| entities | a COPY of every entity drawn once, clipped; its debris (`DebrisArt.ofLook`); the whole animation set of a boss |
| decorations | one of each type, front and back plane |
| loose | the monster's eyes, the particle batch, the HUD icons, the cells that give light in dark levels (`Darkness.warm`) |
| atlas | uploads all of it (`Atlas.begin` / `finish`) |

- What a type only shows halfway through (a falling avalanche, the audience of the rhythm duel) is not reached by drawing it
  at rest: give the class an optional `warm()` that loads it. Drawing must stay free of side effects: this calls it.
- Tiles created by a boss are not in the level when it loads: `Preload` loads every tile texture at boot, kept out of the
  atlas until drawn (`Atlas.hold`).
- `Sky`'s incandescent scan is a `string.find` over the raw bytes (13 → 1.7 ms per layer without JIT, same answer in the 87
  images). `Anim.peek` remembers the JSON of a folder (READ-ONLY); each strip used to read and decode it again.
- It uses no randomness (`math.random` is swapped while it runs: it is shared with the game, and the same seed would give
  another game) and draws a COPY of each entity and decoration: at their first draw they write things down (the time of their
  first frame, where they look), and the same game came out different (caught by `achievements`, case `nota`).
- Retrying the same level skips the entities. `LevelWarm.times` has the seconds of each step.

**Check:** `level_cost` lists the images loaded during play in each level (`cargadas en plena partida`) and FAILS with any
sky or more than 6. All 121 levels pass; 85 load nothing. `perf TIRON=1 INSTR=1` says what is loaded and from where.

**On the Switch 1** (the user's, overclocked; the test build, 6 levels × 3 stops), before → after: `mente_espejo` worst frame
182 / 121 / 89 → 71 / 40 / 42 ms and 57.6 / 59.2 / 59.7 fps; the other five 59.5–60 fps. Preparing the level takes 0.02–0.18 s there
(1.43 s in `mente_espejo`, with every sky in the game). NOT measured at stock clocks.

**The second cause: recording tiles.** The 45 ms that were left were a whole chunk of the tile cache recorded in the frame it came
into view. See § Tile cache, "Recorded ahead". `perf SCENES=paseo:<level> INSTR=1` walks a level from end to end and lists its worst
frames (`PASO` = px per frame; `AHEAD=0` = nothing recorded ahead, to compare; `INSTR=2 PICO=n TOPN=n` = the functions in the
frames over n million). Worst frame before → after: glaciar_cangrejo 51.8 → 6.1 M, ciudadela_cangrejos 39.5 → 7.9 M,
mente_espejo 149 → 59 M (a boss fight starting), via_estelar 23 → 18 M (all of it `Sound.syncMusic`: the test runs faster than the
music). Other one-frame costs found with it: `MirrorMarks` measured each type the first time it showed a mark (now at load), and
every Beep block that turned solid looked at every entity (`Level:pushOutOfCell`; now they are sorted by x once per change).

## Less Lua per frame (2026-12-31)

Interpreted Lua is most of a frame on consoles. CPU instructions per frame, JIT off, simple edge, before → after
(`perf INSTR=1 SEED=7 N=240`): ciudadela_cangrejos 9.3 → 7.3 M (−22 %), caldera_roja 9.6 → 6.8 M (−30 %),
laberinto_submarino 10.1 → 5.6 M (−44 %), via_estelar 12.4 → 6.8 M (−45 %). The picture and the simulation are the same:
`DUMP=30` in both versions gives the same images and player positions (single pixels differ on rotated leaves: rounding
ties, § Atlas).

- **Missing fields.** Asking an entity for a hook it does not have (`if e.renderMarks`) searches its whole class chain, about 250
  instructions, 3000 times per frame. `Entity.create` sets the optional ones to `false` (`OPTIONAL`), only where things are
  drawn (`Entity.PREFILL`, set by SceneLayers): the server copies every field on every tick. Only names tested with `if x`;
  one compared with `nil` must not be in the list. `perf MISSES=1` lists them.
- **Far things are not drawn.** `SceneLayers.isFar`: enemies and objects over 480 px (`FAR`) outside the screen, plus the traps and
  mechanisms whose type says `near = true` (everything they draw is within 480 px of their x, y). `drawsFar = true` opts
  out. Bosses, cables, floods and projectiles (`renderShots`) are always drawn. `perf SCENES=lejos` draws only what was
  skipped, in every level, and fails if a pixel shows. The edge makes no copies for what is off screen (`Edge.OFF`).
- **Visible cells** (`ViewCells`): lava, dripping ice, heat and water each scanned ~250 cells per frame. A tile writer must
  bump `level.tileVersion`; if one forgets, the list is redone every 30 frames anyway.
- **Late in a level** (`AWAKE=1`: until 0.6.91 what woke up never slept again) was up to 6 times a normal level. Before → after, `perf INSTR=1 SEED=7
  AWAKE=1 N=120`, total: lluvia_pinchos 31.9 → 14.8 M, el_teleferico 19.2 → 9.4, cavernas_cristal 22.9 → 12.3, oceano_1 11.7 → 7.3,
  caldera_roja 13.7 → 9.0, senda_del_dosel 14.6 → 10.7; via_estelar stays at 17.2 (spread over many small things). `Entity.capCols` (the lists of `liveWith`
  by columns), the index of `Level:bodyAt` from 4 bodies on, cable cars that remember where each cabin is, `dangerR`, and waves that
  answer at once outside their area. `DUMP=20` in 12 levels, asleep and awake: the state of every entity is the same to the last decimal.
- Decorations near the camera are kept in a list; the water surface merges equal columns; baton remembers its parsed sources;
  `Level:bodyAt` and `blockedAhead` reject by x (`e.plainBox`: its box is the normal one); `getDefAt` makes no calls.
- **Tried and dropped:** flattening the class chain (−1.5 %, not worth it).

## Atlas (0.5.346)

**Why:** the user's Switch 2 reading (2026-12-21): 60 FPS but update 5.6 + draw 9.7 ms of 16.7, with 446 draw calls.
On Switch 2 every draw call goes through Zink (OpenGL on Vulkan): about 20 µs each, more than half the frame.
`perf BATCH=1 EDGE=simple` showed why scenes took 300–700 calls: LÖVE batches only consecutive draws with the same
texture and state, and (1) every tile drew its image and then its border as plain rectangles (untextured: a different
texture), (2) every decoration and enemy used its own image, (3) the simple outline set the `silhouette_flat` shader
(with a per-character tint) for each character's 8 copies, (4) the mirror marks drew a SpriteBatch per face.

**How (`src/fx/Atlas.lua`):** `SceneLayers.draw` (single player, online, menu background) wraps the scene in
`Atlas.begin` / `Atlas.finish`. In between, `love.graphics.draw` / `rectangle` / `setShader` / `pop` / `reset` are
swapped for versions that:
- draw an image from its copy in ONE 2048×2048 texture, through a single reused quad;
- draw a filled rectangle as the atlas's white pixel, stretched.

Rules that keep it safe:
- Images enter when loaded from a FILE (`love.graphics.newImage(path)` is wrapped in `game.lua` before anything loads;
  the queue is weak) and are uploaded at the next scene start with `replacePixels` of just that piece: nothing is created
  while playing.
- Only nearest filter, clamp wrap, no mipmaps, ≤ 256 px. Each copy has a 1 px repeated border (what clamp gave).
- Quads are read on EVERY draw: `DecoFx.wave` reuses one quad and changes its viewport, and caching viewports per quad
  made every waving coral vanish (caught by the screenshot check).
- With a custom shader set, or for canvases, meshes, text, quads outside their image: the original call, unchanged.
- Silhouettes (`Atlas.flatBegin` / `flatEnd`, used by `Edge` simple mode and `Silhouette.draw`): the atlas keeps a FLAT
  copy (white, same alpha) of each image that gets an outline, and draws it with color = (tint, alpha × tint alpha), which
  is what the shader computed. What has no flat copy yet, and other primitives, still go through the shader.
- `FM_ATLAS=0` turns it off (to compare).

**Results** (this Mac, `EDGE=simple`, draw calls per frame, before → after):

| Level | Before | After |
|---|---|---|
| mente_espejo | 384 | 31 |
| laberinto_submarino | 353 | 29 |
| ciudadela_cangrejos | 461 | 29 |
| via_estelar | 331 | 20 |

Memory: +16 MB of texture (the atlas). Reloading a level 8 times does not grow it (`fugas`; measured with LuaJIT's compiler off since 0.6.62: compiled code counts as
Lua memory and warms up for dozens of reloads, so the old check gave +47 to +71 KB by luck; without it, 0. Limit 16 KB).

**Emptied on level change (0.5.350).** The atlas never gave space back. Playing every level one after another (`perf`
with the 83 levels in one run) filled it by the ~60th level: after that, nothing new fit, the tile cache left those
tiles live ("fuera") and draw calls went back up (laberinto_submarino 40 → 768, mashup_cangrejos 591). Now
`Atlas.begin(level)` (SceneLayers passes the level) empties it with `Atlas.compact()` when the scene is of ANOTHER level
and the atlas is above `Atlas.COMPACT_AT` (80 %; `FM_ATLAS_COMPACT=0` = on every level change, to test) or full:
- what was drawn most recently goes straight back in the queue: everything drawn in the previous level, then older
  images by recency up to `KEEP_AREA` (45 %) of the atlas (every region stamps `u` = the level count when drawn);
- the first `START_SCENES` (30) scenes of a level upload all that is queued; after that, `UPLOADS_PER_SCENE` (4) per
  scene, so an image that shows up mid-level (one not drawn lately) costs one small PNG decode, not a pile at once;
- an image not in yet draws from its own image (same picture, one more call) until it goes in;
- `Atlas.gen` goes up, and every tile cache records again (it keeps atlas coordinates). A chunk with cells waiting in
  the queue records again whenever the atlas has uploaded something since (`Atlas.uploads`), not 3 times blindly: with
  the per-scene cap, 3 tries gave up and left those tiles live (laberinto at 766 calls).
83 levels in a row, draw calls summed: 5129 → 3220. In that run 3–4 images per level still come back mid-level (the
harness flags it as resources created in steady state); a fresh start does not. Harness `tile_cache` case
`atlas_vacio` (fails without the generation check: 16 584 px wrong).

**Losing the graphics context (0.6.51).** When the window mode changes, or on Android coming back from the background, LÖVE
uploads every image again FROM ITS DATA. The atlas's data was the empty square it was created with, so it came back empty
and the monster, blocks and items disappeared until the images went in again. Every piece is now also pasted into that data
(`master`; LÖVE kept it in memory anyway: no extra cost). The game never changes the window mode by itself, so on PC only the
tests saw it (`menu_flow` captures after a resize); not tried on an Android device. Harness `tile_cache` case `ventana`.

Quads: each quad's TEXTURE SIZE is cached (it was one more C call per draw); when it does not match the image, it is
read again (DecoFx's `band` quad moves between sheets). The VIEWPORT is still read on every draw.

**Same picture:** compared at full resolution with `level_shots FIXED=1 SCALE=1 EDGE=simple` with `FM_ATLAS=0` and `=1`
on 12 levels. Nothing is missing or added. Two kinds of differences remain, both invisible:
- The silhouette's alpha goes through the 8-bit vertex color instead of a float uniform: ≤ 1/255.
- Rounding TIES: a sprite drawn at a half-pixel position samples exactly on a texel boundary, and the GPU rounds the
  original's inexact texture coordinate and the atlas's exact one to different sides. One art-pixel column lands 1
  screen pixel over (a spider's thread, a crab's leg, the ring of a glow).

Not yet measured on the console: the user's next F3 reading on Switch 2 is the real number.

## Breakdown on the device (0.5.347)

The meter (Settings → Game → Performance meter) shows two more lines, ms per frame of each part, plus `resto` (what is
in no part):
- `upd jug ent cho niv resto`: the player, the entities, the second collision pass, the level (`Sim.step`).
- `dib blq per dec cie fon agu resto`: tiles, characters (entities + players + particles), decorations, sky, back
  plane, water (`SceneLayers.draw`); `resto` there is mostly the HUD.

`Prof.start` / `Prof.stop` cost one flag check when the meter is off. A new part = a start/stop pair in a shared place
plus its short name in `UPD_PARTS` / `DRAW_PARTS` (src/ui/PerfOverlay.lua).

**Garbage round (0.5.347)**, `perf GARB=1 EDGE=simple`, KB per frame before → after: ciudadela_cangrejos 15.1 → 8.9,
caldera_roja 13.8 → 7.6, menu 11.1 → 9.1. Why it matters on Switch: love-nx builds LuaJIT with the system allocator
(`LUAJIT_USE_SYSMALLOC`), so every table and every collection costs more there. Fixed:
- the Crabby's and the crawlers' boxes ignored `into` on walls, in turns and when stuck (`Crawler.poseBox` /
  `toWorldBox` take `into` now);
- `Entity:canGo` / `freeRoom` built a list of three heights per call;
- `AdventureState:checkEnemyCollisions` built its handler table and five closures twice per frame (now once per state);
- the geyser built its sprite paths and one closure per particle every frame (same drawing: screenshots identical at
  five moments of an eruption);
- the scale's pulleys and ropes built small lists every frame; `DecoFx.sheet` / `wave` created an empty options table.

## Tile cache (0.5.348)

**Why:** after the atlas, the profile with the JIT off (as on Switch / Android) put tile drawing first: every visible
cell, every frame, asked its neighbours for its borders, blend strips and seams (`TileTypes.edges`, `drawBlend` →
`SubTiles.kindAt` → `getDef` → `TileCodec.id`…), dozens of calls per sand cell, to draw exactly what it drew the frame
before. In ciudadela_cangrejos that was ~25 % of all samples.

**How (`src/world/level/TileCache.lua`):** the grid is cut into CHUNKS of 32 × 8 cells. The first time a chunk is seen,
its cells are drawn once while RECORDING (`Atlas.recordBegin` / `recordEnd`: nothing reaches the screen, every draw
that would come from the atlas is written down: atlas piece, position, rotation, scale, origin, color) into a
SpriteBatch of the atlas texture. After that the chunk is ONE draw call and no Lua per cell. Three caches use it: the
level's tiles (`Level:render`, through `drawCell`, which is also the old loop's body), the back plane's tiles and the
back plane's shadows (`BackPlane`).

Rules that keep it the same picture:
- A cell is NOT recorded (it is drawn live every frame, as before) when anything in it cannot be recorded: an image
  outside the atlas, a shader, another primitive, a transform, another blend mode, reading the clock (`love.timer.getTime`
  or `ctx.time`: animated) or the random generator. The owner can also mark one live: `TileCache.markLive()` (Beep
  blocks: their warning blink) and the tile-type field `live = true` (the hidden block: it shows by who touches it).
- An image still in the atlas queue (loaded this frame) makes the chunk record again next frame (up to 3 times).
- A chunk is recorded again when any raw value inside it OR in its 1-cell border changes (borders, blends and seams look
  at neighbours): it is compared with a copy (≈ 340 numbers) when the grid's VERSION changed (`level.tileVersion`: every
  place that writes a cell bumps it — `LevelTiles`, `PhaseBlocks`, `BotNav`, `AdventureState`), plus ONE visible chunk
  per frame in turn as a safety net for a write that forgets the bump (comparing every visible chunk of the three caches
  every frame cost ~2.5 % of the samples). Level-wide things that change
  the drawing are a SIGNATURE (`hiddenTriggers`, `fakeLook`, `subCells`, the color-blind symbols setting): if it changes, every chunk records again. The spike
  skin (it changes with the scene) only records again the chunks with spikes (`TileCache.invalidateWith`).
- A cell doing its bump animation (`level.tileAnim`) is taken out of its chunk and drawn live. Boss blocks that
  join the front tiles (`joinOverlay`) are part of the version: when they appear or go, only the chunks around the wall record
  again (`TileCache.invalidateRect`); until 0.6.91 the whole level was drawn the old way. Not in the editor.
- ORDER: live cells are drawn after their chunk. Where something recorded LATER in the old loop overlaps a live cell
  (± 16 px: grass blades poke up 16 px), the chunk is cut with `setDrawRange` and all visible live cells of that chunk go
  in their exact place. Chunks themselves go in row-major order: only a diagonal overhang across a vertical chunk border
  could change order (none seen).
- The incoming color is kept: the back-plane shadows draw every cell with the color set before (the first version set
  white before each chunk and the next chunk recorded white shadows: they vanished — caught by the screenshot check).
- Nothing is created while playing: every non-empty chunk gets its SpriteBatch at the level's first frame.
- `FM_TILECACHE=0` turns it off. **Test:** `run.sh tile_cache` (same picture with and without it after every kind of change; it fails if change detection or the safety net is removed).

**Recorded ahead (0.6.91).** Recording a chunk at once was a hitch on the console (20–50 M instructions). Now it is a JOB that can
stop and go on (`begin` / `advance` / `finish`):
- `ahead` records `STEP` (3) cells per frame of the chunks around the screen. If one still arrives unrecorded, it is finished on the
  spot, as before. The player takes about 8 s to cross a chunk; recording one takes 1.5.
- A FEW cells that change (a broken block; up to `PATCH_MAX`) do not record the chunk again: those cells and their neighbours are
  erased from the batch and drawn live, in their exact order, and after `QUIET` (20) quiet frames the chunk is recorded again, bit by
  bit, in a spare batch.
- Blocks that COME AND GO (ON/OFF, Beep): the chunk keeps BOTH states (`ch.alt`). The other one is also recorded ahead, with the cells
  put for a moment as they will be; the change itself records nothing.
- STEP is a trade: 8 made some zones go over the budget while recording; 3 is under half a million instructions.

**Results** (this Mac, JIT off, `EDGE=simple`, draw ms per frame, off → on): ciudadela_cangrejos 1.48 → 0.54,
caldera_roja 1.17 → 0.85, laberinto_submarino 1.72 → 1.44 (there the water pass dominates). Draw calls go up by the
visible chunks (ciudadela 31 → 42): on Switch 2 that is ~0.2 ms against several ms of Lua. `perf` prints, per scene,
chunks / sprites / live cells per cache and why the live ones were not recorded.

**Same picture:** `level_shots FIXED=1 SCALE=1 EDGE=simple`, `FM_TILECACHE=0` vs `1`, 11 levels: templo_de_los_pesos,
bosque_interruptores, santuario_del_compas identical; ciudadela_cangrejos, nubes_de_cristal, jungla_colgante 1 pixel;
caldera_roja ≤ 13/255 in the heat shimmer; laberinto_submarino and lago_helado differ as much as two runs WITHOUT the
cache do (their shots are not fully repeatable).

**Mirror marks (0.5.350):** the censor squares' 9-slice drew every cell; its centre piece is plain, so the inside of
each square is now one stretched draw (same pixels) and only the dithered border goes cell by cell.

**Water surface (0.5.351):** `Level:waterSurfaceAt` (floating icebergs, balloon fish, bubble streams) climbed the
column in 8 px steps, asking `liquidAt` + `collisionAt` each step: ~970 tile queries per frame in arrecife_globo.
Inside a whole liquid tile without collision every step is wet, so it jumps to the last step inside that tile (same
result; not with solid subtiles). Update, JIT off: arrecife_globo 0.47 → 0.26 ms, jungla_colgante 0.49 → 0.31.

**Engine audit (0.5.354, 2026-12-22; the user: "look hard for what is rotten"):**
- **Solid bodies index.** `Level:bodyAt` (every collision probe of every walker against solid entities) walked the whole
  `level.solidBodies` list; types with their own box (trampolines, metronomes, clap spikes, doors) skipped the cheap x
  reject. With Vía Estelar fully awake it was 38 % of the update. Now, from 12 bodies up, an index by 256 px columns
  (each body in every column its box ± 96 px touches; rebuilt each step — `Sim.bodies` bumps `level.bodiesGen` — or
  when the list changes; inside a column the list's order, so the same answer). Update, JIT off, everything awake
  (`perf AWAKE=1`): via_estelar 8.0 → 1.25 ms.
- **`pushOutOfCell`** (a block that turns solid pushes out whoever is inside): every Beep block on every phrase change
  walked ALL entities building a box and four move tables each — thousands of tables in one step every 4 s in Vía
  Estelar (a hitch, single player and server). Far entities are now rejected by x before asking their box; one scratch
  box; fixed move table.
- **`level.brokenQueue` leaked in single player**: the changed-cells queue is for the server (it sends and clears it);
  in single player nobody cleared it, so every broken block, ON/OFF and Beep switch stayed in memory for the whole
  level. `AdventureState` now empties it before each step.
- **Server garbage per room step** (`FM_PERF=2`, two players, Vía Estelar): 27.2 → 8.4 KB. The snapshot built an entry
  for EVERY moving entity and then each player kept the near ones: now the viewpoints come first and an entity nobody
  is near is not built (spectators still get all); entry tables and boxes are reused per entity (sock serializes on
  send). The hit handlers and the lag-compensation rewind were a table and four closures per player per step: now one
  set per player (`S.makeHitHandlers`, `S.makeRewind`; what changes per step in `ps._seq`, `ps._hist`). The garbage
  profile can wrap extra tables (`G.wrap({ {S, 'S.'} })`): the server's own functions now show up.
- Found and left (see known-debt § Audit 2026-12-22): woken entities never slept again (they do since 0.6.91, § 60 fps at stock clocks) (`perf AWAKE=1` shows the
  cost late in a level); entities draw off-screen too (cheap with the simple edge: ~1.3 ms all in); the desktop shader
  edge costs ~450 draw calls in big levels (desktop only).

**Outline recording with transforms, flat copies, boss poses (0.5.350):**
- Recording (`Atlas.recordBegin`) now accepts `translate` / `scale` / `rotate` / `shear` / `origin` / `applyTransform`:
  they run for real and each recorded piece carries the transform folded into its own numbers (x, y, angle, scale,
  shear: any 2D affine can be written that way), relative to the one at recordBegin. Axis-aligned cases (mirrors,
  upside-down crawlers) are folded exactly, without sines. Bosses that draw with push/translate (the Mega Crabbies)
  now record their outline once instead of drawing 9 times. Screenshots with `EDGE_REC=0` / `1`: mashup and the temple
  identical; on two crab levels a few hundred pixels of the outline move by 1 px (half-pixel ties).
- Bug: a flat (silhouette) copy asked for before its image was in the atlas was marked "never" and that character drew
  its 8 copies through the shader, one call each, for good. Now it is asked for again later.
- `Mega:pose2d` (no tables or closures per call; the claws table lives in a weak table, because Edge undoes fields
  created while recording), the ice Mega's overlays (no closure per claw), `GC:pose` (the Groove crab's pose table).
mashup_cangrejos: draw calls 229 → 49, garbage 43 → 6.7 KB per frame, draw 1.11 → 0.95 ms.

**Garbage round 2 (0.5.349)**, `perf EDGE=simple JIT=0`, KB per frame before → after: ciudadela_cangrejos 8.9 → 2.3,
caldera_roja 7.6 → 3.3; laberinto_submarino 2.9, mente_espejo 2.6. Rule used everywhere: a table that the caller only
LOOKS AT right away (a box, a list of boxes, a list of events) is reused — per instance, per level or per module —;
one that is kept (stored, compared next frame) is not. Fixed:
- the player's box without `into` in the Gummy with a helmet, the oxygen vents, the goal check and the hidden blocks
  (plus the hidden blocks' `touched` set), `Carry.reachable`, the iceberg's drawing;
- the Crabby's (and the ice Crabby's) spike box and its list: per instance (`Crabby:hazardList`);
- `Sim.bodies`: `level.solidBodies` / `level.pushers` refilled in place (`level._solidBuf` / `_pushBuf`; the bot still
  sets its own lists there); the geyser's `bodyParts` and `findLoad` (no closure per call); the conveyor's riders
  (two sets that take turns);
- `BossZones` controller: its events and players lists and the safe-spot pairs;
- `Sky.render`: the ground / top functions are fixed functions reading a parameter table (were 2–4 closures a frame);
- HUD: `HudRects` and `MenuKit` (occupied / queued rects) reuse their tables; `Clip` reuses its stack entries;
  `CollectHud` and the score / lives texts are rebuilt only when the number changes; `BackPlane` asked
  `getSystemLimits()` (a new table) every frame; `TouchControls` built an empty state every frame off mobile;
  `Crawler.move` built its undo copy per call.
Screenshots (`level_shots FIXED=1 SCALE=1 EDGE=simple`) against 0.5.348: the same except torch glows, ≤ 9/255 on a few
hundred pixels (the order flickering lights take random numbers follows memory addresses, which moved); `hud_layout`:
the HUD strip identical.

## Outline copies recorded once (0.5.348)

The simple contrast edge (`src/fx/Edge.lua`, Switch / Android) drew every outlined character 9 times: 8 shifted flat
copies plus itself, each copy running the character's whole draw code (with a snapshot and restore of all its fields).
Now, in a scene with the atlas, the draw is RECORDED once in quiet mode (no particles, own random, fields restored:
`Atlas.recordBegin` with `buf.flat`, which also notes where each piece sits in its FLAT copy) and the 8 copies are
replayed from the record (`Atlas.replayFlat`: color = tint, piece alpha × tint alpha — what `flatBegin` gave). The
character's Lua runs twice instead of 9 times. What cannot be recorded (a shader, a transform — death animations —,
text, an image without its flat copy yet) goes the old way and is not tried again for 30 draws. `EDGE_REC=0` turns it
off. laberinto_submarino draw: 2.40 → 1.82 ms (JIT off, machine under load).

**How to extend:** a new scene = a function in `SC` of the harness (+ its name in the default `SCENES`). A new
per-frame system: run `perf GARB=1` before committing it.

**Tests:** `run.sh perf` (in the battery as `perf N=240 PROFILE=0`; it also prints the atlas fill per scene). Scene `freeplay`: first visit without saved cards, scrolling to the last card; fails if worst update + worst draw ≥ 33 ms. `JIT=0` / `JIT=1` forces the compiler.

**Decisions / history**
- 0.5.2 (2026-10-20): requested by the user ("a complete optimisation round: memory cleanup, optimise code"). The
  measured causes were, in order: per-tile tables in the tile renderer, a full-screen redraw per water cell, the
  server's rewind history copying every entity every tick, a new scene canvas per level, per-call bounding boxes.
- The remaining ~30 KB of Lua per reload are not reachable tables (census empty): code compiled by LuaJIT (confirmed 2026-12-24: 0 with the compiler off).

- 0.6.85: new scene `tormenta` (the bullet storm of the Contraption's duel: 162 bullets, 0.39 ms of drawing, 30 draw calls).
- 0.5.11 (review): new scene `map` (the story map, the monster walking stop to stop; lazy loading only reported).
  It found ~77 KB of garbage per frame on the map: `_drawTerrain` created a closure per visible cell (the cliff-edge
  test) and string keys per quad. Now 5.5 KB. `FM_PERF=1` on the server also logs snapshot sizes (see netcode).

- 0.5.182 (2026-11-09, the user: "optimisation / modularisation update: search the whole game for what is slow or
  tangled and rewrite it better without changing what it does"). Measured first (`perf GARB=1`). Garbage per frame,
  before → after: boss (guarida_cangrejo_rey) 51 → 15 KB, caldera_roja 25 → 16 KB, menu 20–36 → 19 KB,
  laberinto_submarino 10.4 → 8.2 KB. JIT off (as on Switch / Android): boss draw 1.65 → 1.37 ms, menu update 0.48 →
  0.33 ms; the Gloomies' path cost in templo_del_eco (`gloomy_rules`) 55 → 38 ms. What it was:
  - `bosswall:render`: a closure and three tables PER CELL per frame and no culling (30 KB/frame in the boss scene).
    Now reused tables and only the cells on screen (the editor still draws all: it zooms).
  - `Level:samples(a, b, into)` and the entity / player collision probes reuse their point lists; boxes that callers
    dropped at once (`inLava`, the player against solid bodies, `Crawler.entityAhead`, the menu bot's safety sim) pass
    an `into`.
  - `Level:getDef` / `getDefAt` call `getRaw` directly and cache raw → definition (they went through getTileAt →
    getTile → getRaw → TileCodec.id → TileTypes.get: five Lua calls for the most repeated query of the game).
  - Lights: `Entity:oneLight` and the mortar refill their own tables; `Darkness.render` lost its two closures per
    frame (its fan cache is now shared and CLEARED per flashlight: it memoises ray lengths).
  - 38 `ipairs({ -1, 1 })` (a table per loop) → a file-level `SIDES`.
  - The harness: `garbage_profile` now also wraps the entity CLASSES (their garbage was charged to the caller:
    `_renderScene` showed 30 KB that were `bosswall:render`), and the per-function table prints UNDER its scene's
    header (it printed above it, so it read as the previous scene's).
  Second pass (same version, 2026-11-10): the story map's terrain went from 611 to 234 draw calls (scene `map`): it
  alternated textures cell by cell (sea, ground, lava, grass blades), which breaks LÖVE's automatic batching. Now one
  pass per texture (nothing overlaps: the blades are 8 px tall, inside their cell) and the cliff faces grouped per ROW
  (faces in one row never overlap; a tall face does reach the row below, so rows keep their order). Checked with
  `perf SCENES=map SHOTS=1` against the old capture: 0 pixels differ. Also `Spikes/liquidInBox` without per-call
  tables, `Crawler.toWorldBox` without its 5 corner tables (same float operations, same order), and the online
  renderer's flashlight list and HUD closures reused. `run.sh` now forwards `FM_PERF=` to its local server (it only
  forwarded `FM_TEST_*`): `run.sh online_boss ... FM_PERF=2` then `/tmp/fm_test_server.log`. Server, Snowball arena
  boss fight: 0.23 ms per room step, 20 KB per step.
  Not done: merging the single-player and server step order (a design decision, known-debt).

- 0.5.188 (game-feel round): **shaders compiled at start-up** — `src/fx/Shaders.lua`, a registry: each module
  `Shaders.define(name, source)` next to its code and `Shaders.get(name)`; `game.lua` calls `Shaders.warm()` after
  loading (before, each compiled on first use, mid-game: `perf` now reports no `newShader` while playing). The invert
  shader was copied in five files (Mirror, Mirror chase, story map, Stage, Actor): one now. The tile loop
  (`Level:render`) uses the cached raw → definition and only decodes spikes when the cell has the spike bit
  (`level_shots FIXED=1` before / after: identical PNGs in caldera_roja, lluvia_pinchos, lago_de_cristal,
  laberinto_submarino). **Pre-drawn static level chunks were measured and NOT built:** with the JIT off the Lua side of
  drawing tiles is 1-3 % of the samples (the rest waits for the GPU — the water pass alone 66 % in
  laberinto_submarino), and chunks would change the order in which tiles that draw beyond their cell (grass tops,
  seams) overlap their neighbours at chunk borders, plus 12-24 MB of canvases. Worth it only if a device's F3 meter
  shows drawing CPU as the bottleneck.

## The contrast edge (0.5.211)

[contrast-edge](../art/contrast-edge.md) has two modes; `run.sh perf EDGE=shader|simple` measures each. This PC, 1280×720:

| draw CPU, ms | shader | simple |
|---|---|---|
| menu (live background) | 4.23 | 2.69 |
| `fortaleza_malvada` | 4.02 | 2.72 |
| boss (`guarida_cangrejo_rey`) | 4.78 | 2.95 |
| textures | 15.2–15.9 MB | 8.3–8.4 MB |

The shader mode adds a screen-size character canvas, the scene's partner canvas and one full-screen pass with 16
samples per pixel: it is GPU work, so on a device read the F3 meter (low FPS with low CPU ms = the GPU). Switch and
Android default to `simple`.
