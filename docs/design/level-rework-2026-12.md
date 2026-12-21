# The general level rework (2026-12-16)

**Status: APPROVED by the user (2026-12-16, verdicts in §10). World 1 and 2 sketches approved (§11); 1-2 and 1-3 BUILT (not played yet). Entities
now wait for the player (§12, built). Worlds 1, 2, 4, 5 and 6 done (6-B and the 6-boss approach not played; world 3 kept).
Worlds 7 and 8 BUILT (§19, §20), and the secret bosses' paths (§21). The online-only levels BUILT too (§22): the whole plan is done. Next: the user plays worlds 6, 7, 8, the lairs and the online levels.**

The user (2026-12-16): the levels Claude generated in the first batches all look like the same level slightly
remixed. Find every one of them, compare them with the levels the user made by hand (structure, layout, decoration),
and propose a complete rework plan that makes them original, balanced for the moment of the story where each one is
played, even if that means touching later levels. The newest generated levels (jungle, frozen islands, Starway) are
much better and probably need no changes.

This page supersedes the "reworks" part of [level-review-2026-10](../levels/level-review-2026-10.md) (its Gust step was
built in 0.5.72; its reworks were never done).

## 1. How it was analysed

- Every file in `assets/levels/` (74) decoded to an ASCII map (tile classes + entities) and read one by one.
- Numbers per level: size, decorations per 10 columns and how many types, background-plane cells, entities, enemies,
  checkpoints, hazard cells (spikes + lava) per 10 columns, enemies per 10 columns, the rows the play uses, the
  mechanics and special tiles present.
- Structure similarity for every pair of levels (floating structures above the floor, hazard / pit columns, enemy and
  checkpoint positions, compared on the grid). It catches exact copies; the "same formula" cases (shifted by the user's
  hand edits) were confirmed by reading the maps side by side.
- Origin of each level from git: who created it and who edited it since.
- The scripts are throw-away (not in the repo). Tools to look at a level for real: `run.sh level_shots`.

## 2. The verdict in one table (story order)

Verdicts: **REBUILD** = new layout from a new idea (keep id, name, music, secret exit); **REWORK** = keep the
backbone, replace the repeated parts; **POLISH** = decoration, checkpoints, small tuning; **KEEP**.

"Now" and "Target" are a difficulty estimate on a 1-10 scale (from the numbers plus the layout; feel needs a person).

| Slot | Level | Origin | What it is today | Verdict | Now → Target |
|---|---|---|---|---|---|
| 1-1 | `valle_soleado` | batch 1 | flat intro, one long spike floor crossed on platforms, spikefall row under a ceiling block, finish on a pedestal | POLISH | 2 → 1.5 |
| 1-2 | `pradera_explosiva` | **batch 2 skeleton** | the shared skeleton + bomb vault | **REBUILD** | 2 → 2 |
| 1-3 | `bosque_interruptores` | **batch 2 skeleton** | the shared skeleton + ON/OFF | **REBUILD** | 3 → 2.5 |
| 1-boss | `reino_gummy` | boss formula | flat 15-row approach + floating `====` arena | POLISH (approach) | 3 |
| 1-B | `isla_flotante` | batch 1 | symmetric island over a spike floor, decoration 1.3 | POLISH | — |
| 2-1 | `playa_rebotes` | **batch 2 skeleton** | the skeleton twice in one level + two pools | **REBUILD** | 3 → 3 |
| 2-2 | `jungla_colgante` | **batch 2 skeleton** | the skeleton + ceiling masses + ON/OFF | **REBUILD** | 3 → 3.5 |
| 2-3 | `canon_trampolines` | batch 1 | good idea (trampolines), 26-wide spike floor, decoration 1.8, 1 checkpoint | REWORK | 5 → 4 |
| 2-4 | `arrecife_globo` | batch 2 | one 30-column pool module ×4 (same ladders, same stars) | REWORK | 3 → 4 |
| 2-boss | `cala_resaca` | boss formula | approach + arena | POLISH (approach) | 4 |
| 2-B | `cala_de_los_muelles` | **KOTH template** | the mirrored bonus template | **REBUILD** | — |
| 3-1…3-B | jungle (5 levels) | jungle agents 0.5.99 | one central idea each | KEEP | 3.5-5 |
| 4-1 | `fabrica_morteros` | batch 1 | flat wall-with-towers, long spike floor on platforms, decoration types 5 | REWORK | 4.5 → 5 |
| 4-2 | `cantera_dinamita` | **batch 2 skeleton** | the skeleton + mortars | **REBUILD** | 3 → 5.5 |
| 4-3 | `taller_trampas` | early Claude, dense | short, dense, no checkpoint (the hardest level of the first five worlds) | POLISH (+checkpoints) | 7 → 6 |
| 4-4 | `tren_fugaz` | batch 1 | one 75-column block pasted twice; 0 checkpoints | REWORK | 4.5 → 5.5 |
| 4-boss | `fortaleza_malvada` | boss formula, user edits | approach + arena | POLISH (approach) | 6 |
| 4-B | `ciudadela_alterna` | **KOTH template** | the mirrored bonus template | **REBUILD** | — |
| 5-1 | `cumbres_escarcha` | **batch 2 skeleton** | the skeleton + thin-ice pools | **REBUILD** | 3 → 5.5 |
| 5-2 | `el_teleferico` | frozen agents | cable car over spikes; decoration 0.8 | KEEP (+decoration) | 6 |
| 5-3 | `torre_viento` | batch 1 | identical zig-zag of 6-wide planks for 50 rows (+ Blizzard) | REWORK | 6 → 6.5 |
| 5-4 | `ladera_del_alud` | frozen agents | the avalanche descent | KEEP | 7 |
| 5-boss | `lago_helado` | boss formula | approach + arena, decoration 1.4 | POLISH (approach) | 6.5 |
| 5-B | `la_cima` | frozen agents | small peak arena | KEEP | — |
| 6-1 | `fabrica_criogenica` | **batch 2 skeleton** | the skeleton + Freezers | **REBUILD** | 3.5 → 6 |
| 6-2…6-4 | `tempanos_a_la_deriva`, `bahia_de_las_mareas`, `bajo_el_hielo` | frozen agents + user edits | icebergs, the tide, under the ice | KEEP (tuning check) | 5.5-6.5 → 6.5-7 |
| 6-boss | `glaciar_cangrejo` | boss formula, user edits | approach + arena | POLISH (approach) | 7 |
| 6-B | `lago_de_cristal` | **KOTH template** | the mirrored bonus template | **REBUILD** | — |
| 7-1 | `cavernas_cristal` | batch 1 | caves with a water stretch, decent | REWORK (light) | 5 → 7 |
| 7-2 | `nivel01` | **the user** (initial commit) | dense two-layer maze, water below | KEEP | 8 |
| 7-3 | `laberinto_submarino` | generator + user v2 | the 20×9 chamber maze | KEEP | 8.5 |
| 7-4 | `templo_del_eco` | **batch 2 skeleton** | the skeleton under darkness | **REBUILD** | 3 → 8.5 |
| 7-boss | `gruta_del_farol` | boss formula | approach + arena | POLISH (approach) | 8 |
| 7-B | `cripta_del_silencio` | **KOTH template** | the template, dark, well decorated | **REBUILD** | — |
| 8-1 | `carrera01` | early Claude (online race) | short (96), dense, no lava at all | REWORK (extend) | 6.5 → 8 |
| 8-2 | `caldera_roja` | **batch 2 skeleton** | the skeleton + three identical lava pools | **REBUILD** | 5 → 8.5 |
| 8-3 | `lluvia_pinchos` | **the user** | the eruption (auto-scroll) | KEEP | 9 |
| 8-4 | `huida_del_espejo` | chase | the mirror chase (auto-scroll) | KEEP | 9 |
| 8-boss | `ruta_del_espejo` | boss formula, many user edits | approach + arena | KEEP | 9.5 |
| 8-B | `cantera_real` | **KOTH template** | the template + bombs | **REBUILD** | — |

Outside the story:

| Level | Origin | Verdict |
|---|---|---|
| `marea_alta`, `rebote_real`, `cumbre_cangrejo`, `lluvia_pinchos` | **the user** | KEEP (the reference) |
| `via_estelar`, `pulsar`, `escenario_estelar`, `santuario_del_compas` | Starway agents + user edits | KEEP |
| `tutorial`, Flappy valley (`valle_pilares_1..3`, `valle_redcoptero`) | own plans | KEEP (Flappy has its own open item) |
| secret bosses `guarida_cangrejo_rey`, `gruta_lugubre`, `jardin_de_la_reina`, `nido_del_escorpion`, `tejados_del_tifon`, `isla_del_groove`, `mashup_cangrejos` | boss formula / arenas | POLISH approach only where there is one (the first two); the arenas are fights, not levels |
| `jardin_gummies` (hunt) | batch 1 | REWORK: the first 55 columns pasted twice |
| `mina_inundada` (hunt) | batch 1 | REWORK (light): one 24-column module ×4, but well decorated (9.7) |
| `ciudadela_cangrejos` (hunt) | batch 1 | REWORK (light): a regular grid of identical `=======` |
| `coliseo_pinchos`, `cascada_dorada` (koth) | batch 1 | POLISH (decoration 2.2 / 1.0) |
| `EnemyTest`, `prueba_duelo_ritmo`, `_flappy_vuelo` | tests | — |

**Totals: 10 REBUILD story levels + 5 REBUILD bonuses, 8 REWORK, ~12 POLISH, the rest KEEP.**

## 3. The repeated formulas (the evidence)

### 3.1 The batch-2 skeleton — 9 levels, one level

`pradera_explosiva` 1-2, `bosque_interruptores` 1-3, `playa_rebotes` 2-1, `jungla_colgante` 2-2, `cantera_dinamita`
4-2, `cumbres_escarcha` 5-1, `fabrica_criogenica` 6-1, `templo_del_eco` 7-4, `caldera_roja` 8-2. All from
`tools/levelgen/levels_batch2.py`, all ~150-170 × 28, and they are not "similar": they contain **the same module at
the same coordinates**. The opening of five of them, cols 1-55, rows 11-21 (they are identical cell for cell):

```
                                   *y *                    <- star · FLYER · star at cols 35-38, row 11 (all 9)
             ===############    ========    ##########     <- slab 16-28 + plank 33-40 + slab 44-53, row 13
                ############                ##########
          ===        c                                     <- crab under the first slab
             ===                                           <- the same 3-plank ladder at cols 10-15
          ===
  @   g                 c  h  T ######## T                 <- start, a Gummy at col 7
```

Then, in every one of them:
- the floor at row 21-22, spike pits 3-7 wide every 25-40 columns, one cellar under the floor halfway (the
  "basement" with a breakable entrance and 3 stars + a life);
