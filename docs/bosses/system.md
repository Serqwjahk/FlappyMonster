# The boss system (zones, intros, phases, walls, pairs)

A boss is an entity derived from `src/world/entities/base/Boss.lua` placed inside a **boss zone**. The zone walls
players in, runs the intro, starts and ends the fight, moves the camera and the respawn point, and owns the music.
Recipe for a new boss: [how-to-add-a-boss](how-to-add-a-boss.md).
Two new bosses replaced Mega Crabby and Mega Gloomy, now secret bosses: [new-bosses-plan](new-bosses-plan.md). Saved for
later, NOT built: [future-secret-bosses](future-secret-bosses.md). The four crabs as an event boss rush with adaptive music: [crab-mashup](crab-mashup.md).

| Boss | Type id | Doc | Story level | Shard |
|---|---|---|---|---|
| Gummy King (Rey Gummy) | `megagummy` | [megagummy](megagummy.md) | `reino_gummy` | 1 |
| Giant Pufferfish (Pez Globo Gigante) | `giantpuffer` | [giantpuffer](giantpuffer.md) | `cala_resaca` | 2 |
| Mega Crabby (SECRET, drops the Shell Crown) | `megacrabby` | [megacrabby](megacrabby.md) | `guarida_cangrejo_rey` (secret exit of `arrecife_globo`) | — |
| Evil Ship (Nave Malvada) | `miniboss1` | [miniboss1](miniboss1.md) | `fortaleza_malvada` | 3 |
| Snowball Boss (Gran Bola de Nieve) + Verity | `snowboss` | [snowboss](snowboss.md) | `lago_helado` (mid-island) | 4 |
| Icy Mega Crabby | `megacrabby_ice` | [megacrabby-ice](megacrabby-ice.md) | `glaciar_cangrejo` | 5 |
| Giant Hopper (Saltarín Gigante) | `gianthopper` | [gianthopper](gianthopper.md) | `gruta_del_farol` | 6 |
| Mega Gloomy Crabby (SECRET, drops the Gloomy Amulet) | `megagloomy` | [megagloomy](megagloomy.md) | `gruta_lugubre` (secret exit of `templo_del_eco`) | — |
| Giant Rhino Beetle (Escarabajo Rinoceronte Gigante; the jungle, world 3) | `giantbeetle` | [giantbeetle](giantbeetle.md) | `templo_escarabajo` | 8 (third in story order: `assets/story/shards.json`) |
| The Mirror | `mirror` | [mirror](mirror.md) | `ruta_del_espejo` | 7 |
| Mirror chase (not a fight) | `mirrorchase` | [mirror-chase](mirror-chase.md) | `huida_del_espejo` | — |
| The Monster (El Monstruo; the Mirror fight in reverse, inside its mind: the player is the Mirror; Free Play, single player) | `mirror_hero` | [mirror_hero](mirror_hero.md) | `mente_espejo_jefe` (after `mente_espejo`) | — |
| Triple Strike Scorpion (Escorpión Triple Aguijón, SECRET, drops the Obsidian Clasp) | `giantscorpion` | [giantscorpion](giantscorpion.md) | `nido_del_escorpion` (secret exit of `caldera_roja`) | — |
| Carnivorous Queen (Reina Carnívora, SECRET, drops the Dewdrop Flower) | `carnqueen` | [carnqueen](carnqueen.md) | `jardin_de_la_reina` (secret exit of `templo_de_los_pesos`) | — |
| Tifón / Typhoon, the Supreme Gust (Soplón Supremo, SECRET, drops the Brass Weather Vane) | `tifon` | [tifon](tifon.md) | `tejados_del_tifon` (secret exit of `taller_trampas`) | — |
| The Groove (El Groove, SECRET, after the game; fights to its music) | `groovecrab` | [groovecrab](groovecrab.md) | `isla_del_groove` (secret map node) | — |
| Net-Copter (Redcóptero; Flappy campaign, zone 1 — the Evil Monster flees, it comes back) | `netcopter` | [netcopter](netcopter.md) | `valle_redcoptero` (Plan 5, task 5) | — |
| Swamp-Sucker (Chupaciénagas; Flappy campaign, zone 2 — the Evil Monster flees, it comes back) | `swampsucker` | [swampsucker](swampsucker.md) | `pantano_chupacienagas` (Plan 6) | — |
| Sand-Blaster (Sopladunas; Flappy campaign, zone 3 — the Evil Monster flees, it comes back) | `sandblaster` | [sandblaster](sandblaster.md) | `desierto_sopladunas` (Plan 7) | — |
| Pine-Chopper (Talapinos; Flappy campaign, zone 4 — the Evil Monster flees, it comes back) | `pinechopper` | [pinechopper](pinechopper.md) | `taiga_talapinos` (Plan 8) | — |
| Ice-Breaker (Rompehielos; Flappy campaign, zone 5 — the Evil Monster flees, it comes back) | `icebreaker` | [icebreaker](icebreaker.md) | `tundra_rompehielos` | — |
| The Contraption (El Armatoste; Flappy campaign, zone 6, its last boss — the Evil Monster falls into the quarry) | `armatoste` | [armatoste](armatoste.md) | `oceano_armatoste` | — |
| The Orrery (El Planetario; the Star Island, world 8; fights to the beat clock) | `orrery` | [orrery](orrery.md) | `santuario_del_compas` | — |
| Metronome Golem (Gólem Metrónomo; replaced by the Orrery in 0.5.305, unused) | `metrogolem` | [metrogolem](metrogolem.md) | — | — |
| Crab Mega Mashup (EVENT: the four crabs in turns, adaptive music; Free Play) | `crabmashup` (director) | [crab-mashup](crab-mashup.md) | `mashup_cangrejos` | — |

