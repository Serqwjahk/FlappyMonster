# Signs and secret exits: the audit (2026-12-30)

**Status: approach B APPROVED by the user (2026-12-30), with the 75 signs of the puzzle rooms removed; BUILT 0.6.81 ([plan](signs-and-secrets-plan.md)).** 63 signs are left. Asked by the user (2026-12-30): in every level some signs give
too much away (where a secret exit is and how to reach it, the whole mechanic when it can be worked out, e.g. world 8) or are filler;
and the secret exits, above all those to the puzzle levels, are nearly all in plain sight with an easy way to them. "The player is
supposed to explore to discover these things."

Liked by the user: the Temple of Weights (you see that there IS an exit, not how to get there) and the Observatory (the exit is
disguised inside a giant telescope; the bad part is the sign that gives it away).

This changes two earlier decisions: the review of 2026-12-18 ([signs-and-switch-order](signs-and-switch-order.md) § 5) and "one important
sign per room" of the puzzle levels ([puzzle-rooms](puzzle-rooms.md)).

## 1. The numbers

170 signs in 47 levels.

| Group | Signs | Keep | Trim | Remove | Bug |
|---|---|---|---|---|---|
| Tutorial (its job is to explain) | 25 | 25 | | | |
| Test levels of Free Play | 6 | 6 | | | |
| Next to a secret exit | 7 | | | 7 | |
| Story levels, lairs and boss levels | 53 | 1 | 27 | 23 | 2 |
| Puzzle rooms | 79 | 3 | 1 | 75 | |
| **Total** | **170** | **35** | **28** | **105** | **2** |

- **All 7 signs next to a secret exit give it away.** They are the 7 exits to the puzzle levels that have a sign; the other 6 exits have none.
- **The camera of 6 important signs outside the puzzle rooms shows something already on screen**, and in the 79 of the puzzle rooms the whole room is already on screen: pressing
  UP teaches nothing new.