- the bomb vault `% **+ #` (a breakable wall with 3 stars and a life behind it) at ~col 33 and again at ~col 112;
- the same module again at ~cols 88-130 (a second `=== / ======== / slab` with the second `*y *`);
- checkpoints at the same thirds (~col 48 and ~col 107), a Gust in the last third, `c h` (crab + hopper) just
  before the finish, the finish 3 rows tall at `width - 8`;
- the top 10 rows empty sky, or (after the user's edits) a ceiling mass hanging there that the play never touches;
- the island's mechanic placed ONCE as a set piece (one ON/OFF bridge, one thin-ice pool, one freezer hall, three
  identical lava pools) instead of being the level.

Played in story order the player meets this level **nine times**, from world 1 to world 8, at the same difficulty
(hazards 0.6-1.2 per 10 columns, enemies 1.3-1.9: a world-1 level). That is the main progression problem too (§5).

### 3.2 The KOTH bonus template — 5 bonuses, one arena

`cala_de_los_muelles` 2-B, `ciudadela_alterna` 4-B, `lago_de_cristal` 6-B, `cripta_del_silencio` 7-B, `cantera_real`
8-B (all 92 × 28, batch 2). Mirrored left/right: a zig-zag of 3-tile planks up both walls (cols 5-12), two raised slabs
at cols 10-30 and 60-80 at row 13, a centre bridge between them, a pit or pool in the middle of the floor, the two
point zones on the slabs. The skin (water, thin ice, ON/OFF, darkness, bombs) is the only difference. Compare with the
good bonuses: `claro_de_la_balanza` (the scale IS the arena), `la_cima` (a peak), `escenario_estelar` (a stage).

### 3.3 Copy-paste inside a level

- `tren_fugaz` 4-4: cols 1-75 and 75-150 are the same block (`M ^^^ g e ######## h … ^^^^^e g h`), towers included.
- `arrecife_globo` 2-4: the reef is one 30-column pool (two walls, a ladder of `==` going down, a star at the bottom)
  repeated four times; the surface is a flat strip.
- `jardin_gummies`: cols 1-55 = cols 56-110. `mina_inundada`: one 24-column module ×4. `ciudadela_cangrejos`: a
  regular grid of identical planks.
- `torre_viento` 5-3: 50 rows of the same 6-wide plank in a left-right zig-zag (the 2026-10 review asked for nooks
  and varied ledges for the Blizzard; not done).

### 3.4 The batch-1 formula (lighter)

`valle_soleado`, `canon_trampolines`, `fabrica_morteros`, `cavernas_cristal`: one long spike floor (20-26 wide)
crossed on floating planks at stepped heights, a row of falling spikes under a ceiling block, the finish on a raised
pedestal (`####FF###`). Each level is different, but the same three set pieces carry all of them; decoration types
5-8.

### 3.5 The boss approach formula

`reino_gummy`, `cala_resaca`, `fortaleza_malvada`, `lago_helado`, `glaciar_cangrejo`, `gruta_del_farol`,
`ruta_del_espejo`, `guarida_cangrejo_rey`, `gruta_lugubre`: 15 rows tall, a flat floor from the start to the arena with
2-4 enemies, a checkpoint, a star on a `=====` and a life on a higher one, then the arena with floating `====`. The
arenas are fights (tuned by the user in several of them) and stay; only the 40-60 columns BEFORE the arena are filler.

## 4. What the good levels do (the user's and the newest)

