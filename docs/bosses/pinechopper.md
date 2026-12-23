# The Pine-Chopper (`pinechopper`)

The Taiga's boss, the fourth of the Flappy campaign (zone 4): a sawmill that walks on two STILTS, with a huge SAW in front, the open mouth of
its BOILER on top and the Evil Monster driving. Names: «TALAPINOS» in Spanish, «PINE-CHOPPER» in English (`boss.pinechopper`). Flappy levels only
(`flappyOnly`, category `Flappy`). Binding design: [flappy-plan-8-pine-chopper](../design/flappy-plan-8-pine-chopper.md).

**In one line:** the zone taught you to look up; make IT forget to: drop a snowy branch on its boiler while it charges under it.

Try it: Free Play → FLAPPY tab → `taiga_talapinos`, or `love . --editor tools/levelgen/arenas/PinechopperArena.json`.

## Files

| File | What |
|---|---|
| `src/world/entities/types/bosses/pinechopper.lua` | the boss (tuning table `T` at the top: every number below); extends [EvilMachine](system.md#the-evil-monsters-machines) |
| `src/world/entities/types/traps/loglob.lua` | the log it throws (`loglob`, a reserve minion): a `Dropper` that falls once, with the chute's hit and sprite |
| `src/world/entities/base/Dropper.lua` | what drops things; new hook `onDropped`: its load can land on a body |
| `src/world/entities/types/traps/snowbranch.lua` | the two branches of the arena, the same as in the stages |
| `src/world/entities/types/traps/glowbomb.lua` | the Net-Copter's bomb, reused |
| `tools/art/bosses/make_pinechopper.py` | art (`--apply` → `assets/images/bosses/pinechopper/`, all ×6; preview in `FlappyMonster_pruebas/talapinos/`) |
| `tools/sounds/pinechopper.py` | its 6 sounds (`--apply` → `assets/sounds/bosses/pinechopper/`) |
| `tools/levelgen/arenas/PinechopperArena.json` | test arena, by `make_pinechopper_arena.py`: 40x11, deep snow, zone columns 17-36, two pines with their branches |
| `assets/levels/taiga_talapinos.json` | its stage, by `tools/levelgen/levels_flappy_taiga_boss.py` |

Art (×6, facing LEFT; frame size, frames): `machine-Sheet` 52x40 ×4 (whole, phase 2, each jammed), `saw-Sheet` 23x23 ×4 (3 turning, 4 stopped under snow),
`umbrella-Sheet` 28x15 ×2 (open, inside out), `stilt` 5x9 (repeated down to the snow), `foot` 13x3, `parts` 16x16 ×4, `pilot_flee-Sheet` 36x30 ×2. Machine
centre = the entity = (26, 20); saw at (0, 12), umbrella at (13, -8), pilot at (36, 1), stilts at x 22 and 40 from y 38.

## The fight

Hp 12 + 4 per extra player (`bossHp` scales it). Phase 2 at ≤ 50 %. States: `dormant → intro → ready → walk → stand → throw | saw_warn → saw → stand …`
(phase 2: `saw_warn → saw → saw_warn → saw`); a load of snow → `jam → shake → walk → stand`; `→ dying_hold → fleeing → dead`.

- **Stand** (2.4 / 1.6 s): at one side, 170 px from the edge, never under a branch. Logs and saw take turns. Before a saw it lobs one GLOWING BOMB.
- **Logs** (`throw`): up out of the screen; each peeks at the top while a mark blinks on the snow for 0.8 s, then falls (−1). Phase 1: 3, on the player and 200 px to
  each side, 0.35 s apart. Phase 2: 5 of 6 lanes, 0.12 s apart; the free lane is 1 or 2 lanes from the player. The umbrella sheds them, the burst breaks them, the pines do not stop them.
- **Saw:** `saw_warn` 1.3 s: it locks the player's height (dotted line, `laneY`) and moves there in 0.6 s; then it crosses at 360 px/s (−1). There is always room over
  or under it. In phase 2 it comes back at a new height, announced again.
- **The opening** (`jam`, 4.5 / 4 s): a branch's load landing on it (`onDropped`) puts the boiler out. It stops where it is, harmless. Only now can it be hurt: the
  burst deals its charge, a returned bomb 2, one hit per opening (0.9 s later it moves on). Otherwise it clangs. Its own logs do not jam it.
  In Normal, fly under the branch on its side between 0.3 and 1.5 s after the warning starts (until the saw sets off), or under the far one from 1.7 to 3 s.
- **The branches always count** (0.6.39): when the saw revs, the empty ones of its zone fill up (`fillBranches`, once per pass). If a player is already under one, which
  would set it off too soon, it waits until the snow would hit.
- **The mark** (0.6.39, `useMarks`, [system](system.md#what-opens-it-0639)): under each branch it still has ahead, blue = here, gold = flying under it NOW jams it.
  `snowWouldHit` works out where the machine will be while the snow falls. Also in the intro, under the branch that is about to fall on it.
- At 1 s of the jam it coughs a bomb at the player: with no charge left there is still a way.
- **Umbrella** (`umb`, phase 2): opens when it shakes the snow off. The first load, a returned bomb or a burst turns it inside out (and that hit does nothing else); the next load jams.
- **Contact:** saw and cabin −1 and a push; the stilts, nothing; harmless while jammed and shaking. Never stomped.
- **Intro** (4.6 s): it walks in, stops under a branch and gets the snow on top: it coughs, shakes it off and the Evil Monster shakes his fist. **Defeat:** the boiler
  bursts and he FLEES floating under the umbrella. No death sprite.

The arena needs snowy branches inside the boss zone: without them it cannot be hurt.

## The stage

`taiga_talapinos`, `bossPar` 100: 6 gaps every 8 columns with one of each thing (two branches, one drip, a chute, a saw), 3 charges, 1 food, 6 motes. Then the arena (one
screen; pines at columns 8 and 13 of it, one row high, each with a branch outwards) and the goal. Music:
`flappy_taiga` on the way, `pinechopper_boss` "¡Árbol Va!" in the fight (0.6.37).

## SP / server / client

Shared simulation. Drawn from `state`, `deadTimer`, `x, y` and `netPackExtra` = { laughT, face, side, laneY, umbrella, flee x, flee y }. The stilts reach the snow from
wherever the body is. A `Dropper` now sends where its load landed (`hitY`): before, online, the splash of a branch was drawn at the branch. `loglob` adds its
column, where it was thrown from and when it appears. Protocol 194.

## Tests

- `run.sh pinechopper_rules` (`CASE=name`): one case per rule above, plus `etapa_jefe` (a simple pilot reaches the arena without dying; once beaten, the goal) and
  `pelea` (a pilot that only flaps beats it on the real arena with the branches; `TRACE=1`): 86 s, 6 jams, 2 deaths. It says that it can be won, not that it is fun.
- `run.sh boss_intro LEVEL=tools/levelgen/arenas/PinechopperArena.json SECS=40`.
- `run.sh boss_frames LEVEL=tools/levelgen/arenas/PinechopperArena.json FX=1 ZONE=1 HOVER=1 STATES=intro,walk,stand,throw,saw_warn,saw,jam,shake` (it sets the branch off and
  bursts it); `RAGE=1` phase 2; `STATES=dying_hold,fleeing`.

## Decisions

- Flappy is not playable online yet. When it is, the client needs its entities in `level.liveEntities`, or the mark under the branches will not be drawn there.
- Nothing but the snow opens it: the zone's idea cannot be skipped.
- The first side is always the right one (the design said random): from its intro, walking to the left would run over players who have just been released.
- It does not cut a pine down in the intro (the design did): the branch falling on it is the lesson, and one thing at a time reads better.

## History

- 0.6.39, the user after playing it in the campaign: "que el boss de la taiga sea un poco mas facil de atascar, ahora cuesta un poquito y si estas despistado ni te das cuenta de que
  tienes que hacer". The snow takes over 1 s to reach it, so the branch on its side had to be set off before the saw moved (last moment 0.80 s into a 1 s warning), and just flying around left the
  branches empty for 4 s. Warning 1.0 → 1.3 s, crossing 420 → 360 px/s, 24 px of margin for the snow, branches that refill, and the mark. Time to set a branch off, without
  difficulty: near 0.88 → about 1.3 s, far 1.04 → about 1.3 s. The snow is still the only way to open it. The user played it (2026-12-23): "Todo ok".
- 0.6.35: first version. The user approved the design with "Si, aprobado, construye el Talapinos y su nivel" (2026-12-23). The user played it the same day: "Todo ok, sigue con el mapa y la tienda de la Taiga".
