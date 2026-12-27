# Achievements (2026-12-26)

**Status:** approved by the user (2026-12-26). Releases 1 (0.6.79) and 2 (0.6.80) built: how it works
now is in [gameplay/achievements](../gameplay/achievements.md); release 3 (online) is in the [plan](achievements-plan.md) and waits for the user. Preview (a drawing, not the
game): `~/FlappyMonster_pruebas/logros/vista_previa.png`.

## Why

The user wants an achievements system ("advancements"): a trophy in the main menu, "MANY" achievements about
"literally anything in the game", jokes and easter eggs included, "but not in excess, without sense or merit". They
should also be connected to Google Play "when the time comes".

Never asked for in so many words, assumed: achievements reward **variety, skill and jokes**, not hours of grinding.
Most are visible, so that they suggest things to try; few are secret.

**Goals**

- A trophy button at the bottom left of the main menu, the mirror image of the settings gear.
- A screen with sections, filters by mode, and progress.
- Each achievement has an icon and a simple name. Earning one while playing slides a banner in from the top, over
  everything: `[icon] | Title` on a black box.
- 132 achievements at the start, 1,500 points, with a free slot in each for its Google Play id.

**It fails if**

- one is unlocked by something the player did not do (an enemy that dies alone, the menu's demo);
- one cannot be obtained, or needs the debug menu;
- the banner stops the game or takes input;
- one that was earned is ever lost (a Game Over, a deleted slot, an update).

**Not here:** the Google Play connection itself (step 4, with the Play build), rewards for unlocking (points, lives,
skins), a list of other players' achievements, leaderboards.

## Approaches

| | How | Trade-off |
|---|---|---|
| **1. One list + the game announces facts (picked by the user)** | the game says "this enemy died, of this, by this player"; one catalog holds every achievement and which facts it needs | a new achievement is usually one row; the facts must be announced from the right places once |
| 2. Direct calls | `unlock('bomba')` written wherever it happens | quick for the first ten; then a hundred calls scattered over the simulation, and online needs a second copy |
| 3. Read only the saves | look at the saves after each level | nearly free, but a save does not know how an enemy died. Ruled out alone; used **once**, to credit what existing players already did |

## What the player sees

### Trophy (main menu)

- Bottom **left**, x = 16, same size, style, states and height as the gear (`TitleState:_gearRect`, 20×20 art drawn
  ×3, two frames). Shown exactly when the gear is shown.
- Keyboard / pad: DOWN from the last button (or UP from the first) goes to the gear as today; LEFT / RIGHT moves
  between the gear and the trophy; UP returns to the list. Mouse and touch: click it. The footer shows its description.
- A small dot on it while there are unlocked achievements the player has not seen in the screen.
- The **version text** and its secret area of 7 taps move to the top **right**. The code ↑ ↑ ↓ ↓ ← → ← → is read before
  anything else in the menu, so the new LEFT / RIGHT does not break it.

### Banner

- A black box with a thin gold outline that slides down from the top centre: icon box, a vertical line, the name.
  Nothing else: no description, no points. The name uses the text font (`FONT_MED`): in the big menu font a V looks
  like a W.
- Slides in (0.25 s), stays, slides out (0.25 s): 3 s in all. Several at once wait in a queue, one at a time.
- Over **everything**: levels, films, transitions, pause, touch controls. It is drawn after `top:drawScreen()` in
  `love.draw`, in its own pass, in the logical coordinates of the screen.
- It never takes input or stops the game, and it uses real time (hit-stop and slow motion do not slow it down).
- A touch over it goes through to whatever is below.
- For those 3 s it covers the top centre of the HUD (part of the score, a boss's bar). That is what "over everything"
  means. It does not move aside or wait for them; only films make it wait.
- One new sound, the same for all. During a film the banner waits for the film to end.

### Screen

- Title, then the total: `37 / 132`, a bar, and the points.
- Eight tabs with icons: ALL + the seven sections. Only the selected tab shows its name, so that eight fit at 960 px.
- Two steppers: **MODE** (All / Adventure / Flappy / Online) and **SHOW** (All / Unlocked / Missing). A "both modes"
  achievement appears under Adventure and under Flappy.
- The chequered background of Settings.
- A scrolling grid of cards, 2 columns at 960 and 1280 px and 3 at 1600: icon, name, what to do, and progress (`37 / 100`)
  or the date.
- Missing ones: the icon dimmed, the text readable. Hidden ones: `???`, a question-mark icon and "Secret achievement".
  Newly unlocked ones carry the same dot as the trophy until the screen is closed.
- An empty combination of filters says so.
- Keyboard, pad, mouse and touch as in the Collection (`StoryCollectionState`), built from the same pieces (`MenuKit`,
  `MenuAnim`, `Clip`, `PixelFont`). BACK returns to the main menu with the trophy selected.

### Icons

Real files, 16×16, `assets/images/ui/achievements/<id>.png`, from a committed generator that reuses the game's own
sprites wherever one fits. Drawn ×4 (64 px) in both the banner and the cards; enlarged ×32 they are the 512×512 that
Google Play asks for. The monster has no wings in any of them.

## Rules

### When it is saved

| Kind | Unlocks | Example |
|---|---|---|
| **P**, progress | when the level is **finished**, like everything a level gives (golden rule 7) | an island, a boss, "Not a Scratch" |
| **D**, deed | on the spot, and it stays even if the player then dies or leaves | "Kaboom!" |
| **N**, counter or set | the count goes up on the spot; it is written when the level ends, on leaving it, and at once when it unlocks | 100 stomps |

Deeds and counters are the exception to rule 7, accepted by the user: they give nothing that helps in the game.

### Where it counts

- **Counts:** the tutorial, the story (levels, bosses, bonus matches), the Flappy campaign, online rooms (below).
- **Does not count:** Free Play, Boss Rush, the endless Flappy mode, the editor, the menu's background demo (except
  for "Backseat Gamer"), films, live stages, intro cards, the boss test.
- The debug menu's ADVENTURE entry only lifts the lock: it opens the normal story on normal saves, so it **counts**.
- "Both" in the mode column means the story and the Flappy campaign.
- One set for the whole game, not one per save slot.

**Online**

- The 13 of the Online section, plus every **deed** (D) of Adventure and Flappy. Progress (P) and counters (N) of the
  other sections are earned only in the campaigns: the server does not have to report every kill, and an arena where
  enemies come back cannot be used to farm them.
- **Winning** (`gana_*`) is stricter than the server's `winner`: at least two players started, the round was played to
  its end (not `last_standing` because the others left), and the player is **first**. In a Race the server calls
  everyone who arrives a winner; here only the first one counts.
- Boss stages are co-operative: they give `coop_jefe`, not a `gana_*`.
- The daily challenge can be played alone, so it gives only `diario_*`.

### Who caused it

Enemies that die alone do not count. The local player caused it when:

- they stomped it, shattered it while frozen, or hit it with a ground pound or a power;
- the bomb or crate that exploded is one they threw, kicked or lit;
- the body that hit it is one they threw or kicked;
- it died in lava, on spikes or in a plant within **3 s** of being pushed, thrown or launched by them;
- they broke the block under it.

The enemies that burst when the goal is reached count only for "Grand Finale". An enemy beaten again after a room is
reset (`counted`) does not count twice.

### Meanings worth fixing

- **Island** (`isla_<world>`; `isla_nota` is a grade): every level on the main path, the boss, and the bonus match **won**. That way it does not
  fire at the same moment as its boss. A world without a bonus match needs only the rest.
- **Flappy zone** (`zona_<zone>`; `zona_nota` is a grade): the zone finished and all its caged flappies freed, over any number of visits.
- **Difficulty** (`fin_*`, `vuelo_*`): a harder one also grants the easier ones. The banner is shown for each.
- **Bosses:** one per boss, on any difficulty, in the campaigns. Online co-op has its own (`coop_jefe`).
- **Without being hit:** no heart lost and no death since entering the level. The Mirror's mind is two levels in a row
  (`nextLevel`): both halves count as one.
- **A level's 10 deaths** (`terco`): counted per save and level, over any number of visits, until it is finished.
- **"For Science"** (`causas`): 6 of the 10 that `DeathCause` tells apart (cold, crushed, drowned, explosion, fall,
  lava, sinking, spikes, time, an enemy).
- **"Now What?"** (`platino`): every other achievement that exists that day. It arrives with step 3, when the list is
  whole, and it stays if more are added later.
- **Clock** (`madrugada`, `diario_7`): the device's own clock. Nobody loses anything if it is wrong.

### Players who already have a save

The first time an achievement exists in the installed version, the game reads every slot and grants it if a save proves
it. This is noted per achievement, not once for the whole list, so that the ones added in step 2 are credited too.
However many it grants, it shows **one** banner with the total ("24 achievements"), not 24.

What a save proves: islands, bosses, difficulties, grades, secret exits, puzzle pictures, the Collection, zones, caged
flappies, the merchant's chapters. What it does not prove (kills, hits, jokes) starts at zero.

A Game Over clears a world's finished levels, so what is granted is stored and never recalculated from the saves.

## The list

132 achievements, 1,500 points. Kind: P / D / N as above. 🔒 = hidden until unlocked. Names in Spanish and English;
the "what to do" text is written in every language when it is built.

| Section | Achievements | Points | Hidden |
|---|---|---|---|
| Story | 22 | 300 | 0 |
| Bosses | 26 | 315 | 9 |
| Secrets | 12 | 165 | 0 |
| Flappy | 19 | 220 | 0 |
| Online | 13 | 130 | 0 |
| Combat | 19 | 185 | 0 |
| Jokes | 21 | 185 | 11 |
| **Total** | **132** | **1500** | **20** |

### Story (22)

| Id | Spanish | English | What to do | Mode | Kind | Points |
|---|---|---|---|---|---|---|
| `tutorial` | Con manual de instrucciones | Read the Manual | Finish the tutorial | Adventure | P | 5 |
| `isla_pradera` | Domingo en el campo | Picnic's Over | Finish the Meadow: levels, boss and bonus match | Adventure | P | 10 |
| `isla_costa` | Arena hasta en las antenas | Sand in My Antennae | Finish the Coast | Adventure | P | 10 |
| `isla_jungla` | La ley de la jungla | Law of the Jungle | Finish the Jungle | Adventure | P | 10 |
| `isla_fortaleza` | Allanamiento de morada | Breaking and Entering | Finish the Fortress | Adventure | P | 10 |
| `isla_nieve` | Sin abrigo y sin miedo | No Coat, No Problem | Finish the Frozen Mountains | Adventure | P | 10 |
| `isla_costa_helada` | Rompiendo el hielo | Breaking the Ice | Finish the Frozen Coast | Adventure | P | 10 |
| `isla_cuevas` | ¿Quién apagó la luz? | Who Turned Off the Lights? | Finish the Caves | Adventure | P | 10 |
| `isla_estelar` | Polvo de estrellas | Stardust | Finish the Star Island | Adventure | P | 10 |
| `isla_final` | Por fin entré en calor | Finally Warmed Up | Finish the Volcano | Adventure | P | 10 |
| `fin_easy` | Paseo tranquilo | A Nice Stroll | Beat the story on Easy or harder | Adventure | P | 10 |
| `fin_normal` | Tal como estaba previsto | Just as Planned | Beat the story on Normal or harder | Adventure | P | 10 |
| `fin_hard` | ¿Eso era todo? | Is That All? | Beat the story on Hard or harder | Adventure | P | 20 |
| `fin_extreme` | Terreno peligroso | Dangerous Territory | Beat the story on Extreme or harder | Adventure | P | 30 |
| `fin_xtra` | La suerte no tuvo nada que ver | Luck Had Nothing to Do with It | Beat the story on Xtra Extreme | Adventure | P | 50 |
| `diez_s` | Empollón | Teacher's Pet | Get an S in 10 levels of one save | Adventure | P | 15 |
| `isla_nota` | Cuadro de honor | Honor Roll | Get an A or better as the grade of a whole island | Adventure | P | 15 |
| `sin_rasguno` | Ni un rasguño | Not a Scratch | Finish a level without a boss and without being hit | Adventure | P | 10 |
| `todas_estrellas` | Cazaestrellas | Stargazer | Collect every star of a level | Adventure | P | 10 |
| `por_los_pelos` | Por los pelos | By a Thread | Finish a level with your last life and one heart | Adventure | P | 10 |
| `a_ciegas` | A ciegas | Flying Blind | Finish a dark level without turning on the flashlight | Adventure | P | 15 |
| `sin_rival` | Sin rival | No Contest | Win a bonus match with twice the bot's points | Adventure | P | 10 |

### Bosses (26)

| Id | Spanish | English | What to do | Mode | Kind | Points |
|---|---|---|---|---|---|---|
| `jefe_megagummy` | Jaque al rey | Checkmate | Beat the Gummy King | Adventure | P | 10 |
| `jefe_giantpuffer` | Se le bajaron los humos | Deflated Ego | Beat the Giant Pufferfish | Adventure | P | 10 |
| `jefe_giantbeetle` | Patas arriba | Belly Up | Beat the Giant Rhino Beetle | Adventure | P | 10 |
| `jefe_miniboss1` | Se te cayó la nave | You Dropped Your Ship | Beat the Evil Monster | Adventure | P | 10 |
| `jefe_snowboss` | Guerra de nieve | Snowball Fight | Beat the Big Snowball | Adventure | P | 10 |
| `jefe_megacrabby_ice` | Marisco congelado | Frozen Seafood | Beat the Icy Mega Crabby | Adventure | P | 10 |
| `jefe_gianthopper` | Se le acabó el resorte | Out of Bounce | Beat the Giant Hopper | Adventure | P | 10 |
| `jefe_orrery` | Alineación planetaria | Planetary Alignment | Beat the Orrery | Adventure | P | 10 |
| `jefe_mirror` | Siete años de mala suerte | Seven Years of Bad Luck | Beat the Mirror | Adventure | P | 15 |
| `jefe_megacrabby` | Con mantequilla y limón 🔒 | Butter and Lemon | Beat the Mega Crabby | Adventure | P | 10 |
| `jefe_carnqueen` | Poda de temporada 🔒 | Seasonal Pruning | Beat the Carnivorous Queen | Adventure | P | 10 |
| `jefe_tifon` | Aviso de tormenta 🔒 | Storm Warning | Beat Typhoon | Adventure | P | 10 |
| `jefe_megagloomy` | Más miedo te doy yo 🔒 | You're Afraid of Me Now | Beat the Mega Gloomy Crabby | Adventure | P | 10 |
| `jefe_giantscorpion` | Tres aguijones, cero aciertos 🔒 | Three Stings, No Luck | Beat the Triple Strike Scorpion | Adventure | P | 10 |
| `jefe_groovecrab` | Se acabó la fiesta 🔒 | Party's Over | Beat the Groove Crab | Adventure | P | 15 |
| `jefe_crabmashup` | Bufé libre de cangrejo 🔒 | All-You-Can-Eat Crab | Beat the Mega Mashup | Adventure | P | 20 |
| `jefe_mirror_hero` | El malo de la película 🔒 | The Bad Guy | Win the fight inside the Mirror's mind | Adventure | P | 15 |
| `jefe_netcopter` | Sin licencia de vuelo | License Revoked | Beat the Net-Copter | Flappy | P | 10 |
| `jefe_swampsucker` | Se atragantó | Choked Up | Beat the Swamp-Sucker | Flappy | P | 10 |
| `jefe_sandblaster` | Filtro obstruido | Clogged Filter | Beat the Sand-Blaster | Flappy | P | 10 |
| `jefe_pinechopper` | ¡Árbol va! | Timber! | Beat the Pine-Chopper | Flappy | P | 10 |
| `jefe_icebreaker` | Quien rompe, paga | You Break It, You Buy It | Beat the Ice-Breaker | Flappy | P | 10 |
| `jefe_armatoste` | Chatarra de ocasión | Scrap Metal | Beat the Contraption | Flappy | P | 15 |
| `jefe_intocable` | Intocable | Untouchable | Finish a boss level without being hit | Both | P | 20 |
| `jefe_furia` | Con furia y todo | Fury and All | Beat any boss on Xtra Extreme | Adventure | P | 20 |
| `duelo_ritmo` | Ritmo en las antenas 🔒 | Rhythm in My Antennae | Score 95% or more in a duel with the Groove Crab | Adventure | D | 15 |

### Secrets (12)

| Id | Spanish | English | What to do | Mode | Kind | Points |
|---|---|---|---|---|---|---|
| `salida_1` | Esto no salía en el mapa | Not on the Map | Leave a level through a secret exit | Adventure | P | 10 |
| `salida_todas` | Cerrajero mayor | Master Locksmith | Find the 13 secret exits | Adventure | P | 30 |
| `puzle_pradera` | Paseo con mascota | Walk the Gummy | Finish the puzzle picture of the Meadow | Adventure | P | 10 |
| `puzle_costa` | Presión en el muelle | Pier Pressure | Finish the picture of the Coast | Adventure | P | 10 |
| `puzle_jungla` | Safari sin bajas | No Gummy Left Behind | Finish the picture of the Jungle | Adventure | P | 10 |
| `puzle_fortaleza` | Empleado del mes | Employee of the Month | Finish the picture of the Fortress | Adventure | P | 10 |
| `puzle_nieve` | Doble o nada | Double Trouble | Finish the picture of the Frozen Mountains | Adventure | P | 10 |
| `puzle_costa_helada` | Atracción fatal | Fatal Attraction | Finish the picture of the Frozen Coast | Adventure | P | 10 |
| `puzle_cuevas` | Ensayo general | Dress Rehearsal | Finish the picture of the Caves | Adventure | P | 10 |
| `puzle_estelar` | Un pequeño paso para un Gummy | One Small Step for a Gummy | Finish the picture of the Star Island | Adventure | P | 10 |
| `puzle_a_la_primera` | A la primera | First Try | Finish a puzzle level without resetting a room or dying | Adventure | P | 15 |
| `coleccion` | Museo del monstruo | Monster Museum | Complete the four tabs of the Collection | Adventure | P | 30 |

### Flappy (19)

| Id | Spanish | English | What to do | Mode | Kind | Points |
|---|---|---|---|---|---|---|
| `vuelo_easy` | Despegue | Liftoff | Finish the Flappy campaign on Easy or harder | Flappy | P | 10 |
| `vuelo_normal` | Altura de crucero | Cruising Altitude | Finish it on Normal or harder | Flappy | P | 15 |
| `vuelo_hard` | Turbulencias | Turbulence | Finish it on Hard | Flappy | P | 30 |
| `zona_valle` | Vecinos agradecidos | Grateful Neighbors | Finish the Valley with all its flappies freed | Flappy | P | 10 |
| `zona_pantano` | Con el lodo al cuello | Up to My Neck in Mud | Finish the Swamp with all its flappies freed | Flappy | P | 10 |
| `zona_desierto` | No era un espejismo | Not a Mirage | Finish the Desert with all its flappies freed | Flappy | P | 10 |
| `zona_taiga` | Madera de héroe | Hero Wood | Finish the Taiga with all its flappies freed | Flappy | P | 10 |
| `zona_tundra` | Rescate en frío | Cold Case Closed | Finish the Tundra with all its flappies freed | Flappy | P | 10 |
| `zona_oceano` | Todos a bordo | All Aboard | Finish the Ocean with all its flappies freed | Flappy | P | 10 |
| `primera_jaula` | Fuga de la cárcel | Jailbreak | Free a caged flappy | Flappy | P | 5 |
| `vuelo_limpio` | Vuelo limpio | Clean Flight | Finish a stage without being hit | Flappy | P | 10 |
| `todas_motas` | Aspiradora mágica | Magic Vacuum | Collect every magic mote of a stage | Flappy | P | 10 |
| `zona_nota` | Primera clase | First Class | Get an A or better as the grade of a whole zone | Flappy | P | 15 |
| `carga_plena` | A plena carga | Fully Loaded | Fire the special attack with 5 charges | Flappy | D | 5 |
| `raqueta` | Devuélvase al remitente | Return to Sender | Destroy a machine with its own shot, using the racket | Flappy | D | 10 |
| `catalogo` | Catálogo completo | The Full Catalog | Use the 16 Flappy power-ups | Flappy | N | 20 |
| `segundo_cliente` | El segundo cliente | The Second Customer | Buy something in the shop | Flappy | D | 5 |
| `solo_aqui` | Solo aquí | Only Here | Buy the special of the 6 shops | Flappy | N | 15 |
| `historia_mercader` | Toda una vida | His Life Story | Hear the 10 chapters of the merchant's story | Flappy | N | 10 |

### Online (13)

| Id | Spanish | English | What to do | Mode | Kind | Points |
|---|---|---|---|---|---|---|
| `online_1` | Hola, mundo | Hello, World | Finish an online round with someone else | Online | D | 5 |
| `gana_hunt` | Temporada de caza | Hunting Season | Win a round of Monster Hunt | Online | D | 10 |
| `gana_race` | Primero en la fila | First in Line | Come first in a Race | Online | D | 10 |
| `gana_koth` | De aquí no me mueve nadie | I Live Here Now | Win a round of King of the Hill | Online | D | 10 |
| `gana_flight` | Impecable | Spotless | Win a round of Clean Flight | Online | D | 10 |
| `gana_last` | El último apaga la luz | Last One Out, Lights Off | Win a round of Last One Flying | Online | D | 10 |
| `gana_crown` | Pesa, pero me queda bien | Heavy, but It Suits Me | Win a round of The Crown | Online | D | 10 |
| `todos_modos` | Todoterreno | All-Rounder | Win in the 6 modes | Online | N | 20 |
| `coop_jefe` | Trabajo en equipo | Teamwork | Beat a boss online with someone else | Online | D | 10 |
| `diario_1` | Rutina diaria | Daily Routine | Finish a daily challenge | Online | D | 5 |
| `diario_7` | Semana completa | Full Week | Finish the daily challenge on 7 different days | Online | N | 15 |
| `roba_corona` | Mano larga | Sticky Fingers | Steal the crown 10 times | Online | N | 10 |
| `empujon` | Fue sin querer | Oops, Sorry | Shove another player with a ground pound | Online | D | 5 |

### Combat (19)

| Id | Spanish | English | What to do | Mode | Kind | Points |
|---|---|---|---|---|---|---|
| `pisotones_100` | Control de plagas | Pest Control | Stomp 100 enemies | Adventure | N | 10 |
| `vencidos_1000` | Extinción masiva | Mass Extinction | Defeat 1,000 enemies, any way | Adventure | N | 20 |
| `bomba` | ¡Kabum! | Kaboom! | Blow up an enemy | Adventure | D | 5 |
| `bomba_doble` | Dos pájaros de un tiro | Two Birds, One Bomb | Blow up two enemies with one explosion | Adventure | D | 10 |
| `caja_trueno` | Entrega exprés | Express Delivery | Defeat an enemy with a Thunder Crate | Adventure | D | 10 |
| `planta_come` | Buen provecho | Bon Appétit | Push or throw an enemy into a Carnivorous Plant | Adventure | D | 10 |
| `planta_bomba` | Comida picante | Spicy Food | Make a Carnivorous Plant swallow a bomb | Adventure | D | 10 |
| `planta_escape` | No soy un aperitivo | I'm Not a Snack | Get out of a Carnivorous Plant alive | Adventure | D | 5 |
| `rodillo_strike` | ¡Strike! | Strike! | Knock down two enemies with one kick of a Roly-poly | Adventure | D | 10 |
| `escarabajo_lanzado` | Escarabajo exprés | Beetle Mail | Hit an enemy with a thrown Rhino Beetle | Adventure | D | 10 |
| `bola_nieve` | En toda la cara | Right in the Face | Hit an enemy with a thrown snowball | Adventure | D | 5 |
| `racha` | El suelo es lava | The Floor Is Lava | Stomp 4 enemies without touching the ground | Adventure | D | 10 |
| `a_la_lava` | Baño caliente | Hot Tub | Push or throw an enemy into lava | Adventure | D | 10 |
| `a_los_pinchos` | Acupuntura | Acupuncture | Push or throw an enemy onto spikes | Adventure | D | 10 |
| `sin_suelo` | Le movieron el piso | Rug Pull | Break the block an enemy is standing on | Adventure | D | 10 |
| `ladron` | ¡Al ladrón! | Stop, Thief! | Catch the Crabby that stole the goal without dying on the way | Adventure | D | 10 |
| `traca` | Traca final | Grand Finale | Reach the goal with 4 enemies in view | Adventure | D | 10 |
| `todos_gummies` | Surtido de gomitas | Assorted Gummies | Defeat the 7 kinds of Gummy | Adventure | N | 10 |
| `todos_crabbies` | Mariscada | Seafood Platter | Defeat the 8 kinds of Crabby | Adventure | N | 10 |

### Jokes (21)

| Id | Spanish | English | What to do | Mode | Kind | Points |
|---|---|---|---|---|---|---|
| `causas` | Curiosidad científica | For Science | Die of 6 different causes | Both | N | 10 |
| `muertes_100` | Cliente frecuente | Frequent Dier | Die 100 times | Both | N | 10 |
| `techo` | Techo bajo | Low Ceiling | Get catapulted into the ceiling | Adventure | D | 5 |
| `pinguino` | Trineo con pico | Sled with a Beak | Ride a Penguin until it throws you off | Adventure | D | 10 |
| `aire` | La última bocanada | Last Gasp | Breathe again with less than 1 second of air left | Adventure | D | 10 |
| `sombrero` | Quítate el sombrero | Hats Off | Pay the Toll Mouth with the helmet you are wearing | Adventure | D | 10 |
| `terco` | A la undécima va la vencida | Eleventh Time's the Charm | Finish a level where you had died 10 times | Both | P | 10 |
| `perdon_gummy` | Perdóname, Gummy | I'm Sorry, Gummy | Lose the trail Gummy 25 times | Adventure | N | 5 |
| `creditos` | Nadie lee esto | Nobody Reads These | Watch the credits without skipping them | Adventure | D | 10 |
| `claudio` | Hola, Claudio 🔒 | Hi, Claudio | Keep Claudio company for 5 seconds | Adventure | D | 5 |
| `checkpoint` | Buen punto de guardado 🔒 | Good Save | Die within 3 seconds of touching a checkpoint | Adventure | D | 5 |
| `tan_cerca` | Tan cerca… 🔒 | So Close… | Die less than 5 tiles from the goal | Adventure | D | 5 |
| `drama` | Un poco de drama 🔒 | Drama Queen | Finish a level with less than 25 points out of 100 | Both | P | 5 |
| `fuego_amigo` | Fuego amigo 🔒 | Friendly Fire | Die to your own bomb | Adventure | D | 5 |
| `boing` | Boing, boing, boing 🔒 | Boing, Boing, Boing | Bounce 10 times in a row on trampolines | Adventure | D | 5 |
| `quieto` | ¿Hola? ¿Hay alguien? 🔒 | Hello? Anyone There? | Stand still for 2 minutes in a level | Adventure | D | 5 |
| `director_tecnico` | Director técnico 🔒 | Backseat Gamer | Watch the menu's monster reach the finish | Both | D | 5 |
| `tostadora` | Me ganó una tostadora 🔒 | Beaten by a Toaster | Lose a bonus match against the bot | Adventure | D | 5 |
| `madrugada` | Un nivel más y a dormir 🔒 | One More Level, Then Bed | Finish a level between 2 and 5 in the morning | Both | D | 5 |
| `no_cuenta` | Este no cuenta 🔒 | This One Doesn't Count | Open the achievements 10 times | Both | N | 5 |
| `platino` | ¿Y ahora qué? | Now What? | Unlock all the others | Both | P | 50 |

## How it is built

```
src/achievements/Catalog.lua       the rows: id, section, mode, points, hidden, kind, goal, the fact it listens to, playId = nil
src/achievements/Achievements.lua  receives facts, keeps counts, unlocks, saves
src/achievements/Credit.lua        reads the existing saves, once
src/achievements/Platform.lua      does nothing today; Google Play later
src/ui/AchievementBanner.lua       the queue and the banner
src/states/menu/AchievementsState.lua   the screen
tools/art/ui/make_achievements.py  icons, trophy
```

**The announcer.** One function that is nil unless somebody listens, like `Entity.onKill` today. The simulation says
what happened and never knows about achievements. Shared code stays free of graphics, sound and saving (golden rule 1).

| Fact | Announced from | What it carries |
|---|---|---|
| a level finished | the story's and the Flappy campaign's `onFinish`, after it is saved | save, level, `result()` (hits, deaths, stars, lives, exit…), grade, difficulty, clock |
| a bonus match ended | `bonus.onEnd` (`StoryMapState`), after it is saved | won or lost, both scores |
| the tutorial finished | it has **no** `onFinish`, and finishing and leaving return to the same screen: announce it on reaching the goal | |
| an enemy defeated | every way an enemy dies, see below | type, **cause**, who caused it, id of the explosion or kick |
| the player died | where `DeathCause` is decided | cause, source, time since the checkpoint, distance to the goal |
| a deed | the place where it happens (plant, penguin, trampoline, Toll Mouth, crown…) | its name and, if any, a number |
| a menu fact | shop, credits, this screen, the menu's demo | its name |

**Enemies.** `Entity.onKill` is not enough as it is: only `dieFling`, `dieBurst` and `dieEaten` call it, without a
cause; `stomp` and `shatter` do not (the level counts those in its own `stomp` handler); and it is a single slot that
the level's grade already uses. So: one announcement from all five, with cause and author, that several can listen to,
and the grade must keep counting exactly what it counts today. The places that kill or push: `Explosions`, `LevelTiles`, `rollbug`, `beetle`, `carnivoreplant`, lava, spikes, `Carry`
(`thrownBy`), `Interactions` (`lastHitter`).

**Missing from `result()`** and to be added: hearts left, whether the flashlight was used, room resets, motes (left out
of `items` on purpose, so apart), and the hits and deaths carried over `nextLevel`.

**Online.** The server runs the simulation, so it knows the author. It applies the same rules and sends the id of the
deed with its player as one more event of the room; only that player's client uses it and saves it. The server stores
nothing. It is an incompatible change:
`Protocol.VERSION` + 1 and a new `version.txt`. A client that cheats only fools its own list.

**Saving.** `achievements.dat`, through `src/core/SaveFile.lua` (with its `.bak`): unlocked ids with their date,
counters, sets, which ones are new. An id it does not know (an older version of the game) is kept, not deleted.

**Texts.** `ach.<id>.name` and `ach.<id>.desc` in `assets/lang/translations.csv`, plus the screen's own.

**Google Play (step 4).** It does exist: Play Games Services has achievements, including hidden ones and ones with
steps. What its rules ask and how the list stands:

| Rule | The list |
|---|---|
| at most 400 achievements and 2,000 points; each ≤ 200 and a multiple of 5 | 132 and 1,500: room for later ones |
| at least 10 visible, 40 or more recommended | 112 visible |
| at least 4 within the first hour | a new player starts in Flappy (Adventure, tutorial included, is locked until its campaign is finished): "Jailbreak", "Clean Flight", "Fully Loaded", "The Second Customer", the first boss |
| all obtainable | see "Numbers to check" |
| hidden ones only for surprises and spoilers | 20 |
| name ≤ 100 characters, description ≤ 500, icon 512×512 | names ≤ 30 |

LÖVE has no connection to it, so it needs a small Java bridge in the Android build
([known-debt](../architecture/known-debt.md)). When it signs in, it sends everything already unlocked, so nobody loses
what they earned before. Sources: [achievements](https://developer.android.com/games/pgs/achievements),
[quality list](https://developer.android.com/games/pgs/quality).

## Numbers to check

These come from me, not from play. Each needs a test that does it in a real level of the campaign. If it cannot be
done, the number goes down: 4 stomps without landing (`racha`), 2 with one explosion (`bomba_doble`), 2 with one
Roly-poly (`rodillo_strike`), 4 enemies at the goal (`traca`), 10 bounces (`boing`), twice the bot's points
(`sin_rival`), a dark level without the flashlight (`a_ciegas`), 95 % in the duel (`duelo_ritmo`), and the grades: an S
in 10 levels (`diez_s`), an average of 85 in a whole island or zone (`isla_nota`, `zona_nota`).

**Checked (2026-12-26, harness `achievements`, case `posible`):** `sin_rival` and `a_ciegas` can be done as written. One
of the user's own slots already has `isla_nota`. Not proven: `diez_s` (their best slot has 2 S) and `zona_nota` (82 is
their best zone under today's Flappy rules).

**Checked for release 2 (same day, cases `historia` and `sitios`, plus `rhythm_duel` and `giantbeetle_rules`):** all the
other numbers can be done as written, each in a level of the story with buttons only. One rule changed: Claudio's company
counts from 4.5 tiles instead of 2, because he cannot be reached. Where each one was done:
[the system page](../gameplay/achievements.md#can-they-be-done).

"An S in every level" and an S for a whole island were left out: nothing shows they can be done.

## Tests

- **New harness `achievements`:** unique ids; each with texts in every language, an icon and valid points; the total
  within Google's limits; each row unlocked by its facts and by nothing else; each way of killing in a real
  simulation, with its author and without one; nothing counts in the places on the "does not count" list; existing
  saves credited once per achievement; the ones that depend on a single level still have what they need there (Claudio in
  `tutorial`, the thief in `canon_trampolines`, the Toll Mouth and a helmet in `caldera_roja`); a Game Over and a deleted slot take nothing away; the banner's queue; captures of the screen
  and the banner at 960, 1280 and 1600.
- **`menu_flow`:** the trophy by keyboard, pad, mouse and touch; the secret code and the 7 taps still work.
- **Online:** the fact reaches the player who caused it and nobody else; nobody wins alone, or by arriving second.
- `project_check` and `run.sh all`.

For a person: whether the names are funny, the icons, the sound, and whether the banner gets in the way.

## Order

1. The core, the trophy, the screen, the banner, all the icons, and everything of kind P, with existing saves credited.
2. Deeds and counters in single player.
3. Online, and "Now What?".
4. Later, with the Play build: Google Play.

Each of steps 1 to 3 is a version that can be published. Until its step is built, an achievement is not shown, so the
screen never lists one that cannot be earned.

## Calls I made (approved by the user, 2026-12-26)

1. An island needs its bonus match won; a Flappy zone needs all its caged flappies freed.
2. Beating the game on a hard difficulty also grants the easier ones.
3. Free Play and the endless Flappy mode do not count (today they are only in the debug menu).
4. One set for the whole game, not per save slot.
5. The secret bosses are hidden, to avoid spoilers.
6. The version number moves to the top right.
7. The banner waits during films.
8. No rewards for unlocking.
9. Online, the jokes and funny kills count, but not the counters (100 stomps, 1,000 enemies, 100 deaths).
10. Winning online needs a rival and first place.
11. The grade of a whole island or zone asks for an A, not an S.