- **World 8 says the same thing up to three times**: 8-4 is the last level of the island and repeats two texts of 8-1 word for word.
- **Bug:** the two signs of `mente_espejo` (13,16) and (471,16) have no text, so the player reads "(texto del cartel sin poner)".
- **The Collection gives it away too.** The clue of a missing puzzle piece names the place ("somebody left a huge telescope on the roof of
  the Observatory"); the clue of a missing splinter only says "a secret exit is hidden somewhere in the Caves".

## 2. The rules (proposal)

A sign may only:

1. teach a **button**, the first time it is needed;
2. tell a **rule that cannot be seen** (noise, the toll of the stone mouth, the rehearsal of the bell);
3. state a **problem whose answer is far away**, never the answer. Its camera may show the place, without words that explain it.

If the first touch shows it, there is no sign. No text (a sign, the Collection, an achievement) names or shows a secret exit.

A secret exit must hide **one of two things**, and it is never on the way forward:

- **the way:** you see the red plate, but not how to get in (Temple of Weights);
- **the place:** you see something that looks like scenery, and the plate is inside (Observatory).

The clue is in the world: a crack, a trunk that is too thick, a bell that shows through the rock.

## 3. The 13 secret exits

"Seen from" = where one can stand with the red plate inside the 1280 × 720 view (calculated from the level's cells, counting only the size of the view).

| Exit | How it is today | Hides | Verdict |
|---|---|---|---|
| 2-4 `arrecife_globo` | behind a fake wall under water | the place | good |
| 3-3 `templo_de_los_pesos` | the plates show inside the wall; the way in is a fake wall next to a high Activator | the way | good (the user's example) |
| 4-2 `cantera_dinamita` | the end of the miners' tunnel, behind fake dirt | the way | good; its Collection clue names the tunnel |
| 4-3 `taller_trampas` | on top of a fake chimney at the start | the place | good |
| 7-4 `templo_del_eco` | in the dark, breakable floor and fake wall | the place | good |
| 9-2 `caldera_roja` | the plate shows inside the hanging rock; fake rock around it | the way | good |
| 8-3 `observatorio_estelar` | inside the telescope | the place | good; **the sign goes** |
| 5-2 `el_teleferico` | at the bottom of the cave of the extra life, down the old cable car | the place | good; **the sign on the cliff goes** |
| 1-3 `bosque_interruptores` | an open tree house: the plate is seen from the canopy route (rows 6 and 9) and two jumps away | nothing | **redo** |
| 2-1 `playa_rebotes` | an open hut: the plate is seen from the walkway (row 9), with a step that leads to it | nothing | **redo** |
| 3-2 `rio_revuelto` | an open ledge: the plate is seen from the upper path; you drop through the crack | nothing | **redo** |
| 6-2 `tempanos_a_la_deriva` | an open hollow at sea level, seen from the floes | only the jump back | **the user is changing it** (below) |
| 7-1 `cavernas_cristal` | an open chamber seen from the floor of the tank, with steps down to it | nothing | **redo** |

## 4. Three ways to do it

| | What | For | Against |
|---|---|---|---|
| A | only the signs and the Collection clues | half the problem, no level touched | four exits stay in plain sight |
| **B (recommended)** | A + each open exit gets its OWN disguise | exploring is rewarded, and no two are found the same way | touches levels the user edits by hand: only the cells around the exit |
| C | A + the same fake wall in front of the four | the cheapest that hides them all | the answer is always "rub against every wall" |

With B (to be measured when built, with the tests of each exit: nobody enters by accident, one can always get out):

| Exit | Proposal | Hides |
|---|---|---|
| 1-3 tree house | closed all around: you see the plate through the window and no door. It gets a trunk down to the branch below: fake bark, hollow, with leaf steps inside | the way |
| 2-1 hut | its shutters are down, so it is just a hut on stilts. The front opens only when you are inside, like the telescope (`DecoFx.opened`); you get in through its right side | the place |
| 3-2 ledge | walled on every side: from below you see the plate with no way in. The way in is a cracked stretch of the path above: ground pound | the way |
| 7-1 belfry | the steps are plugged with fake rock. From the tank you still see the bell and the plate below the floor | the way |
| 6-2 iceberg | only the sign goes. The user has an edit in progress | the user's |
| 5-2, 8-3 | only the sign goes | as today |

The clues of the 8 puzzle pieces that come from a secret exit become like the splinters': "A secret exit is hidden somewhere in …".

**The user's edit of 6-2** (not committed: three more Gusts, two floes, the trampoline moved out). With it `iceberg_hueco` fails: from the
floe 1 or 2 of 10 tries get in and swimming 0 of 10; in the committed level, 10 of 10, and 6 to 8 of 10. If the exit is meant to be
harder, the test must be told the new way in; if not, one Gust too many. → 0.6.82: committed as the user left it; the test asks for the way from above, and the pool got a
trampoline back, on its other wall. The user: "only from above is fine".

## 5. New texts (the 28 to trim)

| Key | Spanish | English |
|---|---|---|
| `tut.bomb` | ¡Una bomba! Tócala y sal corriendo. Con {grab} la coges sin encenderla. | A bomb! Touch it and run. With {grab} you pick it up without lighting it. |
| `tut.pound` | ¡Salta y pulsa {crouch} para caer como una roca! | Jump and press {crouch} to drop like a rock! |
| `tut.bump` | ¡Dale un cabezazo a los bloques de arriba! | Bump the blocks above you with your head! |
| `tut.seals` | Tres cerrojos y ninguna llave. El bosque es grande… | Three locks and no key. These woods are big... |
| `puzzle.pen_2` | ¿Se ha atascado algo? El botón de la entrada lo deja todo como estaba. | Is something stuck? The button by the entrance puts it all back. |
| `tut.dig` | ¡La laguna está seca! Y la caseta de la compuerta, cerrada con llave. | The lagoon is dry! And the sluice hut is locked. |
| `tut.bubbles_down` | ¡Ojo con las burbujas oscuras! Van hacia abajo. | Watch out for the dark bubbles! They go down. |
| `tut.thief_up` | ¡Ese Crabby se lleva la meta! Y corriendo no lo pillas… | That Crabby is taking the goal! And you can't outrun it... |
| `tut.reef_gate` | ¡A este pez globo le falta aire! Algo habrá en el barco hundido… | This pufferfish is out of air! There must be something in the sunken ship... |
| `tut.kingdoor` | La puerta del Rey está cerrada. En el salón de abajo, el suelo suena a hueco… | The King's door is shut. Down in the hall, the floor sounds hollow... |
| `tut.oneseed` | Solo hay UNA semilla… y el río del final no tiene puente. | There is only ONE seed... and the river at the end has no bridge. |
| `tut.temple_ram` | Esa pared está rajada, pero tus saltos no le hacen ni cosquillas. | That wall is cracked, but your jumps don't even tickle it. |
| `tut.snowkey` | ¡El refugio está cerrado con llave! Alguien ha estado escondiendo cosas en la nieve… | The shelter is locked! Somebody has been hiding things in the snow... |
| `tut.coldgun` | El mar es muy ancho y el cañón de frío está apagado. ¿Quién lo habrá apagado? | The sea is very wide and the cold gun is off. Who switched it off? |
| `tut.bay_goal` | ¡Mira, la meta está justo ahí arriba! Pero ni saltando llegas… | Look, the goal is right up there! But you can't reach it, not even jumping... |
| `tut.geode` | La puerta tiene TRES cristales, y los tres están apagados. | The door has THREE crystals, and all three are dark. |
| `tut.heavy` | ¡Aquí todo pesa más! Mira antes de dejarte caer. | Everything is heavier here! Look before you drop. |
| `tut.echo` | ¡Shhh! El templo escucha. Y los lúgubres van a donde suena algo. | Shhh! The temple is listening. And the Gloomies go wherever there is a noise. |
| `tut.echodoor` | La gran puerta está cerrada. Lo que la abre está lejísimos… y hace mucho ruido. | The great door is shut. What opens it is very far away... and very loud. |
| `tut.echobell` | ¡La Campana del Eco! Lo escucha todo… y luego lo repite. | The Echo Bell! It hears everything... and then repeats it. |
| `tut.moths` | Las polillas van hacia la luz. | Moths go towards the light. |
| `tut.mothkey` | ¡La verja está cerrada con llave! ¿Quién se la habrá llevado? | The gate is locked! Who could have taken the key? |
| `tut.gloomylair` | Aquí nadie te ve, pero todos te oyen. | Nobody can see you here, but they can all hear you. |
| `tut.gloomywall` | ¡Esta pared tiene grietas! Y de ahí abajo sube olor a pólvora… | This wall is cracked! And there is a smell of gunpowder from down there... |
| `nubes.landing` | ¡Demasiado alto! El cañón te ha subido a una isla en el cielo. | Too high! The cannon has shot you up to an island in the sky. |
| `tut.rockwall` | ¡Esta pared tiene grietas! Y en el tubo de lava se ha quedado algo… | This wall is cracked! And something was left in the lava tube... |
| `tut.caldera_fuego` | RESISTENCIA AL FUEGO: cógela con {grab}. Mantén {crouch} para usarla: 20 segundos sin que queme la lava. | FIRE RESISTANCE: pick it up with {grab}. Hold {crouch} to use it: 20 seconds safe from lava. |
| `tut.caldera` | ¡La boca de piedra tiene hambre! Solo se come cosas valiosas. | The stone mouth is hungry! It only eats valuable things. |

Three of them also stop being important, because their camera shows what is on screen or the solution: `tut.seals`, `tut.bay_goal`, `tut.coldgun`.
`tut.geode` keeps its camera only on the door.

## 6. Every sign

Camera: "on screen" = it shows something already in view; "off screen" = it shows something far; "room" = the whole room is already in view; "—" = a normal sign.
The tutorial (25) and the two test levels (6) are left out: they stay as they are.

### 1 Meadow

| Level | Cell | Sign | Camera | Verdict | Why |
|---|---|---|---|---|---|
| `valle_soleado` | (7,14) | `tut.run_tip` | — | keep | teaches a button; the user asked for it |
| `valle_soleado` | (52,12) | `tut.wind_shelter` | — | **remove** | the first Gust blows right there, with a block to hide behind: playing shows it |
| `pradera_explosiva` | (15,18) | `tut.bomb` | — | **trim** | needed for {grab}; the cracked rocks and the throw are found by playing |
| `pradera_explosiva` | (37,18) | `tut.pound` | — | **trim** | needed for the button |
| `bosque_interruptores` | (8,21) | `tut.bump` | — | **trim** | needed once; the ON / OFF part is seen on hitting it |
| `bosque_interruptores` | (66,9) | `tut.treehouse` | off screen | **remove** | its camera shows the secret exit |
| `bosque_interruptores` | (115,21) | `tut.seals` | on screen | **trim** | names the three hiding places. Its camera point is already on screen, and every switch already shows its lock opening |
| `corral_aplastador` | (6,11) | `puzzle.pen_1` | room | keep | the first Crusher of the game: what it waits for cannot be guessed |
| `corral_aplastador` | (23,11) | `puzzle.pen_2` | room | **trim** | the crack and the arrow are seen; only the reset is worth telling |
| `corral_aplastador` | (43,11) | `puzzle.pen_3` | room | **remove** | gives the move (the head) |
| `paseo_gummy` | (7,11) | `puzzle.stroll_1` | room | keep | the first trail Gummy: how it thinks |
| `paseo_gummy` | (27,11) | `puzzle.stroll_2` | room | **remove** | gives the solution (the pop block) |
| `paseo_gummy` | (49,11) | `puzzle.stroll_3` | room | **remove** | gives the solution (leave one in) |

### 2 Coast

| Level | Cell | Sign | Camera | Verdict | Why |
|---|---|---|---|---|---|
| `playa_rebotes` | (24,16) | `tut.bubbles` | — | **remove** | the column is seen going up and touching it is enough |
| `playa_rebotes` | (85,14) | `tut.hut` | off screen | **remove** | its camera shows the secret exit |
| `playa_rebotes` | (126,17) | `tut.dig` | off screen | **trim** | the whole solution: where the sluice is, where the key is and which move digs it up. The camera on the hut stays |
| `jungla_colgante` | (54,9) | `tut.bubbles_down` | — | **trim** | the warning is fair (they drown you); the way out is for the player to find |
| `canon_trampolines` | (124,13) | `tut.thief_up` | — | **trim** | says the thief's only weak point, which is the whole level |
| `arrecife_globo` | (102,10) | `tut.reef_gate` | off screen | **trim** | four steps of the solution in order. The camera on the wreck stays, or nobody would go back 40 tiles |
| `muelle_aplastador` | (5,11) | `puzzle.pier_1` | room | **remove** | the plate shows it on the first step |
| `muelle_aplastador` | (24,11) | `puzzle.pier_2` | room | **remove** | gives the idea (hold the gate) |
| `muelle_aplastador` | (48,11) | `puzzle.pier_3` | room | **remove** | describes what is on screen |
| `muelle_aplastador` | (72,11) | `puzzle.pier_4` | room | **remove** | gives the solution (over the water) |
| `rumbo_gummy` | (12,11) | `puzzle.course_1` | room | **remove** | releasing the Gummy shows it |
| `rumbo_gummy` | (36,11) | `puzzle.course_2` | room | **remove** | gives the solution (turn it halfway) |
| `rumbo_gummy` | (65,11) | `puzzle.course_3` | room | **remove** | gives the solution (falls in coming back) |
| `rumbo_gummy` | (92,11) | `puzzle.course_4` | room | **remove** | filler |
| `guarida_cangrejo_rey` | (7,13) | `tut.kinglair` | — | **remove** | the crabs are seen walking on the walls |
| `guarida_cangrejo_rey` | (66,13) | `tut.kingdoor` | off screen | **trim** | place, move and goal, all told. The camera on the hall stays |

### 3 Jungle

| Level | Cell | Sign | Camera | Verdict | Why |
|---|---|---|---|---|---|
| `senda_del_dosel` | (10,21) | `tut.oneseed` | — | **trim** | the river is fair (there is only one seed); "three good spots" and what to do are not |
| `rio_revuelto` | (143,13) | `tut.ledge` | on screen | **remove** | says where the door is; its camera shows the secret exit |
| `templo_de_los_pesos` | (52,29) | `tut.temple_ram` | — | **trim** | names the Beetle, which is walking right beside the wall |
| `ruinas_aplastador` | (4,20) | `puzzle.ruins_1` | room | **remove** | gives half of it: neither head nor feet |
| `ruinas_aplastador` | (26,20) | `puzzle.ruins_2` | room | **remove** | describes what is on screen |
| `ruinas_aplastador` | (53,24) | `puzzle.ruins_3` | room | **remove** | explains the launcher; one hit shows it |
| `ruinas_aplastador` | (80,15) | `puzzle.ruins_4` | room | **remove** | gives half of it |
| `safari_gummy` | (4,11) | `puzzle.safari_1` | room | **remove** | one hit shows it |
| `safari_gummy` | (28,11) | `puzzle.safari_2` | room | **remove** | explains the grate; walking into it shows it |
| `safari_gummy` | (54,11) | `puzzle.safari_3` | room | **remove** | describes what is on screen |
| `safari_gummy` | (86,11) | `puzzle.safari_4` | room | **remove** | gives the order of the solution |

### 4 Fortress

| Level | Cell | Sign | Camera | Verdict | Why |
|---|---|---|---|---|---|
| `prensa_abandonada` | (7,11) | `puzzle.press_1` | room | **remove** | gives the solution (it aims too high) |
| `prensa_abandonada` | (29,11) | `puzzle.press_2` | room | **remove** | repeats pier_1 |
| `prensa_abandonada` | (53,11) | `puzzle.press_3` | room | **remove** | gives the solution (launch it over the lava) |
| `prensa_abandonada` | (79,11) | `puzzle.press_4` | room | **remove** | describes what is on screen |
| `prensa_abandonada` | (103,11) | `puzzle.press_5` | room | **remove** | gives the solution (hit twice) |
| `prensa_abandonada` | (129,11) | `puzzle.press_6` | room | **remove** | gives the solution (the corner block) |
| `prensa_abandonada` | (153,11) | `puzzle.press_7` | room | **remove** | gives half of it; the one-use plate shows itself when it stays down |
| `linea_de_montaje` | (6,11) | `puzzle.line_1` | room | **remove** | describes what is on screen |
| `linea_de_montaje` | (30,11) | `puzzle.line_2` | room | **remove** | gives the solution (the box) |
| `linea_de_montaje` | (56,11) | `puzzle.line_3` | room | **remove** | gives the solution (the Crusher as the floor) |
| `linea_de_montaje` | (80,11) | `puzzle.line_4` | room | **remove** | describes what is on screen |
| `linea_de_montaje` | (106,11) | `puzzle.line_5` | room | **remove** | filler |
| `linea_de_montaje` | (139,11) | `puzzle.line_6` | room | **remove** | gives half of it (the belt) |
| `linea_de_montaje` | (170,11) | `puzzle.line_7` | room | **remove** | gives the solution (the belt as a brake) |

### 5 Mountains

| Level | Cell | Sign | Camera | Verdict | Why |
|---|---|---|---|---|---|
| `cumbres_escarcha` | (132,11) | `tut.snowkey` | off screen | **trim** | says where the key is and which move gets it out. The camera on the grotto stays |
| `el_teleferico` | (70,7) | `tut.oldcabin` | off screen | **remove** | its camera shows the cave of the old cabin |
| `glaciar_gemelos` | (4,11) | `puzzle.twins_1` | room | **remove** | the first push shows it |
| `glaciar_gemelos` | (29,11) | `puzzle.twins_2` | room | **remove** | gives the idea (he is the step) |
| `glaciar_gemelos` | (52,11) | `puzzle.twins_3` | room | **remove** | gives the idea (the distance) |
| `glaciar_gemelos` | (78,11) | `puzzle.twins_4` | room | **remove** | one try shows it |
| `glaciar_gemelos` | (108,11) | `puzzle.twins_5` | room | **remove** | filler |
| `expedicion_gummy` | (4,13) | `puzzle.expedition_1` | room | **remove** | describes what is on screen |
| `expedicion_gummy` | (28,13) | `puzzle.expedition_2` | room | **remove** | describes what is on screen |
| `expedicion_gummy` | (52,13) | `puzzle.expedition_3` | room | **remove** | describes what is on screen |
| `expedicion_gummy` | (78,13) | `puzzle.expedition_4` | room | **remove** | gives the idea (while it walks) |
| `expedicion_gummy` | (108,13) | `puzzle.expedition_5` | room | **remove** | filler |

### 6 Frozen Coast

| Level | Cell | Sign | Camera | Verdict | Why |
|---|---|---|---|---|---|
| `fabrica_criogenica` | (7,25) | `tut.cryoice` | — | **remove** | the cannon freezes the water in front of you every few seconds |
| `fabrica_criogenica` | (127,25) | `tut.coldgun` | off screen | **trim** | names the hut on the roof, and the camera shows that hut: the solution, not the problem. Becomes a normal sign (the cannon is on screen; its switch already shows it firing) |
| `tempanos_a_la_deriva` | (43,15) | `tut.gustguard` | on screen | **remove** | its camera shows the way in |
| `bahia_de_las_mareas` | (12,17) | `tut.bay_goal` | on screen | **trim** | the second half is the idea of the whole level. Its camera point is already on screen: normal sign |
| `bahia_de_las_mareas` | (161,10) | `tut.bay_sluice` | — | **remove** | the switch, the way back and the danger, all told; the switch already shows the goal with the camera |
| `glaciar_cangrejo` | (73,12) | `tut.icegate` | — | **remove** | the closed door is beside it; the text only adds where its switch is. The switch already shows the door opening |
| `astillero_helado` | (4,11) | `puzzle.shipyard_1` | room | **remove** | the first switch shows it |
| `astillero_helado` | (28,11) | `puzzle.shipyard_2` | room | **remove** | gives the idea (ride it) |
| `astillero_helado` | (56,11) | `puzzle.shipyard_3` | room | **remove** | one try shows it |
| `astillero_helado` | (80,11) | `puzzle.shipyard_4` | room | **remove** | gives half of it |
| `astillero_helado` | (104,11) | `puzzle.shipyard_5` | room | **remove** | gives half of it (the magnet of the pit) |
| `gummy_polizon` | (4,13) | `puzzle.stowaway_1` | room | **remove** | gives the solution (the Crusher as a plug) |
| `gummy_polizon` | (28,13) | `puzzle.stowaway_2` | room | **remove** | gives the trap |
| `gummy_polizon` | (52,13) | `puzzle.stowaway_3` | room | **remove** | gives half of it |
| `gummy_polizon` | (78,13) | `puzzle.stowaway_4` | room | **remove** | describes what is on screen |
| `gummy_polizon` | (112,13) | `puzzle.stowaway_5` | room | **remove** | filler |

### 7 Caves

| Level | Cell | Sign | Camera | Verdict | Why |
|---|---|---|---|---|---|
| `cavernas_cristal` | (95,28) | `tut.geode` | off screen | **trim** | the camera visits the door AND the end of the three tunnels. Leave only the door |
| `cavernas_cristal` | (161,33) | `tut.drownedbell` | on screen | **remove** | stands inside, beside the exit: useless as a clue, and its tag gives the place away |
| `cavernas_cristal` | (177,22) | `tut.heavy` | — | **trim** | a fair warning before a blind drop; the rest is felt |
| `templo_del_eco` | (8,12) | `tut.echo` | — | **trim** | the noise is invisible, so the rule stays; the list goes |
| `templo_del_eco` | (45,12) | `tut.echodoor` | off screen | **trim** | names the wing of the Activator. The camera on the door and the bell stays |
| `templo_del_eco` | (58,45) | `tut.echobell` | — | **trim** | the full manual of the bell; touching it once teaches the rest |
| `gruta_del_farol` | (8,12) | `tut.moths` | — | **trim** | the attraction is a rule worth a line; the two ways to escape are the fight |
| `gruta_del_farol` | (67,12) | `tut.mothkey` | off screen | **trim** | says the exact place. The camera on the nest stays, without words |
| `gruta_lugubre` | (7,12) | `tut.gloomylair` | — | **trim** | the noise is invisible, so the rule stays; the tactic goes |
| `gruta_lugubre` | (65,12) | `tut.gloomywall` | off screen | **trim** | names the place of the bomb. The camera stays |
| `campanario_hundido` | (3,14) | `puzzle.belfry_1` | room | keep | a rehearsal that is undone is the one rule that looks like a bug without words |
| `campanario_hundido` | (27,14) | `puzzle.belfry_2` | room | **remove** | gives the solution (the echo falls in) |
| `campanario_hundido` | (51,14) | `puzzle.belfry_3` | room | **remove** | gives the solution (rehearse waiting) |
| `campanario_hundido` | (75,14) | `puzzle.belfry_4` | room | **remove** | gives the solution |
| `campanario_hundido` | (99,14) | `puzzle.belfry_5` | room | **remove** | gives the solution |
| `campanario_hundido` | (125,14) | `puzzle.belfry_6` | room | **remove** | one try shows it |
| `gummy_espeleologo` | (3,14) | `puzzle.caving_1` | room | **remove** | gives the solution (you and your echo) |
| `gummy_espeleologo` | (29,14) | `puzzle.caving_2` | room | **remove** | one try shows it |
| `gummy_espeleologo` | (59,14) | `puzzle.caving_3` | room | **remove** | gives half of it |
| `gummy_espeleologo` | (81,14) | `puzzle.caving_4` | room | **remove** | gives half of it |
| `gummy_espeleologo` | (107,14) | `puzzle.caving_5` | room | **remove** | gives the whole solution |

### 8 Starway

| Level | Cell | Sign | Camera | Verdict | Why |
|---|---|---|---|---|---|
| `nubes_de_cristal` | (8,20) | `nubes.landing` | — | **trim** | it tells the story of the island; the last sentence goes |
| `nubes_de_cristal` | (18,20) | `via.switch` | — | **remove** | the empty outlines and the three beeps show it |
| `nubes_de_cristal` | (52,19) | `nubes.metronome` | — | **remove** | the platform is moving in front of you |
| `nubes_de_cristal` | (81,18) | `via.clap` | — | **remove** | the spikes are moving in front of you |
| `pulsar` | (12,25) | `pulsar.intro` | — | **remove** | filler |
| `pulsar` | (55,13) | `pulsar.claps` | — | **remove** | filler: the spikes are in sight |
| `pulsar` | (89,5) | `pulsar.orbit` | — | **remove** | it is seen, and it says how to pass |
| `pulsar` | (145,15) | `pulsar.drop` | — | **remove** | the exact solution of the well |
| `observatorio_estelar` | (8,29) | `obs.intro` | — | **remove** | sends you to the telescope tower, where the secret is; and the rest is seen |
| `observatorio_estelar` | (64,4) | `tut.telescope` | on screen | **remove** | stands inside: its tag and its camera give away the hatch |
| `observatorio_estelar` | (73,29) | `obs.tower` | — | **remove** | the lift is moving in front of you |
| `via_estelar` | (9,29) | `via.beep` | — | **remove** | the third time in the island that it is told |
| `via_estelar` | (16,29) | `via.switch` | — | **remove** | the empty outlines and the three beeps show it |
| `via_estelar` | (48,36) | `via.spring` | — | **remove** | 8-1 already has this spring, without a sign |
| `via_estelar` | (62,23) | `via.clap` | — | **remove** | the spikes are moving in front of you |
| `via_estelar` | (93,16) | `via.dance` | — | **remove** | filler |
| `via_estelar` | (139,6) | `via.walls` | — | **remove** | repeats via.beep |
| `via_estelar` | (231,16) | `via.fork` | — | **remove** | solves a doubt nobody has yet |
| `via_estelar` | (368,43) | `via.tower` | — | **remove** | says how to climb it |
| `esclusas_estelares` | (3,30) | `puzzle.locks_1` | room | **remove** | the full rule, and the dust draws it |
| `esclusas_estelares` | (27,22) | `puzzle.locks_2` | room | **remove** | gives the solution (goes in last) |
| `esclusas_estelares` | (51,27) | `puzzle.locks_3` | room | **remove** | gives the solution (launch it before they open) |
| `esclusas_estelares` | (79,27) | `puzzle.locks_4` | room | **remove** | gives the solution (the siding) |
| `esclusas_estelares` | (103,23) | `puzzle.locks_5` | room | **remove** | gives half of it |
| `esclusas_estelares` | (129,26) | `puzzle.locks_6` | room | **remove** | describes what is on screen |
| `gummy_astronauta` | (3,30) | `puzzle.astro_1` | room | **remove** | one jump shows it |
| `gummy_astronauta` | (31,30) | `puzzle.astro_2` | room | **remove** | gives half of it |
| `gummy_astronauta` | (65,30) | `puzzle.astro_3` | room | **remove** | the crystals warn by themselves |
| `gummy_astronauta` | (100,30) | `puzzle.astro_4` | room | **remove** | one hit shows it |
| `gummy_astronauta` | (128,30) | `puzzle.astro_5` | room | **remove** | gives the solution (the Gummy holds the air) |
| `gummy_astronauta` | (158,33) | `puzzle.astro_6` | room | **remove** | the full rule of the room |

### 9 Volcano

| Level | Cell | Sign | Camera | Verdict | Why |
|---|---|---|---|---|---|
| `carrera01` | (55,24) | `tut.rockwall` | off screen | **trim** | World 9: by now everybody knows what a crack asks for. The camera on the tube stays |
| `caldera_roja` | (17,33) | `tut.caldera_fuego` | — | **trim** | the buttons are needed. The end gives away the HIDDEN ROOM under the other shore |
| `caldera_roja` | (68,11) | `tut.caldera` | off screen | **trim** | the toll is a rule nobody would guess: it stays. The rest points at the hidden room |
| `mente_espejo` | (13,16) | `None` | — | **bug** | no text was ever set: the player reads "(texto del cartel sin poner)" |
| `mente_espejo` | (471,16) | `None` | — | **bug** | no text was ever set: the player reads "(texto del cartel sin poner)" |

## 7. When it is built

- Extra lives are remembered by their position in `entities`: the signs of the exits are last in their levels, so removing them moves nothing. Removing a sign that comes BEFORE a life would hand out
  or take away lives in old saves: `playa_rebotes`, `fabrica_criogenica`, `glaciar_cangrejo`, `guarida_cangrejo_rey` and `via_estelar` need care.
- Tests that name these signs: `showcase_rules` (part 3) and `puzzle_rules` (`vida_*`, `casita`, `cabana`, `repisa`, `campanario_ahogado`, `iceberg_hueco`, `gran_telescopio`).
- `docs/story/story-mode.md` places the exit of `caldera_roja` at (124,12); it is at (134,12) since the level grew.
- Whether each first Beep Block, spring and lift of world 8 has a safe place to try it, now that no sign explains it: to be played by the user.