**Files:** `src/world/systems/BossZones.lua` (zones + the fight controller), `src/world/entities/base/Boss.lua`
(health, hits, i-frames, stun rule, generic intro and death, ally turns, `strike`), `src/ui/BossHud.lua` (bars,
intro cinema bars, "RUN!"), `src/fx/BossFx.lua` (stars, anger symbols, target mark),
`src/world/systems/PhaseBlocks.lua`, `src/world/systems/XtraBosses.lua` (two allied bosses per arena: `bossExtra`, which no difficulty sets since 0.5.24),
`types/mechanisms/bosswall.lua`, `bossglass.lua`, `phaseblock.lua`.

**Level data:** `bossZones: [{id, col, row, w, h, music}]`; the boss, its walls and its glass are entities with a
`zone` prop (0 = nearest). **Network:** snapshot `bz` = per zone `{stateCode, arrived, needed, phase}`.

**Design rules shared by all bosses:** every fight starts DIFFERENTLY (0.5.66, the user: "they always open with the
same attack and the same move"): `Boss:startFight` calls the type's `rollStart(r)`, which randomizes its attack timers
/ cycle start / route start / facing — and the client and single player now seed Lua's `math.random` (`game.lua`; LÖVE
only seeds `love.math`, so every launch repeated the same "random" choices; the server always seeded it). Harness
`difficulty_rules` (`azar`). Every attack is telegraphed; one clear vulnerable window (stomp 1, ground
pound 2, ONE HIT PER KNOCKOUT, enforced by `Boss:damage` for the `OPENINGS` states: `inv` covers the rest of the window, harness `giantscorpion_rules` `un_golpe` checks every boss); outside it, landing on the boss bounces you off sideways; damage to players goes
through `Boss.withPlayer` / `Boss.strike`; everything drawn derives from `state + deadTimer + x, y + netPackExtra`.
Online, Adventure levels with bosses are Race-only, and Flappy boss stages are played in mode `flight`, both as **Co-op** (variant `boss`): one
boss for everybody, more life per player, and everyone who reaches the goal wins.

