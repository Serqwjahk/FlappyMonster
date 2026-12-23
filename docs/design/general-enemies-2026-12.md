# Two new general enemies and a redistribution (2026-12-22)

Status: **both enemies BUILT in 0.6.1** (`rollbug`, `balloon`: [entities/enemies](../entities/enemies.md) § Rodillo and Globo). **Redistribution changed by the user (2026-12-22):** the first islands keep the old enemies (players learn them first, and their signs teach them); the new ones appear only in later levels, placed where they can even HELP. **The user closed the redistribution after worlds 4-7 (2026-12-22): nothing left to do.** World 1 reverted in 0.6.3. The Rodillo was too close to the jungle's Rhino Beetle: redesigned in 0.6.4 as a ball you kick.

## The request

> "Actualmente el juego tiene pocas entidades hostiles generales [...] gummies, crabbies, hoppers y gusts, siento que
> pueden llegar a ser muy repetitivos y saturantes [...] propongo añadir 2 nuevos enemigos al juego y hacer una
> redistribución de enemigos para que siempre haya variedad."

## What the levels hold today

The 80 playable levels were counted on 2026-12-22, with island skins merged into their family:

| Family | Levels | Placed |
|---|---|---|
| Hopper | 60 | 189 |
| Crabby (all skins) | 60 | 186 |
| Gummy (all skins) | 56 | 235 |
| Gust | 35 | 69 |
| Pufferfish | 14 | 129 |
| Mortar | 13 | 37 |
| Carnivorous Plant | 7 | 38 |
| Bomb, Snowball, Crabby trampoline | 6 each | |
| Beetle, Penguin | 5 each | |
| Mole, Gloomy | 4 each | |
| Piranha | 3 | |
| Scorpion | 1 | |

- 24 levels have all four general families, 22 have three of them, and 21 have no other enemy.
- The Mole works on every island but is in only 4 levels.

## Roles already covered

| Role | Who |
|---|---|
| Walks and is stomped | Gummy |
| Walks, hides, wears a spike, drops from the ceiling | Crabby |
| Jumps at you | Hopper |
| Flies and blows you away | Gust |
| Underground ambush | Mole |
| Shoots arcs from a spot | Mortar |

**Missing:** a ROLLING charger, a VERTICAL patroller (something that guards a gap from above or a shaft), and an enemy
you can USE (one that helps your movement if you beat it right).

## Concepts (choose 2)

Each one gets an island skin per island, like the Gummy and Crabby families (`Isles`): one type and one art set per
island. None has wings.

### A. Rodillo, a roly-poly bug

It walks slowly. When it sees you, it curls into a ball and ROLLS fast at you, then bounces back off the first wall
and uncurls, dizzy.
- **Rolling:** a stomp only bounces you (it is armoured) and its side hurts.
- **Dizzy (about 1.5 s):** a stomp kills it.
- **Lesson:** jump over the charge, then punish.
- **Reuses:** the `ram` behaviour (Snowball) and the dizzy state.
- **Skins:** stone, ice crust, basalt, crystal, moss.

### B. Péndulo, a dangling critter on a thread

It hangs from a ceiling or a branch on a thread. It drops when you pass beneath, swings a little, then climbs back
up. It guards shafts and low corridors.
- **Kill it:** stomp it while it is down, or break its anchor.
- **Lesson:** timing, wait for it to climb back.
- **Different from the Crabby's ceiling drop:** that one falls and stays; the Péndulo comes back up. Its thread is
  drawn from an image strip, not by code.

### C. Globo, a puffed floater

It drifts up and down in a vertical lane. Its sides hurt; a stomp on top BOUNCES you higher than a jump, and on the
third stomp it pops.
- **Lesson:** it is both an obstacle and a moving spring. Levels can make you ride it to reach places, but never as
  a bypass of the level's main mechanic.
- **Different from the Pufferfish:** that one lives in water and spikes; the Globo lives in the air.

### D. Trompo, a spinning top

It spins and travels in straight lines, rebounding off walls (and off other enemies).
- **Spinning:** touching it hurts and a stomp only bounces you.
- **Every few seconds:** it wobbles and stops for a moment; then a stomp kills it.
- **Lesson:** reading a rhythm, not a direction.
- **Skins:** wood, ice, obsidian, crystal.

**Recommendation:** A and B. They fill the two biggest gaps, a ground threat that is not "walk and get stomped" and a
vertical one. They also read clearly at a glance and work on every island. C is the strongest alternative to B, but
it overlaps with springs and trampolines.

## Redistribution (CLOSED by the user, 2026-12-22)

**Do not continue it.** The new enemies stay where they are: `rollbug` in 8 levels and `balloon` in 1, worlds 4 to 7. World 1 was
reverted (0.6.3); the Starway and final worlds keep the old enemies. The rules below are kept as history.

Rules, per level:
1. At most **two** of the four old general families in one level, never all four.
2. Every level has at least one enemy from outside the old four: a new one, or an under-used one (Mole, Mortar,
   Bomb).
