# The Contraption (`armatoste`)

The Ocean's boss and the LAST fight of the Flappy campaign (zone 6): what was left of the Evil Monster's five machines, bolted together and hanging from the Net-Copter's rotor.
Names: «EL ARMATOSTE» in Spanish, "THE CONTRAPTION" in English (`boss.armatoste`). Flappy levels only (`flappyOnly`, category `Flappy`).
Design: [flappy-zone-6-ocean](../design/flappy-zone-6-ocean.md).

**In one line:** give it back its own bombs until half life; then there are no more bombs, and you blow its weapons off one by one while they glow. Then he comes back without the machine, and he can return the bomb too.

Try it: Free Play → FLAPPY tab → `oceano_armatoste`, or `love . --editor tools/levelgen/arenas/ArmatosteArena.json`.

## Files

| File | What |
|---|---|
| `src/world/entities/types/bosses/armatoste.lua` | the boss (tuning table `T` at the top: every number below); extends [EvilMachine](system.md#the-evil-monsters-machines) |
| `src/world/entities/types/bosses/armatoste_rage.lua` | PART of it: the turn, the weapons, the last stand |
| `src/world/entities/types/bosses/armatoste_draw.lua` | PART of it: everything it draws |
| `src/world/entities/types/bosses/armatoste_duel.lua` | PART of it: the change of phase and [the duel](#the-fight-part-2-the-duel) |
| `src/world/systems/Barrage.lua` | the bullet patterns of the duel ([barrage](barrage.md)) |
| `src/world/entities/types/traps/netshot.lua`, `loglob.lua`, `junklob.lua` | its nets, logs and scrap (reserve minions) |
| `src/world/entities/types/mechanisms/quarry.lua` | the arena's floor: an area with no sea (`drySea`), the coast of the fortress island and its quarry. The bottom edge there is the Valley's. Always drawn ×4: a wider area repeats the pit's middle, never stretches (0.6.50) |
| `src/world/entities/types/traps/flakshell.lua` | the shell that bursts at a mark (extends the cannonball) |
| `src/world/entities/types/traps/cannonball.lua`, `traps/glowbomb.lua` | its shots, planks and scrap (the gunboat's ball; `shoot(…, spd, life)` = it fades after `life` s), and the Net-Copter's bomb, reused (`owner:bombHomes()` = returned, it chases its owner) |
| `src/world/systems/Racket.lua` | the racket that returns its shots (`racketBoxes`: what they hit, when it is not what the burst hits) |
| `tools/art/bosses/make_armatoste_machine.py` | the machine's art (`--apply`; `SHEETS=1` = all its sheets; preview in `FlappyMonster_pruebas/armatoste/nuevo/`) |
| `tools/art/bosses/make_armatoste.py` | the duel's art, engine, rotor and parts (`--apply`) |
| `tools/sounds/oceano.py` | `engineHit`, `engineStart`, `plateOff`, `quarryThud`, `weaponHot`, `weaponBlast`, `flakBurst`, `chainShot`, `fireVent`, `orbCharge`, `orbShot`, `stormRise` |
| `tools/levelgen/arenas/ArmatosteArena.json` | test arena, by `make_armatoste_arena.py` |
| `assets/levels/oceano_armatoste.json` | its stage, by `tools/levelgen/levels_flappy_oceano_boss.py` |

Art (×6, facing LEFT), `assets/images/bosses/armatoste/`: `hull-Sheet` 64x60 ×15 (damage 0-3 × jaw closed / half / open, then eyes off: whole, dented, skeleton). Loose pieces, each with whole / hot / cracked:
`cannon-Sheet` 27x27 (9 angles × 3), `launcher-Sheet` 17x13, `nozzle-Sheet` 13x17, `saw-Sheet` 21x21 (2 × 3), `lamp-Sheet` 15x15 (off, on, hot, cracked); `stump-Sheet` 13x13 ×5 (what is left of each), `pieces-Sheet` 21x21 ×6 (what
falls: the plate and the weapons, burnt). Also `flame`, `vent`, `grille`, `pipes`, `rack`, `lift`, `ring`, `joint`, `beam`, `link`, `engine`, `rotor`, `parts`. Duel: `pack-Sheet` 29x27 ×4 and `brolly-Sheet` 33x33 ×7, `orb-Sheet` 9x9 ×4 (a pattern bullet, at ×4: faint, alive ×2, fading),
`pilot_fall-Sheet` 28x32 ×3. `world/flappy/`: `flakshell-Sheet`, `flakmark-Sheet`. The entity = (32, 30); the anchors are `AR.ANCHORS`.

## The fight, part 1: the machine

Rebuilt in 0.6.84 ([design](../design/flappy-final-boss-rework.md)). Hp 24 + 9 per extra player (`bossHp` scales it). `phase()`: 1 above 75 %, 2 from 75 %, 3 = the second half (≤ 50 %). States:
`dormant → intro → ready → stand → <attack | swap> → stand …`; a returned bomb → `stalled → recover → stand`; half life → `turn` → `stand …`; no weapons left → `last_warn → last → … → hang`; the last hit →
[the duel](#the-fight-part-2-the-duel). Values with slashes = phase 1 / 2 / 3.

**It hardly ever stops** (only while the chain saw is out). `AR:cruise` flies it between points of its half of the arena (200 / 230 / 250 px/s; slower during some attacks, `T.PACE`), one in two at your height. After two attacks on the same side it crosses
(`swap_warn` 0.85 s → `swap`), always along the lane where you are NOT, drawn before. `T.HOLD` 0.9 / 0.75 / 0.6 s between attacks. The cannon turret follows you (`gunA`).

### The first half: its bombs

- EVERY OTHER round it throws ONE GLOWING BOMB in an arc at the player. Rise into it and it HOMES into the engine (`AR:bombHomes`), whatever the machine is doing.
- **The opening** (`stalled`, 4.2 / 4.0 s). The bomb takes no life: it knocks the machine out. The burst then takes 2 per charge, at most a third of its life, once per opening. Otherwise it clangs.
- **The marks** (`useMarks`, [system](system.md#what-opens-it-0639)): with a bomb in the air, blue over the machine; by the bomb, gold when it is within reach.
- At 75 % a plate falls off and shows the nozzle and the lamp: two more attacks, and attacks IN PAIRS.
- **No hit goes below half life.** Reaching it starts the turn, always.

### The turn (`turn`, 2.6 s)

The bomb goes off in his hands, the bomb rack and the engine blow up, the jaw opens and all five weapons come out glowing red. Nobody is hurt. It says two things without words: no more bombs, and hit what glows.
There is never another bomb from the machine.

### The second half: blow its weapons off (`armatoste_rage.lua`)

- Weapons: 1 cannon · 2 net launcher · 3 saw · 4 nozzle · 5 lamp · 6 the engine (last stand only). After an attack, the weapon that made it OVERHEATS for 2.5 s (`h1…h6`) with a gold arrow on it. Only then can the burst
  hurt it, and the machine keeps moving. Cold, it clangs. 0.35 s of grace after cooling (whoever fired saw it red).
- Each takes `wmax` hits (`u1…u6`): 2, and 1 more for every 2 extra players. One charge = one hit; one burst, one weapon (the nearest to where it lands). First hit: cracked. Last: it blows up, **its attack is gone for
  good**, and it drops a flap charge. The machine's life is what its weapons have left.
- A ball returned with the racket cracks the first weapon left, hot or not; it cannot finish the engine.
- **Its state changes the fight** (`lost()` = weapons blown off): 6 % faster for each one; from 2, always in pairs and with FIRE from the exhausts (`ventT`); with 4, SCRAP RAIN after each attack.
- With one weapon left it rests 1.4 s: the scrap crossing waits, or the glow would be wasted (the test pilot was stuck there for 190 s with 0.45 s).
- **The last stand:** no weapons. It bounces 3 times across the arena, each line drawn first with what its body sweeps on each side (`AR:sweep`; `last_warn` 1.05 / 0.9 s), spitting spirals of scrap; then it hangs with its engine red (`hang`, 3 s). Two hits. Miss them and it starts again.

### Attacks

Decks in order, never random (`T.DECK`); in the second half, only what its weapons still allow (`AR:deck`).

| Attack | Phases | Weapon | Rule |
|---|---|---|---|
| Volley | 1-3 | cannon | 0.7 s of warning; 5 balls in a fan with one missing, 2 / 2 / 3 times. The hole is next to the ball that goes to you |
| Flak | 1-3 | cannon | 2 / 3 / 3 shells to MARKED places (the first, where you are), 1.05 s later each bursts into 6 short-lived balls. A burst or the racket breaks it before (`traps/flakshell.lua`) |
| Nets | 1-3 | launcher | 2 / 3 / 3 at your height, 0.55 s apart; the last one of phase 3 is a fan of three. Keep moving the same way and they miss |
| Charge | 1-3 | saw | 1.15 s with its lane drawn; it crosses at 540 / 580 / 620 px/s where you are |
| Chain saw (`chain`) | 1-3 | saw | a dotted line through you, locked (red) at 0.45 s; at 0.95 s the saw goes 760 px along it and comes back |
| Suck | 2, 3 | nozzle | 3 / 2.8 s: pulls you in, less than you can fly (the anchor halves it), and 3 / 4 planks come from behind |
| Light | 2, 3 | lamp | 4.6 s: the lamp follows you at 46° per second. Lit for 0.55 s, it fires at you |
| Logs | 1; later only in pairs | — | 4 / 5 / 5 columns from wall to wall, each with its mark; one exactly over you, a free one beside it. It does not stop |
| Gale | 2 | — | 3 s: blows you down and away (120, 135 px/s) with 3 planks |
| Fire (`ventT`) | pairs | — | two columns of fire from its exhausts, above and below it; 0.8 s of warning, 1.6 s |
| Scrap rain (`raid`) | 3, 4 weapons lost | — | crosses along the top dropping 6 pieces in marked columns; a free one beside you |

- **In pairs** (`AR:pairUp`, `T.PAIRS`): logs, gale or fire on top of another attack, with their own clock (`logsT`, `galeT`, `ventT`). Phase 2: one attack in two; from 2 weapons lost, every one. Only pairs that can be dodged
  are in the table; the charge, the crossings and the scrap rain always go alone.
- **Racket:** in the first half a returned ball or shell takes 2 at any time and does not stop it.
- **Contact:** hull, seat and saw −1 and a push; harmless while stopped, recovering, in the turn and hanging. Never stomped.
- **Intro** (6.6 s): it flies in, he laughs, throws a bomb up… and it lands on his own engine. That is the lesson.

## The fight, part 2: the duel

`types/bosses/armatoste_duel.lua`, with the [fake defeat](system.md#fake-defeat-and-second-zone-a-final-bosss-phase-2) hooks. The hit that would end the machine does not end HIM:

1. `p2_break` (1.7 s): it blows up all over. `p2_fall` (2.6 s): it falls into the quarry in pieces, he falls after it, and the music stops.
2. `p2_rise` (3.2 s): he comes BACK, in person: the rotor strapped to his back and his old umbrella. Another bar fills up (hp 9 + 3 per extra player), with his own name (`boss.miniboss1`) and his own music.
   Nothing hurts anybody during the change, and what was in the air disappears.

Rebuilt in 0.6.85. He is small and fast, and he stops everything with the umbrella (`shieldT`, a clang) except when he is dizzy. Pairs = above half life / at half or less.

**Starting here** (Free Play, card PHASE 2; 0.6.86): `boss.phases = 2` and `AR:startInPhase` ([system](system.md#starting-in-a-phase)); the campaign still always starts with the machine.

**He never waits at an edge.** `AR:roam` flies him between points of the whole arena (300 / 350 px/s; slower during some attacks, `T.D_PACE`), away from the players when he can, and he attacks from wherever he is. He rests 0.5 / 0.3 s.
**His body only hurts along a drawn line** (thrust, cross); touched at any other time he shoves you away without damage (`HIT_SHOVE`), because nothing says where he is flying.
**After each bullet pattern he always serves the bomb** (`T.D_DECK`), and any other attack clears the bullets that are left: a pattern only ever overlaps the bomb.
Which half rules (the pairs below) is fixed when each attack starts (`hard`).

| Attack | Rule |
|---|---|
| **The rally** (`d_serve`), the only opening | he serves a glowing bomb. Return it (it chases him), and he BATS IT BACK, faster (1 time / 2 times). The next one hits him in the face: dizzy (`stalled`, 3.6 s), no life lost, and all his pattern bullets vanish. Then the burst |
| Thrusts (`d_dash_warn` → `d_dash`) | in chains of 2 / 3. A dotted line from him through you to the edge (28 px from the wall: staying against it is no shelter); it locks (red) at 0.5 s, and at 0.95 / 0.8 s he runs along it at 820 / 940 px/s. The next ones lock at 0.25 s and go at 0.65 / 0.55 s |
| Umbrella (`d_throw_warn` → `d_throw`) | he throws it: it goes round the ellipse drawn on the screen and comes back to his hand (2.5 / 2.1 s), dropping a ball up and another down four times. The middle is safe |
| Pinwheel (`d_spin`) | 2 / 3 wheels of 9 balls; each goes through the gaps of the one before |
| Scrap (`d_junk`) | his machine comes back in pieces: 5 columns with marks (`traps/junklob.lua`), and on top, at once, another attack: pinwheel, thrusts or umbrella in turns |
| Spiral, curtain, cross | [bullet patterns](barrage.md). For the spiral he goes to the middle of the arena; for the curtain, to the top; the cross is a thrust that leaves bullets (from half life they open twice) |
| **The storm** (`d_storm_warn` → `d_storm` → `d_pant`) | at 50 % and 25 % of his life, and once per round from half life. He goes to the centre, a gust pushes everybody away (1.6 s), the sky goes dark, and 7 s of rings and spirals. Nothing else is in the air. Then, out of breath, he ALWAYS serves the bomb |

- **No hit skips a storm:** `AR:stormAt`: the damage of a hit stops at 50 % and at 25 %, and until that storm starts nothing hurts him (`stormDue`). If a returned ball takes him there while he serves, he drops the bomb and the storm starts at once.
- While he spins the umbrella (storm, spiral) a wind stronger than your flight keeps you 2.5 tiles away (`T.WIND`): his bullets are born harmless, and his side would be a safe place.
- **Racket:** a returned ball (pinwheel, umbrella) takes 1, as before. The bullets of the patterns only break on it.
- **Defeat:** the umbrella turns inside out and he FALLS INTO THE QUARRY. He does not die: that is where Adventure starts.
- **The stage ends there (0.6.83), with one player.** `AR:stageOver()` is true once he has landed; `AdventureState:_stageEnding` asks every boss that has that hook. From his last hit on nothing hurts the player
  (`player.safe`, no blinking), the level clock stops (the 10-minute limit cannot kill either) and touching the goal does nothing. If the player was dying, the stage waits for the respawn. Then: a white flash and the film (`args.bossFilm`, the first time in the campaign), or the usual
  victory (repeats, Free Play, boss test). **Online the goal still ends it**: it gives out the places.

## The stage

`oceano_armatoste`, `bossPar` 340 (270 in 0.6.84, 240 before it, 130 before the duel): 6 gaps with one tide, two fish, one gunboat and one waterspout, 3 charges, 1 food, 6 motes. Then the arena (one screen) over the quarry, and the goal (used online only since 0.6.83).
Music: `flappy_oceano` "Tierra a la Vista" on the way; `tuffi` against the machine, which the user reserved for the final battle; silence while it falls; `evil_duel_boss` in the duel.

## SP / server / client

Shared simulation. Drawn from `state`, `deadTimer`, `x, y` and `netPackExtra` (lamp angle, lane; in the duel, `duel`, `swingT`, `shieldT` and the 5 numbers of `path`, so a client draws the same line and the same ellipse). Since 0.6.84 (protocol 211) six more: cannon angle, the piece that falls, `galeT`, `ventT`, and `packRage`: the state of the six weapons (base 3; −1 = first
half) and how long each stays red (tenths, base 32). Since 0.6.85 (protocol 212), only in the duel, from number 26 on: which thrust of the chain it is (+10 = a storm is due) and the [bullet patterns](barrage.md#data-and-network).

## Tests

- `run.sh armatoste_rules` (`CASE=name`): one case per rule above. `ocasion`: whoever gets under the bomb and rises returns it, in the five difficulties. `etapa_jefe`: a simple pilot reaches the arena; once
  beaten, the goal. `redes`, `troncos`, `vendaval`, `duelo`,
  `paragolpe`, `peloteo`, `estocada`, `lanzado`: the new attacks and the duel. `movimiento`, `proyectil`, `cadena`, `parejas`, `giro`, `armas`, `fuego`,
  `chatarra`, `ultimo`: the machine of 0.6.84. `pelea` (`SEED=`, `DIFF=`, `TRACE=1`): a pilot with a player's own charges and shots dodges, returns bombs, shoots what glows and wins: 18 of 18 (6 seeds × easy, normal,
  hard). Normal, after the review's fixes: 225-309 s (the turn at 35-91, the duel from 138-214), 8-16 hits and 4-8 deaths; also won twice in extreme and in Xtra;
  before 0.6.84, 200-265 s with 2-6 hits. It says that it can be won, not that it is fun or how hard it feels.
- The duel of 0.6.85: `vuelo` (all over the arena; 8 players standing still lose nothing), `pared` (against either wall every attack reaches you), `a_medias` (a hit that crosses half life in mid attack), `balas`, `tormenta` (with 1 and 8 players), `camino`. The pilot wins 14 of 14 (6 in Normal, 2 in each other difficulty): Normal 265-360 s in all, of which the duel is
  117-178 s (the design asked for about 105), with 12-21 hits and 6-10 deaths; Xtra 290-426 s.
- `run.sh boss_intro LEVEL=tools/levelgen/arenas/ArmatosteArena.json SECS=40`; `run.sh boss_window` includes it.
- `run.sh boss_frames LEVEL=tools/levelgen/arenas/ArmatosteArena.json FX=1 ZONE=1 HOVER=1 HUD=1 STATES=intro,volley,charge,stalled,fleeing` (it returns the bombs by itself); `RAGE=0.3` = 30 % of its life: phase 3; `DUEL=1`: straight to the duel (`NOBOMB=1` lets him go through all his attacks; `ATK=storm`: always that one; `HALF=1`: at half life).

- `run.sh flappy_finale` (`CASE=name`): the end of the stage, the film, the results and the "Adventure unlocked" screen, in the real game.

## Decisions

- The user's corrections to the earlier bosses apply from the start: easy to open, it shows what to do, one turn per crossing, and the pilot's face is never blank (dizzy when it stops).
- **Two halves with two ways to hurt it** (approach A of three, chosen by the user, 0.6.84): the turn cannot be skipped, so everybody sees the change.
- Online, a shot counts for the weapon the shooter SAW glowing (`Seen.now` in `rageDamage`): the machine crosses at 480 px/s, and with 100 ms half of those shots were lost.
- An overheated weapon does not block the others: two players can hit two weapons at once (`boss_window` case `armatoste_rojo`).
- The weapon it has just used is the one you can hit, so what you blow off first decides which attacks are left.
- The bomb takes no life, in either part (the user, 0.6.45): it only opens the window. Hp went from 20 to 14 then, and to 24 in 0.6.84, with 2 per charge.
- In the first half the bomb comes every other round: the way to open it never depends on the attack that comes up, but there is a full attack without a gift in between.
- **Online, the duel changes target at each attack** (`AR:duelTarget`, 0.6.55; approved with [flappy-online](../design/flappy-online.md)): whoever
  has gone longest without being the target, then the nearest; kept until the attack ends, the rally included. Nobody can hide
  behind the rest. With one player nothing changes. Test: `armatoste_rules CASE=turnos`.
- The duel has ONE opening, the same idea as the machine's with one more step: the player has already learned it.
- Everything in the duel is drawn before it hurts: the line, the ellipse, the marks, the faint bullets.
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
- 0.6.84, the machine rebuilt. The user (2026-12-30): "Rediseño del armatoste" (more hostile, more moving parts and weapons, depending on how the battle goes); "a partir de la mitad de vida, se cambie completamente el modo en como
  se ataca al boss, que ya no lance bombas"; more mobile and more suffocating. They chose approach "A" (blow its weapons off) and approved the art preview ("Aprobado, empieza con la pelea"). **The fight
  has not been played by the user yet.** Rejected on the way: a 0.45 s rest with one weapon left (the scrap crossing took the target away). An independent review before the release found, and the rules now cover: the
  blown saw's box left hurting in mid air, online shots at a glowing weapon lost while it crossed, and last-stand lines narrower than its body.
- 0.6.85, the duel rebuilt. The user (2026-12-30): phase 2 "aun mas movil y hostil… que a veces parezca un bullet hell"; "nuevos ataques y efectos". Design approved with the machine's. It used to rest at an edge 0.9 / 0.6 s, with one thrust at a
  time. **Not played by the user yet.** Rejected on the way: a storm of 3 arms and rings of 13 (looked empty), a curtain with one hole per row (from the far side you could not reach it), bullets with no wind around him (his side was safe).
  An independent review before the release found, and the rules now cover: both walls were a safe place against thrusts, cross, curtain, logs and scrap; his bullets stayed frozen on screen while he fell; the umbrella jumped when a hit crossed
  half life in mid throw; contact hits nobody could see coming.
