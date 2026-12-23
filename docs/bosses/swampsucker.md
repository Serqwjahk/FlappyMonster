# The Swamp-Sucker (`swampsucker`)

The Swamp's boss, the second boss of the Flappy campaign (zone 2, in the campaign since 0.6.18): a junk vacuum cleaner on a log
raft floating in the mud — a riveted tank, a patched burlap bag and a long hose with a funnel NOZZLE — that the Evil
Monster steers standing on the raft. Names: «CHUPACIÉNAGAS» in Spanish, «SWAMP-SUCKER» in English (`boss.swampsucker`).
Flappy levels with mud only (`flappyOnly`, category `Flappy`): the player flies
([player § Flight](../gameplay/player.md#flight-flappy-levels)). Binding design:
[flappy-plan-6-swamp-sucker](../design/flappy-plan-6-swamp-sucker.md).

Try it: Free Play → FLAPPY tab → `pantano_chupacienagas`, or `love . --editor tools/levelgen/arenas/SwampsuckerArena.json`.

## Files

| File | What |
|---|---|
| `src/world/entities/types/bosses/swampsucker.lua` | the boss (tuning table `T` at the top: every number below) |
| `src/world/entities/base/EvilMachine.lua` | what it shares with the other machines ([system](system.md#the-evil-monsters-machines)) |
| `src/world/entities/types/traps/swampspit.lua` | what it spits while blowing (`swampspit`, a reserve minion): mud blobs and logs |
| `src/world/entities/types/traps/glowbomb.lua` | the Net-Copter's glowing bomb, reused (reserve minion) |
| `src/world/systems/Pull.lua` | the generic PULL: what sucks or blows (see below) |
| `tools/art/bosses/make_swampsucker.py` | art (`--apply` → `assets/images/bosses/swampsucker/`, all ×6; preview with the Swamp sky) |
| `tools/sounds/swampsucker.py` | its 11 sounds (`--apply` → `assets/sounds/bosses/swampsucker/`) |
| `tools/levelgen/arenas/SwampsuckerArena.json` | test arena: 40x11 Flappy with mud, zone columns 17-36, music `swampsucker_boss`, Swamp sky, two gas vents; by `make_swampsucker_arena.py` |
| `assets/levels/pantano_chupacienagas.json` | its campaign stage (zone 2's `boss`), by `tools/levelgen/levels_flappy_pantano_boss.py`: 7 trunk gaps, 3 charges, an apple and 2 vents in the run-up, then the arena with 2 more vents |

Art (`assets/images/bosses/swampsucker/`, all ×6, facing LEFT; frame size, frames):

| Sheet | Frame | What |
|---|---|---|
| `machine-Sheet` | 56x40 ×2 | raft + tank + motor; frame 2 = phase 2 (worn, a dent, a loose plank) |
| `bag-Sheet` | 18x24 ×4 | slack, full of gas (green, bulging), choking (sagging, soot), torn (phase 2) |
| `hose-Sheet` | 6x6 ×2 | one hose ring (2 frames: the ribs move while sucking) |
| `nozzle-Sheet` | 18x14 ×4 | idle, sucking, blowing, choked; the mouth at x 1, the neck at x 17 (y 7) |
| `pilot_hold-Sheet` | 9x16 ×2 | the Evil Monster holding the hose (2 frames while sucking / blowing) |
| `mudblob-Sheet` / `log-Sheet` | 10x10 ×3 / 18x8 ×2 | a mud blob (2 flying, 1 splat) / a log (rolls) |
| `air-Sheet` / `soot-Sheet` | 10x3 ×3 / 8x8 ×3 | air streaks / black soot while choking |
| `parts` | 16x16 ×4 | tank, nozzle, bag rag, gauge: the pieces that fall on defeat |
| `pilot_flee-Sheet` | 40x26 ×2 | the escape paddling half a log with the nozzle |

Its laugh ([netcopter § The fight](netcopter.md#the-fight), `base/EvilMonster.lua`), its angry and hurt poses, the joy eyes, smoke puffs and sparks are the Net-Copter's
(`assets/images/bosses/netcopter/`). Anchors in the 56x40 machine frame (its centre = the entity's x, y): raft y 32..39
(row 36 at the mud surface), tank (24, 12) 20x20, bag (38, 8), hose collar (22, 24), pilot (12, 16). The machine, the bag
and the pilot are mirrored around x when it faces right; the hose and the nozzle are drawn in the world.

## The fight

Hp 12 + 4 per extra player (`bossHp` scales it). Phase 2 at ≤ 50 %: the bag tears (`bagRip`) and it starts blowing.
States: `dormant → intro → ready → idle ↔ suck_warn → suck (… phase 2: blow_warn → blow) ↔ cross; choke; → dying_hold →
fleeing → dead`.

- **Moves:** the raft floats at the mud surface (`floatY`) and keeps a SIDE (the centre of the right or left third) for
  `HOLD` s (10, 8 in phase 2; the first 8-11 by `rollStart`), then CROSSES (`cross`, 2.6 s, smooth, no attacks) and turns
  halfway. The NOZZLE follows the nearest player's height with a lag (`LAG` 0.8 / 0.5 s), always in front of the raft,
  between 1.2 tiles under the top and 0.9 tiles over the mud.
- **Room to get round it (0.6.19):** the nozzle only follows a player IN FRONT of it (`T.AHEAD` 1.5 tiles). With everyone behind,
  while crossing and while choking it RESTS low over the mud (`SS:resting`, `REST_UP`, `REST_LAG`), which leaves the way over the machine
  open. Hiding behind is not a refuge: after `BEHIND_T` 4 s it crosses early and turns.
- **Suck** (`suck_warn` 0.8 s: the motor revs, the nozzle shakes; then `suck` 3 s): a PULL towards the mouth —
  `Pull.mouth`, 230 px/s at the mouth falling to 0 at 9 tiles (√ curve), only in front of it — always weaker than flying
  (330). Gas BUBBLES get more (×1.6, 14 tiles): there is always gas to swallow. A bubble that reaches the mouth (0.8
  tiles) is SWALLOWED (`Bubble:swallow`, `gasGulp`): the bag fills green (`gas = 1`); a player riding it is spat out (−1).
- **Fire and choke (the only way to hurt it):** with gas inside, any FIRE — the burst on the cabin or the nozzle
  (`targetBoxes`), a returned bomb (`reflect`), an explosion next to it (`blast`: a gas bubble bursting at the nozzle) —
  ignites it: `chokeBang`, **−2** (`IGNITE`), then it CHOKES 3.5 s (`choke`: still, coughs twice, black soot, nozzle
  down and harmless). The bang is a normal hit (1 s invulnerable) taken BEFORE the choke, so the choke still allows its
  ONE hit (the base rule «one hit per opening», `Boss:isOpening`): a burst deals its charge, a returned bomb 2. Without
  gas every hit just CLANGS (`clang`, sparks): nothing bypasses the gas.
- **Glowing bomb:** the Net-Copter's, on its own clock (first 3-5.5 s, then every 6 / 5 s ± 1; never crossing or
  choking), lobbed from the tank at the player. Fly UP into it to return it: with gas it chokes, without gas it clangs.
- **Blow** (phase 2 only, alternating: only right after a suck): `blow_warn` 0.8 s, then `blow` 2.5 s — wind AWAY from
  the mouth (200 px/s, 8 tiles), the gas it had is blown out (no choke until the next suck), and it spits `swampspit`:
  a MUD BLOB every 0.55 s (an arc to the player, apex 2 tiles above; −1 and HEAVY 1 s: `pa.heavyT`, gravity ×1.35 and
  flaps ×0.8) and a LOG every 1.25 s (straight at 420 px/s, −1 and a push; the burst breaks it and stops there).
  Spits splat on pillars, solids, the mud and the zone's sides.
- **Contact:** the nozzle −1 (pushed forwards; not while choking); the CABIN — the tank and the pilot — −1 and a push.
  The bag and the raft do nothing. Never stomped (`interact` → nil).
- **Intro** (4 s): the raft drifts in from the right, the motor coughs and starts (`cough`, `suckRev`), the nozzle
  rises, the Evil Monster laughs.
- **Defeat:** explosions (`dying_hold`), spits and falling bombs are spent, the tank, nozzle, bag rag and gauge fall into
  the mud and the Evil Monster FLEES right paddling half a log (`fleeing`); the zone is cleared. No death sprite.
- A player dies → it laughs (`laughT`, `mirrorLaugh`).

The `bossdrops` director gives charges and food as in every Flappy boss fight.

## Generic pieces it added (golden rule 2)

- `src/world/systems/Pull.lua`: an entity declares `pullAt(x, y, who)` → (vx, vy) px/s or nil; flying players
  (`PlayerFlight`, not while frozen or in a bubble) and rising gas bubbles add the sum to that step's movement (it never
  builds up in their velocity). `Pull.mouth` is the usual mouth shape.
- `targetBoxes()`: several boxes fire can touch. The flight burst (`PlayerFlight:updateBursts`) and `Explosions`
  (`Explosions.entDist`, also for `onBlastOpen`) use them when an entity has them.
- `pa.heavyT` (PlayerFlight): heavier for a moment.
- `Bubble:swallow()` (gasbubble): removed without fire, releasing its rider.

## Tests

- `run.sh swampsucker_rules` (`CASE=name`): `vida`, `tiron`, `traga`, `chapa`, `enciende` (incl. one hit per choke),
  `boquilla`, `devuelta`, `explosion`, `soplar`, `plasta` (incl. heavy flight), `tronco`, `contacto`, `fase2`, `huye`,
  `paquete`, `risa`, `rodear` (the nozzle rests with the player behind, one can fly over it, and it crosses if one stays there), `cruza`, `etapa_jefe` (a simple pilot reaches the arena on the real stage without dying, the forced
  win opens the walls, the goal is reached).
- `run.sh boss_intro LEVEL=assets/levels/pantano_chupacienagas.json SECS=40` (order, frozen, silence, sounds, respawns).
- `run.sh boss_frames LEVEL=assets/levels/pantano_chupacienagas.json FX=1 ZONE=1 HOVER=1 STATES=intro,idle,suck_warn,suck,choke,dying_hold,fleeing`
  (the harness bursts it whenever it has gas); `RAGE=1 NOBOMB=1 STATES=blow_warn,blow` for phase 2.
- `flappy_campaign` checks the stage as a boss node of the pending zone.

## SP / server / client

Shared simulation: the pull, the swallow, the fire rules and the spits run the same in SP and on the server. Everything
drawn comes from `state`, `deadTimer`, `x, y`, `facing` and `netPackExtra` = { laughT, nozzle x, nozzle y, gas, face,
flee x, flee y } (the nozzle is interpolated). Protocol 180 (new types `swampsucker`, `swampspit`).

## How to extend

Numbers live in `T`. A new fire source only needs to call `damage(n, kind)` with a kind in `FIRE` (`special`,
`reflect`, `blast`). Anything else that should suck or blow: give it `pullAt`.

## Decisions

- Damage ONLY while choking (the user's no-bypass rule): the fight is the gas. Approved by the user with the design.
- The ignite bang counts as a normal hit, before the choke, so each choke = 2 + one more hit (about 3 chokes for 12 hp).
- The minion id is `swampspit` (the design called it `mudblob`): one type for the blob and the log.

## History

- 0.6.19, the user: "the vacuum's mouth, always following the monster, makes it impossible, if it ends up behind, to get in front or to
  manoeuvre around the machine, which is awkward and somewhat unfair" -> the nozzle rests while nobody is in front of it. And the
  Evil Monster's laugh is animated like the Mirror's; its own theme `swampsucker_boss`.

- 0.5.342: first version (art approved by the user from the preview). The user played it: "todo ok".
