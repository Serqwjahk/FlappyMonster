# Traps and mechanisms

Things that are not enemies: **traps** (Freezer, falling spikes, the mortar is an "enemy" by category but behaves
like a turret), **mechanisms** (trampolines, floods, point zones, boss walls, boss glass, phase blocks, doors) and
**directors** (the invisible spike-rain orchestrator). Types and props: [reference/entities](../reference/entities.md).

Related docs: ON/OFF Activators and blocks are tiles → [tiles-and-blocks](../gameplay/tiles-and-blocks.md); floods →
[water-and-floods](../gameplay/water-and-floods.md); point zones → [game-modes](../gameplay/game-modes.md); boss
walls, glass and phase blocks → [bosses/system](../bosses/system.md); spike rain →
[autoscroll](../gameplay/autoscroll.md).

**Linking:** any type with `activatable = true` can be wired to ON/OFF Activators in the editor (tool "Conectar");
in game it asks `level:signal(id)`. The level stores `links: [{col, row, to}]` = Activator cell → the entity's `id`
(one Activator drives one id; several Activators may drive the same id: ON if ANY is ON). A type with `needsLink`
(true or `function(props)`) gets an editor warning when nothing is linked, and every activatable's inspector lists
its linked Activators and how to link one (the Door).

## Trampolines

- Trampolines (top/bottom faces need 120 px/s; UNDER WATER 25: the slow fall never reached 120 and only a ground
  pound launched): `solidFull` bodies with `bouncyFace`. The player's
  `moveAndCollide` records `pa.bodyHit = {o, face, speed}` (face of the BODY it
  hit this step). `e:interact` returns `'launch', vx, vy` when the face and
  speed match → `pa:launch(vx, vy)` + `e:onLaunch(pa)`; predicted on the client
  (`Predictor:recordLaunch`). States ready → bounce (0.1 s: everyone touching
  bounces) → extended (`cooldown`, just a wall) → retract → ready.

- ENTITIES on trampolines (0.5.195, the user: "every entity always gets stuck bouncing on trampolines"): an up trampoline always sends an entity sideways (towards where it faces, at least `LAUNCH_MIN_VX` 170 px/s; before, only entities with `moving`, so the Hopper bounced in place forever), and the SAME trampoline does not launch the same entity again for `TRAMP_AGAIN` 4 s (it is floor: routes that cross it no longer relaunch on every pass). `Entity:touchBody`; harness `mechanics` `tramp_atasco`.
- OWED BOUNCE (2026-11-17, the user: landing on a trampoline that had just launched someone left the player standing on
  it for good, until jumping off and back): whoever stays on the launching face while it does not launch (extended,
  cooling) is launched as soon as it is ready again, even standing still (`Interactions.trampOwed`, `pa.trampOwed`;
  forgotten on touching other ground). Standing still on a trampoline that is ALREADY ready still does not launch. The
  beat spring inherits it; the Crabby trampoline does not need it (its pad is not solid: cooling, you fall through it).
  Harness `mechanics` `tramp_enfriado`.