3. Two levels in a row on the map do not share the same main enemy (the most placed).
4. Island specials stay where they are (Beetle, Penguin, Snowball, Piranha, Plant, Gloomy).

**How:** each enemy keeps its position and only its type changes, so the layout and the user's hand edits survive.
Where a new enemy needs a different spot (the Péndulo under a ceiling), it is placed by hand, level by level.
`tools/levelgen/build.py` and `retheme.py` are not run. Every changed level goes to the user to play (their word beats
the solver), and the boss and flappy levels are left alone.

## Steps

1. The user picks 2 concepts → art previews in `FlappyMonster_pruebas/enemigos_nuevos/`, then the user's OK.
2. Build both (data enemy in the enemy editor if the behaviour catalog covers it; otherwise a type file plus a new
   generic behaviour), plus the island skins, sounds and texts, and harness cases.
3. Redistribution, world by world. Each world is a commit and a playtest by the user.

## History

- 2026-12-22: proposal written. The user chose **A (Rodillo) and C (Globo)** — not B, the recommendation — and for the redistribution **"rework placements too"**: enemies may be moved and added, not only retyped (still level by level, by hand, each world played by the user; no generator runs).
- 2026-12-22: first art previews, all 8 island skins. RODILLO: a plated woodlouse seen from the side, with a head, an
  eye and antennae; walk ×2, ball, rolling (the ball turned), dizzy on its back, dead (flat). Its island mark is on the
  plates: flowers, turquoise specks, red rivets, frost, light specks, glowing cracks, moss, little stars. GLOBO: a
  round face with blush and a knot below; float ×2, stomped (squashed), then SMALLER after each stomp (2nd, 3rd) so you
  can see how many are left, then the burst. Its island mark is on its head: sprout, shell, plume, snow cap, crystal,
  flame, flower, star.
- 2026-12-22, the user: "Rodillo está bien" (approved). The Globo should be "más estilizado como un globo real y con
  ojos más grandes". Redrawn from a shape instead of a fixed grid: an egg-shaped oval narrower at the bottom, a shine
  top left, a knot and a string that sways, eyes 3×4 (3×2 squashed when stomped). After each stomp it is a smaller
  balloon of the same shape.
- 2026-12-22, the user: "ojos AÚN más grandes y que en su idle hagan como que se hinchan más y luego vuelvan a no tan
  hinchados (como que la presión dentro es elevada)". Eyes 4×5. The idle BREATHES: 4 frames normal → swollen → very
  swollen → swollen (rx 7 → 8.4, ry 8.5 → 9.9), held a little at the fullest and at rest; preview
  `FlappyMonster_pruebas/enemigos_nuevos/globo_respira.gif`.
- 2026-12-22, the user: "cuando se hinche, sus ojos también se tienen que agrandar más y quizá respirar un poco más
  lento". The eyes grow with the swell (4×5 → 5×5 → 5×6) and the breath is slower: 0.22 s per frame instead of 0.15.
- 2026-12-22, the user: "sí, impleméntalos los dos". Built in 0.6.1 as `rollbug` and `balloon` (Protocol 182). Not yet
  placed in any level; their feel in play is unjudged.
- 2026-12-22, world 1 (Pradera) redistributed (0.6.2), positions kept, types changed; waiting for the user to play it:
  - `valle_soleado`: the 4 Hoppers → Rodillos, the Gust → a Globo (lane 3) over the first lake gap; keeps Gummy 5 and
    Crabby 4 (main: Gummy).
  - `pradera_explosiva`: Gummies at (81,14) and (91,18) and the Hopper → Rodillos (the one at (81,14) rolls in the
    low corridor); the Gust → a Globo one row lower (56,12); keeps Crabby 5 (main) and 3 Gummies (the helmet one
    included).
  - `bosque_interruptores`: Crabbies at (54,21) and (80,21) and the Hopper at (98,19) → Rodillos, the Crabby on the
    trampoline (26,21) → a Gummy, the Hopper on the canopy (53,9) → a Globo two rows higher (53,7); keeps Gummy 5
    (main) and the 3 Gusts.
  - `isla_flotante` (bonus, a points arena) and the boss level are left as they were.
- 2026-12-22, the user, after world 1: REVERT it. Valle Soleado was a small Gust tutorial (its sign teaches the Gust)
  and a Globo there makes the sign meaningless; rather than rewriting signs and the game's flow, the first islands
  and the first progression stay with the old enemies, so players get used to them, and the new creatures appear in
  more advanced levels, "en lugares donde incluso puedan ser beneficiosos". Reverted in 0.6.3 (the three levels and
  Valle Soleado's bot graph back to 0.6.1). Also: the Rodillo behaves almost like the Rhino Beetle (sees you,
  winds up, charges, dazed at a wall) "e incluso más difícil de vencer". Lesson: check a new enemy against EVERY
  existing one (also island specials), not only the four general ones; and check each level's signs before
  changing its enemies.
