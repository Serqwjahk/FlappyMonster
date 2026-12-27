# Achievements

One list for the whole game: a trophy in the main menu opens it, and a banner drops from the top of the screen when one is
earned. Design and full list, approved by the user on 2026-12-26: [design/achievements](../design/achievements.md). Built: 118
of the 132 (1,320 of the 1,500 points): the 74 of progress, checked when a level is finished (0.6.79), and the 44 deeds, counts
and jokes (0.6.80). The 14 online ones (release 3) and Google Play (4) are in the [plan](../design/achievements-plan.md).

## Files

| File | What |
|---|---|
| `src/achievements/Catalog.lua` | the list, data only: id, points, kind, condition, secret or not |
| `src/achievements/Checks.lua` | the conditions of the progress ones |
| `src/achievements/Achievements.lua` | the store: earned, dates, counters, what has not been seen |
| `src/achievements/Credit.lua` | at boot: what the saves already prove |
| `src/core/Facts.lua`, `src/world/systems/Blame.lua` | what the simulation tells, and who is behind each death |
| `src/achievements/Rules.lua` | the deeds: from those facts to the achievements |
| `src/achievements/Platform.lua` | the door to Google Play; empty today |
| `src/ui/AchievementBanner.lua` | the banner |
| `src/states/menu/AchievementsState.lua` | the screen ([menus](../architecture/menus.md#achievements)) |
| `assets/images/ui/achievements/<id>.png` | one 16×16 icon each, plus `hidden`, `tab_<section>` and the trophy (`tools/art/ui/make_achievements.py`) |
| `assets/sounds/ui/achievement.wav` | the sound (`tools/sounds/achievement.py`) |

## Data

- A row of the catalog: `{ id, points, kind, ... }` inside its section. `kind`: `P` progress (`check` and `arg`: a function
  of `Checks`), `D` deed (earned on the spot), `N` count (`goal` with `key`, a counter, or `set`, different things).
  `mode`, `hidden`, `step` and `playId` are explained at the top of the file.
- `Catalog.STEP` = what is built. A row of a later step exists for nobody: not in the list, the totals or the filters.
- Texts: `ach.<id>.name` (30 letters at most) and `ach.<id>.desc` in the translation sheet.
- Saved in `achievements.dat` ([save-data](../architecture/save-data.md)), one for the player, not one per slot: deleting a
  slot or a Game Over takes nothing away.

## How one is earned

1. A level is FINISHED (golden rule 7). The map that launched it calls `Achievements.finished(ctx)` after saving the
   result: `StoryMapState`, `FlappyMapState`, and the tutorial's way out.
2. `Checks.met(row, ctx)` for every progress row not earned yet. `Checks.SAVE` conditions only need the slot (an island
   finished, ten S grades); `Checks.FINISH` ones look at the level just finished (`AdventureState:result()`: hits, deaths and stars of
   both halves, `dark`, `lit`, `resets`, `motes`, `hp`…). None of those fields changes the grade.
3. `Achievements.unlock(id)` saves at once and calls `onUnlock`, which `game.lua` points at the banner.

"Finished" means `done` OR a grade in `best`: a Game Over takes `done` away but not what was achieved. Deaths of visits that did
not finish a level are kept in the slot (`fails[level]`) for `terco`, and cleared when it is finished.

**Already done before achievements existed:** `Credit.run()` looks at the 3 story and 3 Flappy slots at boot, ONCE per
achievement (`credited`), and shows one banner for all of them. An achievement added later is credited on its first boot.

**What never counts:** Free Play, Boss Rush, endless Flappy, the editor, the demos, films and stages, and the boss test. They
do not go through the maps, so no progress is looked at, and nobody passes them `args.counts`, so nobody listens to their facts
([below](#from-facts-to-deeds)). Case `no_cuenta` plays each of them.

## Who killed whom

The combat deeds need to know who is behind a death and how it happened. The simulation only TELLS facts; it does not know who
listens (`src/core/Facts.lua`: `Facts.tell(name, by, data)` does nothing while `Facts.sink` is nil: the server, the editor, demos,
the intro scene of a level).

`src/world/systems/Blame.lua` keeps the author on the entity, in fields that never travel:

| Call | For |
|---|---|
| `Blame.own(e, pa)` | a WEAPON: thrown, kicked or lit by `pa`, until somebody else does. A Rhino Beetle or Roly-poly that walks again, or anything that respawns, is nobody's |
| `Blame.mark(e, pa)` | a VICTIM pushed by `pa` (near ground pound, blast, seesaw, helmet, a stomp it survives, put down), and every box of a row pushed by hand (a Thunder Crate that falls off a ledge): 3 s |
| `Blame.of(e)` | its owner, or whoever pushed it in the last 3 s |
| `Blame.kill(e, { cause, by, group }, method, ...)` | kill it with a known end |

Every enemy death tells ONE `kill` fact: `by`, `{ type, cause, group }`. Causes: `stomp pound shatter blast thunder roll beetle
snowball plant lava spikes void block special goal`. Without a given end, the cause is the last deadly thing the entity found
(`e.doom`, noted by `onDeadlyGround`, `feetInLava`, `inVoid`…). `group` is shared by what one explosion, or one kick of a
Roly-poly, kills. Enemies already beaten before a room reset (`counted`) and bosses tell nothing. `Entity.onKill` and the
grade are untouched (case `nota`: ten levels, same numbers as in 0.6.79).

### From facts to deeds

`AdventureState` listens only when it was entered with `args.counts` (`'story'` · `'flappy'` · `'tutorial'`: the maps and the
tutorial pass it; retries and `nextLevel` keep it). It makes one `src/achievements/Rules.lua` per level played:
`Rules.new(pa, out)`, `rules:fact(name, by, data)`. Rules ignore facts of anybody but their player (the bonus bot, nobody) and
what they remember lives as long as that attempt. `out` is `Achievements.out(counts)`: it drops the rows of another mode (an
enemy beaten while flying is not one of Adventure's). Deeds are saved at once; counters and sets, when leaving the level and when
the game loses the focus (Android may close an app in the background).

| Fact | Told by | For |
|---|---|---|
| `kill { type, cause, group }` | `Blame` | most of the section; counters `stomps`, `kills`; sets `gummies`, `crabbies` |
| `chain { n }` | `StompChain.award` | `racha` |
| `plant_bomb` · `plant_escape` | `carnivoreplant.lua` · `PlayerGulp.lua` (by mashing, not because the plant was blown up) | `planta_bomba` · `planta_escape` |
| `snowball` | `snowball_ball.lua`, when the ball hits an enemy, beaten or not | `bola_nieve` |
| `stolen` · `thief` | `flagthief.lua`: when it takes the flag (nobody's, and it counts) · its last stomp | `ladron` (no `died` between them) |
| `celebrate { n }` | `WinCelebration.new` | `traca` |
| `died { kind, author, sinceCheckpoint, toGoal }` | `AdventureState` (`kind`: `DeathCause`; `author`: whose explosion, `Explosions`) | `ladron`, `causas`, `muertes_100`, `checkpoint`, `tan_cerca`, `fuego_amigo` |
| `ceiling` · `penguin` · `toll_helmet` | `HardLaunch.player` and the Giant Beetle's own version of that hit (`updateShot`) · the penguin throwing its rider off · `payHelmet` | `techo` · `pinguino` · `sombrero` |
| `gasp { left }` | breathing again while already drowning: out of the water (`PlayerAir`) or an air bubble (`AdventureState`) | `aire` |
| `tramp` | `Interactions`, for anything with `trampoline = true` (trampolines, Trampoline Crabbies) | `boing` |
| `gummy_lost` | the trail Gummy blowing up on its way; nobody's, and it counts | `perdon_gummy` |
| `duel { acc, won }` | `AdventureState`, when a rhythm duel ends | `duelo_ritmo` |
| `special { power }` · `racket` · `powerup { id }` | `fireSpecial` · `Racket.step` when what it hits breaks · `usePowerup` | `carga_plena` · `raqueta` · `catalogo` |

`rules:step(dt, level)` runs on every step really played (not paused, not in a camera scene, not while celebrating): `quieto`
(no level button held; opening the pause starts over), `claudio`, and the ground that breaks a row of bounces.

Outside a level, whoever knows gives them: the shop (`segundo_cliente`, `solo_aqui`, `historia_mercader`; `Credit` also reads the
chapters of old slots), `StoryFilmState` (`creditos`; the film test passes `test`), `MenuScene` (`director_tecnico`, only if the
monster was in view: many screens keep it playing behind bricks or a panel, `MenuScene.draw(covered)`),
`AchievementsState` (`no_cuenta`) and `Achievements.finished` (`tostadora`: a tie is a lost match, as the game says; `madrugada`:
`Achievements.hour()` is 2, 3 or 4).

**A new way to kill an enemy** goes through `Blame.kill`; a new way to push one, through `Blame.mark`.

## The banner

A black box with a gold edge, the icon and the name, 3 s in all (0.25 in, 2.5, 0.25 out). `game.lua` draws it last, over
everything, touch controls included. Several wait in a queue. It never pauses the game or takes input. A state with
`holdBanner` (films, the boot logo, the update screen) keeps new ones waiting until it ends.

## Single player / server / client

Only each player's own game. The server never loads this module and nothing travels: `Protocol.VERSION` did not change.
The online ones (release 3) will need a message to the player who caused them.

## To add an achievement

1. A row in `Catalog.lua`, in its section. **Its id is final once released**: it is stored in `achievements.dat`. Points: a
   multiple of 5; Google allows 2,000 in all.
2. `ach.<id>.name` and `ach.<id>.desc` in `assets/lang/translations.csv`, in every language.
3. Its icon: a function in `tools/art/ui/make_achievements.py`, from the game's own sprites, and run it.
4. A progress one with a new condition: a function in `Checks.lua` (`SAVE` if the slot proves it, so old saves get it too).
   A deed: a function in `Rules.lua` for the fact that proves it; if nothing tells that fact yet, `Facts.tell` where it happens.
5. Its case in `tools/tests/achievements/cases/reglas.lua`: just under, at and over its limit; and the totals in
   `cases/catalogo.lua`.
6. If its number is a guess, prove that it can be done (`cases/posible.lua`).

## Tests

`run.sh achievements` (`CASE=a,b` for some cases; each is described in `tools/tests/README.md`), and in `menu_flow` the
`trofeo*` checks.

## Can they be done?

| Achievement | Evidence |
|---|---|
| `sin_rival` (twice the rival's points) | case `posible`: `la_cima` on Normal, the player driven by the bot; 29-9 to 67-11 |
| `a_ciegas` (a dark level, no flashlight) | case `posible`: `templo_del_eco` whole, echo puzzle included |
| `rodillo_strike` · `boing` | case `historia`: `cavernas_cristal` (Roly-poly at column 19, trampoline at 149) |
| `racha` (4 stomps without landing) | `historia`: `la_estampida`, columns 96–107; a flipped beetle counts twice. The clumsy test player needs several tries |
| `a_los_pinchos` · `planta_come` | `historia`: `la_estampida`, a beetle thrown into the spikes (columns 79–81) and into the plant (112) |
| `planta_bomba` · `caja_trueno` | `historia`: `templo_de_los_pesos` · `cantera_dinamita` |
| `bomba_doble` | `historia`: `reino_gummy`; the first bomb opens the wall, the one that comes back is thrown where two Gummies will be in 2 s |
| `a_la_lava` | `historia`: `carrera01`, a ground pound next to the hopper. An enemy with a patrol route does not work: the end of its route stops it like a wall |
| `traca` (4 enemies in view at the goal) | `historia`: `taller_trampas`, the only level with 4 of them placed there. **Take one away and it cannot be done** |
| `pinguino` · `sombrero` · `claudio` | `historia`: `fabrica_criogenica` · `caldera_roja` · `tutorial` |
| `techo` | harness `giantbeetle_rules`, case `doble_filo`: the boss falls on the other pan and throws the player up |
| `duelo_ritmo` (95 %) | harness `rhythm_duel`, case `logro`: a player off by up to ±45 ms gets 100 % on every difficulty; one who misses one note in ten, 91 % |
| the ones tied to a place | case `sitios`: Claudio, the flag thief, the Toll Mouth, a helmet, a penguin, the scale and its boss, a plant, a trampoline and the 15 kinds of Gummy and Crabby are each in some level |
| `isla_nota` (an average of 85 in an island) | one of the user's story slots has it (the Coast, on hard) |
| `zona_nota` (the same in a Flappy zone) | NOT proven under today's rules: the user has it in the Valley and the Swamp, but with grades from the rules before 0.6.19, which were nearly all S; their best zone with today's is 82, on hard. Those old grades do count, as the map still shows them |
| `diez_s` (an S in 10 levels of one slot) | NOT proven: the user's best story slot has 2. Lower it if nobody gets there |

## History and decisions

- **2026-12-26, the user's request:** a trophy at the bottom left like the gear, a screen with sections and filters, a lot of
  achievements for anything in the game, jokes and easter eggs included, "but not in excess, or without sense or merit";
  one per island, per boss, funny kills. The banner: an icon in a box, a line, the name, on black, over everything.
- **One list, and the game announces facts** (the user's pick), instead of `unlock` calls all over the simulation or
  only reading the saves.
- "An S in every level" was left out: nothing shows that it can be done.
- The version number moved to the top right to leave its corner to the trophy.
- **Claudio, from 2 tiles to 4.5** (2026-12-26): he walks on two blocks 4 tiles above the floor. A double jump reaches 3, and
  breaking the blocks kills him, so nobody could stand next to him. Now it counts from below.
- **The Giant Beetle's catapult gives `techo`** (2026-12-26): its hit against the ceiling is the boss's own code and told
  nothing, although it is the way a single player meets it.
- **The review of release 2** (2026-12-26) found places where the player did what the text says and got nothing, or got it
  without seeing why: `director_tecnico` was given on screens that hide the menu's monster; `ladron` counted deaths from before
  the theft; `bola_nieve` asked for a kill when its text says "hit"; a pushed Thunder Crate was nobody's; counts were lost if
  the phone closed the game in the background.
- **Known and left as it is:** a bomb put down and set off by an enemy is nobody's (enemies treat a bomb on the ground as a
  wall, so it hardly happens); three pounds beside the flag thief, without touching it, give no `ladron`; `racha` counts stomps,
  not different enemies; `raqueta` also counts a machine that was already breaking.
