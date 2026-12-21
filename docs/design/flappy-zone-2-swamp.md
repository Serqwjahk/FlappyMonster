# Flappy zone 2: the Swamp (test stage built, 2026-12-21: waiting for the user to judge the feel)

Zone 1 (the Valley) is finished: its three stages were redesigned on 2026-11-11 ("quite good", the user) and the Net-Copter is approved.
Next in the [campaign](flappy-prequel.md): the Swamp (twisted trunks, rising gas, vines; food: mushroom).

**The zone's idea: gas bubbles.** The Valley is about gaps. The Swamp is about the bubbles that rise from the mud: fly into one and it wraps
you and carries you up, for free but without control; flap to pop it. A spark or your burst makes it explode, which opens rotten
trunks and hurts whatever is near, you included.

**The mud** replaces the empty bottom edge: touching it costs no health, it traps you; flap several times to get out before the window reaches you.

| Stage | Idea |
|---|---|
| 1 "The mud" | leaning trunks (the gap is a diagonal), hollow trunks to fly through, the first bubbles over the mud |
| 2 "The gas" | bubbles as lifts to routes a flap cannot reach in time; explode them to open rotten trunks (cages) |
| 3 "The vines" | vines that swing: pass at the right moment, or cut them with the burst so their log falls; the Evil Monster's spark lamps, which set the gas off |

**Boss: the Swamp-Sucker** (Evil Monster, a junk vacuum cleaner on a raft). It sucks everything towards its mouth: you fly against
it. It also swallows bubbles: let it swallow one and light it inside with your burst. It chokes, coughs smoke and is open for a while. Then it blows
instead of sucking, spitting mud and logs. Glowing shots can be returned as with the Net-Copter.

## The test stage (0.5.338)

The user approved the zone's direction with "Sí, construye la etapa de prueba con burbujas y lodo". Built: ONLY the mud and the gas, in
`assets/levels/_flappy_pantano.json` (`tools/levelgen/levels_flappy_swamp_test.py`; debug menu → FLAPPY SWAMP (TEST)): 1 low gaps over the
mud, 2 vents before high gaps, 3 a rotten trunk that closes an upper tunnel with food, 4 all together with vents side by side (chain).
How each piece works: [flappy-campaign](../gameplay/flappy-campaign.md#the-swamp-mud-and-gas-05338). Valley background, Valley music and
provisional art. To judge: how hard the mud holds, the speed of the bubbles, losing the controls inside one, the size of the
explosion, and that firing from inside a bubble costs you 1.

Needs: Swamp sky, trunk tiles, mud, `gasbubble`, `vine`, spark lamp, the boss, map art, a map node set, food skin, music (fresh-context
composer). Order: bubble + mud in one test stage → the user judges the feel → stages → boss → look and music.