**Harnesses:** `boss_sim`, `boss_intro`, `boss_frames`, `sp_boss` (`DIFF=xtra`, `MOBILE=1`, `RETRY=level`),
`online_boss`, plus one `<boss>_rules` per boss; test arenas in `tools/levelgen/arenas/`.

## Zones, the fight controller and the intro

Files: `src/world/systems/BossZones.lua` (zones + fight controller),
`src/world/entities/base/Boss.lua` (base class), `src/world/entities/types/bosses/mirror.lua`
(MirrorEnemy), `src/ui/BossHud.lua` (segmented HP bars, banners).

- **Zone** (`level.bossZones`, JSON `bossZones:[{id,col,row,w,h,music}]`):
  states `idle → waiting → fight → cleared`. While not cleared, any player whose
  center is inside is walled in (`Level:arenaAt` → clamp in
  `PlayerAdventure:moveAndCollide`; also clamps the boss body). The fight starts
  when ALL `level.players` are inside; bosses get `startFight(nPlayers)`;
  respawn points move into the zone. Camera: `BossZones.cameraTarget` via
  `cameraZone` — during a fight it also stays fixed for players BELOW the zone
  (fell through a broken floor: walls no longer hold them, camera must not follow). A CLEARED zone that had a
  fight (`z.fought`, also set by `netApply`) keeps the camera while the player is inside it (so the boss is seen
  fleeing); leaving and re-entering is free. `BossZones.cameraEase` softens the switch between zone view and
  following the player (CAM_LERP × 0.2 → 1 over `CAM_EASE` 1.2 s; both states use it).
  **Boss intro**: if a boss has `hasIntro()`, the zone goes `waiting → intro → fight`
  (state code 5, appended: codes are network ids). During 'intro' players inside are
  FROZEN (`Level:frozenAt` → `PlayerAdventure:update` feeds an all-false Input and
  zeroes vx; gravity still acts, except for a FLIGHT player (Flappy levels, no floor): `PlayerFlight` hovers it at the height it was frozen at with small automatic flaps, no fall, no damage — `netcopter_rules intro_planea`; identical SP/server/prediction since the zone state
  is in snapshots) and `BossZones.music` returns `BossZones.SILENCE` (states call
  `Sound.stopMusic()`). The boss runs `startIntro(level, players, z)` and the fight
  starts when every boss says `introDone()`. Event `boss_intro`. Harness `boss_intro`
  (any boss: `LEVEL=`). GENERIC intro in `Boss.lua`: a boss with `introLength` (s or
  function) gets states 'intro' → 'ready' (not active, not solid) and hooks
  `onIntroStart(level, players)`, `updateIntro(dt, level, t)`, optional `introFocus()`;
  everything drawn must derive from state + deadTimer + x,y (net). During 'intro' the
  camera centres on the boss (`cameraTarget` → `introFocus()` or its editor spot) and
  `BossHud.drawCinema(level)` draws letterbox bars (under the HUD) with the boss name
  typed in; the WHOLE HUD (score/time, lives, HP bars, pause, ping, mode panel, touch
  controls) fades out and back with the bars (`BossHud.fadeHud(fn)` renders a HUD piece via a
  canvas at `BossHud.hudAlpha()`; `TouchControls.draw(nil, nil, fade)`). MiniBoss1: descends from above the view braking + spike threat (3.4 s;
  without a zone the old 'intro_fight' descent). Mirror: jumps up from below the screen
  through the floor (`introPlan()` = pure function of zone + home, used by client for the
  laugh timing), lands, laughs (`laughTime()`). The Mega keeps its own states.
  Music: zone field `music` = any catalog track with `"boss": true` (options built
  from `Music.bossList` + 'level'; default 'boss'; editor: zone inspector). Prefer
  OGG for music (the updater ships it to every player).
  `BossZones.music(level)` → `Sound.setLevelMusic(track)` (so every
  `Sound.playMusic('level')` call plays the boss track during the fight).