- 2026-12-22, the user picked the Rodillo's redesign: **kickable ball** (the recommendation; the others were a ball
  you ride, only defensive, or removing it). Built in 0.6.4: it walks and never attacks; stomped it curls into a
  ball; touched or stomped, the ball is kicked, rolls, bounces off walls, knocks out enemies, kicks bombs, breaks
  cracked walls, and its side hurts (not the kicker, for 0.4 s). Not placed in any level yet.
- 2026-12-22, the user: start the new creatures from the Fortress (world 4). Done in 0.6.5, positions kept, waiting
  for the user to play it (no level of the island has signs):
  - `fabrica_morteros` (its first level): no new creature yet; its only Hopper → a Fortress Gummy (two old families).
    Its bot graph (`assets/nav/`) rebuilt.
  - `cantera_dinamita`: the Hopper on the ledge (51,21) → the first RODILLO: kicked to the right it drops to the lower
    floor and rolls into the helmet Gummy (which a stomp cannot kill), the thunder crates and the Crabby.
  - `taller_trampas`: the Hopper → a Fortress Gummy. Its Gust stays (it sits in a one-tile shaft): three old families
    remain here.
  - `tren_fugaz`: the first Hopper (45,9) → a RODILLO: kicked along the roof it takes out the mortar and the Gummy
    ahead; the other three Hoppers → two Gummies and a Crabby (two old families). A Globo below the two "stars" at
    (75,6)/(78,6) was tried and dropped: those are falling spikes under a ceiling, the bounce would hurt. The Globo
    debuts later, in a level that climbs (the snow island's tower).
- 2026-12-22, the user after playing the Fortress (0.6.6): the Rodillo kicked itself away on the stomp's rebound (now
  only a side touch kicks), rolling forever could only be killed (now dizzy after 4 s) and stomping it while rolling
  did nothing (now dizzy, then it walks on). Also a bug: a mortar destroyed right after firing left its fire frozen in
  the air (fixed in the base: shots of flung / burst enemies keep flying).
- 2026-12-22, the user: "sigue con el mundo de la nieve". Done in 0.6.7, waiting for the user to play it (the only sign,
  the key one in `cumbres_escarcha`, is untouched):
  - `cumbres_escarcha` (first of the island): its two Hoppers → Ice Gummies; no new creature.
  - `el_teleferico`: the first Hopper (36,15) → RODILLO: kicked right it knocks out the Snowball on the same ledge
    before the cable car; the other three Hoppers → Ice Gummies (Gust and Gummy left).
  - `torre_viento`: the GLOBO debuts (lane 3) at (6,51), by the left wall, as an OPTIONAL spring towards the corner
    star (3,47); the bottom Hopper is gone (it becomes the Globo). Checked on the map that the bounce does not reach
    the checkpoint ledge above (no bypass of the climb); the user's play decides.
  - `ladera_del_alud`: the bottom Hopper (37,59) → RODILLO: kicked left it bowls through the Crabby, the Gummy and
    the Snowball of the last floor; the other Hopper → an Ice Gummy.
- 2026-12-22, the user: "sigue con el mundo de las cuevas" (world 7; world 6, the Frozen Coast, is still untouched).
  Done in 0.6.8, waiting for the user to play it (no sign touched):
  - `cavernas_cristal`: near the start the Hopper (19,28) → RODILLO: kicked right it bowls into the Crabby and the
    Gummy (the former Hopper at 29,28) before the wall; three more Hoppers → Gummies / a Crabby. The Hoppers inside
    the low- and high-gravity zones stay: they show those zones off. No Globo: in the floaty zone it would be a shortcut
    past the three-crystal door.
  - `nivel01`: the Hopper of the lower corridor (47,15) → RODILLO (kicked left it takes the Crabby); the other → Gummy.
  - `laberinto_submarino` (pufferfish) and `templo_del_eco` (dark: moths, Gloomies and noise) left as they are.
- 2026-12-22, the user: "sigue con la costa helada" (world 6). Done in 0.6.9, waiting for the user to play it (no sign
  touched):
  - `fabrica_criogenica`: the Hopper of the long upper corridor (105,16) → RODILLO (kicked left it takes the
    Crabby); the other three Hoppers → Ice Gummies / an Ice Crabby.
  - `bahia_de_las_mareas`: two Hoppers → RODILLOS: (38,25) bowls the Crabby ahead; (100,24), on the raised step,
    kicked right takes its Crabby, drops to the floor and bowls the next Crabby and Hopper. No Globo near the goal:
    the level's signs say only the tide gets you up there (it would bypass the mechanic).
  - `tempanos_a_la_deriva`: its two Hoppers → an Ice Gummy and an Ice Crabby (three old families instead of four).
  - `bajo_el_hielo` left as it is (only Hoppers and Crabbies already).
- 2026-12-22, the user: "cerramos con el spread de enemigos". The redistribution is closed after worlds 4-7; the Starway and
  final worlds are not touched.
