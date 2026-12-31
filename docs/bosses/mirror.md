# The Mirror (final boss) — `mirror`

The Reflection: it owns a real `PlayerAdventure` body and replays the delayed inputs of its target, so it literally
copies you; on top of that it has arena attacks (floating mirror portal, platform leaps) and a broken-glass event.
**Files:** `src/world/entities/types/bosses/mirror.lua`, `types/mechanisms/bossglass.lua`. **Art:**
`assets/images/bosses/mirror/` (the player's sprites through an invert shader + laugh pieces). **Sounds:**
`tools/sounds/mirror.py`. **Level:** `ruta_del_espejo`; arena `tools/levelgen/arenas/jefe_espejo.json`.
**Music:** `mirror_boss`. **Harnesses:** `boss_sim LEVEL=assets/levels/ruta_del_espejo.json`,
`online_boss LEVEL=tools/tests/online_boss/espejo.json`. Its shard is the last one: picking it up starts the ending.

## Phase 2 (2026-12-22, milestones 1 and 2 built: single player)

Design [mirror-phase-2](../design/mirror-phase-2.md), plan [mirror-phase-2-plan](../design/mirror-phase-2-plan.md).
- **The glass arena:** `ruta_del_espejo` grew from 15 to 28 rows (`tools/levelgen/mirror_phase2_arena.py`, run once;
  it refuses a second run): zone 2 = cols 92-109, rows 16-26, glass floor (tile `glass`) rows 26-28, two drop-through
  glass platforms (`glass_platform`; solid ones were nearly unreachable — the user) on row 23 (cols 95-98, 103-106), a glass back wall on the background plane, basalt around. The old arena's
  floor (rows 13-15) is what the twist breaks. `cameraFloor` 15 keeps the rest of the level framed as before. The
  EXIT (Free Play ends at the finish flag, right of zone 1; `mirror_phase2_arena.py --salida`, also run once): a
  corridor right of zone 2 (rows 24-25, cols 110-112) shut by a zone-2 boss wall during the fight, then a shaft (cols
  113-117, rows 14-25) with drop-through ledges every 2 rows up to the walkway (harness `salida`). Zone 1's walls stay
  shut through all of phase 2 (`Mirror:holdsWalls`; else a player left on a zone-1 platform when the floor broke
  walked to the finish skipping phase 2; harness `muros`). The
  Mirror's props: `zone2` 2, `hp2` 10, `hp2PerPlayer` 2; zone 2 music `mirror_boss_2`.
- **The fake defeat and the fall** (`src/world/entities/types/bosses/mirror_phase2.lua`, a part of `mirror.lua`; only
  with `zone2`): the hit that would kill it in phase 1 calls `onFakeDefeat` (`Boss:holdsDeath`). ITS USUAL DEATH plays
  first (the user, 2026-12-22: "que su animación y secuencia de muerte normal se mantenga"): `fake_down` `DEATH_HOLD`
  (still, red, blasts; the fight music goes on) → `fake_fall` (jumps and falls off the screen with dead eyes) → when it
  is gone, a fake "boss defeated" (`fakeClear`) and `level.helpRain` food 3 + life 1 → `fake_gone` (the level music,
  no boss / player bars: `holdMusic` 'level', `hidesFight` → `BossZones.shownFight`; it comes back only when at least
  3 s have passed AND every reward has been picked up — `level.helpRainItems`, set by `bossdrops`; harness
  `recompensas`; no fake shard where it died: the user removed it) → `rise` (out of nowhere it BURSTS BACK OUT OF THE FLOOR — its intro jump, `updateIntro`,
  `mirrorTwist` — and the phase-2 music's intro starts: `holdMusic` → zone 2's track; `riseAt`) → `twist` 2 s (the
  players' shards fly to it, laughs at 1.2 s) → `break` (jumps and
  ground-pounds: ALL of zone 1 — floor rows 13-15 and its platforms, so nobody stays or respawns up there; harness
  `sin_plataformas` — becomes empty with 'set' tile changes, `mirrorFloorBreak`, zone 1 cleared
  WITHOUT an event, the players' respawn moves to zone 2) → `fall2` (falls; zone 2 starts its fight when everyone is
  inside AND it has landed inside AND `p2Intro()` s (`P2.INTRO`; each boss its own track's) have passed since it rose — the intro's exact length, so the "¡JEFE!"
  banner comes as the loop starts —, `holdsStart`; harness `vuelve`, `sincro`, `caida_plataforma`) → phase 2 (`p2`, HP from `hp2`, `level.eventCheckpointNow = 2`). During all that it is not active, the zone's
  broken glass does not fire (`holdsArena`). A ground pound
  kill does not knock it out (`Boss:pound` skips `onPounded` at 0 HP). Sounds `twist` / `floor` in
  `tools/sounds/mirror.py` (not listened to). Harness `mirror2_rules` (`plataformas`: jump + double jump from right under lands on each; `falsa`, `falsa_pound`, `falsa_inmune`, `giro`,
  `suelo`, `caida`, `caida_muerte`, `derrota`).
- **The shard shield** (phase 2, `mirror_phase2.lua`, values in `Mirror.P2`): 8 shards orbit at `ORBIT_R` 96 px,
  1.6 rad/s (+0.35 per hit); touching one in orbit or aiming only BOUNCES you away (`recoil`; the user, 2026-12-22: the arena
  is small, if they hurt they were nearly impossible to dodge); a FLYING one = 1 HP + knockback (damage part `shard`, "Fragmento").
  Every 2.6 s (−0.25 per hit, min 1.4) a volley of 1 / 2 / 3 shards by HP thirds, the ones facing the target: each
  steps `AIM_OUT` 22 px out of the orbit and stays still `AIM_T` 0.9 s with a blinking dotted WARNING LINE to the point it
  locked (where the target was), then flies at 560 px/s to that point (the user: at 900 px/s with no warning they were
  nearly impossible to dodge; harness `aviso`) and STICKS where it hits (harmless), each leaving a gap. A shard that
  starts outside the zone only sticks on leaving it after having been inside (harness `disparo_fuera`). In phase 2 its
  platforms and broken glass are recomputed for zone 2 (`_plats`, `_glass`: it used to perch on zone 1's platforms,
  out of sight, and shot from up there; harness `plataformas2`).
  A stomp / ground pound reaches the body only through a gap (`Mirror:interact`: no orbiting shard within 0.5 rad of
  the player's angle). A hit recalls them (`back`, 1100 px/s, harmless); with no hit for 6 s after its last volley it
  recalls them by itself. In phase 2 it copies with ×0.6 delay and its arena attacks come ×0.8 as often. Harness
  `mirror2_rules` (`orbita`, `escudo`, `vuela_duele`, `hueco`, `disparo`, `recall`, `recall_siempre`).
- **The hall of mirrors** (attack B; the user, round 2: "nunca vi el ataque de B"): three mirrors hang on zone 2's
  back wall (`Mirror:panelPos`: 1.5 tiles in from each side wall, 4.5 tiles down; and centred, 2.5 down; art
  `hall_panel-Sheet.png`, dim / lit). `HALL_FIRST` 6 s into phase 2 and then `HALL_EVERY` 14 s after the last one
  ended, when it is plainly fighting on the ground (any shard aiming is called back), they light up (`mirrorAppear`); after `HALL_LIGHT` 0.8 s a REFLECTION steps out
  of each: a full body of the Mirror (`Mirror:newBody`, not solid to players) that copies the target with ITS OWN
  delay — its delay × `HALL_K` 0.5 / 1.5 / 2.0 (`Mirror:replayFrom` with the reflection's own replay cursor; the
  recording keeps delay × `HALL_KMAX` + 1 s) —, drawn exactly like it (`Mirror:reflProxy` → `Mirror.render`).
  DURING THE HALL NOBODY HAS THE SHIELD and THE REAL ONE DOES NOT ATTACK (the user, after trying it: with every one of
  them spinning a shield "marea muchísimo", and the only one attacking was obviously the real one): orbiting / aiming
  shards are hidden on all of them and neither bounce nor cover a stomp (`shieldCovers`), no volleys, no recall, no
  arena attacks (`fight` → `startWarp`, `updateHunt`): it only copies, like its reflections. Landing on a reflection (stomp or ground pound) BREAKS it and
  costs 1 HP (damage part `shard`) with a bounce: they are traps; the real one is the target. THE TELL: the reflections are
  slightly see-through (`HALL_REFL_A` 0.72, like reflections in glass; harness `tenues`) and the real one has a pool
  of light on the floor under it (`floor_light.png`; mostly hidden by the foreground fire); outside the hall its shards also glow (a coloured
  additive `shard_glow.png` behind each, `orbitNow` `lit`). A hit on the real one, or
  `HALL_DUR` 8 s, or its death, breaks them all (`endHall`). A reflection that falls out of the level or dies on a hazard breaks.
  Harness `espejos` (3 distinct mirrors, inside the zone, each moving with its own delay), `espejo_falso`, `espejos_fin`, `espejos_muerte`,
  `sin_escudo`, `tenues`, `sin_ataques`; capture `aspecto` has two hall shots.
- **The arena's fire** (the user, round 2: "lava atrás y delante, en primer plano, frente a la batalla"):
  `mirror_phase2_arena.py --fuego` (run once) puts the decoration `fore_fire` (volcano set; flames over basalt rubble,
  `tools/art/world/make_fore_fire.py`) every 3 columns along row 26 — the lowest row the zone-2 camera shows — in the
  FRONT layer, so the fight is seen through the fire (it covers the glass floor and licks the players' feet; heat
  haze, glow, embers rising in front of everything), and four `lava_fall` in the BACK layer from the arena's ceiling
  (cols 92, 99, 102, 109) to the floor, also with heat haze.
- **The look** (same size, no growing — the user): from the moment the shards reach it in the twist, a light outline
  that cycles through the 8 shards' colours (`Mirror:p2Glow`, the outline also used by El Monstruo), a tinted halo
  behind it and the orbit (shards above its centre drawn behind the body, the rest in front); the fake victory's shard
  rising over the body, the 7 shards flying from each player in the twist, and on the real defeat the orbit bursting.
  Art `assets/images/bosses/mirror/orbit_shard-Sheet.png` (8 shards 8x12 + their white flash row, drawn ×4, never
  rotated) and `p2_aura.png`, from `tools/art/bosses/make_mirror_phase2.py --apply`. Capture: `mirror2_rules
  CASE=aspecto LOOK=1` → `mirror2_aspecto.png`. Cracks over the body: not built (they need one overlay per pose).
- **Starting in phase 2** (the retry below and, since 0.6.86, the Free Play card): `Mirror:startInPhase` ([system](system.md#starting-in-a-phase)), already during the countdown.
- **Retry from phase 2:** `startPhase2` leaves `level.eventCheckpointNow = 2`, which `AdventureState` passes to the
  retry as `eventCheckpoint` (the same path as the Mega Mashup). On its first step with `eventCheckpoint >= 2` the
  Mirror runs `retryPhase2`: zone 1 cleared, its floor cells empty (silent), itself standing on the glass floor in its
  own column, the players at `BossZones.safeSpawn` of zone 2, `level.cameraCut` + 1 (the camera jumps); `p2State`
  `'ready2'` → zone 2 fights at once (no intro, no fake victory) and it opens with its laugh (`laughPending`).
  Harness `mirror2_rules` case `reintento`.
- **SP / server / client:** all of it is simulation, so single player and the server run the same code; the online
  client draws it from snapshots (milestone 3, 0.6.11, protocol 186). After the Mirror's 4 fields its netPack carries
  (`Mirror:netPackP2` / `netApplyP2`): p2 0/1; with 1, the orbit angle ×1000, the shards NOT in orbit as
  `n, {i, state, x, y, t ×1000, tx, ty}×n` (orbiting ones come from the angle; `orbitNow` places them at the current
  position on both sides), the hall's t ×100 (−1 without one) and its live reflections as `m, {mirror, x, y, frame,
  facing, puff ×100, crouching}×m`. On p2 the client also switches `zone` to zone 2 (panels). The previous snapshot
  arrives cut to the new one's length: the reader stops at a cut. States travel as strings; the music
  (`holdMusic`), the HUD (`hidesFight`), the walls (their own state), the floor break ('set' tile events), sounds and
  fx, and the rewards (reserved `bossdrops` pickups) already did. The twist's shards leave from `level.shownPlayers` on
  the client (it has no `level.players`; `OnlineAdventureState` fills it). Harness `mirror2_rules` case `red_p2`
  (a server Mirror packs every frame into a fresh client one: same orbit, warnings, hall and reflections) and
  `online_boss` with `tools/tests/online_boss/espejo2.json` `P2=1` (the arena with 1 HP in phase 1 and 30 in phase 2;
  client and bot pick up the rewards; the client must see every step, zone 2, the orbit, the hall and the music).
  Released first in 0.6.10 (protocol 185: tile 83, the damage part `shard`, the new level layout) without drawing.
- **The user's decisions** (2026-12-22): a fake death and victory that feeds you and gives lives; it does not grow (it
  is the mirror's power made flesh) but changes look; shards orbit it as attack and defence, fired shards stick where
  they hit and leave gaps, a hit through a gap recalls them, harmless on the way back (like the Sonic CD bubble-shield
  boss); **rejected:** taking the shards back by ground-pounding them on the floor; the glass arena below and retry
  from phase 2 are approved pending a look in the game; the hall of mirrors comes as a phase-2 attack (built in round 2,
  pending a look in the game).

## Behaviour

- **0.5.307 — back to 0.5.300.** The 0.5.301 change (C4 of [boss-balance-2026-12-r2](../design/boss-balance-2026-12-r2.md): hittable only after a missed dive, never re-perching where it landed) and its 0.5.303 difficulty profile were REVERTED. The user: "practically NEVER can I hit it, that is not only unfair, it makes no sense; before they were even better: they baited the ground pound, teleported on top and crushed you". The crouch the user saw when landing on it was the copy of their own ↓ (it replays the player's inputs with a delay), not a counter; with the invulnerability it looked like one.

- **0.5.282 — the broken glass comes sooner in `ruta_del_espejo`** (`first` 8 s, `every` 18 s; it was 15 / 25). The user
  felt that when the glass appeared the Mirror was already almost dead. Also new, OFF here: `platformHunt` /
  `huntEvery` (it stops copying, leaps to a platform, waits and leaps on the target), used by El Monstruo
  ([mirror_hero](mirror_hero.md)). Hooks for that fight: `evadeChance`, `leapToPlatform`, `plainColors` (own colours
  plus a light outline).

- **3.102.0 — the LEAP goes through platforms** (the user: standing on the floor under a platform was enough to dodge
  it). Its mark is now the floor the TARGET stands on (`Mirror:leapMark`), and during 'leap' and 'dive' its body has
  `passAbove` = that height: one-way platforms (`platform`, `platform_drop`) above it are passed while falling, like
  the Snowball's jumps; solid blocks still stop it. With the broken glass it still aims at a platform (first surface).
  `runBody` clears `passAbove` in any other state. The PORTAL dive is unchanged (platforms still shelter from it).
  Harness `boss_sim` `debajo`.

- **MirrorEnemy**: owns a real `PlayerAdventure` body (`self.body`) and feeds it
  the delayed inputs of its target through a stub `Input` (and a `Sound` proxy
  that lowers pitch). Players record their raw inputs every step
  (`pa.inMoveX, inCrouch, inJumpN, inCrouchN` in `PlayerAdventure:update`).
  It records ALL players, so switching target (nearest, with hysteresis) is
  seamless. `speedMult/jumpMult` on the body make it a bit faster/higher.
  Rendered with an invert-colors shader; laugh = Body_Arms* + Head_* + JoyEyes. It laughs at
  EVERY player death (`onPlayerDeath`: now if copying/landed/perched, else `laughPending`
  → as soon as it's on the ground). Its own attacks never daze it: 'recover' is a short
  landing pause without stars; only a PLAYER's ground pound stuns it ('ko').
  ARENA ATTACKS (rework, in progress with the user): every `attackEvery` s of copying
  (phase-scaled) it shatters ('warp_out', fx `mirror_shards`, sound mirrorWarp) and either
  appears in a floating mirror portal above the target ('portal': follows, locks the last
  `PORTAL_LOCK` s, floor marker `markX/markY` in netPack) and ground-pounds down ('dive';
  platforms stop it = shelter), or appears standing on an arena platform ('perch';
  `arenaPlatforms` = runs ≥2 cells with 2 free above, ≥2 above the zone floor) and leaps
  ballistically (height capped under the zone ceiling) to GP at the apex over the target
  ('leap' → 'dive'). Then 'recover' (dazed, stompable; a hit ends the chain). Its GP
  landing on a player = 2 HP (`GP_DAMAGE`, also the copied GP). Phases (`PHASES`: HP ≤
  66 % / 33 %): attacks more often, chains 2 / 3, copy delay ×0.85 / ×0.7. Crouch in
  perch/recover is VISUAL only (a real crouch drops through platform_drop). Sounds
  `tools/sounds/mirror.py` (warp, appear, portal). Harness: `boss_sim LEVEL=ruta_del_espejo`
  (attacks, GP = 2, leap lands on its mark, chains), `online_boss LEVEL=
  tools/tests/online_boss/espejo.json` (start next to the arena).
  **Broken glass event** (`types/mechanisms/bossglass.lua`, entity "Cristal roto de jefe", Mecanismos;
  rect like bosswall over the AIR row above the arena floor, shards stand on its bottom
  edge): idle → warn (cracks + red pulse, glassWarn) → active (shards, glassRise) → retract;
  only while its zone fights; fires every `every` s (first at `first`) and once per boss HP
  threshold `phase1/phase2` (0.66/0.33). Touching active glass = `interact` → `'launch', 0,
  -launchSpeed, 2` (all jumps recharged; `pa:launch(vx, vy, jumps)`, predicted via
  `Predictor:recordLaunch(vx, vy, jumps)`, client sound `er.launchSound`) + `onLaunch` =
  1 HP unless invulnerable. `unsafeAt(x, y)` → `BossZones.safeSpawn` never respawns there
  while dangerous. Mirror: while `glassDanger` it stops copying (`toPlatforms`: perch in
  place or warp to a platform) and chains platform→platform leaps (`platformTargetX`);
  touching the glass → `glassEscape` (1 HP + leap to the nearest reachable platform, GP
  onto it); back to copying when the event ends. Placed in ruta_del_espejo. Harness:
  `boss_sim LEVEL=ruta_del_espejo` (cristal / arriba / escapa / vuelve).
- 2026-11-02, the user: the new ground pound balance applies to the Mirror (`Interactions.poundReaches`). Only the credits fight keeps the old push (`filmGp`, set by `CreditsFight`): that scripted fight lands on its music thanks to it (with the new rule the last hit moved from 15.6 s to 37 s).