- FROZEN TRAMPOLINES (3.73.0): trampoline prop `skin` = 'auto' (default) | 'normal' | 'ice' (render only; editor
  "Aspecto"). Auto = the ICE texture (`trampoline/ice_normal.png` / `ice_extended.png`, the same art as the Icy
  Crabby's trampoline) in snowy levels — `level.spikeSkin == 'ice'` or `level.snow` — so no level data had to change
  and none can be left mixed (`Tramp.skinFor(props, level)`, needs `levelRef`: `wantsLevel`). New skin = 2 PNGs + one
  `SKINS` line. Today only lago_helado has a plain trampoline among the icy levels.

## Freezer (Congelador) and being frozen

- **Freezer** (`types/traps/cryo.lua`, entity "Congelador", Trampas; liquid-nitrogen launcher): solid 1-cell
  block (`solidFull`; prop `phase` > 0 = only from that boss phase on, see Phase system), prop `dir` (right/left/up/down; sprite drawn facing right, rotated). States
  idle → windup (`windup` s: shakes, gauge glows, frost puffs, cryoWindup) → fire (stream grows/leaves at
  `STREAM_SPEED` 1800 px/s for `burst` s, cut at the first solid tile = `reach` in netPack; cryoBlast) →
  idle. `mode` 'interval' (`interval`, `firstDelay`) or 'switch' (`activatable`: fires when its linked ON/OFF
  Activator changes, `trigger` any/on/off; linking it in the editor sets switch) — boss arenas: fires with
  the gates. Stream = hazard box `effect='freeze', time` → `pa:freeze(t)` (own-state index 30 `iceT`,
  `PF_ICE` 128, protocol v36): no control (FROZEN_INPUT), keeps its pose, slides/falls; each press of ANY button
  but the flashlight removes 0.22 s (jump, crouch, UP, left, right — `PlayerAdventure:mashPresses`, shared with the
  carnivorous plant; 0.5.98, was jump/crouch only); on break cryoFree + fx `ice_shatter` + 0.7 s invulnerability. Enemies in the
  stream: `Entity:freeze(t)` → common state 'frozen' (`canFreeze`: category Enemigos only; mortar no;
  bosses no unless they override; `freezeFloats` = stays in place, pufferfish), deadTimer = time LEFT,
  falls (flyers too), harmless (`Interactions.frozenCheck`: landing on it / GP → 'stomp' kills a stompable
  one, else 'shatter' = thaw), `thaw()` resumes the previous state with its timer. Look: `src/fx/IceEncase.lua`
  (9-slice `fx/ice_block.png` around the body + ice tint shader, blinks the last 0.6 s), used by the
  EntityTypes render wrapper, PlayerAdventure and OnlinePlayer. Art `assets/images/traps/cryo/` from
  `tools/art/world/make_cryo_sprites.py`; sounds `traps/cryo_*.wav` from `tools/sounds/cryo.py` (cryoFreeze is a
  SHARED sound). Particles cryo_puff/cryo_mist/cryo_blast/ice_freeze/ice_shatter. Harness `mechanics`
  (cryo_*). Drawn from PIECES (`tools/art/world/make_cryo_parts.py`, all 16x16 centred on the cell): body
  `cryo_body-Sheet` (always upright, 4 frames), cannon `cryo_cannon-Sheet` (drawn facing right, rotated to
  `dir`), feet `cryo_feet` (drawn facing down, rotated to the supporting side); `cryo-Sheet` = the classic
  assembly (editor icon). `Cryo:support()` (render only, needs `levelRef`: `wantsLevel`, also set by the
  editor) = the solid side holding it, never the firing side, preference floor → behind the cannon → sides →
  ceiling; nil = it HANGS: no feet, `cryo/chain.png` + `anchor.png` + `clamp.png` to the ceiling
  (`tools/art/world/make_cryo_chain.py`; two side chains when firing up). Harness `snowboss_look` (snow_cryo.png),
  `online_smoke LEVEL=tools/levelgen/arenas/congelador.json WATCH=gummy WANT=frozen WANTICE=1`,
  `editor_open PLAY=tools/levelgen/arenas/congelador.json`.
- **Powered by its Activator** (`mode = 'power'`, 2026-12-18, the user: "anyone would think pressing the switch turns
  it on and it cycles like the other Freezers"): with the linked signal ON it fires every `interval` s (the first 0.3 s
  after turning on), OFF it waits. `switch` (one shot per change) stays for boss arenas. `mechanics cryo_power`.
  Anything connected to an Activator can also show itself when switched (`reveal`: [showcase](../gameplay/showcase.md)).
- **It freezes water** (2026-12-18, for the world-6 rework, "the factory that freezes the sea"): prop `iceTime`
  (s, default 0 = no, so every Freezer placed before, the boss arenas included, behaves as tuned). While it fires,
  every cell the stream crosses — or the cell right UNDER it when firing sideways, so a Freezer on the bank shooting
  over the water works — that is a water SURFACE cell (tile water / waterlogged, no spikes, no water above) becomes
  thin ice that keeps its water (`Level:freezeWater(c, r, time)`, `src/world/level/LevelTiles.lua`). It is normal thin
  ice: it holds the player, cracks under weight and breaks. `Level:updateIceMelt` (from `Level:update`, SP / server)
  counts it down; in the last `Level.ICE_MELT_WARN` (1.2 s) it cracks by itself one stage at a time (`crackIce` with
  `from = 'melt'`: particles and shake, no sound, no noise) and then turns back into the EXACT water it was (`iceMelt`
  remembers the raw tile; it never joins `iceRegrow`). A new stream over it makes it whole and renews its time. Not
  frozen: flood water, a cell with a player / a solid body inside (`cellTaken`) or a freezable enemy (a swimming
  pufferfish), the cells of a boss's lake (`iceManaged`), a cell broken less than `Level.ICE_REFREEZE` (0.8 s) ago
  (under the stream it broke and froze again many times a second, with its sound each time: the user, 2026-12-18). Sideways, the stream is not cut by the ice it just made;
  firing down it stops on it like on any solid. Online it needs nothing new: the tiles travel as `set` / `crack` /
  `icebreak` events (the client mutes melt cracks by `ev.from`); no protocol change. Harness `mechanics cryo_hielo`,
  `online_smoke LEVEL=tools/tests/online_smoke/congelador_agua.json WATCH=cryo WANTTILES=thin_ice,thin_ice_3`.

## Door (Puerta, 2026-10-29)

The user (2026-10-29): *"En el Templo de los Pesos necesitamos añadir un nuevo objeto, puertas activables (temáticas).
¿Por qué? Porque actualmente solo con presionar 2 activadores ON/OFF es más que suficiente para pasar el nivel, lo cual
no es deseado; con 3 puertas una detrás de otra el jugador sí o sí tendrá que presionarlas todas para pasar."* (The old
exit was a column of 3 ON/OFF blocks, one per wing: any two adjacent blocks open left a 2-tall gap the player fits
through.)

- **What:** `mechanisms/door.lua`, "Puerta" (Mecanismos). A SOLID door of `width` × `height` tiles (default 1 × 3),
  placed on its BOTTOM-LEFT cell and growing up. `solidFull` + `isSolidBody` (the same body rules as boss walls and
  boxes): players, walking enemies (they turn round), pushed boxes and bombs stop at it. Each column is one LEAF 12 art
  px wide (2 px margin each side, the hitbox too): doors in adjacent cells read as separate doors one behind another.