From `nivel01`, `lluvia_pinchos`, `rebote_real`, `marea_alta`, `cumbre_cangrejo` (the user's), `taller_trampas`
(dense), and the jungle / frozen / Starway levels:

1. **One idea that IS the level**, said in one sentence ("the valley you cross twice", "two floors at once", "a
   tower you climb in the wind", "under the ice sheet"). The layout follows from the idea; a skin never makes one.
2. **The island's mechanic is taught, grown and twisted inside the level**, not placed once: Río Revuelto floods the
   valley and plays it backwards; Bajo el Hielo makes thin ice the only way to breathe.
3. **The level goes back and up and down.** `nivel01` uses all 28 rows, two layers (dry above, flooded below) and
   loops; `taller_trampas` folds back under itself; the batch-2 levels only go right along row 21.
4. **Density over length.** The user's levels are short and full: `nivel01` 60 wide with 4.3 enemies and 6.2
   hazard cells per 10 columns; the skeleton levels 160 wide with 1.5 and 1. A hazard is a single spike on a corner,
   not a pit every 30 columns.
5. **Irregular geometry.** Platforms of different lengths at uneven heights, walls with notches, no ladder of equal
   planks (the user also asked for "no flat square walls": `geo.py`, background-plane relief).
6. **Decoration tells the place**: big pieces on the background plane, clusters near set pieces (`nivel01` 8.0,
   `templo_de_los_pesos` 7.5, the skeleton 2.5-4).
7. **Secrets that you see before you reach** (a star behind a fake wall you can glimpse, the secret exits).

## 5. Balance with the story

Hazards / enemies per 10 columns, story order (the templated levels in **bold**):

```
W1 valle 1.8/1.3  **pradera 0.6/1.3**  **bosque 2.0/1.5**
W2 **playa 1.7/1.6**  **jungla_col 1.2/1.4**  canon 2.6/3.2  arrecife 0.4/1.1
W3 jungle 0-0.3 / 1.2-1.8 (difficulty lives in the mechanics)
W4 morteros 1.7/2.2  **cantera 0.7/1.6**  taller 3.8/5.0  tren 1.1/1.5
W5 **cumbres 1.0/1.4**  teleferico 5.3/0.6  torre 2.3/2.7  ladera 8.8/4.2
W6 **criogenica 1.0/1.9**  tempanos 0/0.9  bahia 0/0.9  bajo 0.4/1.0
W7 cavernas 0.8/1.4  nivel01 6.2/4.3  laberinto 19.3/6.1  **templo_eco 0.8/1.8**
W8 carrera01 2.4/2.2  **caldera 5.9/1.5** (the lava pools)  lluvia 0.6/1.0 (+ the spike rain)  huida 2.0/0.7
```

Findings:
- **Every templated level is a world-1 level wherever it sits.** The worst dips: `templo_del_eco` 7-4 (after the two
  hardest levels of the game, right before the cave boss), `cumbres_escarcha` 5-1 and `fabrica_criogenica` 6-1 (each
  opens a late world at world-1 level), `cantera_dinamita` 4-2.
- **Spikes in the wrong place:** `canon_trampolines` 2-3 (3.2 enemies / 10 cols, a 26-wide spike floor) is harder
  than anything in world 3; `taller_trampas` 4-3 is harder than most of worlds 5-6 and has **no checkpoint**.
- **World 6 is quiet:** its three new levels put the difficulty in icebergs and the tide (0 hazards, ~1 enemy / 10
  cols). Right for the island, but after the rework 6-1 must not be harder than 6-2; tune 6-1 to the bottom of the
  world and let the user decide after playing whether 6-2…6-4 need more pressure.
- **World 8 is short on volcano:** `carrera01` has no lava at all and is 96 wide; `caldera_roja` is the only "lava
  level" and it is the skeleton.
- **New objects never reach the story:** helmet, bubble columns, timer button, gravity zones, Thunder Crate and
  conveyors (0.5.249-254) are in no story level; seed and geyser in one level each; the Freezer first appears in a
  boss arena (5-boss) before any normal level teaches it.

Target curve (one value per slot; boss ≈ the world's 3rd level, bonus outside the curve):

```
W1  1.5  2    2.5  | boss 3       W5  5.5  6    6.5  7    | boss 6.5
W2  3    3.5  4    4    | 4       W6  6    6.5  7    7    | 7
W3  4    4.5  5    5    | 5       W7  7    8    8.5  8.5  | 8
W4  5    5.5  6    5.5  | 6       W8  8    8.5  9    9    | 9.5
```

## 6. Signature mechanics per island (what each rebuild is built from)

Each island teaches its mechanics in its first levels, develops them, and twists them in the last; later islands
reuse earlier ones. The table says where each object is INTRODUCED, not where it is allowed: **once introduced, any
object can be used in any later level where it suits** (the user, 2026-12-16). Where the six new objects are
introduced:

| Island | Its own | New object(s) introduced here | Reused from earlier |
|---|---|---|---|
| 1 Meadow | stomp, spikes, Gust (intro), bombs + breakables, ON/OFF, trampolines | **timer button** (an optional reward: bricks → stars) | — |
| 2 Coast | water, pufferfish, crab trampolines, tide (boss) | **bubble columns** (up in 2-1, down in 2-2, both in 2-4) | trampolines, Gust |
| 3 Jungle | (kept) beetle, plant, piranha, mole, seed, box, scale, geyser, door | — | — |
| 4 Fortress | mortars, falling spikes, Thunder Crate, conveyors | **conveyors** (4-1 factory), **helmet** + **Thunder Crate** (4-2 quarry) | bombs, scale + boxes, ON/OFF |
| 5 Mountains | thin ice, snowball, avalanche, cable car, Blizzard | — | Gust, helmet (vs snowballs) |
| 6 Frozen Coast | Freezer, iceberg, tide, freezing water, penguin | — | conveyors (cryo factory), bubble columns in cold water |
| 7 Caves | darkness, Gloomy (hears noise), crystal | **gravity zones** (crystal geodes, low; deep shafts, high) | bubble columns, ON/OFF |
| 8 Volcano | lava, spike rain, the Mirror | — | everything: helmet vs rain, Thunder Crate, conveyors, gravity |

## 7. The rebuilds, level by level

Every rebuild keeps: the **id and file name** (rule 3), names, music, background, the **secret exit and where it
leads** (arrecife → Mega Crabby, templo_del_eco → Mega Gloomy, caldera_roja → Scorpion behind the fake lava curtain),
2 checkpoints, 3 stars (one hidden), food, the island's enemies. The size follows the idea (not 160 × 28 by habit).
Each sketch is the IDEA, not the final layout.

### World 1 — Meadow

**1-2 `pradera_explosiva` (Boom Meadow) — "the meadow they bombed".** Target 2. A field cratered by the Evil
Monster's bombs: the ground is uneven (craters 2-4 deep, mounds), most of the route is breakable earth you open with
bombs you push or that roll down the slopes. Teach: (a) a bomb next to a wall opens it, (b) a bomb rolls down a slope
on its own, (c) a chain: one bomb lights the next. Underground half: a burrow network under the field with the hidden
star; the **timer button** in a side burrow turns its brick ceiling into a row of stars (optional, 10 s). ~130 × 22.

**1-3 `bosque_interruptores` (Switch Woods) — "a forest that changes with the switch".** Target 2.5. One idea:
every ON/OFF hit changes the WHOLE forest: ON = the tree-trunk bridges (ON blocks) are out and the lower path is
flooded with spikes behind OFF walls; OFF = the opposite. The level is played twice over the same 80 columns: going
right on the high path with ON, a switch at the end, coming back left on the low path with OFF (Río Revuelto's
"twice" idea, but with the switch, which world 1 already knows). Trampolines (already used here) launch between the
two floors. ~90 × 24.

**1-1 `valle_soleado`** POLISH: shorten the long spike floor 88-107 (the hardest bit of world 1, in its first level),
foreground clusters, a second sign. **1-B `isla_flotante`** POLISH: decoration (1.3), the island's underside with
relief (`relief.py`). **1-boss `reino_gummy`** approach: a castle gate and moat (see §7.9).

### World 2 — Coast

**2-1 `playa_rebotes` (Bounce Beach) — "the beach at low tide".** Target 3. A long beach of sandbars and rock pools
crossed by bouncing: crab trampolines, the **up bubble column** introduced in a calm pool (it pops you out onto a
ledge you could not reach), then pools where a column carries you up past a pufferfish. Shape: low and wide, the
sea always visible on the right, the route weaving between sand (dry) and pools (wet), one sea cave under a rock arch
for the hidden star. ~150 × 20.

**2-2 `jungla_colgante` (Hanging Jungle) — "the cliff jungle above the sea".** Target 3.5. As the name says: a jungle
hanging from sea cliffs. The route climbs from the beach up a cliff of overhangs (platforms hanging from rock), with
pools on ledges. The **down bubble column** appears here: a pool that sucks you to the bottom where the passage
continues (a dive you must take), and its danger (it pulls you away from air). The final third is a descent back to
the sea along lianas. Vertical, ~80 × 40.

**2-3 `canon_trampolines`** REWORK: keep the canyon and the trampolines; cut the 26-wide spike floor into two
shorter ones with a rest ledge, move one Gust, 2 checkpoints, decoration (1.8 → 4+, palms and canyon walls on the
background plane). Target 4 (from 5).

**2-4 `arrecife_globo`** REWORK: keep the secret exit and the reef depth. Make the four reef pools four different
dives: a pufferfish garden, a wreck (wooden walls, a down column into the hold), a cave pool with a vent, a coral
tower to climb with up columns. The surface becomes a chain of islets. Target 4.

**2-B `cala_de_los_muelles`** REBUILD as a harbour: piers at four heights over the water, a boat-shaped point zone,
an up column that is the fast route to the high pier. Not mirrored.

### World 4 — Fortress

**BUILT 2026-12-16 (not played yet):**
- `fabrica_morteros` (4-1, rebuilt, `levels_rework_fabrica_morteros.py`): THE PRODUCTION LINE — conveyors introduced:
  a helping belt in the yard, a belt that runs AGAINST you over a spike pit bringing crates (or the catwalk above with
  falling spikes and a mortar), the escalator up to the high walkway and the CONTROL BOOTH hanging from the ceiling.
  The "explore" driver: the main line runs backwards over spikes and ends at a closed SHUTTER; the booth's switch
  reverses the line and opens the shutter (one switch, two links). No sign. The level no longer is a menu scene (the
  bot cannot use the switch).
- `cantera_dinamita` (4-2, rebuilt, `levels_rework_cantera_dinamita.py`): THE QUARRY UNDER FIRE — down the left
  terraces, the dynamite store at the bottom, up the right terraces (plank ladders) under the mortars. The HELMET is
  introduced on a ledge over the left rim (with it, the falling rocks of the right overhang bounce off). The exit is
  sealed with cracked rock: carry a THUNDER CRATE from the store up the right side and throw it (lost: it goes back
  to the store). A bomb shortcut through a rock floor to the miners' tunnel (star).
- `taller_trampas` (4-3): two checkpoints (it had none). Nothing else.
- `tren_fugaz` (4-4): the copy-pasted second half replaced: a tunnel (a crouch stretch), a bridge of wagons over a
  spiked gorge, cargo wagons with crates, mortars and a bonus caged in cracked rock (a Thunder Crate rides the
  wagons); a checkpoint at the half.
- `fortaleza_malvada` (boss approach): the Evil Ship's hangar on the background plane (windows) and more decoration;
  the user's layout untouched.
- `ciudadela_alterna` (bonus, rebuilt, `levels_rework_ciudadela_alterna.py`): THE FLIP CITADEL — a tower whose two
  floors are ON/OFF blocks (only one exists at a time), a point zone on each, the switch hanging on the ground floor;
  the guard house and the bell tower outside, not mirrored. The bot passes `bot_nav` (its "hunt" now also counts
  taking the player's floor away with the switch).
- Tools: the solver simulates conveyors.

**4-1 `fabrica_morteros`** REWORK into **"the production line"**: the factory moves. **Conveyors** introduced on flat
ground, then carrying the player past mortar nests, then a belt that runs against you under falling spikes; the long
spike floor becomes a conveyor over the spikes (stand still and you are carried to them). Decoration: chains, crates,
banners, the background plane as machinery. Target 5.

**4-2 `cantera_dinamita` (Dynamite Quarry) — "the quarry under fire".** Target 5.5. A deep open-pit quarry (vertical:
you go DOWN in terraces to the bottom and back up the other side). Mortars on the rim shell the terraces; falling rock
(spikefall) on the walls: the **helmet** is found at the top and is the answer (it bounces the falling rocks). The
**Thunder Crate** appears at the bottom: thrown at a mortar nest it clears it, dropped into the breakable floor it
opens the way down. ~110 × 36.

**4-3 `taller_trampas`** POLISH: 2 checkpoints (it has none), keep the secret exit to Tifón. Target 6 (from 7).

**4-4 `tren_fugaz`** REWORK: the second half becomes different: a tunnel (low ceiling, crouch), a bridge over a gorge
(wagons with gaps), the last wagons carrying boxes / Thunder Crates; 1 checkpoint at the half (auto-scroll levels
support it). Target 5.5.

**4-B `ciudadela_alterna`** REBUILD as "the flipping citadel": a central tower with two point zones on floors that
swap with ON/OFF every time someone hits the switch at the top (so holding a zone means defending the switch).

### World 5 — Mountains

**5-1 `cumbres_escarcha` (Frost Peaks) — "the ridge walk".** Target 5.5. A horizontal crossing along the ridge of the
peaks (`torre_viento` already climbs and `ladera_del_alud` already descends): the route follows a jagged skyline,
up and down summits, with cornices of thin ice and packed snow over drops, snowballs rolling down the slopes toward
you (stomp or dodge), Gusts on the passes, and a frozen tarn between two peaks (thin ice over freezing water). The
helmet from world 4 returns against snowballs. ~150 × 32 (the vertical room is used).

**5-3 `torre_viento`** REWORK (the 2026-10 plan, never built): break the identical zig-zag into ledges of different
widths (ice blocks, thin ice, packed snow), wall nooks that shelter from one wind direction, the checkpoints in
sheltered alcoves, one Gust near the top. Target 6.5.

**5-2 `el_teleferico`**: decoration only (0.8). **5-boss `lago_helado`**: approach + decoration (1.4).

**BUILT 2026-12-16 (not played yet)**, `tools/levelgen/levels_rework_cumbres_escarcha.py` (150 × 32): the ridge walk
as planned — the camp and peak 1 with Snowballs rolling down; the THIN-ICE CORNICE over the gorge (short way) or the ICE
CAVE under the tarn (long way: the extra life in a snow pile, a shaft up to peak 2); the frozen tarn (thin ice over 2
rows of freezing water, `coldWater` 4 s: you jump out; an islet); peak 2 of ice with a Penguin; the pass with a
side-wind Blizzard and two rock SHELTERS (each one blocks one side); peak 3 with an AVALANCHE from its overhang; the
SUMMIT HUT with the finish, LOCKED WITH A KEY. The exploration driver: the key is buried in one of three SNOW PILES in
the grotto under peak 3 (packed snow now hides things, like suspicious sand), reached by a crevasse in the pass and left
by a shaft to the summit; a sign at the door says so. (The user's edits after: the background line raised so the mountains show from the
summit; the low part then showed a flat white strip, now the snow slope `snow_under`.) Checks: `level_solve DOORS=all` reaches the finish, closed it does
not; `watertraps` OK; `explore` reaches everything but the gummy inside the hut. The old helmet idea was dropped (it
does not stop Snowballs). It was the menu's snow scene: none now (the bot cannot use keys, and it cannot climb the
Wind Tower's ledges nor pass the Cable Car or the Avalanche Slope).

**5-3, first version REJECTED by the user (2026-12-17):** two ways up (outside with the Blizzard, inside a sheltered
stairwell). "The wind must affect the whole level, the player and the enemies; the inside part was much easier, faster
and simpler than the outside, where the jumps are precise and the wind matters: unbalanced, it voids the level's main
goal. Try something completely different and closer to the original."

**5-3 BUILT 2026-12-17 (not played yet)**, `tools/levelgen/levels_rework_torre_viento.py` (46 × 60): like the original,
ONE climb and the Blizzard (four directions) over the WHOLE tower, without the repeated plank: (1) the base, a wide
zig-zag of ledges of different widths and materials (ice, thin ice, packed snow, planks) with two off-route nooks
(a hole in the right wall, a loose ledge on the left; stars) and checkpoint 1 under a small roof; (2) the CHIMNEY
between two walls, ledges alternating from each wall: side wind barely gets in, up / down wind does; (3) the top,
short ice and thin-ice ledges in the open, checkpoint 2 under a small roof, a Gust, the finish top left. Checks: the
whole route solved piece by piece (start → checkpoint 1 → each chimney step → checkpoint 2 → finish); every star and
enemy reachable.

**5-2 / 5-boss (2026-12-16):** Cable Car: more decoration (14 → 25; no block changed). Frozen Lake: ground enemies
without fixed patrols (its decoration pass would also restyle 61 of the user's blocks: left as it is).

### World 6 — Frozen Coast

**6-1 `fabrica_criogenica` (Cryo Works) — "the factory that freezes the sea".** Target 6 (the bottom of world 6).
The factory's Freezers aim at the sea: water becomes ice platforms for a few seconds (teach the Freezer HERE, before
the bosses use it), conveyors carry frozen blocks (and frozen enemies) out over the water, a pumping hall with
bubble columns in freezing water. The building has floors: the route enters at the bottom, climbs through the
machinery and exits on the roof toward the floes of 6-2. ~140 × 30.

**6-B `lago_de_cristal`** REBUILD as "the frozen lake": the whole floor is thin ice over freezing water; it breaks as
players fight, so the arena changes during the match; icebergs drift with a point zone on top.

**6-2…6-4**: keep; after the rework, the user plays world 6 in order and decides if they need more pressure (§5).

### World 7 — Caves

**7-1 `cavernas_cristal`** REWORK (light): keep the water stretch; add a **crystal geode with low gravity** (the
gravity zones' introduction: big floating jumps between crystal points) and a deep shaft with high gravity before the
end. 2 → 3 checkpoints is fine. Target 7.

**7-4 `templo_del_eco` (Echo Temple) — "the temple that listens".** Target 8.5. Dark, vertical, the last level before
the dark boss. Built around noise: the Gloomies hear (Gust blows, bombs, ground pounds, breaking blocks are noise),
so every loud action draws them. The temple is a shaft of halls going DOWN into the dark: you choose between the
silent route (slow, narrow, crouch tunnels, light from crystals) and the loud one (break through, fast, the Gloomies
come). Bells (ON/OFF switches) ring and pull every Gloomy to them: lure them away, then pass. Keep the secret exit to
the Mega Gloomy. ~100 × 48.

**7-B `cripta_del_silencio`** REBUILD as a vertical crypt: a dark shaft with niches, two point zones at different
depths, Gloomies drawn by the noise of whoever is fighting on a zone.

### World 8 — Volcano

**8-1 `carrera01`** REWORK (extend): keep its dense 96 columns as the middle; add an opening on the volcano's slope
with the first lava of the island (lava streams to jump, basalt columns), and an ending at the crater rim. Target 8.

**8-2 `caldera_roja` (Red Caldera) — "inside the caldera".** Target 8.5. The inside of the crater: three lava lakes,
each crossed a different way (the 2026-10 idea, finally): (1) basalt stones that sink under weight (a scale), (2) a
conveyor of cooled rock over the lava, (3) a high-gravity column of rising gas where you must jump short and exact.
Ash rain (spikefall) on the walls: the helmet again. The fake lava curtain to the Scorpion stays. ~140 × 32.

**8-B `cantera_real`** REBUILD as "the royal quarry pit": a round pit with lava at the bottom, platforms on chains
(scales) that sink when a team stands on them, bombs dropped from the rim.

### 7.9 Boss approaches (all bosses with a corridor)

Not the arenas. The 40-60 columns before each arena become a short **antechamber that previews the boss**: the Gummy
King's castle gate and moat with royal guards; the undertow cove with the tide rising (Giant Pufferfish); the Evil
Ship's hangar; the frozen lake shore with snowballs (Big Snowball); the glacier's crevasse; the lantern grotto going
dark (Giant Hopper); the secret lairs likewise. Decoration ≥ 4 per 10 columns. `ruta_del_espejo` stays as the user
left it.

### 7.10 Online-only levels

`jardin_gummies`, `mina_inundada`, `ciudadela_cangrejos`: break their repeats (different second half; the mine's four
shafts each with their own feature). `coliseo_pinchos`, `cascada_dorada`: decoration. Last in the queue.

## 8. Levels of the user's touched for the progression

Only what the curve needs; every change is small and shown to the user first:
- `taller_trampas` (4-3): two checkpoints. Nothing else.
- `nivel01`, `laberinto_submarino`, `lluvia_pinchos`, `ruta_del_espejo`: nothing (they already sit where they belong).
- World 6 (`tempanos_a_la_deriva`, `bahia_de_las_mareas`, `bajo_el_hielo`): nothing until the user plays them after
  6-1 is rebuilt; if they feel easy, add pressure (pufferfish near the floes, spikefall at the harbour), never change
  their layout.

## 9. How to build it (process)

What made the good levels good was the process, not the generator: one level, one idea, its own brief.
1. **Per island, one sketch page** (this page grows a section per island, ASCII sketch + sections, like the jungle
   design): the user approves the idea BEFORE any tile is placed.
2. **One builder module per level** (`tools/levelgen/levels_rework_<level>.py`), never the batch-2 pieces (`upper()`,
   `bomb_vault`, `cellar`… are what made them all the same); `geo.py` for relief; `build.py --only <level>`.
3. Checks: `level_solve` (with solver variants for ON/OFF, boxes, crates), `level_check`, `level_shots` to
   `~/FlappyMonster_pruebas/rework_niveles/<level>/`, `run.sh docs_reference`, the bot's nav graph for bonuses
   (`bot_nav`), the menu scene seeds if a menu level changed (`menu_flow FINDSEED`).
4. **The user plays each island** before the next one starts; verdicts go to this page's history.
5. One island per release; `version.txt` bump.

Things to remember:
- The rebuilds DISCARD the user's hand edits on those 9 skeleton levels and the 5 bonuses (commits `7024e48a`,
  `07a70606`: the user retouched `pradera_explosiva`, `bosque_interruptores`, `playa_rebotes`, `jungla_colgante`,
  `cantera_dinamita`, `cumbres_escarcha`, `fabrica_criogenica`, `templo_del_eco`, `caldera_roja`, `lago_de_cristal`,
  `cala_de_los_muelles`). The old versions stay in git.
- Saves remember the extra lives taken per level BY PLACEMENT (`taken[level][index]`): a rebuilt level needs its
  `taken` entry cleared by a `Save.UPGRADE` step, or new lives would appear already taken.
- Old best times / grades of a rebuilt level stay in the save; its `parTime` should be set for the new layout.
- Online: a level is data, no `Protocol.VERSION` bump; a new entity type would need one (none planned).
- Order of work (proposal): **world 1 → world 2** (first impression of the game) → **7-4 and 8-2** (the worst dips)
  → world 4 → world 5 → 6-1 → the five bonuses → boss approaches → online-only levels.

## 10. The user's verdicts (2026-12-16)

1. **Rebuild the 9 skeleton levels from scratch: OK** (the user's edits on them may be lost; they stay in git).
2. **The objects per island: yes**, but not as a limit: an object introduced in one island can be used in any later
   level where it suits (§6 says so now).
3. **Sizes: OK, as long as the levels are not "linear" or "vertical"**: the player must choose routes and explore.
   This is a rule for every rebuild and rework from now on: **every level has at least two real routes in each
   section (they split and meet again), side areas worth exploring (stars, food, lives, secrets), and no section that
   is only "go right" or only "go up"**. The vertical sketches of §7 (`jungla_colgante`, `cantera_dinamita`,
   `templo_del_eco`) are redrawn as wide + tall levels with branches when their island comes.
4. World 6 = the Frozen Coast (Costa Helada: Cryo Works, Drifting Floes, Tide Bay, Under the Ice, Crab Glacier). The
   user was asked whether it feels too easy; pending.
5. **Order: start with worlds 1 and 2.**

## 11. Worlds 1 and 2 — the sketches (waiting for the user's OK)

Rules for every sketch (§10.3): each section splits into at least two real routes that meet again; every side area
pays (star, food, life, a secret); no section is only "go right" or only "go up". The layouts below are the IDEA:
exact tiles come when building, checked with `level_solve` and the shots. Numbers: one jump ≈ 1.6 tiles, double ≈ 3,
gaps ≤ 4 easy (world 1 keeps gaps ≤ 3 on the main routes).

Legend: `#` ground · `%` breakable · `=` drop-through platform · `^` spikes · `~` water · `o` bomb (object) ·
`!` ON/OFF switch · `[ ]` ON/OFF blocks · `T` trampoline · `t` crab trampoline · `U` / `D` bubble column up / down ·
`P` pufferfish · `G` Gust · `g` Gummy · `c` crab · `h` hopper · `K` timer button · `C` checkpoint · `*` star ·
`+` extra life · `a` food · `F` finish · `▒` background plane.

### 1-2 `pradera_explosiva` — "the meadow they bombed" (~140 × 24, target 2)

**BUILT 2026-12-16 (not played yet)**, `tools/levelgen/levels_rework_pradera_explosiva.py` (140 × 28). Differences
from the sketch: the farmhouse is stone (the meadow has no wooden block; its floors are breakable bricks) with a
helmeted Gummy on the roof ridge; the timer button turns both the burrow's brick ceiling and its cracked wall into
stars (the alternative to the bomb beside the wall); the crater chamber comes out by a shaft with planks next to the
finish. New sign text `tut.bomb`. Mode list unchanged (race, hunt): the timer button made Hunt disappear (it counted
as a respawning stompable enemy) → `ModeTypes.entityInfo` counts only enemies now. Saves: `Save.REBUILT` forgets the
lives taken in the old layout. Preview: `~/FlappyMonster_pruebas/rework_niveles/pradera_explosiva/vista_previa.png`.
The user (2026-12-16): fine, but the bombs were optional where a head bump or a ground pound opened the same bricks →
a new tile, the **cracked rock** (`bomb_rock`, only explosions break it,
[tiles-and-blocks](../gameplay/tiles-and-blocks.md#hitting-blocks-breakable-onoff-activators-and-onoff-blocks)), now
on the first boulder and the floor under it, the crater floor to the extra-life chamber (the bomb chain is the way in)
and a star nook at the foot of the hill (for the bombs kicked down the slope).

The Evil Monster bombed the meadow: the surface is craters and mounds, and under it run the rabbits' burrows. Two
layers all the way: the SURFACE (open, fast, Gummies and Gusts) and the BURROWS (closed, bombs open them, the loot).
Bombs are the verb: carry one, drop it by a cracked wall, it opens; on a slope it rolls by itself; one bomb lights
the next.

```
 surface   @  g  ##   o→  ___/‾‾‾\___   G    C  ╔barn roof╗  g    C   (‾‾crater rim‾‾)  h   ‾‾\  F
                 %%       %  hill   %          ║loft  *  ║            \  bowl  o  /         %
 burrows      ═══%══ a ══════%════════K═══*══  ║ % floors║════════     \__ o→o→o__/ ═══+═══%══
```

1. *Craters* (1-25): flat start, a cracked boulder blocks the way; a bomb lies next to it (the sign: "carry it and
   drop it"). Or jump the mound beside it (higher, a Gummy on top). The blown boulder also opens a hole down to the
   first burrow (food).
2. *The hill* (25-55): bombs sit on the hilltop; pushed off, they roll down both sides and blow the cracked walls at
   the foot. Surface route: over the hill (a Gust at the crest, the meadow's dandelion puff). Burrow route: in through
   the wall a bomb opened, under the hill, out at the far side. The **timer button** waits in a side burrow: its brick
   ceiling turns into a row of stars for 10 s (optional, its first appearance).
3. *The bombed barn* (55-90, checkpoint 1 before it): a ruined barn of three floors with breakable floors. Through it
   (bombs dropped down the floors chain-blow the way) or over its roof (planks, a Gummy, faster but no loot). The
   loft holds the hidden star behind a fake wall you can glimpse from the roof.
4. *The big crater* (90-125, checkpoint 2): a bowl 6 deep. Across the rim on clods (three short jumps, a hopper) or
   down into it, where three bombs on a line blow a ramp up the far side when the first is lit (one bomb lights the
   next: the chain, taught here). The bottom of the bowl hides the burrow to the extra life.
5. *The finish hill* (125-140): the burrow and the surface both come out at the finish.

### 1-3 `bosque_interruptores` — "the switch woods" (~130 × 26, target 2.5)

**BUILT 2026-12-16 (not played yet)**, `tools/levelgen/levels_rework_bosque_interruptores.py` (132 × 26). Differences
from the sketch: ON/OFF blocks follow THEIR activator (no global state), so each section has its own (A1-A4) placed
INSIDE the walkway with a mound under it on the floor: head bump from below or ground pound from above, from either
side of what it opens or closes. A1 opens a log gap in a huge trunk (the only mandatory switch); the thicket's walkway
is crossed in two halves around A4 (OFF half, pound A4, ON half); the floor cage star opens only in ON. The forest is
built with a NEW tile pack (bark, foliage, leaf platform: [tiles-and-blocks](../gameplay/tiles-and-blocks.md#the-forest-pack-tiles-72-74-2026-12-16)):
trunks and crowns on the background plane, the hollow tree and the gate in bark, the treetops are leaf platforms.
The gate became THREE SEALS after the user played it (§13). Checks: floor route with A1 and the seals ON, walkway
route with all ON (in two stretches around A4), each seal reachable, and the gate holds without them. Preview:
`~/FlappyMonster_pruebas/rework_niveles/bosque_interruptores/vista_previa.png`.

A forest on three tiers: the FLOOR (roots, crabs, spikes), the TRUNKS (branches, Gummies) and the CANOPY (trampoline
leaves, Gusts). ON/OFF is global: ON = the log bridges between trunks are out; OFF = the log walls on the floor are
out. **Switches are on every tier**, so wherever you are you can change the woods, and no state can strand you (a
switch is always reachable from both sides of any wall it controls: checked with solver variants).

```
 canopy    T→ ═══      G   ═══ T        ═══ *       G     ═══        T
 trunks    ══[ON]══ ! ══[ON]══  ║hollow║ ══[ON]══ !  ══[ON]════  ║    ║
 floor   @  c   [OFF]   ^^ c  !  ║ tree ║ [OFF] c ^^  [OFF] a  !  ║gate║ F
```

1. *The glade* (1-20): one switch, one log bridge and one log wall side by side: hit it, watch both change.
2. *The grove* (20-55): the three tiers run in parallel. The floor is slow and safe if you read the walls; the trunks
   need the bridges ON; the canopy is reached by trampolines and needs nothing, but Gusts guard it. Every tier has a
   switch; moving between tiers is the puzzle.
3. *The hollow tree* (55-75, checkpoint 1 beside it): a great tree you enter at the root and leave at any of three
   holes (floor, trunk, canopy height): its inner platforms are ON/OFF blocks, so the state you go in with decides
   where you come out. Food inside.
4. *The thicket* (75-110, checkpoint 2): thorns (spikes) on the floor between the log walls; the trunk route crosses
   above them on bridges that come and go as you hit the switches, the canopy route is long and risky. The hidden
   star sits in a nook that only opens in the state you would not choose (seen from the trunk route).
5. *The woods' gate* (110-130): an arch of logs with two openings: ON lets you through the top, OFF the bottom.
   Both lead to the finish.

### World 1, the rest

**BUILT 2026-12-16 (not played yet), as direct edits of the JSON files (their earlier hand edits kept):**
- `valle_soleado`: the long spike floor (88-107) split into two 9-wide pits by a grass mound at 97-98. Menu scene seed
  36 still reaches the finish (40 s, 0 deaths). Not done: the extra high route (1-1 stays the gentlest level).
- `isla_flotante`: 12 hand-placed meadow decorations (banks and island; small ones only on the point zone).
- `reino_gummy` approach: a castle wall at 50-53 from the ceiling to the floor; its gate is CRACKED ROCK with a
  respawning bomb in front (the user's 1-2 rule: bombs required); a guard nook up in the wall with the extra life,
  reached by planks; the courtyard (background-plane wall with merlons) with the checkpoint and the guards, now
  roaming (no fixed patrols); the arena untouched. `Save.REBUILT` forgets its taken lives (the entity list changed).

- **1-1 `valle_soleado`** (polish): cut the long spike floor (88-107) into two short ones with a rest mound; foreground
  clusters; a second route on the high ground of the first half (a ledge path with the star the flyer guards). Keep
  it the gentlest level of the game.
- **1-B `isla_flotante`** (polish): decoration, a rock underside with `relief.py`, a second small island so the bot
  and the player have two zones' worth of routes.
- **1-boss `reino_gummy`** (approach): the Gummy King's castle gate: a moat with a drawbridge (drop-through planks),
  two guard Gummies with helmets on the walls (ground-pound them: helmeted Gummies can only die that way), a
  courtyard with the checkpoint, then the arena unchanged.

### 2-1 `playa_rebotes` — "low tide" (~150 × 22, target 3)

**BUILT 2026-12-16 (not played yet)**, `tools/levelgen/levels_rework_playa_rebotes.py` (150 × 24). With the world-1
rule (§13) "make the player explore": the finish is on a sea cliff over a DRY LAGOON (a well between a wall with a
mouth at sand level and the cliff); a switch-controlled flood fills it and its bubble column lifts you up the cliff;
the SLUICE (an Activator linked to the flood) hangs from the roof of the sea cave under the rock arch — the branch that
looks optional. Planks get you out of the dry lagoon; a sign says where the sluice is (`tut.sluice`). The lesson pool
(`tut.bubbles`): you drop in from the dune and only the column gets you onto the bank. The wreck's hold is flooded
(enter by diving through the hull's hole; the column rises through the deck hatch). Ground enemies roam. Checks (the
solver now simulates bubble columns): every stretch; the dry lagoon stops the run, the flooded copy (`FULL=1`) reaches
the finish. To judge: the wreck reads more like a tank than a boat, the lagoon wall is a thin pillar over its mouth.

A beach at low tide: dry SANDBARS on top and ROCK POOLS below them. The sandbars are the bouncing route (crab
trampolines, the coast's crabs); the pools are the swimming route (pufferfish, stars, and the **up bubble columns**,
introduced here: a column pops you out of the pool onto a ledge you could not reach from the sand). Neither route is
the "right" one: they swap leads every section.

```
 sandbars  @  t   ═══  t     ╱‾‾arch‾‾╲   t  C   ‾‾deck‾‾ G   t  C  ═══ t   dunes  F
 pools        ~~U~~  ~~P~~~U~ │sea cave│ ~~~~P~~ │hold U │ ~~~P~~~~~U~~  ~~*~~
```

1. *The beach* (1-25): a crab trampoline on the sand, one calm pool with ONE up column and a ledge above it (the
   column lesson, no enemy).
2. *Tide pools* (25-55): sandbars with crab trampolines over a row of pools. From the sand you bounce bar to bar; in
   the pools you swim under, and the columns lift you to shortcuts on the upper bars. A pufferfish patrols the deepest.
3. *The rock arch* (55-80, checkpoint 1): a big arch on the beach. Over it (jumps on the rocks, a Gust on top) or
   through the sea cave under it (dark water, the hidden star, a column out the other side).
4. *The beached wreck* (80-115, checkpoint 2): a boat on its side. Deck route (trampolines, rails, a Gust) or the
   flooded hold (two columns, a pufferfish, food); a hole in the hull links both.
5. *The dunes* (115-150): sand mounds up and down with pools between; the last pool's column throws you onto the
   dune with the extra life; the finish on the far dune.

### 2-2 `jungla_colgante` — "the cliff jungle" (~140 × 34, target 3.5)

**BUILT 2026-12-16 (not played yet)**, `tools/levelgen/levels_rework_jungla_colgante.py` (136 × 36). Three bands joined
everywhere (overhangs with 5-wide gaps on top — miss one and you drop a band, you do not die —, hanging ledges, the sea
with islets and liana ladders). The "explore" driver, not another switch hunt: a ROCK CAPE cuts all three bands in the
middle; the only way past is a tunnel at the sea floor, reached fast by a DOWN bubble column (its introduction,
`tut.bubbles_down`), with an air pocket under the cape; an up column brings you back to the surface, then you climb back
to the clifftop finish. The extra life: a ledge pool whose down column pulls you into a roofed cave (in by the right
mouth, out by the left one, up submerged liana planks). Overhangs and ledges taper underneath (no flat slabs). Kept the
`beach` theme (the user moved this level away from `tropical` earlier). Checks: every stretch, the cave in and out, and
the cape cannot be passed over the top.

A jungle hanging from sea cliffs: wide AND tall, three bands joined everywhere. TOP: the cliff edge, jungle floor
with crabs. MIDDLE: the cliff face, platforms hanging from overhangs on lianas, nests, pools on ledges. BOTTOM: the
sea at the foot of the cliff, coves and caves. The **down bubble column** is the new thing: a ledge pool that sucks
you to its bottom, where a passage goes on (a dive you choose to take), and the danger of being pulled away from air.

```
 top     @  c  ═══ G ══  c     C    ═══     *      c  ═══   G      C   ═══   F
         ║     ╲hanging╱   ║~~D~~║       ╲nests╱    ║~~D~~║      ╲     ╱      ║
 middle  ═══  ═══  ═══   ═══ ║  ║  ═══ ═══   ═══   ║  ║  ═══  ═══ ═══ ═══  ═══
 bottom  ~~~cove~~~ P ~~~~~~~╚══╝~~~ cave + ~~~~~~╚══╝~~~ P ~~ a ~~ cove ~~~~
```

1. *The edge* (1-25): the jungle floor on top, the cliff face beside it; lianas and hanging platforms invite you down.
2. *The hanging gardens* (25-55): platforms hanging from overhangs, Gusts that blow you along the face (or off it).
   Top route: quick but crossed by a wide gap only a Gust's push gets you across. Middle route: the hanging gardens.
3. *The sucking pool* (55-70, checkpoint 1): a pool on a ledge with a down column: let it take you to the passage
   under the cliff (it comes out in the sea cave), or skirt it along the face. A sign explains the column.
4. *The sea caves* (70-105): the bottom band, coves joined by caves; pufferfish; the extra life in a cave reached
   through a second down column (the twist: down is the way, and you need air at the bottom: an air pocket).
   The top band above runs on, with the nests.
5. *The climb out* (105-140, checkpoint 2): back up the face by lianas and up columns in the ledge pools (the coast
   uses both kinds now) to the finish on the cliff top; the hidden star in a nest under an overhang.

### 2-3 `canon_trampolines` (rework, target 4 from 5)

**BUILT 2026-12-16 (not played yet), editing the JSON:** a sand rest at 83-84 splits the 26-wide spike floor in two, with
a second checkpoint on it; ground enemies roam; decorations 2.3 → 4.2 per 10 columns (`retheme.py --dense=2.5`, a new
option). Note: the finish wall is an ON/OFF wall opened by the switch at the very start (as before): the solver needs it
opened to reach the finish.

Keep the canyon and the trampolines. The 26-wide spike floor becomes two shorter ones with a rock in between, and a
second route along the canyon wall (side trampolines, already in the level) that skips the floor and leads to the
star; 2 checkpoints (it has 1); decoration 1.8 → ≥ 4 (canyon walls and palms on the background plane).

### 2-4 `arrecife_globo` (rework, target 4)

**Changed in 0.5.336:** no door; a pump and a balloon fish ([progression-ideas](progression-ideas.md) § 12).

**BUILT 2026-12-16 (not played yet)**, `tools/levelgen/levels_rework_arrecife_globo.py`: rebuilt left of col 126 (the
finish, the secret exit and its pocket copied tile for tile from the previous version). A chain of islets and sandbars on
the surface; four different dives (pufferfish garden among coral pillars; the sunken wreck — the down column of its hatch
pulls you into the hold —; the dark cave under the long islet with a vent and the hidden star; the coral tower). The
"explore" driver: a SEA WALL cuts the surface before the end; the reef GATE under it (a door) opens from the switch on
the hold floor (ground pound while swimming; sign `tut.reef_gate`). Checks: every stretch, the gate shut blocks, open
reaches the finish and the secret exit. The menu background scene that used this level now uses `senda_del_dosel`.

Keep the secret exit (col 140, row 24: the way to the Mega Crabby's lair) and the depth. The surface becomes a
chain of islets (two routes: islet hops or the shallows between them). The four identical reef pools become four
different dives, each with two ways down and up: (1) the pufferfish garden (open water, weave between them), (2) the
wreck (a hold with a down column into it, an up column out), (3) the cave pool with a vent and the hidden star, (4)
the coral tower (climb by up columns; at its foot, the way to the secret exit).

### 2-B `cala_de_los_muelles` (rebuild, KOTH)

**BUILT 2026-12-16 (not played yet)**, `tools/levelgen/levels_rework_cala_de_los_muelles.py`: the town (two bark houses
with roofs) on the left, the harbour on the right; piers at four heights, trampolines between them, a moored boat; up
columns out of the water and a down column at the harbour mouth; zones on the HIGH PIER and the BOAT'S DECK. The bot
passes `bot_nav` (reaches both, 12 pushes, never stuck). Lessons for bot arenas: the bot does not bounce on crab
trampolines (enemies) — real trampolines on the routes —, and pilings down to the seabed trapped it under water.

A harbour: piers at four heights over the water, ladders and crab trampolines between them, two point zones (the
high pier and a moored boat), an up column in the harbour that is the fast way to the high pier, a down column
that drags anyone who falls near it. Not mirrored: the left side is the town, the right the open sea. The bot's
nav graph is rebuilt.

### 2-boss `cala_resaca` (approach)

**BUILT 2026-12-16 (not played yet), editing the JSON:** the walled water tank is gone; two rock pools in the beach with
a pufferfish each, and a TIDE (flood 2, `control = 'tide'`, 14 s) washes over the approach dragging you as it recedes —
the boss's undertow, previewed. The arena is untouched.

The undertow cove: the approach walks a beach where the water comes and goes (a small tide flood) and a pufferfish
waits in each pool it leaves; then the arena unchanged.

## 12. Entities that wait for the player (the user, 2026-12-16)

The user: today every enemy and object starts its cycle when the level starts, wherever the player is, so things like
the wind-driven icebergs are "spent" before the player arrives (a level can become impossible or harder than meant).
Proposed, as in retro games: things do not start until the player is near. Resetting objects when the player goes
away and comes back: the user doubts it (it could break more than it fixes).

Claude's opinion (given to the user): **wake-up yes**: one rule in `Sim.stepEntities` (shared by single player and the
server; the online client only draws snapshots): an entity stays frozen until any player comes within about a screen
plus a margin, then stays awake for good. Types that must run from the start get a base flag (beat-clock objects,
directors, bosses, tides). **Reset: only opt-in per type and later**, for objects that drift (icebergs): back to their
start only when no player is near the object nor its start (never on screen), like boxes already do with `respawn`.
**Built 2026-12-16** (the user: "haz lo de que se activen al estar cerca"): wake-up only, no reset. Described in
[entities/overview](../entities/overview.md#waking-up-entities-wait-for-the-player-2026-12-16).

## 13. The user's verdicts after playing world 1 (2026-12-16)

- **The forest pack looked too detailed** for the game ("demasiado detallados… desentona por lo cargado y denso"): the
  rest of the game's tiles are a flat base colour with a few sparse marks (dirt: 3 colours). Redrawn that way (bark,
  foliage, leaf platform: 3 colours each, sparse marks). Rule for any new tile: match that density.
- **1-2 is fine after the user's own touches.** What the user changed (take it into account in every bomb level): more
  ROCK and solid instead of brick (bombs required: the brick ceiling of the burrow became solid, its wall and the
  burrow exit rock, both farmhouse doors closed — one with rock —, a rock column on the roof), the TIMER BUTTON removed,
  the crater's row of bombs replaced by a WALKING BOMB in the bowl plus bombs on the rim, the first bomb ON TOP of the
  boulder, the climbing shaft with solid slabs instead of drop-through planks, and **ground enemies without fixed
  patrols** (they roam). `levels_rework_pradera_explosiva.py` no longer matches the file: never rebuild 1-2 from it.
- **1-3 let you just go forward** hitting the minimum switches. Fix: the forest gate is closed by THREE SEALS, three
  columns of OFF blocks, each opened by its own Activator hidden off the path on a different tier (treetops of the
  grove, the top floor of the hollow tree, a stump in the thorn field). A sign says where to look.
- Not wanted: changing the dark stone farmhouse of 1-2 to bark.

## 14. The user's verdicts after playing world 2 (2026-12-16)

- **THE PLAYER CANNOT SWIM.** It sinks like a stone and only gets out with its double jump, bubble columns and
  trampolines. Claude left big water holes with no way out (you drown there): unfair. The user fixed them (up columns on
  the seabed, trampolines under water). Rule for every level with water: every water body has an exit from its
  bottom. Check: `tools/tests/run.sh watertraps -- <level>` (new).
- **Trampolines refill both jumps** (like a stomp): with one left, the crab-trampoline rocks of 2-1 were out of reach.
  Built (`launch(vx, vy, 2)`).
- **2-1's sluice made no sense if the player hit it early** (the user did, by instinct): new mechanic, the user's
  idea — SUSPICIOUS SAND that hides things (ground pound / head / explosion pops them out), a KEY (carried and thrown
  like a box, never breaks) and a KEY DOOR. 2-1: the sluice moved into a locked hut by the lagoon; the key is buried in
  the dry lagoon floor (decoys too); the sign explains it (no bombs: ground pound only). 2-3: the same without a sign
  (the end wall's switch under a key lid, the key in one of four sand blocks of the second half).
- **2-4:** the user swapped the hold switch's access for bombs: the wreck's deck is cracked rock and the bomb by
  checkpoint 2 must be carried back to it. The harbour bonus got a trampoline (a hole you could only leave by timing a
  hopper's jump). The Undertow Cove got bark posts, a trampoline and decorations.
- **Signs** must use plain, simple, fun words (rewritten: bomb, ground pound, head bump, the three locks, bubbles up and
  down, the reef wall, the dry lagoon).
- Bugs found by the user and fixed: the editor crashed deleting an «ñ» in the level search (`TextUtil.dropLast`, also
  online name fields and Free Play search); signs were pushed by Gusts' wind.

## 15. The user's verdicts after world 4 (2026-12-16)

- **Mortar fire lands on conveyor belts** (and any solid body) and rides them. Built.
- **Physics objects as obstacles on belts**: the user reused 4-1's box belt as a jumping section. New: the LOOSE SPIKE
  (`spikebox`, one spike that moves like a box, hurts on touch, can't be carried; first built as a spiked box, which the
  user found did not hurt nor look like spikes) and the DISPENSER PIPE (`dispenser`): in a factory
  things must come from somewhere, not appear from nothing (boxes, loose spikes, bombs, Thunder Blocks; a fixed
  reserve of `max` items, reused). See `docs/gameplay/carry-and-push.md`.
- **Bonus arenas must be FAIR.** Player and bot spawn at opposite ends (the bot at the mirrored column, `W − col + 1`,
  on the lowest ground there); if one spawns closer or has an easier way to the zone, the match depends on luck, not
  skill. Only one zone is active at a time and the first is the most central, so the race from the spawn to that first
  zone must take the same time for both. Check: `tools/tests/run.sh bonusfair -- <level>` (new). Fixed: the Flip
  Citadel (rebuilt symmetric around the mirror column: the tower, both staircases, both windows, the trampolines and
  the balconies; the guard house and the bell tower at the ends still differ), the Spring Cove (the bot spawned on
  the seabed: a dry pier at the right end; the first zone now spans the high plank AND the hut roof, each the near one
  for one side — 8.2 s vs 7.9 s), the Scale Clearing (its only zone rode the LEFT pan, next to the player: now a
  fixed first zone on the ground under the scale — 4.0 s vs 3.9 s — and then the riding zone on each pan). The other
  five (Floating Isle, the Summit, Crystal Lake, the Silent Crypt, the Royal Quarry) were already fair: the first run's
  failures came from the greedy solver, whose path lengths are only approximate (`GW=24` now).

## 16. World 6 — the sketch (2026-12-18, waiting for the user's OK)

Same rules as §11 (two real routes per section, every side area pays, the player explores) plus the verdicts of
§13-15: bombs / keys / switches REQUIRED where they appear, ground enemies roam, plain words on signs, **every water body
has an exit from its bottom** (the player cannot swim: `watertraps`), bonus arenas FAIR (`bonusfair`). 6-1 sits at the
BOTTOM of world 6 (target 6, not harder than 6-2). Legend as in §11, plus `Z` Freezer (arrow = where it fires), `I` ice,
`-` thin ice, `~` freezing water, `▭` iceberg, `p` penguin, `>` / `<` conveyor, `V` dispenser pipe, `!` Activator,
`Q` point zone.

### 16.0 One new rule needed: the Freezer freezes water

**BUILT 2026-12-18 (not played yet)**: prop `iceTime` on the Freezer, `Level:freezeWater` / `updateIceMelt`
([traps-and-mechanisms](../entities/traps-and-mechanisms.md#freezer-congelador-and-being-frozen)). Differences from the
text below: no protocol change was needed (the tiles already travel as events), and instead of blinking the ice
cracks by itself in its last 1.2 s, silently, then breaks back into the same water. The iceberg dispenser is not
done yet (with 6-1).

The approved idea of 6-1 ("the Freezers aim at the sea: water becomes ice platforms for a few seconds") **does not
exist yet**: today the stream only freezes players and enemies (and the Big Snowball in its lake). Proposal, generic,
in the base: **a Freezer stream that crosses a water surface freezes the cells it touches into thin ice that keeps its
water** (the same tile the frozen tarn uses: it cracks under weight and breaks as always), and that ice **melts back
to water** after the Freezer's `freezeTime` (+ a new prop `iceTime`, 0 = no ice, so the boss arenas keep behaving as
the user tuned them). Built on what thin ice already has (the regrow queue in `LevelTiles`, the tile events the client
receives), so single player, server and client agree; it blinks the last second like the ice block. Protocol + 1.
After 6-1 any later level (and the 5-boss / 6-boss arenas, if the user wants) can use it.

Second piece, data only: the **dispenser pipe** learns to drop **icebergs** (one name in its `ITEMS` list): the
factory's ice press.

### 6-1 `fabrica_criogenica` — "the factory that freezes the sea" (~140 × 30, target 6)

**BUILT 2026-12-18 (not played yet)**, `tools/levelgen/levels_rework_fabrica_criogenica.py` (150 × 30). Differences from
the sketch below:
- **The ice press makes only the FIRST floe.** An iceberg dropped off the end of a belt falls straight down (it keeps no
  belt speed) and the next ones pile on top; a Blizzard over the pool ("cooling fans") only crept them half a tile. So
  the dispenser drops one iceberg every 5 s onto the belt (`life` 12 s, at most 3), it lands by the near bank, two FIXED
  floes follow, and the far bank's Freezer (`iceTime` 3) freezes the last 8 tiles: you wait on the last floe for the
  ice. The catwalk above is the second route (crabs and a Freezer firing down).
- **The dock is at sea level, outside the building**: from the roof you drop to it; ice ledges up the outer wall take
  you back to the roof. ONE dock gun (range 12, `iceTime` 18: from the switch to the far shore takes ~10.4 s running,
  ~13 walking). The control room is a hut on the roof, LEFT of the hatch you come up through.
- **The pump hall** goes up to the first floor: two tanks with up-columns (short way) or ice ledges to the COLD STORAGE
  (first floor, left: ice floor, Penguins, three packed-snow piles — apple, nothing, the extra life —, a shelf with a
  star) and the pipe bridge over the hall (long way). The hidden star: behind a fake wall at the BOTTOM of the big
  tank (higher up, the column carried you past it).
- Water exits (the user's rule): bubble columns in every pool (the sea's only near the dock: one in the middle let you
  cross the sea from the bottom without ice — the solver found it). `coldWater` 2.5 s.
- Look: the retheme put fir trees, rocks and the coast's relief INSIDE the factory: the generator's `--plane` step
  covers the inside with frost brick and keeps only indoor decorations (icicles, ice chunks, nets, crab pots...).
Checks (the solver does not freeze water nor drop icebergs, so a copy with the ice and the press's floe placed):
`level_solve` reaches the finish with the ice; WITHOUT it, it stops in the sea; every star, life, enemy and checkpoint
reached piece by piece (`explore` splits at checkpoints and missed the cold storage, which sits above section 1 but is
entered from the hall); `watertraps` 0 / 18; `level_check` OK. Saves: `Save.REBUILT` forgets the old taken lives.

The Evil Monster's cryo plant stands on the shore. Its sea intake runs under the ground floor, the ice press drops
blocks of ice onto belts that carry them out to the bay, and on the roof the big DOCK GUNS freeze a road over the sea
to the floes of 6-2. Tonight the dock guns are off. Three floors: you enter at the intake (bottom), climb through the
machinery, and leave from the roof.

```
 roof        ═══ control room [!] ═══════     G      ┌dock┐  Z→ Z→ Z→     ~ ~ ~ ~ ~ ~ ~ ~ ~   ▭  F (the floes)
 floor 2   ═catwalk═  Z↓  ═══  p   I I I I ramp \    │    │                  open sea
 floor 1   V→ >>>>>>>>>>>> ▭  ~~~~~~~~ ▭ ~~~~ U    ║pump║ U  ~~  *  storage(cold, %snow piles: +)
 intake  @  ~~Z→~~  =pipes=  g   ~~~~ U      c    ║hall║    C
```

1. *The intake* (1-25): the sea channel crosses the ground floor, 3 wide, freezing water. A Freezer on the wall fires
   across its surface every 4 s: a thin-ice bridge for ~3 s (the sign: "The cold gun turns water into ice. Run while
   it lasts!"). Fall in and an up-column puts you back on the bank, cold. A Gummy walks into the stream on purpose (a
   frozen enemy is harmless: stomp it). Second route: the pipe rack above (drop-through planks), slower, food.
2. *The ice press* (25-60): the dispenser pipe drops icebergs on a belt that carries them out of a hatch to the
   cooling pool (freezing water, two up-columns): ride a block on the belt and jump from block to block across the
   pool, or take the catwalk above, where a Freezer aimed DOWN freezes the catwalk's crabs (and you, if you stand under
   it). Star 1 on the last block's path; checkpoint 1 at the pool's far bank.
3. *The pump hall* (60-95): a tall hall with freezing water in two tanks; short bubble columns lift you tank to tank
   (each shorter than the 2.5 s it takes to freeze), or the ice staircase on the side, where Penguins slide down at
   you (stomp one and ride it as a sled down the ramp: the short way back to the storage room). The hidden star is in
   the pump's housing, seen through a fake wall from the tank.
4. *The cold storage* (side, under floor 2): an ice-floored room, Penguins, three packed-snow piles: one hides the
   extra life (the others: food, nothing). Optional.
5. *The roof and the dock* (95-140, checkpoint 2): the dock over the open sea: too wide to jump, the dock guns quiet.
   The sign: "The big cold guns are off. Who switched them off?" The Activator is in the CONTROL ROOM, back at the other
   end of the roof (the branch that looks optional, as the sluice of 2-1): hit it and the three dock guns fire at once,
   freezing a road over the sea; it lasts long enough (~10 s) to run back and cross, and hitting the switch again
   fires them again. Gusts on the roof push you toward the edge. The finish on the first floe.

Enemies: Gummies and Crabbies of the ice, Penguins, a hopper; spikefall (icicles) in the pump hall. Mode list as now
(race, hunt, hide). Saves: `Save.REBUILT` forgets the old taken lives. Not a menu scene (the bot cannot use the switch).

### 6-B `lago_de_cristal` — "the frozen lake" (rebuild, KOTH, ~80 × 22)

A lake frozen in thin ice between two snowy banks, symmetric around the centre (§15: same race to the first zone).
The whole lake floor is thin ice over freezing water: it cracks and breaks as players fight on it (and grows back), so
the arena changes during the match. Under it, up-columns at both banks and in the middle (nobody stays trapped).

```
     bank      ═══                 Q (centre: the island)                ═══      bank
   @  ###   G      -  -  -  -  -  ▭Q   ####   ▭Q -  -  -  -  -  -     G   ###   bot
   ##### ------------------------- ######## -------------------------  #####
         ~~~~~~~~~ U ~~~~~~~~~~~~~ ######## ~~~~~~~~~~~~~ U ~~~~~~~~~
```

- Zone 1, the most central: the rock island in the middle (fixed). Then zones RIDING two icebergs frozen into the lake
  on both sides; two Gusts on the banks blow when they fire, so the floes (and their zones) drift once the ice
  around them breaks. Players can push a floe too (shove it away from the other player).
- A Freezer on each bank, interval: it re-freezes a strip of the lake (the new rule), so the ice comes back faster
  near the banks than in the middle.
**BUILT 2026-12-19 (not played yet)**, `tools/levelgen/levels_rework_lago_de_cristal.py` (86 × 26). Differences from the
sketch: two open FISHING HOLES per side (by the bank and by the island, never ice) with an up-column each, plus one
under each floe, so a drifting floe can never close every exit; the island has a low shore (2 columns at water level)
to climb out; the floes are 5 wide, hold both players (`capacity` 3) and float at 0.2 so they are walked onto (16 px
step); a second, firm route to the island over ice ledges; two Freezers take turns over the island; a star on each
lake bed, one buried in the igloo's snow pile (left) and one on the ice tower (right). Race to the first zone: player
7.0 s, bot 6.9 s. `watertraps` 0; `explore` 8 of 8. The bot learned drifting floes
([bonus-and-bot](../story/bonus-and-bot.md#loose-bodies-the-drifting-floe-2026-12-19)).

- Check: `bonusfair`, `watertraps`; `bot_nav` (the bot must handle broken ice and floes: if it cannot, the floes
  become fixed islands).

### 6-boss `glaciar_cangrejo` — the approach (polish, the arena untouched)

The ~80 columns before the arena become **the glacier's crevasse**: down into a crack in the glacier (glacier ice and
ice pillars, icicle Crabbies hiding in the ceiling, as their boss does), a thin-ice bridge over the deep part with
the extra life under it (reached by a ledge, out by an up-column), then up the far wall to the checkpoint at the
arena's gate. Decoration ≥ 4 per 10 columns. The user's edits in the arena are not touched.

**BUILT 2026-12-19 (not played yet)**, `tools/levelgen/levels_rework_glaciar_cangrejo.py` (120 × 34, it was 15 deep).
Columns 86 on (the arena) are COPIED from the level file, cell by cell, with their entities and decoration; the level
only grew downwards, so the arena camera is the same. The path: a glacier wall closes the surface → down the crack →
the gallery (Crabbies dropping from the ceiling, a fake snow pile) → the thin-ice bridge over the frozen lake → up the
far wall to the ICE GATE, shut → its Activator is at the end of the cave under the bridge (extra life in a snow pile
there; `reveal` shows the gate opening) → checkpoint 2 and the arena. Differences from the sketch: the gate makes the
deep part required (§13: never just forward). The start was at column 84, next to the arena (left there since the
hand edits of 2026-11-01: the old path was skipped); it is at the surface again. Decorate with `--dress` (path only).

### 6-2…6-4

Kept (§8). After 6-1 the user plays world 6 in order and decides whether they need more pressure.

### Order of work

The Freezer rule (16.0) + the iceberg dispenser → 6-1 → 6-B → the 6-boss approach. One release for the island.

## 17. The user's verdicts after playing 6-1 (2026-12-18)

The user edited 6-1 by hand (fewer static floes — the belt's icebergs must make the first half —, the belt at 240,
more Freezers on the first floor and the roof, a pufferfish in the cooling pool, a crabby underwater, decorations,
the dock gun on id 5). **`levels_rework_fabrica_criogenica.py` no longer matches the file: never rebuild 6-1 from
it.** The user: the design was right as it was — half the pool on icebergs (two are enough), half on the Freezer's
ice —; the press values (one every 5 s, 12 s of life) stay theirs. Their notes and what was done:
1. **Belts gave no inertia** (general): built, see [carry-and-push](../gameplay/carry-and-push.md#conveyor-belts-conveyor-0.5.254).
2. **Penguins ignored their routes** (general): built, see [enemies](../entities/enemies.md#penguin-penguin-pingüino--frozen-coast).
3. **Asleep entities missed their Activator** (the dock gun): anything linked to an Activator never sleeps, and any
   placement can be «Siempre despierto»: [overview](../entities/overview.md#waking-up-entities-wait-for-the-player-2026-12-16).
4. **Players press switches too early** (the control room is on the only way): options in
   [signs-and-switch-order](signs-and-switch-order.md), waiting for the user.
5. **Bubble columns too loud:** quieter, one sound at a time among all columns.
6. **Thin ice broken at once by pushes from below, and the break / freeze loop under a Freezer:** a head crack per cell
   every 0.3 s, no re-freeze for 0.8 s after a break.
7. **Carnivorous plant shut after a miss blocked entities:** not an obstacle any more in that state.
8. **Mini cinematics for important signs:** proposal in [signs-and-switch-order](signs-and-switch-order.md) § 3.

## 18. 6-1 reordered and the showcase (2026-12-18)

The user chose A + B ([signs-and-switch-order](signs-and-switch-order.md)): the hatch from the first floor to the roof
is closed; a one-way shaft at the right end of the first floor drops to a door at sea level, so the inside route comes
out at the DOCK first (checkpoint 2 at the bottom of the shaft); the roof and the control room are only reached by the
ledges up the outside wall. The dock gun is `power` (interval 6 s, ice 5 s: you see each cycle, the ice cracks before
the next shot) with `reveal`: switching it on in the hut, the camera shows it firing. The dock sign is IMPORTANT (UP:
the camera shows the hut on the roof) with simpler words (`tut.coldgun`). Edited in the JSON (the user's edits kept).

## 19. World 7 — Caves: built 2026-12-19 (not played yet)

Generators `tools/levelgen/levels_rework_<level>.py`. 7-2 `nivel01` and 7-3 `laberinto_submarino` are kept (§8).

**7-1 `cavernas_cristal`** (206 × 46, it was 140 × 22): everything that was there is copied cell by cell, 8 rows lower
(lobby, lake, spike room; climb, falling-spike corridor, water shaft). Two new rooms introduce the gravity zones:
- **The geode** (cols 91-126, LOW gravity): a round hollow with a crystal shell. In by the middle of the left wall; the
  way out is right opposite, shut by TWO doors (important sign `tut.geode`, seen first). One Activator in the crown (top
  left), one at the bottom under a crystal shelf: the geode must be explored both up and down. Gusts push the floating
  player; the central crystal has spikes. Extra life near the top right. **Changed in 0.5.330:** one door that counts and
  three wings around the geode ([progression-ideas](progression-ideas.md) § 10); never rebuild it from its generator.
- **The heavy shaft** (cols 180-203, HIGH gravity, sign `tut.heavy`): the short drop (ledges with spikes) or the long
  one (balconies with 1-block steps and falling spikes; extra life in a corner). They meet at the bottom: finish.
- The finish moved there; 4 checkpoints.
- The user edited it by hand the same day (more ledges in the geode, a bubble lift inside the shaft's central wall with a
  fake wall at its foot, solid slabs in the old part): **never rebuild it from its module.**

**7-4 `templo_del_eco`** (104 × 50, dark, it was 154 × 28): "the temple that listens". In each place a SILENT way (crouch
tunnels, ledges) and a LOUD one (break the floor, trampoline, bell), and the noise brings the Gloomies. Atrium (upper
left) → the nave (centre, top to bottom; the great door at its foot is shut, the balcony's important sign shows it) →
the bell's wing (left, half-way up: tunnel or gallery) → the bell opens the door and calls everyone → back by a one-way
shaft and the crypt → the sanctuary: ring the second bell (a bridge appears, they come) or cross by the ledges above
under falling spikes. Optional: the treasure wing (upper right): extra life and the SECRET EXIT. 4 checkpoints.

**7-B `cripta_del_silencio`** (72 × 35, dark, mirrored): three galleries and a well. Zone 1 on the tomb slab hung half-way
down, zone 2 at the bottom. Down: jump in, or the gallery stairs. Up: ledges (silent) or trampolines (loud). The ends
under the spawns are solid rock: the bot starts on the LOWEST floor of its column, so both start on the top gallery.
First zone: player 6.9 s, bot 6.0 s.

**7-boss `gruta_del_farol`** (125 × 32, it was 15 deep): only the path (cols 1-83); the arena is copied cell by cell. A
great grotto with an upper road (islands) and a lower one (rocks that block the light, moths). The gate before the
arena is locked; its KEY is in the nest, bottom left (important sign `tut.mothkey`). Decorate with `--dress`.

## 20. World 8 — Volcano: built 2026-12-19 (not played yet)

Generators `tools/levelgen/levels_rework_<level>.py`. `lluvia_pinchos`, `huida_del_espejo` and `ruta_del_espejo` are kept.

**8-1 `carrera01`** (206 × 40, it was 96 × 17): the old trail is copied cell by cell (+60 columns, +12 rows) between a
new opening and a new ending. Its ceiling spikes and ceiling Crabbies are gone (they hung from the frame: now open sky).
- **The slope** (2-61): over three lava streams by basalt columns, or inside by the LAVA TUBE. A cracked rock wall shuts
  the way (important sign `tut.rockwall`); the only bomb is in the tube: required.
- **The crater rim** (156-205): the last lake, by the high stones with Gusts or by the islets at lava level (extra life
  in the wall, a geyser up). Finish on the rim. 3 checkpoints.
- The module copies from the OLD file, so it refuses to run on the new one (restore it from `05929488` first).
- The main menu's volcano race keeps running on the OLD trail: `assets/story/sets/menu_volcan.json` (the bot cannot use
  bombs).

**8-2 `caldera_roja`** (140 × 42): inside the crater, three lava lakes, two ways across each.
1. SCALES that sink under your weight, or the islets just above the lava.
2. (below) two CONVEYORS that push you back under falling spikes (a helmet waits at the start), or the ledges above.
   The gate's Activator and an extra life are at the far end; the belts carry you back.
3. HIGH GRAVITY: short exact jumps going down, or over the zone by ledges with a Gust.
The gate (between 1 and 3) is seen before its Activator (important sign `tut.caldera`). Then the way out: mortar and
falling spikes above, or the tunnel. Secret exit: behind a fake lava curtain, up two ledges from the mortar's rock.

**8-B `cantera_real`** (76 × 34, mirrored): a quarry pit between two rims. Zone 1 on the crag in the middle (by scales or
ledges), zone 2 on the rock below it. Walking bombs fall from the rims. Player 6.8 s, bot 6.2 s to the first zone; the
bot passes with 3 seeds. Rejected on the way: a LAKE of lava at the bottom (the bot is immortal, it fell in and never
got out): now a floor with puddles. And a stalk under the crag split zone 2 in two: it is on the background plane.

## 21. The secret bosses' paths: built 2026-12-19 (not played yet)

Only the path before each arena; the arenas are copied cell by cell (tiles, background plane, entities, decorations, boss
zone). What the three modules share is in `tools/levelgen/bosspath.py` (`copy_arena`, `dress`); build, then `--dress`.

**`guarida_cangrejo_rey`** (122 × 33, it was 15 deep; path 1-83): a cove between two shores. Above, from rock to rock with
wall-walking Crabbies; below, a pool and more crabs. The King's door is shut (important sign `tut.kingdoor`): its
Activator is in a cellar under the hall, and the hall's cracked floor only breaks with a GROUND POUND, which is what hurts
the boss. Optional burrow, bottom left: the extra life.

**`gruta_lugubre`** (124 × 32, it was 15 deep; path 1-82, dark): a broken bridge of cave bricks over a deep hall. Below, a
crouch tunnel (silent) or the trampoline (loud). A cracked wall shuts the way (`tut.gloomywall`); the bomb is in the
pantry right below it, and its blast calls every Gloomy: the boss's rule (it attacks where there is noise). No spikes or
deadly pits, as before. Optional hideout, bottom left, entered crouching: the extra life.

**`isla_del_groove`** (same size; path 1-45, it was flat): dunes and drum crabs below, decks above; a rock at the end.

Left alone: `jardin_de_la_reina`, `nido_del_escorpion`, `tejados_del_tifon` (15-25 columns of entrance, the last one with
the user's edits) and `mashup_cangrejos` (arenas side by side).

Rejected on the way: stairs whose last ledge was right under the bridge deck (no way up), and a return ledge in the cellar
with one free row above it.

## 22. The online-only levels: built 2026-12-19 (not played yet)

**`jardin_gummies`** (hunt, 120 × 32, rebuilt; it was the same 55 columns twice): you start in the CENTRE and hunt either way.
A plaza with a fountain; hedges to walk through or over (left); an orchard of three trees (right); a root cellar under
everything, entered by three shafts. Module `levels_rework_jardin_gummies.py`.

**`ciudadela_cangrejos`** (hunt, 96 × 34, rebuilt; it was a grid of equal planks): a SANDCASTLE on the beach. A whole tower,
the keep with its throne hall and roof chamber (broken from below), a ruined tower climbed by its rubble, and dungeons
under all three. Its theme is now the beach, with normal Crabbies. Module `levels_rework_ciudadela_cangrejos.py`.

**The other three keep the user's edits**: `tools/levelgen/polish_online_levels.py` starts from commit `8e8cb993` and changes
only what it lists (do not run it again after the user edits them):
- `mina_inundada` (hunt): each shaft is different now (breakable · trampoline · planks · closed); two attics in the rock
  above; pillar 3 and tunnel 3 became mounds. In the lake, only a step more at the edge of the two outer
  pools: they had no way out. No fixed patrols.
- `coliseo_pinchos`, `cascada_dorada` (koth): background plane and decorations only (the arches of the colosseum; the golden
  sand fall). The fight is the same.

## History

- 2026-12-16: analysis and proposal written. The user approved it (§10) with two rules: objects free after their
  introduction, and no linear or vertical levels (routes to choose, things to explore). Worlds 1 and 2 sketched (§11).
- 2026-12-18: world 6 sketched (§16): the Freezer has to learn to freeze water first (16.0).
- 2026-12-18: the user approved the world-6 sketch ("adelante, empieza por la regla del Congelador"); the Freezer freezes water (`iceTime`) built.
- 2026-12-18: 6-1 Cryo Works built (§16); the dispenser drops icebergs.
- 2026-12-18: the user's notes on 6-1 (§ 17): six general fixes built, switch order and interactive signs proposed.
- 2026-12-18: 6-1 reordered (dock first), the dock gun powered, the showcase built (§ 18); the review of signs and switches waits for the user.
- 2026-12-19: 6-B Glass Lake built (§16).
- 2026-12-19: the 6-boss approach built (§16): world 6 complete.
- 2026-12-19: world 7 built (§19): 7-1, 7-4, 7-B and the 7-boss approach. Next: world 8.
- 2026-12-19: the user: the caves must not use the jungle's bricks → the cave pack (tiles 76-81).
- 2026-12-19: world 8 built (§20): 8-1, 8-2 and 8-B.
- 2026-12-19: the secret bosses' paths built (§21): King Crab's Lair, Gloomy Grotto, Groove Island.
- 2026-12-19: the online-only levels built (§22). The plan is complete.
