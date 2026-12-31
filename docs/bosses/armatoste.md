# The Contraption (`armatoste`)

The Ocean's boss and the LAST fight of the Flappy campaign (zone 6): what was left of the Evil Monster's five machines, bolted together and hanging from the Net-Copter's rotor.
Names: «EL ARMATOSTE» in Spanish, "THE CONTRAPTION" in English (`boss.armatoste`). Flappy levels only (`flappyOnly`, category `Flappy`).
Design: [flappy-zone-6-ocean](../design/flappy-zone-6-ocean.md).

**In one line:** it does everything the others did, and it falls the way the first one did: give it back its own bomb. Then he comes back without the machine, and he can return the bomb too.

Try it: Free Play → FLAPPY tab → `oceano_armatoste`, or `love . --editor tools/levelgen/arenas/ArmatosteArena.json`.

## Files

| File | What |
|---|---|
| `src/world/entities/types/bosses/armatoste.lua` | the boss (tuning table `T` at the top: every number below); extends [EvilMachine](system.md#the-evil-monsters-machines) |
| `src/world/entities/types/bosses/armatoste_duel.lua` | PART of it: the change of phase and [the duel](#the-fight-part-2-the-duel) |
| `src/world/entities/types/traps/netshot.lua`, `loglob.lua`, `junklob.lua` | its nets, logs and scrap (reserve minions) |
| `src/world/entities/types/mechanisms/quarry.lua` | the arena's floor: an area with no sea (`drySea`), the coast of the fortress island and its quarry. The bottom edge there is the Valley's. Always drawn ×4: a wider area repeats the pit's middle, never stretches (0.6.50) |
| `src/world/entities/types/traps/cannonball.lua`, `traps/glowbomb.lua` | its shots and planks (the gunboat's ball), and the Net-Copter's bomb, reused |
| `src/world/systems/Racket.lua` | the racket that returns its shots |
| `tools/art/bosses/make_armatoste.py` | art (`--apply`; preview in `FlappyMonster_pruebas/armatoste/`) |
| `tools/sounds/oceano.py` | `engineHit`, `engineStart`, `plateOff`, `quarryThud` |
| `tools/levelgen/arenas/ArmatosteArena.json` | test arena, by `make_armatoste_arena.py` |
| `assets/levels/oceano_armatoste.json` | its stage, by `tools/levelgen/levels_flappy_oceano_boss.py` |

Art (×6, facing LEFT), `assets/images/bosses/armatoste/`: `hull-Sheet` 64x56 ×3 (one per phase), `engine-Sheet` 15x15 ×3 (on ×2, stopped), `rotor-Sheet` 64x56 ×4, `saw-Sheet` 17x17 ×2, `lamp-Sheet` 11x11 ×2,
`parts`, `pilot_fall-Sheet` 28x32 ×3; for the duel `pack-Sheet` 29x27 ×4 (rotor broken, then turning) and `brolly-Sheet` 33x33 ×7 (held, back, swing, thrust, shield, spinning ×2). The entity = (32, 30). Engine centre (46, 33), cannon (1, 26), nozzle (2, 37), lamp (33, 49), saw (17, 47), pilot (35, 8).

## The fight, part 1: the machine

Hp 14 + 5 per extra player (`bossHp` scales it). Phase 2 at ≤ 2/3, phase 3 at ≤ 1/3; at each change a plate falls off and shows what was under it. States: `dormant → intro → ready → stand → <attack> →
stand …`; a returned bomb → `stalled → recover → stand`; the last hit → [the duel](#the-fight-part-2-the-duel). Values with slashes = phase 1 / 2 / 3.

- **Stand** (1.7 / 1.4 / 1.2 s): it sways at one side of the arena, 220 px from the edge. EVERY OTHER round it throws ONE GLOWING BOMB in an arc at the player.
- **The opening** (`stalled`, 4.4 / 4.1 / 3.9 s): rise into the bomb and it goes into the ENGINE, which glows in the same colour, whatever the machine was doing. **The bomb takes no life**: it knocks the
  machine out. The rotor stops, it hangs, smokes and does nothing. Only now does the burst hurt it, once per opening (0.9 s later it recovers). Otherwise it clangs.
- **The marks** (`useMarks`, [system](system.md#what-opens-it-0639)): with a bomb in the air, blue over the machine; by the bomb, gold when it is within reach.
- **Decks** (in order, never random): 1 volley, logs, charge, nets · 2 suck, nets, gale, charge, logs, volley · 3 light, logs, charge, gale, volley, suck, nets, charge.

| Attack | Phases | Rule |
|---|---|---|
| Volley | 1-3 | 0.7 s of warning; 5 balls in a fan with one missing, 2 / 2 / 3 times. The hole is next to the ball that goes to you |
| Charge | 1-3 | 1.25 s with its lane drawn; it crosses with the Pine-Chopper's saw at 520 / 560 / 600 px/s, along the top or the bottom, where you are. It turns once per crossing |
| Nets (`nets_warn`, `nets`) | 1-3 | the Net-Copter's: 2 / 3 / 3 at your height, 0.55 s apart; the last one of phase 3 is a fan of three. Keep moving the same way and they miss |
| Logs (`logs`) | 1-3 | the Pine-Chopper's: 4 / 5 / 5 of 7 columns, each with its mark; one over you, a free column beside it. It does not stop: the next attack comes with them in the air |
| Suck | 2, 3 | 3 s: the Swamp-Sucker's nozzle pulls you in, less than you can fly (the anchor halves it), and planks come from behind |
| Gale (`gale`) | 2, 3 | 3.2 s: the rotor blows you down and away (120, 135 px/s), with 3 / 4 planks. White streaks show where to; it fades in |
| Light | 3 | 5 s: the Ice-Breaker's lamp follows you at 46° per second. Lit for 0.55 s, it fires at you |

- **Racket:** a returned ball takes 1 at any time and does not stop it. It helps, it does not replace the bomb.
- **Contact:** hull, seat and saw −1 and a push; harmless while stopped and recovering. Never stomped.
- **Intro** (6.6 s): it flies in, he laughs, throws a bomb up… and it lands on his own engine. That is the lesson.

## The fight, part 2: the duel

`types/bosses/armatoste_duel.lua`, with the [fake defeat](system.md#fake-defeat-and-second-zone-a-final-bosss-phase-2) hooks. The hit that would end the machine does not end HIM:

1. `p2_break` (1.7 s): it blows up all over. `p2_fall` (2.6 s): it falls into the quarry in pieces, he falls after it, and the music stops.
2. `p2_rise` (3.2 s): he comes BACK, in person: the rotor strapped to his back and his old umbrella. Another bar fills up (hp 9 + 3 per extra player), with his own name (`boss.miniboss1`) and his own music.
   Nothing hurts anybody during the change, and what was in the air disappears.

He is small and fast, and he stops everything with the umbrella (`shieldT`, a clang) except when he is dizzy. Pairs = above half life / at half or less.

| Attack | Rule |
|---|---|
| **The rally** (`d_serve`), the only opening | he serves a glowing bomb. Return it, and he BATS IT BACK, faster (1 time / 2 times). The next one hits him in the face: dizzy (`stalled`, 3.6 s), no life lost. Then the burst |
| Thrust (`d_dash_warn` → `d_dash`) | a dotted line from him to you; it locks (red) at 0.5 s, and at 0.95 / 0.8 s he runs along it at 820 / 940 px/s to the other side |
| Umbrella (`d_throw_warn` → `d_throw`) | he throws it: it goes round the ellipse drawn on the screen and comes back to his hand (2.5 / 2.1 s). The middle is safe |
| Pinwheel (`d_spin`) | 2 / 3 wheels of 9 balls; each goes through the gaps of the one before |
| Scrap (`d_junk`) | his machine comes back in pieces: 5 columns with marks, like the logs (`traps/junklob.lua`). He goes on with the next attack |

- **Racket:** a returned ball takes 1, as before.
- **Defeat:** the umbrella turns inside out and he FALLS INTO THE QUARRY. He does not die: that is where Adventure starts.
- **The stage ends there (0.6.83), with one player.** `AR:stageOver()` is true once he has landed; `AdventureState:_stageEnding` asks every boss that has that hook. From his last hit on nothing hurts the player
  (`player.safe`, no blinking), the level clock stops (the 10-minute limit cannot kill either) and touching the goal does nothing. If the player was dying, the stage waits for the respawn. Then: a white flash and the film (`args.bossFilm`, the first time in the campaign), or the usual
  victory (repeats, Free Play, boss test). **Online the goal still ends it**: it gives out the places.

## The stage

`oceano_armatoste`, `bossPar` 240 (130 before the duel): 6 gaps with one tide, two fish, one gunboat and one waterspout, 3 charges, 1 food, 6 motes. Then the arena (one screen) over the quarry, and the goal (used online only since 0.6.83).
Music: `flappy_oceano` "Tierra a la Vista" on the way; `tuffi` against the machine, which the user reserved for the final battle; silence while it falls; `evil_duel_boss` in the duel.

## SP / server / client

Shared simulation. Drawn from `state`, `deadTimer`, `x, y` and `netPackExtra` (lamp angle, lane, missing ball; in the duel, `duel`, `swingT`, `shieldT` and the 5 numbers of `path`, so a client draws the same line and the same ellipse). Protocol 197.

## Tests

- `run.sh armatoste_rules` (`CASE=name`): one case per rule above. `ocasion`: whoever gets under the bomb and rises returns it, in the five difficulties. `etapa_jefe`: a simple pilot reaches the arena; once
  beaten, the goal. `redes`, `troncos`, `vendaval`, `duelo`,
  `paragolpe`, `peloteo`, `estocada`, `lanzado`: the new attacks and the duel. `pelea` (`SEED=`, `DIFF=`, `TRACE=1`): a pilot that sees what is coming and dodges it wins in 200-265 s in normal (the duel, about
  half) with 2-6 hits and 1-3 deaths, over 6 seeds; in 0.6.44 one that only flapped won in 41 s with 0 hits. It says that it can be won, not that it is fun or how hard it feels.
- `run.sh boss_intro LEVEL=tools/levelgen/arenas/ArmatosteArena.json SECS=40`; `run.sh boss_window` includes it.
- `run.sh boss_frames LEVEL=tools/levelgen/arenas/ArmatosteArena.json FX=1 ZONE=1 HOVER=1 HUD=1 STATES=intro,volley,charge,stalled,fleeing` (it returns the bombs by itself); `RAGE=0.3` = 30 % of its life: phase 3; `DUEL=1`: straight to the duel (`NOBOMB=1` lets him go through all his attacks).

- `run.sh flappy_finale` (`CASE=name`): the end of the stage, the film, the results and the "Adventure unlocked" screen, in the real game.

## Decisions

- The user's corrections to the earlier bosses apply from the start: easy to open, it shows what to do, one turn per crossing, and the pilot's face is never blank (dizzy when it stops).
- The bomb takes no life, in either part (the user, 0.6.45): it only opens the window. Hp went from 20 to 14, because every point now has to come from a burst.
- The bomb comes every other round, in every phase: the way to open it never depends on the attack that comes up, but there is a full attack without a gift in between.
- **Online, the duel changes target at each attack** (`AR:duelTarget`, 0.6.55; approved with [flappy-online](../design/flappy-online.md)): whoever
  has gone longest without being the target, then the nearest; kept until the attack ends, the rally included. Nobody can hide
  behind the rest. With one player nothing changes. Test: `armatoste_rules CASE=turnos`.
- The duel has ONE opening, the same idea as the machine's with one more step: the player has already learned it.
- Everything in the duel is drawn before it hurts: the line, the ellipse, the marks.
- The marks go outside the machine and the bomb, never on them ([system](system.md#where-the-marks-go-0647)).

## History

- 0.6.44: first version, built without stops at the user's request (2026-12-23: "empieza con la zona 6 de la misma forma que hiciste la zona 5"). 
- 0.6.45, the user after playing it: "El boss final, literalmente boss final es increiblemente facil, casi ni hace nada, facilmente el boss mas facil del juego", and three proposals, all built: (a) "que la bomba no haga
  daño, lo noquea y pone debilitado (para golpearlo) pero no le hace daño" · (b) "Más ataques, solo tiene 3 creo" → nets, logs and gale, and shorter rests · (c) "al igual que los bosses finales del modo
  aventura propongo que el evil monster tenga una fase 2 "diferente"" → the duel. **The new version has not been played by the user yet.**
- 0.6.46, the duel's own music. The user: "Para el tema de la fase 2 del boss propongo un remix (mas remixeado que el que ya se usa para el evil boss en el modo aventura) de el tema del evil monster en el modo aventura y tuffi."
  → `evil_duel_boss` "Cara a Cara" (0.6.45 used `evil_monster_boss`), by a fresh agent, checked by numbers only. **The user keeps it** ("Que se quede como esta"): version A.
- 0.6.83, the end of the stage. The user (2026-12-30): "la cinematica del final deberia iniciar una vez el evil monster caiga al "vacio"" (it used to start after flying to the goal). First release of
  [the finale rework](../design/flappy-final-boss-rework.md), approved; the machine and the duel themselves have not changed yet.