- **What opens it (`source`):** `switch` (default) = its linked ON/OFF Activator(s) via the generic `links`
  (`activatable`, prop `id`); it "fires" when the signal CHANGES (`trigger`: `any` / `on` / `off`, like the Freezer).
  `boss` = the fight of its boss zone (`zone`, 0 = nearest: `BossZones.find`, now shared with the boss wall and the
  boss glass) ends won (`fight` → `cleared`).
  `toll` = the **Toll Mouth** (0.5.333, the user: it takes only "valuable" objects): anything with the `valuable` trait
  ([hand items](../gameplay/carry-and-push.md#hand-items-one-at-a-time-2026-12-21-the-user)) that touches it, carried or thrown, or
  the helmet on your head if your hands hold nothing valuable (`Door:takeToll`, `pa:payHelmet`). It chews (`CHEW_T` 0.9 s, sound
  `tollEat`) and opens. 3 × 3 draws the stone face (`door/toll-Sheet.png`, 4 frames of 48×48: waiting, blink, chewing, happy;
  `tools/art/world/make_toll_mouth.py`); another size draws the island's leaves. Online the first to pay opens it for all.
  Used in `caldera_roja`; tests `mechanics` `peaje`, `caldera_sala`.
- **States** (authoritative: SP and server): `closed` → `unlock` (`UNLOCK_T` 0.35 s: the latch, the leaf shakes 2 px)
  → `opening` (`openTime`, default 0.8 s) → `open`. `k` = 0..1 open; the solid box is the part still visible (`dir`
  `up` = it slides into the ceiling, `down` = into the floor; drawn clipped to its own rect with `Clip`). `stay`
  (default true) = never closes again. Without it: `closeAfter` > 0 closes it after N s; 0 (with `trigger` `any` and no `need`) = it FOLLOWS its
  source (`Door:follows`, 0.6.63): open while the signal differs from the one at the start, turning back even while unlocking or
  opening. Before, a change that came during those 1.15 s was lost, so a plate stepped on in passing left the door open for good,
  and inverted; with `trigger` `on` / `off`, every fire still toggles it.
  CLOSING never crushes: if the box it is about to cover holds a player, an enemy / boss or something that moves (a
  box, a bomb: `carryable` / `moves`), it holds still and finishes when they leave (`Door:occupied`); a fire while
  closing reopens it.
- **Sounds** (`tools/sounds/door.py`, `mechanics/door_*.wav`, ≈ −12 dBFS, not listened to): `doorClick` (the latch:
  played at the door AND at each linked Activator, so whoever hit a far switch hears that something opened),
  `doorOpen` (stone / wood grinding up, also when it starts closing, lower), `doorThud` (closed). Dust (`smoke`) at the
  moving edge, `shake_small` when it closes.
- **Islands** (`isleArt`): `assets/images/mechanisms/door/<isla>-Sheet.png`, 4 frames of 16×16 (single, top, middle,
  bottom) from `tools/art/world/make_doors.py` (preview `FlappyMonster_pruebas/puertas/vista_previa.png`): jungle =
  temple-brick slab with a carved green eye; meadow = planks with iron bands; coast = sea-green planks with a rope;
  fortress = an iron PORTCULLIS (see-through bars, spikes at the bottom); snow = an ice slab; cave = dark stone with
  a cyan crystal; volcano = basalt with a glowing rune. Simple flat colours (the user's sprite rule).
- **Network:** the open part in PIXELS (`k` × height, rounded as the box is) in its netPack, so the client's box is the
  server's to the pixel and the predicted player hits / passes exactly like the server's; `closed` is at rest (not
  sent). States travel as usual (`state`, `deadTimer`). **A new entity type: `Protocol.VERSION` + 1 is needed (not
  done with this change).**
- **Editor:** palette Mecanismos → Puerta; link it with the layer Bloques → **Conectar**: click the Activator, then pick
  «Puerta #id» in its panel (yellow dotted line Activator → door). The door's inspector says which Activators drive it
  (or none, in the warning colour) and how to link one; the overlay shows «Puerta #id» above it; a door with
  `source` = switch and no Activator is a warning in Avisos.
- **Solver:** `level_solve` treats closed doors as solid; `DOORS=1,3` / `DOORS=all` opens those ids (the solver does
  not press Activators).
- **Harness** `door_rules` (bloquea, su_activador, se_queda, tres, cerrar, baja, jefe, red, dibujo, templo); online
  `online_smoke LEVEL=tools/tests/online_smoke/puerta.json WATCH=door WANT=unlock,opening,open` (the bot flips a row of
  Activators with its head; the client sees the door open).

### The door that counts (2026-12-21)

Prop `need` = N (0 = off): the door carries one crystal per linked Activator, each Activator that is ON lights one
(bottom to top), and it opens when N are lit, in any order. Its Activators can be hit only ONCE: `Level.fixedSwitches`
(built at load from the links of every entity with `need`), `Level:hitTile` just bumps and returns `'held'`, so the
count and the ON blocks they light never go back. The count comes from the TILES (`Door:lit`), which already travel as
events: no new network state. With `reveal` the camera shows it once per Activator, not once per door
(`Showcase.revealPoints`). Art: `door/crystals-Sheet.png` (2 frames of 8×10, unlit / lit, `tools/art/world/make_door_crystals.py`);
the leaf uses the plain middle frame so only the crystals shine. Used by `cavernas_cristal` (all three since 0.5.331:
[progression-ideas](../design/progression-ideas.md) § 10). Harness `mechanics`: `geoda`.

### The Temple of Weights exit (2026-10-29)

`templo_de_los_pesos`: the 3 OFF blocks at column 93 (rows 27-29) and their `blockLinks` were removed; three doors
(height 3, rows 27-29) stand at columns 93, 94 and 95, one behind another, and column 95 got a 3-tile lintel of temple
brick (rows 24-26) so the third door also reaches the ceiling. `links`: the Scale wing's Activator (45,6) → door #1,
the Mouths wing's (80,4) → #2, the Tunnels wing's (98,20) → #3. Every other byte of the level is unchanged (minimal JSON
edit; the builder `tools/levelgen/levels_jungle_3.py` makes the same doors, never re-run on it). Solver:
`DOORS=all` → OK; `DOORS=1,2` / `1,3` / `2,3` / none → FALLA (the closest point is the closed door).

### The Beetles as the tool (0.5.323)

The three doors and Activators stay. Two wings are entered through a cracked wall only a Beetle breaks: the scale wing
(column 39, R0 → R1; the Hopper of R0 became a Beetle) and the tunnels wing (column 127, where three boxes were). Both
Beetles respawn in 6 s. The mouths wing is unchanged.

### Decisions and history

- 2026-10-29: first version (agent), for the Temple of Weights (the user's words above). Slide-into-the-ceiling chosen
  over swinging (a swinging leaf would need a different hitbox through the motion; sliding keeps "solid = what you
  see"). Closing waits instead of pushing out (nothing gets stuck, nothing is shoved through a wall). No user verdict
  yet on looks, sounds or feel.

## Freezing hole (`freezehole`, 0.5.328)

A hole in the ice (placed on its left cell, on the row of the water's surface; `width` cells to the right). A player who
DIVES through it (their centre goes from above the surface to below, inside its columns) arms it: after 1.5 s a crust
closes it and it is **ice for good** (the cells copy the solid tile beside it, or Ice). Coming UP through it does not
close it. It never traps anyone: it waits while someone is in its cells, and if it were the LAST open way out of its
water (a fill of the connected water cells finds no other cell with air above), it does not close and stays open.
Decided by whoever runs the level (single player, server); the new cells reach clients as `tile` events of kind `set`;
its state (`open` → `crust` → `sealed`) travels when sealed. (Not `frozen`: that name is the base's iced-enemy state.)
Sound `iceFreeze`, particles `ice_crack` / `ice_freeze`; no image of its own (what is left is the level's ice).
Built for Bajo el Hielo ([progression-ideas § 9](../design/progression-ideas.md)); the user played it and preferred the
level as it was, but asked to KEEP the mechanic for later (0.5.329): it is in no level now. Harness `mechanics`: `hielo_cierra`.

## Echo Bell (`echobell`, 0.5.324)

**Single player only** (`onSoloStart`; online it is not drawn and does nothing). Touch it and it LISTENS for `time` s
(prop, default 20): every 1/20 s it records where the player is, the pose, the facing and what they stand on, plus every
block they hit (head or ground pound: Activators, breakables; `level.echoEar`, called from PlayerCollision and
PlayerGroundPound). When the time runs out, or the player touches it again, it RINGS: **the player goes back to where they
touched it** (the camera cuts: `level.cameraCut`) and their **echo** (the monster, see-through, light blue, drawn as the
time-trial ghost) does everything again from there while the player plays on.
- **While it listens, an Activator the player hits only REMEMBERS the hit** (it bumps and chimes but does not switch:
  `Level:playerHitTile`); the echo presses it for real. (0.5.325, the user: pressed for real, the door was still open
  when they were sent back and they walked through without the echo.) Breakable blocks do break.
- The echo **weighs 1** (`level.echoes`, read by `systems/Weight`: it stands on what the player stood on, and rides it:
  its height is kept relative to that body's top), **hits the same blocks at the same moment** (`Level:hitTile`: an
  Activator changes again, a broken block stays broken) with their noise (the Gloomies go to it).
- It does not hurt, cannot be hurt, picks nothing up, touches no checkpoint or goal (golden rule 7).
- One echo at a time; a new recording replaces it. Dying while it listens cancels the recording.
- A countdown bar over the player while it listens; a light flash when it rings; in dark levels the bell and the echo
  give light (`lights()`).
- Art: `assets/images/mechanisms/echobell/bell-Sheet.png` (3 frames 16x20: still, swing left, swing right;
  `tools/art/world/make_echo_bell.py`); with no floor under it, hung from the ceiling (`hung-Sheet.png`, `rope.png`, `tools/art/world/make_belfry.py`, 0.6.75). Sounds `echoListen`, `echoRing` (`tools/sounds/props.py`; not listened to yet).
- The door's prop **`soloClose`** (s): in single player only, the door does not stay open and closes after that many
  seconds; online it behaves as set above. Made for the bell: the echo opens it while you wait.
- Used in the Templo del Eco ([progression-ideas § 7](../design/progression-ideas.md)). Harness `mechanics`: `eco`.
- **Inside a puzzle room it is a REHEARSAL (0.6.75):** when it rings, the room goes back to how it was at the touch, and the echo also stands on
  plates and lifts, pounds and pushes Crushers, and has a light-blue silhouette behind it: [puzzle rooms § The rehearsal](../gameplay/puzzle-rooms.md#the-rehearsal-0675). Outside a room nothing changes.

## Cracked wall in Adventure (`crackwall`, `breakBy = ram`, 0.5.323)

(`breakBy = blast`, the rotten trunk that only an explosion opens: [flappy-campaign](../gameplay/flappy-campaign.md#the-swamp-mud-and-gas-05338).)

The Flappy cracked wall ([flappy-campaign](../gameplay/flappy-campaign.md)) also works in Adventure (category Mecanismos).
Prop `breakBy`: `special` (Flappy: the special attack with `minCharge`) or `ram`: **only something charging into it breaks
it** (base rule `Entity:ramInto(level, dir, ahead, axis)`, `axis = 'y'` = up or down, called by the Beetle's charge and by the data `ram` behaviour: whatever
is just ahead and has `onRam(by)` hears it). Jumps, stomps, ground pounds, bombs and the special attack do nothing; the one
that charges goes on through. Solid like the door, `rows` tiles up from its cell and `cols` to the right (1 by default, 0.6.61).
Art: `assets/images/world/crackwall_temple.png`, and `crackwall_temple_h.png` when it is wider than tall
(16x48: top, middle repeated, bottom; `tools/art/world/make_crackwall_temple.py`). Online: intact = at rest (not sent);
broken travels as its state. Used in the Temple of Weights ([progression-ideas § 6](../design/progression-ideas.md)).
Also broken by the Crusher ([puzzle-rooms](../gameplay/puzzle-rooms.md)); harness `puzzle_rules`: `muro_*` (four sides, width).
Harness `mechanics`: `muro_embestida` (the rule), `templo_muros` (both walls of the temple, each broken by its Beetle).

## Crusher and reset button (0.6.61)

`crusher` ("Aplastador") and `roomreset` ("Botón de reinicio"), category Mecanismos: a cube pushed tile by tile and
launched by its Activator, and the post that puts its room back. Two with the same `twin` number in a room are
[twins](../gameplay/puzzle-rooms.md#the-twins-0673): move one and the other makes the mirrored move (0.6.73).
The [magnet](../gameplay/puzzle-rooms.md#the-magnets-0676) (`magnet`, 0.6.74; reworked in 0.6.76): on, it pulls every Crusher in line with its mouth; off, it lets go.
In a [gravity zone](../gameplay/gravity.md) it goes [where the stardust goes](../gameplay/puzzle-rooms.md#the-stardust-0677), up or down (0.6.77). Rules, states and how to build a level with them:
[puzzle-rooms](../gameplay/puzzle-rooms.md).

## Corner block (0.6.71)

`corner` ("Bloque esquina", Mecanismos): moved tile by tile like the Crusher, it turns the one that charges into one of its two mouths (prop `open`). Rules:
[puzzle-rooms](../gameplay/puzzle-rooms.md#the-corner-block-0671-the-users-idea). Generic parts added to the base: `base/CellBlock.lua` (a cube moved tile by
tile: extend it and override `canMove` for another one) and the cracked wall's `givesToRam()` (it will break if rammed from here).

## Trail Gummy, burrow, plate, pop block, arrow, retractable spikes (0.6.62)

`trailgummy`, `burrow`, `plate`, `popblock`, `turnarrow` (Mecanismos) and `popspikes` (traps): a Gummy that waits to be released
on the path the player prepared, and what the path is made of. All of them work outside a puzzle room too, except that nothing
puts them back. Rules: [puzzle-rooms](../gameplay/puzzle-rooms.md#the-trail-gummy-and-its-burrow). Generic parts added to the
base: `Entity:feetInLava`, the hook `onSwept(by)` (a charging body passes over it) and a type's `source` flag (its cell counts
as an Activator).

## Launcher block and grate (0.6.70)

`launcher` ("Bloque lanzador"): a solid block that throws whoever stands on it about 10 tiles up each time its Activator changes. `grate` ("Reja de
paso"): bars that stop only the player. Rules: [puzzle-rooms](../gameplay/puzzle-rooms.md#the-objects-of-the-path).

## Scale, Blizzard and Geyser (0.5.68)

Built on the generic systems of [carry-and-push](../gameplay/carry-and-push.md) (body parts, moving bodies, the air).
Designs and the user's verdicts: [new-props-plan](new-props-plan.md).

- **Scale** (`mechanisms/scale.lua`, "Balanza"): placed on the PULLEY cell; two pans (one-way moving body parts:
  the plank is rows 2-7 of the 48x8 pan art — the hitbox starts there, or things floated 8 px, the user) hang `drop`
  tiles below, `span` tiles apart. The heavier side goes down `travel` tiles, equal weights level out. Weight counts
  everything STACKED on a pan (a box with something on top weighs both: the user): players standing on it or on
  something of the stack (+ what they carry), entities resting on it or on the stack (`weight`: players 1, big box
  2, small box 1, Seed 0.5, enemies 1; flyers weigh nothing). The pan moves what is stacked on it; players ride it
  (`standBody`). A ground pound on a pan slams it down and LAUNCHES everything on the other pan (`power`).
  IMPACTS (0.5.76, the user: "for anything that moves on a scale"): whatever LANDS HARD on a pan (falling ≥ `IMPACT_VY`
  750 px/s — about 3 tiles —: a big box from high up, something thrown, a stack) slams it down and fires the other pan
  like a ground pound, with power `Scale.impactPower(weightIn, vy, weightOther)` = weight × speed ÷ 2200 ÷ √(weight on
  the other pan), capped at 1.6; under 0.6 it only tips the scale as before (a player's own pound is `onPound`).
  Art per island: `mechanisms/scale/<isla>-pan.png`, `-rope.png`, `-pulley-Sheet.png` and (0.5.87, the user: the rope
  bent in mid-air with nothing holding it) `-corner-Sheet.png`, a small pulley with its fork at each bend, inside the
  corner, turning with the big one; the rope wraps it over the top and the outer side (`tools/art/world/make_scale_box.py
  --corner`; the jungle's from `make_jungle_skins.py`). Every pulley (the big one and the corner ones) HANGS by a rope
  from the first block above it — or the top of the level — (the user: they floated); looked up once per scale
  (`ceilingAbove`), render only.
  BOSSES (0.5.76): a boss weighs nothing, except one with `ridesScale`, which weighs its `weight` (0.5.84, the user: the
  Giant Rhino Beetle standing on a pan did not lower it; it weighs 3) and is moved by the pan only as a rider. Pans are
  one-way bodies: bosses moving with `Snow:move` (as entities already did) pass through them SIDEWAYS — the beetle's
  charge took a pan for a wall. One with `ridesScale` standing on a pan RIDES it, a pound / impact on the
  other pan calls its `onScaleLaunch(vy, scale)`, and a boss landing hard calls `Scale.slamUnder(level, boss, power)`
  (fires the other pan, players included, and tells it whom: `onScaleCatapult`). `Scale:catapult(pan, except, power,
  by)` is the one launch for all of them.
  JUMPING JUST BEFORE (0.5.79, the user: you dodged the Rhino Beetle's double edge and other mechanics by jumping a
  moment before the pan fired — the one-way pan then went through you): the catapult also fires players IN THE AIR up
  to `JUMP_GRACE` 1.5 tiles above the plank; a RISING pan never goes through a player who was above it
  (`Scale:sweepPlayers`: their feet go onto the plank and they rise with it); while the pan is firing, whoever lands
  on it or is picked up by it is fired too, with the same power (a boss's slam included) and the boss is told
  (`onScaleCatapult`); someone already flying up faster is left alone. Harness `mechanics balanza_salto`. Pans STOP when they would hit a block, a
  platform or a box not in their stack (0.5.69, the user: they went through the floor; `Scale:panBlocked`); enemies
  pass through them. Pans are NOT drop-through (the user: boxes must be placed on them carefully with crouch + UP;
  a pan does not rise if that would push a box on it into a player above). Sounds v2 (the user: "more mechanical,
  chain / rope / wood"): rope creak, chain clinks and a wood knock. Net: the offset `d` in its netPack. Harness
  `mechanics` `balanza`, `balanza_tope`. INTO THE CEILING (2026-10-30): whatever the catapult fires is marked; smashing
  hard into something above stuns an entity and hurts a player ([carry-and-push](../gameplay/carry-and-push.md#hard-launches-into-a-ceiling-hardlaunch)).
- **Snowy branch, log chute, saw, resin** (Flappy only, 0.6.32): [flappy-campaign](../gameplay/flappy-campaign.md#the-taiga-branches-resin-and-the-sawmill-0632). The first two extend
- **Ice spike, frost jet, searchlight, blind blizzard** (Flappy only, 0.6.41): [flappy-campaign](../gameplay/flappy-campaign.md#the-tundra-ice-blizzard-and-searchlights-0641). The first two extend
  `base/Spurt.lua` (something that comes out of a pillar on its own clock, with a warning); the blizzard (`whiteout`) extends the sandstorm.
  `base/Dropper.lua` (something that lets a load fall, with a warning).
- **Swell, leaping fish, waterspout, gunboat and its cannonball, quarry** (Flappy only, 0.6.44): [flappy-campaign](../gameplay/flappy-campaign.md#the-ocean-tides-waterspouts-and-the-fleet-0644). Two hooks move the sea:
  `seaLift(x)` (px that it rises there) and `drySea(x)` (no sea there), read by `src/world/systems/FlightMud.lua`. Fish and waterspout extend `base/Spurt.lua`.
- **Sandstorm, sandfall, mirage** (Flappy only, 0.6.24): [flappy-campaign](../gameplay/flappy-campaign.md#the-desert-storm-sandfalls-and-mirages-0624). The storm extends the Blizzard
  (`GUST` = its own streaks, `pushDir()`).
- **Blizzard** (`mechanisms/blizzard.lua`, "Ventisca"): an AREA (entity cell = top-left corner, `corner` = bottom-right).
  Calm for a random `gapMin..gapMax` s, then a `warn` s warning (three blinking arrows at the screen edge the wind
  comes from + `windWarn`), then `blowMin..blowMax` s of wind (`windGust`, streaks of the island) in one of the allowed
  directions (`dir_right/left/up/down`) that pushes everything with physics (`pushAt`). Its sounds come from the point
  of the area nearest to the player (an area can be a whole tower). Net: direction and gust length in its netPack.
- **Geyser** (`mechanisms/geyser.lua`, "Géiser"): placed on the cell above the floor (the vent fills its lower half).
  Idle `interval` s → `warn` s bubbling (`geyserRumble`) → `erupt` s column up to `height` tiles (cut at the first
  block) that lifts everything with physics (`pushAt`, no damage; since 0.5.69 SHARP — 1050 px/s reached almost at once —
  with a triple crest, spray and steam: the user found it slow; it fades out over the last 0.9 s — the column lowers
  and pushes less — instead of vanishing; spray, splashes and steam with per-particle randomness, `hash`; since 0.5.71 the jet is a REAL COLUMN (the user: the 0.5.70 version was "patched": for an instant the water shot to
  full height through what was on top, and a box falling back on it made it grow again): its top `jetY` is a
  simulated STATE that rises at `RISE` px/s towards its height of the moment and never passes through anything — it
  stops at the underside of the first thing in the column (players, enemies, boxes, bombs, seeds: anything with
  physics) and pushes only THAT, ÷ its total weight with its stack (systems/Weight); things above rise because they
  ride it. If the load comes down (the jet fades), the jet shortens with it — it never grows back by touching it.
  Gentler (`LIFT` 780, `SHARP` 3: things no longer get launched) and 1.5 tiles before its top it brakes what it
  carries, so the load arrives slowly and stays held. Drawn water = push area = `jetY`. `jetY` and the weight factor
  travel in its netPack (the client draws and predicts its player with them). Capture: `SHOT_GEYSER=1 run.sh
  mechanics` (a big box on a Geyser, a frame every 0.25 s)) → idle. Meadow / coast water, fortress steam, cave
  glowing steam (gives light), volcano smoke (only pushes, the user). Snow: the column FREEZES into an ice pillar whose
  top is a one-way platform for `freeze` s (cracks the last second) and then shatters.

## Iceberg (Frozen Coast, 2026-10-29)

`mechanisms/iceberg.lua`, "Iceberg" (Mecanismos): a floating floe of `width` × `height` tiles that rides the water
surface (tile water, floods, the tide), sinks a little under weight and goes under past its `capacity`, and only moves
sideways when pushed or blown. Everything about it (the Box class it extends, floating, weight, push, air, network,
art) is in [carry-and-push](../gameplay/carry-and-push.md#the-iceberg-floating-ice); the tide and the freezing water
it is meant for are in [water-and-floods](../gameplay/water-and-floods.md). Harness `iceberg_rules`.

## Avalanche and Cable car (Frozen Mountains, 2026-10-29)

Approved by the user in [frozen-islands-design](../design/archive/frozen-islands-design.md) §A 4-5 (design: "the snow chute" and "a
generic moving platform on a cable"). Both generic: any island can use them. Harnesses `avalanche_rules` and
`cablecar_rules`; online: `online_smoke LEVEL=tools/tests/avalanche_rules/montana.json WATCH=avalanche|cablecar`.

### Net-launcher (`traps/netlauncher.lua`, Flappy campaign only)
Ground turret of the Evil Monster: glows 0.6 s, then fires a straight net upward (`netshot.launch` vertical mode) every 3.5 s (`trapPace`); `diesToSpecial` lets the special blast destroy it. Full description: [flappy-campaign](../gameplay/flappy-campaign.md#evil-monster-machines-plan-5b).

### Swamp-Sucker spit (`traps/swampspit.lua`, Flappy campaign only)
Reserve minion of the Swamp-Sucker, spat from its nozzle while it blows: a mud blob (arc; −1 and `pa.heavyT`) or a log (straight; −1; the burst breaks
it and stops). Splats on pillars, solids, the mud and the zone's sides. Same section of the boss page: [swampsucker](../bosses/swampsucker.md). The
generic PULL (`src/world/systems/Pull.lua`, an entity's `pullAt`) is described there and in [player § Flight](../gameplay/player.md#flight-flappy-levels).

### Sand-Blaster ball (`traps/sandshot.lua`, Flappy campaign only)
Reserve minion of the [Sand-Blaster](../bosses/sandblaster.md): extends `swampspit`; flies straight (460 px/s, slightly aimed), −1, the burst breaks it, columns and the
zone's sides stop it. The same boss throws false `glowbomb`s (`fake`): they tremble, cannot be returned and dissolve without damage.

### Tossed log (`traps/loglob.lua`, Flappy campaign only)
Reserve minion of the [Pine-Chopper](../bosses/pinechopper.md): a `base/Dropper.lua` that is thrown up out of the screen (`toss`), marks its column on the snow for 0.8 s and falls
once: −1, the umbrella sheds it, the burst breaks it.
The [Ice-Breaker](../bosses/icebreaker.md) has its own version, `snowlob`: another look (`look()`, `MARK`) and it freezes instead of hurting. The [Contraption](../bosses/armatoste.md) throws `loglob`s and `junklob`: pieces of its own machine (same rules, another look). Its flak shell (`flakshell`, 0.6.84) is a cannonball that goes to a marked place and bursts there into 6 short-lived balls; broken before, it does not burst.

### Exit gate (`mechanisms/exitgate.lua`, Flappy campaign only)
Closes the far end of a cage's route; opens only from inside. Rule, reason and tests: [flappy-campaign](../gameplay/flappy-campaign.md#exit-gates-0645).

### Avalanche (`traps/avalanche.lua`, "Alud", Trampas)

- A SNOW CHUTE: a band of `width` columns from the entity cell to the right, up to `length` tiles down. Placed on the
  TOP-LEFT cell of the chute, right under the ledge its CORNICE hangs from.
- A CLOCK (pure function of its own `clock`, so staggered chutes stay in step): calm until `delay` s, then every
  `period` s (raised to fit warn + pour + drain if too short): `warn` s WARNING (`avalancheRumble` once, flakes falling
  from the cornice, the cornice shaking with cracks) → `pour` s TORRENT (`avalanchePour` every 2.6 s — so once in a normal 2.5 s pour; both sounds at gain 0.6 / 0.45 and 0.7× range since 0.5.184, the user: "too many and too loud" —, `avalanche_dust`
  particles at the top and where the front lands) → `drain` (the tail falls off at the same 900 px/s) → calm, the
  cornice grows back. A line of chutes with `delay` 1, 2, 3 is a staggered line.
- THE SNOW AGAINST THE LEVEL: in each column the stream stops at the first block or one-way platform
  (`Avalanche:measure`, tile hitbox top; re-measured every step / every client frame, so a broken block opens the
  column). Under a ledge you are covered; on top of it, you are in the stream.
- WHAT IT DOES (base rules only): `pushAt` pushes DOWN at 650 px/s × `power` (systems/Push: players, enemies, boxes,
  bombs… fall faster; jumping up through it is hard); with `damage` (default) its stream segments are hazard boxes with
  `effect = 'hurt'` (1 HP + the usual invulnerability) and `onHurtPlayer` recoils the player sideways towards the
  nearer edge of the chute (`PlayerAdventure:recoil`).
- Bots: `windArea()` = the band down to its lowest column while warning, pouring or draining — the bonus bot stays
  out of it and, if it covers its whole zone, waits at the side ([bonus and bot](../story/bonus-and-bot.md#the-avalanche-over-the-zone-2026-10-29-la_cima)).
- Sounds come from the point of the band nearest the closest player (`Sound.playAt`): a chute can be tall. Its `x, y`
  is the middle of the band (≤ 30 tiles long: within `Protocol.NEAR_Y` of any point of it, so the snapshot filter
  needs nothing special).
- Network: only the usual `state` + `deadTimer` (no netPack); at rest (`idle`) it is not sent. The client measures the
  columns itself (`wantsLevel`) and predicts the push with the same `pushAt`.
- Art `assets/images/traps/avalanche/` (cornice, stream, side fringe, head, splash, flakes), snow only;
  `tools/art/world/make_avalanche_cablecar.py`. Editor overlay: the band.

### Cable car (`mechanisms/cablecar.lua`, "Teleférico", Mecanismos)

- A platform hanging from a CABLE between 2+ points: the entity cell is the first point, `path` (`points` prop: the
  editor's numbered draggable boxes, "Añadir punto" / "Quitar el último") the others; each point is its cell centre.
  `mode` = `pingpong` (back and forth) or `loop` (closed: from the last point back to the first; needs 3+ points).
  `speed` tiles/s. `cabins` (1-6) spread along the cable on one drive (`u`): on a ping-pong cable two cabins cross
  in the middle. `stops` s = every cabin waits at an end (loop: at the first point; one drive, so all wait).
  `onWeight` = moves only while something stands on a cabin (`Weight.stack`); without weight, after 1 s, it goes BACK
  to the start (`back`, default on: a cabin stranded mid-way cannot soft-lock a level; off = it stays).
- Each cabin's deck is a one-way MOVING body part (`moves`, rows 22-27 of the 48x28 cabin art, 100 px under the
  cable — so it sits 4 px below a station floor two rows under the cable point: the player walks off onto the station
  thanks to the low step rule, [player](../gameplay/player.md#low-steps-step-up)): players ride it with `standBody` /
  `rideBody` (corners and the turnaround included), entities resting on it
  are moved by the cable car (`carryRiders`, a block ahead stops them sideways), except those that follow a moving body
  by themselves (`ridesMoving`: the Box).
- SUPPORTS (render only, measured once): every point has a pulley held by a lattice TOWER down to the ground below
  (within 14 tiles), else by a ROD up to the ceiling, else by a tower down to the far ground / the level bottom — never
  floating (the user, about the Scale's pulleys). Trolleys are drawn rotated with their segment, cabins hang upright.
- Network: `u` × 4 in its netPack (interpolated the short way round when it wraps); at rest only when idle at `u = 0`.
  `netBounds()` = the box of the whole cable: the server sends it to whoever is near ANY part of it (a generic hook in
  the snapshot filter, [netcode](../architecture/netcode.md)). Sounds `cablecarMove` (while moving) and `cablecarStop`
  (arrives / leaves an end, starts with weight), from the cabin nearest a player.
- Bot: `navPoses()` / `navPose(u)` (up to 12 poses along the cycle) like the Scale. The bonus `la_cima` has one (its
  nav graph holds 21 cabin nodes), but in the `bot_nav` runs the bot climbs on foot: riding it is NOT yet verified.
- Art per island (`isleArt`; `assets/images/mechanisms/cablecar/<isla>-cabin|trolley-Sheet|cable|pulley-Sheet|tower|
  towertop|towerfoot|hanger|clamp.png`): neutral metal and wood, each island its paint; the snow one has snow on top.
  `tools/art/world/make_avalanche_cablecar.py`.

### Decisions and history

- 2026-10-29: first version (agent). The cable has no sag (straight segments) and towers sit under every point, so a
  cabin passes IN FRONT of a tower (side view). No user verdict yet on looks, sounds or feel.

## Void (Vacío, 0.5.299)

`mechanisms/void.lua`, "Vacío" (Mecanismos; the user, after the first boss balance test — [boss-balance-2026-12](../design/boss-balance-2026-12.md)):
an AREA like the gravity zone (the entity's cell is the top-left corner, `corner` the bottom-right). A player whose
centre enters it dies at once — falling off the map — on every difficulty, through invulnerability, shield and helmet
(`pa:die(nil, true, DamageSource 'fall')`). Invisible in play (the level draws the pit), a dark box in the editor.
Level data: simulated by whoever runs the level (single player, server), never sent; the death reaches clients with
the player's state. Use it for pits that must be final and to keep players inside the map. First use: under the
breakable floor of the Evil Ship's arena (`fortaleza_malvada`), where the player could stand in the spikes and climb
back.
**Entities too (0.5.327, the user):** an entity whose centre enters it hears `onVoid(level)` (base in `Entity`): an enemy
BURSTS (as in lava), what breaks and comes back (boxes: `breakApart`) breaks, the seed goes back to its spot, bosses and
the rest (mechanisms, still items) are left alone. Harness `mechanics`: `vacio_entidades`.

## Rhythm objects of Starway (0.5.224)

Four types (the fourth, the orbiting stars, 0.5.230) that act on the MUSIC's beat, for the level Starway / Vía Estelar (design and the user's pick:
[starway-rhythm-objects](../design/starway-rhythm-objects.md)). Their state is a pure FUNCTION of the level's beat clock
(`src/world/systems/BeatClock.lua`, `BeatClock.beats(level)` = beats since the music started, `BeatClock.offBeat(level)`
= music seconds to the nearest beat), so single player, the server and the online client compute the same thing and
nothing travels but the clock's `bt` (`netAtRest` always). Their type definitions carry `beat = true`: a level with
any of them gets a beat clock even without Beep Blocks. Art: `tools/art/world/make_starway_objects.py --apply` (anim
sets `mechanisms/metronome`, `traps/clapspikes`, `mechanisms/beatspring`; the orbiting stars: `tools/art/world/make_starway_orbit.py
--apply`, `traps/orbitstars`). Harness `mechanics` cases `ritmo` and `ritmo_dirs` (0.5.230: ceiling / wall claps, orbits).
- **Metronome platform** (`mechanisms/metronome`, "Plataforma metrónomo", Mecanismos): a lavender crystal slab 2 tiles
  wide and half a tile tall, at the TOP of its cell. It steps ONE tile per beat, in a snap (`SNAP` = 0.16 of the beat,
  smoothstep), `steps` tiles (default 4) toward `dir` (right / left / up / down) and back: 4 + 4 = one phrase. Its gold
  lamp is lit for the first 0.3 of each beat. A moving body (`bodyParts`, `moves`): players ride it with `standBody`;
  `oneway` (default) = solid only from above. Entities on it are NOT carried (yet).
- **Clap spikes** (`traps/clapspikes`, "Pinchos de palmas", Trampas): a one-tile PLATE, solid like a block, with two of
  the game's own spikes (`SpikeSkins`, the level's spike look) that come OUT on beats 2 and 4 of every bar (with the
  snare) and hide on 1 and 3; `offset` = 1 swaps that (1 and 3). From half a beat before they come out the plate's
  stripe lights pink (the warning, `glint`). Out, they hurt exactly like tile spikes (`Level._spikeHitbox`, part
  `spike`); hidden, the tips still show (8 px). The user asked for spikes "like the rest of the game" (2026-11-14).
  `dir` (0.5.230, the user: "the ceiling and wall version"): `up` (floor, default), `down` (ceiling), `left` / `right`
  (a wall): the two spikes come out of that face (`C:spikeCell`, the tile spikes' hitbox and drawing for that direction)
  and the plate is drawn turned so its stripe faces them.
- **Orbiting stars** (`traps/orbitstars`, "Estrellas en órbita", Trampas, 0.5.230; proposal #9): `count` (1-4) spiked
  steel stars orbit a crystal hub at `radius` tiles; by default one turn per PHRASE (`beatsPerTurn` 8; 0.5.232 — it was
  one per bar, 4: "incredibly hard, a martyrdom", the user) in SNAPS — an eighth of a turn at the start of each beat
  (`SNAP` 0.22 of the beat, smoothstep), still the rest — so they always sit on the same points (`motion = 'smooth'`: they turn without stopping). `dir` cw / ccw, `phase` (beats) to
  offset neighbours. Each star hurts with a 36 px box (part `hazard`); the hub is not solid and its lamp lights on the
  beat; dots mark the orbit. `netBounds` covers the whole orbit. The solver treats them like the clap spikes. 0.5.231: they did NOT hurt in the
  game (the user) — the type said `isGhost` and had an empty `interact`, so `Interactions.check` skipped it before the
  hazard boxes (the first test only checked the boxes); now the hub is `isBodyDisabled` and `ritmo_dirs` checks real
  contact (a star hurts, the hub does not, the ceiling claps hurt).
- **On-beat star spring** (`mechanisms/beatspring`, "Trampolín de compás", Mecanismos): a CLASS OF THE TRAMPOLINE
  (`trampoline.lua` exports `defs.Base`), facing up: landing on it within `window` (0.15 s of music) of a BEEP BLOCK
  SWITCH (beat 1 of a phrase, `BeatClock.offSwitch`; the user, 2026-11-14 — first it was any beat) launches `high`
  (×2.1 the jump, ~7 tiles) with the crystal clink (`beepSwitch`) and a burst; otherwise `low` (×1.1, ~2 tiles). A
  ring appears with the first warning beep and closes with each (beats 6, 7, 8: rings 1-3; ring 4 inside the window). `interact` stays side-effect free: the client predicts it with its
  own clock. Launching, the star SQUASHES onto its spring with the base fixed on the floor (2026-11-17, the user: the base
  used to jump up 2 art px because `squash.png` sat two rows higher than `idle.png`; fixed in
  `tools/art/world/make_starway_objects.py` `STAR_SQUASH`), so its face does not rise either: `B.padTop` (the base
  trampoline's `PAD_TOP`, overridable per class) = 7 / 7.
