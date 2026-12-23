# The Contraption (`armatoste`)

The Ocean's boss and the LAST fight of the Flappy campaign (zone 6): what was left of the Evil Monster's five machines, bolted together and hanging from the Net-Copter's rotor.
Names: «EL ARMATOSTE» in Spanish, "THE CONTRAPTION" in English (`boss.armatoste`). Flappy levels only (`flappyOnly`, category `Flappy`).
Design: [flappy-zone-6-ocean](../design/flappy-zone-6-ocean.md).

**In one line:** it does everything the others did, and it falls the way the first one did: give it back its own bomb.

Try it: Free Play → FLAPPY tab → `oceano_armatoste`, or `love . --editor tools/levelgen/arenas/ArmatosteArena.json`.

## Files

| File | What |
|---|---|
| `src/world/entities/types/bosses/armatoste.lua` | the boss (tuning table `T` at the top: every number below); extends [EvilMachine](system.md#the-evil-monsters-machines) |
| `src/world/entities/types/mechanisms/quarry.lua` | the arena's floor: an area with no sea (`drySea`), the coast of the fortress island and its quarry. The bottom edge there is the Valley's |
| `src/world/entities/types/traps/cannonball.lua`, `traps/glowbomb.lua` | its shots and planks (the gunboat's ball), and the Net-Copter's bomb, reused |
| `src/world/systems/Racket.lua` | the racket that returns its shots |
| `tools/art/bosses/make_armatoste.py` | art (`--apply`; preview in `FlappyMonster_pruebas/armatoste/`) |
| `tools/sounds/oceano.py` | `engineHit`, `engineStart`, `plateOff`, `quarryThud` |
| `tools/levelgen/arenas/ArmatosteArena.json` | test arena, by `make_armatoste_arena.py` |
| `assets/levels/oceano_armatoste.json` | its stage, by `tools/levelgen/levels_flappy_oceano_boss.py` |

Art (×6, facing LEFT), `assets/images/bosses/armatoste/`: `hull-Sheet` 64x56 ×3 (one per phase), `engine-Sheet` 15x15 ×3 (on ×2, stopped), `rotor-Sheet` 64x56 ×4, `saw-Sheet` 17x17 ×2, `lamp-Sheet` 11x11 ×2,
`parts`, `pilot_fall-Sheet` 28x32 ×3. The entity = (32, 30). Engine centre (46, 33), cannon (1, 26), nozzle (2, 37), lamp (33, 49), saw (17, 47), pilot (35, 8).

## The fight

Hp 20 + 6 per extra player (`bossHp` scales it). Phase 2 at ≤ 2/3, phase 3 at ≤ 1/3; at each change a plate falls off and shows what was under it. States: `dormant → intro → ready → stand → <attack> →
stand …`; a returned bomb → `stalled → recover → stand`; `→ dying_hold → fleeing → dead`. Values with slashes = phase 1 / 2 / 3.

- **Stand** (2.3 / 2.1 / 1.9 s): it sways at one side of the arena, 220 px from the edge, and throws ONE GLOWING BOMB in an arc at the player, every round.
- **The opening** (`stalled`, 4.6 / 4.3 / 4.0 s): rise into the bomb and it goes into the ENGINE, which glows in the same colour: −2, whatever the machine was doing. The rotor stops, it hangs, smokes and
  does nothing. Only now does the burst hurt it, once per opening (0.9 s later it recovers). Otherwise it clangs.
- **The marks** (`useMarks`, [system](system.md#what-opens-it-0639)): with a bomb in the air, blue on the engine; on the bomb, gold when it is within reach.
- **Volley** (0.7 s of warning): 5 balls in a fan with one missing, 2 / 2 / 3 times. The hole is next to the ball that goes to you: you always have to move, never far.
- **Charge** (1.25 s with its lane drawn): it crosses with the Pine-Chopper's saw at 520 / 560 / 600 px/s, along the top or the bottom, where you are. It turns once per crossing.
- **Suck** (phases 2 and 3, 3 s): the Swamp-Sucker's nozzle pulls you in, less than you can fly (the anchor halves it), and planks come from behind.
- **Light** (phase 3, 5 s): the Ice-Breaker's lamp follows you at 46° per second. Lit for 0.55 s, it fires at you.
- **Racket:** a returned ball takes 1 at any time and does not stop it. It helps, it does not replace the bomb.
- **Contact:** hull, seat and saw −1 and a push; harmless while stopped and recovering. Never stomped.
- **Intro** (6.6 s): it flies in, he laughs, throws a bomb up… and it lands on his own engine. That is the lesson.
- **Defeat:** the rotor stops, it falls apart, he opens the old umbrella, it turns inside out, and he FALLS INTO THE QUARRY. He does not die: that is where Adventure starts.

## The stage

`oceano_armatoste`, `bossPar` 130: 6 gaps with one tide, two fish, one gunboat and one waterspout, 3 charges, 1 food, 6 motes. Then the arena (one screen) over the quarry, and the goal.
Music: `flappy_oceano` "Tierra a la Vista" on the way; `tuffi` in the fight, which the user reserved for the final battle.

## SP / server / client

Shared simulation. Drawn from `state`, `deadTimer`, `x, y` and `netPackExtra` (lamp angle, lane, missing ball). Protocol 196.

## Tests

- `run.sh armatoste_rules` (`CASE=name`): one case per rule above. `ocasion`: whoever gets under the bomb and rises returns it, in the five difficulties. `etapa_jefe`: a simple pilot reaches the arena; once
  beaten, the goal. `pelea`: a pilot that only flaps beats it in 41 s with 5 openings and 0 hits. It says that it can be won, not that it is fun or how hard it feels.
- `run.sh boss_intro LEVEL=tools/levelgen/arenas/ArmatosteArena.json SECS=40`; `run.sh boss_window` includes it.
- `run.sh boss_frames LEVEL=tools/levelgen/arenas/ArmatosteArena.json FX=1 ZONE=1 HOVER=1 HUD=1 STATES=intro,volley,charge,stalled,fleeing` (it returns the bombs by itself); `RAGE=0.3` = 30 % of its life: phase 3.

## Decisions

- The user's corrections to the earlier bosses apply from the start: easy to open, it shows what to do, one turn per crossing, and the pilot's face is never blank (dizzy when it stops).
- Hp 20 (the first draft had 18): it has three phases and a returned bomb already takes 2.
- The bomb is thrown in every phase and at every stand: the way to open it never depends on the attack that comes up.
- The mark's arrow is beside the engine, so that it does not cover his face.

## History

- 0.6.44: first version, built without stops at the user's request (2026-12-23: "empieza con la zona 6 de la misma forma que hiciste la zona 5"). **Not played by the user yet.**
