# Level generator, solver and design numbers

Most levels were written by Python generators and then touched up by hand in the editor.

**DANGER — read first.** `tools/levelgen/build.py` WITHOUT `--only <name>` rewrites EVERY generated level and
destroys the user's hand edits (`--show` does too). Always `python3 tools/levelgen/build.py --only <name>`.
`tools/levelgen/retheme.py` has no `--help`: any unknown flag runs it over every level — always pass level names.

**Files** (`tools/levelgen/`): `lib.py` (grid helpers), `levels_run.py`, `levels_hunt.py`, `levels_koth.py`, `polish_online_levels.py` (edits on top of the user's levels, not a rebuild),
`levels_boss.py`, `levels_water.py`, `levels_batch2.py`, `levels_chase.py`, `levels_jungle_1..4.py` + `levels_jungle_bonus.py` (the jungle, 0.5.99: one module per level; each docstring gives its build order), `levels_montanas_bonus.py` (`la_cima`, the Frozen Mountains bonus), `levels_montanas_2.py` (`ladera_del_alud`, Frozen Mountains 4: the avalanche descent), `levels_costa_helada_2.py` (`bahia_de_las_mareas`, Frozen Coast 3: the tide harbour; its solver checks fix the water at low / high tide with the icebergs as blocks — table `SOLVES` — and `--tidy` runs after retheme), `levels_costa_helada_3.py` (`bajo_el_hielo`, Frozen Coast 4: under the ice sheet in freezing water — breath holes of thin ice, fishermen's igloos as air pockets, sinking floes, a floe pushed by swimming; solver variants `SOLVE=…` in its docstring), `levels_estelar_2.py` (`pulsar`, `escenario_estelar`, `santuario_del_compas`: [estelar-levels-2](../design/estelar-levels-2.md)) (the builders), `geo.py` (RELIEF, 0.5.230: floating islands with an inverted-dome underside and stalactites, floating massifs, rock ceilings, carved caves with the cave wall on the background plane, arches; every step of an outline softened with DECORATIVE mini blocks — `solid: false` since 0.5.231: the user had to hand-fix Púlsar and the Sanctuary because solid bevels blocked paths or gave footholds, "decoration must never help" —; background-plane spires, cloud sea, distant islands, towers, porticos, arches — the user: no flat square walls), `relief.py` (0.5.234: RELIEF on a level that already exists and was edited by hand — rock domes and stalactites under the islands only where nothing is played below them, and background-plane spires / islands / cloud sea where the plane is empty; never mini blocks; `python3 tools/levelgen/relief.py <level>`), `build.py`, `retheme.py`
([retheme](retheme.md)), `add_apples.py` (places food; re-run after a rebuild), `make_sets.py` (film sets),
`arenas/` (test arenas + their generators; boss levels graft them).

**Does it run at 60 on a console?** `tools/tests/run.sh level_cost -- <level>`: no spot over 6 M instructions per frame; what to do
when it fails: [performance](../testing/performance.md) § The budget.

**Checks:** `tools/tests/run.sh explore -- <level>` (every star, life, enemy and checkpoint reachable? one `level_solve EXPLORE=1` per checkpoint IN PARALLEL, each stopping when its stretch is covered, 2026-12-16; the solver also got faster: tile spike lookups cached in the engine), `tools/tests/run.sh level_solve -- <level>` (with a BEAT CLOCK the time is part of the state — beep blocks, metronome platforms, clap spikes in every direction, orbiting stars, on-beat springs; long levels go in stretches: `START=col,row GOALCOL=c [GOALROW=r] [T0=s]`, 0.5.225; `levels_via_estelar.py` = `via_estelar`, [via-estelar-level](../design/via-estelar-level.md)) (can it be completed? a search with the REAL player
physics; closed Doors are solid, `DOORS=1,3` / `DOORS=all` opens them), `level_check` (validator + which modes list it + 20 s of entity simulation), `level_shots` (a picture of
the whole level), `bot_nav` for arenas.

## Generator, solver and design numbers

- **Level generator + solver**: `tools/levelgen/` writes levels from Python
  (`lib.py` = grid helpers, `levels_run|hunt|koth|boss.py`, `python3
  tools/levelgen/build.py [--show name]` → `assets/levels/*.json`; boss levels graft
  the proven arenas of `tools/levelgen/arenas/`). Check them with
  `tools/tests/level_solve` (BFS with the REAL player physics: double jump, crouch,
  water, spikes, trampolines emulated; `EXPLORE=1` = every enemy reachable, for hunt)
  and `tools/tests/level_check` (editor validate + which modes list it + 20 s entity
  sim). Design numbers (double jump): one jump ≈ 1.6 tiles, two ≈ 3.2 (3 until 0.6.87; still design for 3); gaps ≤ 4 easy;
  a 1-tile tunnel needs a crouch jump; up trampoline ≈ 5 tiles + air control;
  water: exit a 3-deep pool needs a ledge at the surface (drag eats the jumps).
  `build.py` WITHOUT `--only` rewrites every generated level and loses the user's editor
  touch-ups: always `python3 tools/levelgen/build.py --only name`.
  **`build.py --show name` ALSO rewrites every level** (it happened on 2026-10-03: 36 files had to be restored with
  `git checkout HEAD -- assets/levels`). To LOOK at a level, read its JSON (tile id = `raw % 16 + 16 * (raw / 2^17 % 16)`,
  `TileCodec`); never call build.py without `--only`.
  **Freezing water** (`coldWater` / flood `cold`, 2026-10-29): `level_solve` keys its states on the frost and the ice
  block too (`frostT`, `iceT`): before, the moment the player froze every state inside the ice block looked like a repeat
  and the search died there. Under ice: the double jump reaches a ceiling 2 rows above the floor and bumps thin ice
  (half-cell hitbox) there, but climbing OUT through a hole needs 3 → a breath hole without a ledge under it never
  lets you out (`bajo_el_hielo`).
  Underwater design numbers: one jump ≈ 1.1 tiles, double ≈ 2.1 (jumps only come back on
  ground) → vertical climbs need footholds: ladders of waterlogged drop-through
  platforms (`DROP + 16`, one per row). Surfacing (head in air) refills air at once;
  vents only give a bubble every 8-26 s, so long water sections need air pockets with a
  ledge to stand and breathe. `laberinto_submarino` (`levels_water.py`): 20x9-chamber
  maze, 1-2 routes to the finish (loops only inside dead branches; asserted), exit = the
  right-column chamber farthest from the start, air ≤ every 2 chambers on the route,
  ~77 pufferfish (gentler on the route), spikes, checkpoints/vents/stars/lives; the
  generator tries seeds until the rules hold. Solver: `NODROWN=1` = terrain only; the
  heuristic is the tunnel distance to the goal (`HDIST=0` = straight line).
  Batch of 15 (race: valle_soleado, cavernas_cristal, torre_viento, fabrica_morteros,
  tren_fugaz (auto-scroll), canon_trampolines; hunt: ciudadela_cangrejos,
  jardin_gummies, mina_inundada; koth: isla_flotante, coliseo_pinchos, cascada_dorada;
  race+boss: ruta_del_espejo, fortaleza_malvada, guarida_cangrejo_rey, lago_helado, glaciar_cangrejo, reino_gummy, gruta_lugubre). Each level
  whitelists its mode with `"modes"`. Ship = bump `version.txt`.

## The second batch and its building pieces

**Water rule (the user, 2026-12-16): the player CANNOT swim — it sinks and only gets out with its double jump, bubble
columns and trampolines. Every water body needs an exit from its bottom; check with `run.sh watertraps -- <level>`.**

**The general rework (2026-12, [level-rework-2026-12](../design/level-rework-2026-12.md)):** the levels of batch 2 are being
rebuilt one by one, each in its own module `tools/levelgen/levels_rework_<level>.py` (its docstring = build order and
sections); when one is rebuilt it leaves `levels_batch2.py`'s `BUILDERS`. Never build them from the batch-2 pieces
again: those pieces are what made them all the same. Done: `pradera_explosiva`, `bosque_interruptores`, `playa_rebotes`, `jungla_colgante`, `arrecife_globo`, `cala_de_los_muelles`, `fabrica_morteros`, `cantera_dinamita`, `ciudadela_alterna`.
  Boss paths: `bosspath.py` copies the arena cell by cell and dresses only the path (`--dress` in each module).

**Puzzle test level** (0.6.62): `tools/levelgen/prueba_gummy_camino.py` is a script of its own that writes only
`prueba_gummy_camino.json` ([puzzle-rooms](../gameplay/puzzle-rooms.md)). If the user edits that level, delete the script, as was
done with the Crusher's. The Meadow's two puzzle levels come from `tools/levelgen/puzles_pradera.py <level>` (0.6.67) and the
Coast's two from `puzles_costa.py <level>` (0.6.69) and the Jungle's Safari from `puzles_jungla.py safari_gummy` (0.6.70; the Ruins are edited by hand by the user) and the Mountains' two from `puzles_montana.py <level>` (0.6.73; each room is a drawing in the script) and the Frozen Coast's two from `puzles_costa_helada.py <level>` (0.6.74; the same) and the Caves' two from `puzles_cuevas.py <level>` (0.6.75; the same) and the Starway's two from `puzles_estelar.py <level>` (0.6.77; the same), under the same rule. The Fortress's two are not generated:
`puzles_fortaleza.py <level>` (0.6.71) only ADDS rooms 6 and 7 after what the level already has, and refuses to run twice. `puzles_lib.py` holds what they share: the class `Puzzle` (rooms, links, exits, and signs only for the keys in `SIGNS`) and `Theme`.

**Batch 2** (`tools/levelgen/levels_batch2.py`, 15 levels, 3.35.0): 10 race + hunt (pradera_explosiva, bosque_interruptores,
playa_rebotes, arrecife_globo, cantera_dinamita, cumbres_escarcha, fabrica_criogenica, templo_del_eco (dark),
jungla_colgante, caldera_roja; ~140-170 x 28) and 5 KOTH arenas 92 x 28 (cantera_real, lago_de_cristal,
ciudadela_alterna, cala_de_los_muelles, cripta_del_silencio (dark)); `modes` also list `hide` (the planned Hide and Seek
mode: unknown ids are ignored today). Built from PIECES laid with a cursor (`c = L.piece(c)`: can't overlap; `put()`
asserts on collisions; `check()` warns about pits inside cellars and patrols without floor): bomb_vault / bomb_wall
(breakable walls a bomb opens; bombs respawn), switch_bridge / switch_door (ON/OFF, with explicit `blockLinks`), lake
(thin ice) / dive_pool (puffers; STEPS on both sides: under water you can't swim up, one jump = 1 tile), freezer_hall,
ice_run, lava_hops, tramp_cliff / tramp_gap, crouch_tunnel, spikefall_hall, mortar_nest, cellar (basement with stair /
breakable-floor entrances), stairs + `upper()`. Built things use `STRUCT` = border rock (retheme doesn't turn it into
grass). RULES learnt: (1) the mandatory route never depends on something that can be lost — only Activators, head
bumps and ground pounds; bombs guard shortcuts and loot. (2) NO continuous upper walkway (v1 had one: the user saw you
could clear the level in a straight line on top) — `upper()` makes SHORT separate sections, one per stairway, with
≥ 9-tile voids between them. (3) Solver flow: `OPEN=1 python3 tools/levelgen/build.py --only x --out assets/levels/_open`
writes the SOLVED variant (breakables removed, ON/OFF as after hitting the Activator) for `level_solve` (which can't
break blocks or use Activators); then build + `retheme.py x` + `level_check`. `level_solve EXPLORE=1` = every enemy and
pickup reachable. Harness `level_shots` renders a whole level to a PNG to review its look.
