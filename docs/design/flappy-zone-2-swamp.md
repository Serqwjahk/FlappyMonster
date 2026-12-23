# Flappy zone 2: the Swamp (the three stages built and played; background and harder prize routes 0.5.341; the boss played OK; the map 0.5.343; its music, version B, and in the campaign 0.6.18: FINISHED)

Zone 1 (the Valley) is finished: its three stages were redesigned on 2026-11-11 ("quite good", the user) and the Net-Copter is approved.
Next in the [campaign](flappy-prequel.md): the Swamp (twisted trunks, rising gas, vines; food: mushroom).

**The zone's idea: gas bubbles.** The Valley is about gaps. The Swamp is about the bubbles that rise from the mud: fly into one and it wraps
you and carries you up, for free but without control; flap to pop it. A spark or your burst makes it explode, which opens rotten
trunks and hurts whatever is near, you included.

**The mud** replaces the empty bottom edge: touching it costs no health, it traps you; flap several times to get out before the window reaches you or you sink all the way (−1 since 0.6.30).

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
`assets/levels/_flappy_pantano.json` (`tools/levelgen/levels_flappy_swamp_test.py`; in the debug menu until 0.5.340, now a test fixture): 1 low gaps over the
mud, 2 vents before high gaps, 3 a rotten trunk that closes an upper tunnel with food, 4 all together with vents side by side (chain).
How each piece works: [flappy-campaign](../gameplay/flappy-campaign.md#the-swamp-mud-and-gas-05338). Valley background, Valley music and
provisional art. To judge: how hard the mud holds, the speed of the bubbles, losing the controls inside one, the size of the
explosion, and that firing from inside a bubble costs you 1.

**Verdict (the user, 2026-12-21): all OK**, with one change: leaving a bubble with a single flap made it "casi ignorable" → you have to MASH, as with
the ice and the Carnivorous Plant (`T.HOLD` = 8 presses, same prompt above the monster; 0.5.339).

## The three stages (0.5.339)

`pantano_1`, `pantano_2`, `pantano_3` (`tools/levelgen/levels_flappy_pantano.py`), at first in `Zones.PENDING`, in the campaign since 0.6.18: then not yet (it needs its boss,
map, food and background first), playable from Free Play. Sections and rules: [flappy-campaign](../gameplay/flappy-campaign.md#the-swamps-stages-05339).
Changed from the plan: a leaning trunk is three or more trunks side by side whose gap is a diagonal (tiles stay on the grid), and the hollow trunk is a corridor whose
floor is the mud. New: `vine`, `sparklamp`, trunk look for the pillars of a level with mud. Valley music for now.

**After the user played them (2026-12-21):** "make the Swamp background" → the `swamp` sky (0.5.341); "in Swamp 2 the way to free the caged
flappy is much easier than going below; fix it wherever needed, now and in the future" → slalom stubs in the upper galleries and the ledge, lamps
and vines in the lower gallery, the same in the Valley's ledges and tunnels, and the `flappy_campaign premios` rule.

**2026-12-21, the user played 0.5.341: "todo ok, sigue con el boss".** The boss design: [flappy-plan-6-swamp-sucker](flappy-plan-6-swamp-sucker.md).

Boss: built in 0.5.342 (`pantano_chupacienagas`, [swampsucker](../bosses/swampsucker.md)); the user played it: "todo ok".
Map: built in 0.5.343 ([flappy-campaign § The zone map](../gameplay/flappy-campaign.md#the-zone-map-plan-5b)), with a shop (`strength`, `small`, `magnet_items`).
Food: a mushroom (`food_pantano.png`, 0.5.344).
Music (0.6.17, fresh-context composer): `flappy_pantano` "Burbujas en el Lodo" in the three stages and the boss's approach (the fight keeps
`tuffi`), `map_flappy_pantano` "Niebla Verde" on the map ([music-history](../audio/music-history.md)); **the user
listened and chose version B** (console-only lead), installed in 0.6.18.
**In the campaign since 0.6.18** (the user: "mete el Swamp en la campaña"): the zone is finished. Next: zone 3. Order: bubble + mud in one test stage → the user judges the feel → stages → boss → look and music.