- **Controller** (`BossZones.newController(level, entities)`) runs in
  AdventureState and on the server; returns events `boss_start`/`boss_clear`.
  Calls `boss:onPlayerDeath(pa)` when a participant dies inside.

## Network

- **Net**: snapshot `bz = {{stateCode, arrived, needed}, ...}` →
  `BossZones.netApply` on the client (drives arena prediction, camera, HUD).
  Boss entity extras: `netPack` = {hp, hpMax, inv*100, ...netPackExtra}.
  Sound events now carry `pitch`. Remote players' hurt flash = `PF_HURT` flag.
  Damage a boss does to a player is attributed with `Boss.withPlayer(pa, fn)`
  (server sets `Boss.asPlayer`), and the victim's client plays 'dies' via
  `Predictor.reconcile(...).hpDrop`.

## Boss base: health, hits, the stun rule, immune bounce

- **Boss base**: HP = props.hp + props.hpPerPlayer*(n-1); stomp = 1 dmg,
  ground pound on top = 2 dmg (`'pound'` result → `e:pound(pa)`); i-frames
  `INV_TIME` (red flash, stomps only `'bounce'`); body is solid sideways. Death: `dying_hold` (blasts, alternating
  'bossExplode'/'bossHurt') → `dying_fall` → `dead` (alive=false → zone cleared). Story SHARD: `Boss:shardDrop()`
  says when it drops (default: no longer alive or releasing the zone); the bosses that flee after a defeat (Mega
  Crabbies, Snowball, Gloomy, King Gummy) drop it a moment into the flight, thrown towards the zone centre
  (`Shards` Drops:spawn dir). Defeat rule (0.5.27): bosses stay GIANT — they lose the crystal and leave by the
  terrain; only the ending film shrinks them. The Mirror and the Evil Ship keep their own deaths.
  **Flight (0.5.28, generic in `Boss.lua`)**: `Boss:fleeSide(level)` = the nearest zone side unless the level has less
  than a screen of room that way (it would end against the level edge, in view); `Boss:fleeOver(level, dt, t, minT)`
  ends the flight only once NO player has seen it for `FLEE_HIDDEN` s (`Boss:seenBy` → `BossZones.viewOf` = each
  player's settled camera, + 1 tile margin); only a boss stuck in view fades out (`fleeAlpha`) and goes at
  `FLEE_MAX` (16 s). `Boss:jumpAhead(level, dir, speed, g, maxCells, halfW, feet)` = the vy of an EARLY jump, timed
  with its speed so it passes over the highest step it will cross (stairs included) near the top of the jump,
  instead of hopping from against the wall (Mega Crabbies, Snowball). Dizzy stars: `BossFx.stars` = a ring of 5 stars that sways and bobs, drawn in TWO passes (`part` = 'back' BEFORE
  the body, 'front' AFTER it: the ring goes round the head in 3D — one pass on top looked like a flat halo, the user
  0.5.28); the same rule for every knockout ring (`src/fx/StunRing.lua`: the player, remote players, the Mirror's KO,
  stunned entities);
  each boss gives the head's centre and a ring as wide as the head. Generic anger with a split boss:
  `Boss:furyAnchors()` (one anchor per piece: King Gummy's parts).
  `e:interact(pa)` must be side-effect free (client uses it to predict bounces).

- **Stun rule** (anti ground-pound spam): a ground pound on top of a stunnable
  boss (mirror) deals 2, leaves it KO ('ko') AND makes it invulnerable at once
  for `STUN_INV` (3 s > the 1.4 s KO): no follow-up hit while KO. If it's stunned
  by something else (knockback from a nearby GP), `isStunned()` takes ONE hit,
  then `endStun()` + `STUN_INV`. That "ghost" invulnerability blinks
  (`ghostAlpha`), keeps attacking, can't be stunned, and bosses/players pass
  through each other. Invulnerable players also pass through bosses (but not
  `solidFull` objects) and bosses can't hit them.

- **One hit per knockout** (2026-10-31, the user, a serious bug on every boss with a window: after the 1 s of `INV_TIME` a second hit fit inside the 1.5 s of `GETUP_T`, and the Groove allowed 2 on purpose). A knocked-down state must be in the type's `OPENINGS` (or leave on the hit) and end with `downTime`. Exceptions by design: the Gummy King's split parts (each its own health, each with `PART_INV`) and bosses whose hits are not a window (Mirror, data bosses with `vulnerable: always`).
- **Getting up after the hit** (0.5.82, the user, every boss: "it looks odd how they stay lying there for so long"):
  in a knocked-down window (flipped, scared, gasping, dazed, stunned, frozen, stuck…), once it takes its FIRST hit it
  stays at most `Boss.GETUP_T` (1.5 s) more, however long the window was. `Boss:damage` records the state and its
  `deadTimer` at that hit (`downHitState` / `downHitT`; cleared by `Boss:enter` or leaving the state); the type ends the
  window with `t >= self:downTime(full)`. Used by giantbeetle, gianthopper, giantpuffer, megagummy, groovecrab,
  snowboss (frozen, dizzy), miniboss1 (stuck); the others already leave on the hit (Mega Crabbies, Mega Gloomy, Mirror, data
  bosses). A new boss with a lying-down window must use `downTime` too.

- **Worn pieces** (`Cls.WEAR` + `Boss:drawWear`, 2026-10-29): extra drawing layers with what a boss wears (the Mega
  Crabby's shell crown, the Mega Gloomy's amulet: the mirror splinter it guards). The type calls `drawWear(anchor, x, y,
  s, frame, flip)` inside its own transform; per-frame offsets or `false` hide it; `glint` blinks in the dark; prop
  `wear` (`Boss.WEAR_PROP`) turns it off; it is gone once `shardDrop()` is true. Details:
  [story-mode](../story/story-mode.md#the-collection).

- **Immune bounce**: landing on a boss that can't be hurt returns
  `'bounce', vy, dirX` → `pa:bounce(vy, dirX)` pushes the player sideways
  (no riding bosses); predicted on the client via `recordBounce(vy, dir)`.

## Can it be hurt now? What the player is shown (0.6.30)

The user (2026-12-23): players may not notice when a boss can be hurt, "porque a veces sus ataques hacen daño y a veces no". One answer, asked by everything that draws it:

- `Boss:canHurt()`: exactly what `damage()` would decide, without hitting. It comes from what travels in snapshots (state, `inv`), so it is the same online. A type that
  decides more inside its own `damage` overrides it too (Swamp-Sucker: choking or with gas inside; Sand-Blaster, Pine-Chopper, Ice-Breaker and Contraption: their opening; Gummy King in pieces).
- `Boss:hasWindow()`: does it shrug hits off outside an opening? (it overrides `isVulnerable`, or a machine says so). Always hittable: Net-Copter, Mirror.
- **Arrow** (`Boss:weakMarks()` → `BossFx.weak`): a golden arrow bounces beside what can be hit, only for bosses with a window. `markBox()` (x, top, bottom, half width) says what it points at: the outer box; for the machines the
  whole drawing (`ART.h`); for the Queen her flower. `weakPoint()` is only where a blocked hit's shield pops up; the Gummy King has one per piece; the Sand-Blaster also puts it on its whole copies, or it would give the real one away.
- **Bar** (`BossHud.drawBoss`): steel with a shield while hits do nothing; red with a pulsing golden rim and a broken shield when they do. Shared bars of an event stay as they were. With more life than fits between the points and the lives, one segment stands for more than one (0.6.84: eight players online against the Contraption, 87).
- **Blocked hit** (`Boss:blocked()` → fx `boss_block`, at most every `BLOCK_T`): a shield pops up with steel shards when you bounce on its armour, your burst does nothing, or a machine clangs.
- Art `tools/art/bosses/make_boss_marks.py`. `tools/tests/run.sh boss_window` checks, for every boss and state, that what it says is what happens. **A new boss gets a line there.**

## What opens it (0.6.39)

The other half of the question: a player who sees that a boss cannot be hurt may still not know what to do. `Boss:useMarks()` → { { x, y, now[, box] } } → `BossFx.use`: a mark
on what has to be used against it (`box`: a THING, the mark goes outside it; without it, a PLACE to go to or pass through). Blue and still = this is it, wait; golden and bouncing = using it NOW works. It must be true: work it out from the simulation and test it against what
really happens (`pinechopper_rules`, `icebreaker_rules`, `armatoste_rules` `marca`). None by default; the Pine-Chopper marks its snowy branches, the Ice-Breaker the place behind each crystal, the Contraption its engine and its bomb. Art: `use_mark-Sheet.png`, same generator.

### Where the marks go (0.6.47)

The user (2026-12-23): "a veces la flecha de accion, por ejemplo de la bomba en el armatoste aparece dentro y detras del sprite del objeto. O en el sandblaster a veces la flechita de accion aparece dentro o posicionado de
una manera rara." Three causes: the arrow was clamped under the health bar, so it sank into a boss flying high; the bomb's mark hung from the bomb's centre; and marks were drawn with their boss, so whatever came later covered them.
- `BossFx.placeMark`: always OUTSIDE the box it points at and whole on the screen: above; below, pointing up, when it does not fit under the bar; beside it as a last resort. It keeps its side until there is clearly room on the other
  (no flicker at the limit), and bounces away from the thing.
- `Boss:renderMarks`, called by `SceneLayers.drawMarks` after every entity, player and decoration. `renderLive` no longer draws them.
- Tests: `boss_window` `sitio` (a grid of boxes and every boss) and `encima`.

## Fake defeat and second zone (a final boss's phase 2)

Generic hooks, used first by the Mirror ([mirror](mirror.md), design [mirror-phase-2](../design/mirror-phase-2.md)) and since 0.6.45 by the Contraption, in the same arena ([armatoste](armatoste.md#the-fight-part-2-the-duel)).
`Boss:scaleHp(n)` works out the bar for `n` players (`startFight` calls it; a new part calls it again):
- `Boss:fightHp()` → `hp, hpPerPlayer` for `startFight` (default the props `hp` / `hpPerPlayer`): a phase 2 brings
  its own bar.
- `Boss:holdsDeath()` (default false): the hit that would kill it calls `Boss:onFakeDefeat()` instead of `defeat()`;
  it stays alive and the type decides what follows.
- `self.fakeClear = true` → the controller emits ONE `{ type = 'boss_clear', zone, fake = true }`: the usual
  "boss defeated" banner and fanfare (single player and online, no change there), but the zone stays in `fight`.
- Prop `zone2` (a type that offers it): `BossZones.link` also puts the boss in that zone's `bosses`, so the zone
  waits for it instead of clearing at once; its fight starts when the players are inside, as always.
- **Help rain** (`types/directors/bossdrops.lua`): a type whose `boss.rain` (a table or a function of the placement)
  says `{ food = n, lives = n }` gets that reserve in the level, in every difficulty; `level.helpRain = { zone = id,
  food = n, lives = n }` drops it at once on distinct cells of the zone and lists what fell in `level.helpRainItems`
  (the Mirror waits until they are all picked up). Harness `mirror2_rules` (`ganchos_*`, `recompensas`).
- `Boss:holdsArena()` (the zone's broken glass stays idle) while it fakes or falls.
- `Boss:holdMusic()` (default false): while its zone is not cleared, the boss decides the music (`BossZones.music`):
  `'level'` = the level's, `BossZones.SILENCE`, or a track key (the Mirror: the level's in its fake victory, zone 2's
  from the moment it rises again, so that track's intro starts then).
- `Boss:hidesFight()` (default false): the zone is still fighting but the HUD shows it as over (`BossZones.shownFight`,
  used by the single-player and online HUDs instead of `fighting`).
- `Boss:holdsStart()` (default false): while true, the zone does not start its fight even with every player inside
  (the Mirror: until its music's intro is over and it has landed inside; it gives up `P2.FALL_WAIT` 4 s after the intro).
- `Boss:holdsWalls(z)` (default false): zone `z`'s boss walls stay shut even though it is cleared (`BossZones.wallsUp`,
  read by `bosswall`): the Mirror's first arena until its real defeat.

## Starting in a phase

A boss with several PARTS (each with its own bar) can be started in any of them: the retry after a game over, and the
[phase cards of Free Play](../gameplay/free-play.md#the-phases-of-a-boss-as-cards). Generic, in `Boss`:

- `boss.phases` in the type's definition: a number, or `function(placement) → number` (the Mirror: 2 only with `zone2`).
- `startInPhase(n, level)` in its class, for `n ≥ 2` → true if it starts there. It must leave `level.eventCheckpointNow = n`, so that
  retrying comes back to it. Phase 1 needs nothing.
- `level.eventCheckpoint = n` asks for it; `Boss:askPhase` passes it on once: `BossZones.startPhases` when the level is created (so the
  countdown already shows the right arena), or the boss's first step. `boss.startedIn` = the phase it started in.

| Boss | How it starts in 2 |
|---|---|
| Mirror, the Monster (`mirror_phase2.lua`) | first zone cleared and its floor broken, everybody in the glass arena |
| Contraption (`armatoste_duel.lua`) | no intro and no machine: `openWithDuel`, he rises (`p2_rise`) with his own bar and music |

`AdventureState` `atBoss` puts the player in the first arena; in a Flappy level, in the air at a third of it, with the automatic camera
already there (`AutoScroll.jumpTo`).

## Phases and phase blocks

- **Phase system** (generic, any boss): `Boss:bossPhase()` (default 1) → the controller keeps
  `z.phase` = the highest of its bosses (4th field of the `bz` snapshot) and calls `PhaseBlocks.update`.
  **Phase blocks** (`src/world/systems/PhaseBlocks.lua`, entity `phaseblock` "Bloques de fase", Mecanismos: rect
  `corner`, props `phase`, `zone`, `hiddenAs` = empty/ice/snow/stone/...): at load (SP, server AND client, not
  in the editor: `lvl._editor` from `EditorModel:buildLevel`) the cells are swapped for `hiddenAs`; when the zone
  reaches the phase, SP/server restore them ('set' tile events, hop + 'spawn' fx; an Activador also shows its
  spark trail; occupied cells wait). Any entity can do the same with a `phase` prop: the **Freezer** (`phase`,
  `zone`) is hidden, not solid and doesn't fire until then, then drops from the ceiling on its chains
  (`DESCEND_T` 1.1 s, sound `cryoDrop`, render clipped below the ceiling). Editor: everything shows as placed.

## What is brought into the zone

When a zone CLOSES (the boss intro starts, or the fight starts without an intro) `Controller:purge` breaks or bursts
everything that came in from OUTSIDE — its home is outside the zone but it is now inside, or a player carries it in:
boxes (`breakApart`: they go back home), Rhino Beetles, bombs, enemies (`dieBurst`) — so nothing strange happens in the
fight (the user, 0.5.78). Bosses, their minions (`summonOf`) and the arena's own things (home inside) are untouched.
Harness `giantbeetle_rules purga`.

## Boss walls

- **Boss walls** (`types/mechanisms/bosswall.lua`, entity "Bloque de jefe", Mecanismos): rect of
  normal-looking blocks (cell = top-left, `corner` = bottom-right, `zone` id, 0 =
  nearest), hidden+passable → appearing (when its zone is in 'fight'; waits until no
  player is inside) → solid (`solidFull` body: blocks players/entities, climbable) →
  vanishing (zone no longer fighting) → hidden. State sent in snapshots (hidden =
  netAtRest). `BossZones.link` gives entities with `wantsLevel` the level (edges drawn
  like real blocks). Prop `material` (Piedra/Tierra/Césped/Arena/Nieve, default stone): drawn
  with that tile's real draw (grass cap, sand transitions), so walls can match the arena. Protocol v19.

## Respawning during a fight; solid bodies

- Boss-zone respawns: dying in a zone in 'fight' respawns at `BossZones.safeSpawn(level,
  z)` (via `respawnPoint`, SP + server): the best-scored standable cell of the zone
  (`Level:isStandable`) — far from the boss (its `markerX` while aiming; capped at 7
  tiles), no other enemy within 2.5 tiles, head out of water, below a flood's max
  level penalised, never inside a solid body (boss walls). Fallback: old spawn if it
  still has ground, else `Level:findGround`. In a FLAPPY level (the player flies, the floor hurts) it respawns IN THE
  AIR instead, at a third of the zone's width (`Level:flightSpot`, the auto-scroll's Flappy rule): the third on the
  side AWAY from the bosses (`BossZones.flightX`: the one farther from each live boss's `Boss:respawnAvoidX()`,
  by default its x; a patrolling boss returns the side it holds or, while crossing, its destination — the Net-Copter
  patrols between the two thirds; and, unless it is crossing, from where its body IS; if both thirds are close to it, also an edge
  or the centre — 0.6.23). Frozen players (boss intro) are
  invulnerable (`isInvulnerable` = invT or `pa.frozen`, no blink).

Player HP: 3 (`pa.hp/hpMax`), `pa:hurt(n)` = n dmg + invulnerability + red flash; 0 → die.
Respawn grants `SPAWN_INV` (2.5 s) of the same invulnerability (`invT`, see Player).
`die()` returns false when it was blocked. `invT` is own-state index 27 and others see
it via `PF_INVULN` (protocol v21: one system for respawn and hits).
Solid bodies: `level.solidBodies` (set each step from `Entities.solidBodies`,
i.e. entities with `isSolidBody()`, e.g. active bosses) block players sideways
in `moveAndCollide` (contact by movement direction, gentle separation if they
already overlap). A body can use `solidAgainst(level)` instead (the mirror's
body collides with `level.players`). The arena wall is looked up from the
position BEFORE moving, so no push can carry anything out of a boss zone.
Online camera freezes while the local player is dying (same as single player).

## The Evil Monster's machines

`src/world/entities/base/EvilMachine.lua` (0.6.28, extends `Boss`) holds what the Net-Copter, the Swamp-Sucker, the Sand-Blaster, the Pine-Chopper, the Ice-Breaker and the Contraption share: never stomped,
contact boxes from `CABIN` + `ART = {cx, cy, s}` mirrored by `face()`, the `clang` of a hit that does nothing, the pilot (`tickPilot`, `pilotPose`,
`drawPilotAt`: laugh, anger; the hurt face is drawn blank, so its EYES go on top, `EvilMonster.drawEyes`: `dizzy` spirals in `HURT_STATES` (openings, defeat), `hurt` "> <" at a hit, `blind`; no pose may leave the face empty, the user, 0.6.43), the falling parts and the escape (`onDeathFall`, `fleeStep`). A new machine extends it and keeps only its own fight.

## Adding a boss

(A vulnerable lying-down window ends with `t >= self:downTime(its length)`: see Getting up after the hit.)

- **Adding a boss**: FOLLOW `docs/bosses/how-to-add-a-boss.md` (step-by-step guide + checklist: design,
  art, sounds, particles, entity skeleton, minions, net, lang, arena, real level, harnesses, docs, release;
  with the pitfalls already paid for). Short version: `types/<name>.lua` with `Entity.extend(Boss, …)`, def fields
  `category='Jefes'`, `boss={title=…}`, `hide=Boss.HIDE`,
  `props=Boss.props({hp=…, hpPerPlayer=…}, {extra props})`; implement
  `initBoss/updateBoss/render` (+ hooks listed at top of Boss.lua); add the name
  to `TYPES` in `src/world/entities/Entities.lua`. Place it inside a zone in the editor.
