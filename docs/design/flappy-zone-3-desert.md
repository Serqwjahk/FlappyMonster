# Flappy zone 3: the Desert (finished: in the campaign since 0.6.31)

Zone 2 (the [Swamp](flappy-zone-2-swamp.md)) is finished. Next in the [campaign](flappy-prequel.md): the Desert (sandstorms that push, ruined columns,
mirages; food: cactus fig). The user approved the direction and the zone's two power-ups on 2026-12-23
([flappy-powerups-zones-3-6](flappy-powerups-zones-3-6.md)) and then said "empieza con el Desierto".

**The zone's idea: do not trust what you see, or the air.** The Valley is about gaps, the Swamp about bubbles. In the Desert some of the columns
are not there, and the air moves you.

**Quicksand** takes the place of the bottom edge: the Swamp's mud rule, already approved, with another look and sound.

| Stage | Idea | Gift in the hardest cage |
|---|---|---|
| 1 Ruined columns | curtains of falling sand between the columns: wait for the pause or flap harder | `sight` |
| 2 Mirages | false columns, plugged gaps, false charges: find the tell | `anchor` |
| 3 The sandstorm | gusts, always announced, that push you between columns and cover the view | `shield` |
| Boss | the Sand-Blaster, a machine that blows sand ([design](flappy-plan-7-sand-blaster.md)) | — |

Shop: special `sight` 400; rotating `anchor` 450, `magnet_items` 300, `heart` 400.

## The test stage (0.6.24)

ONLY the new pieces: `assets/levels/_flappy_desierto.json` (`tools/levelgen/levels_flappy_desert_test.py`), in the debug menu (until 0.6.31) while the user
judges it, with 3 glasses and 3 anchors to try (they belong to no save). About one minute: 1 curtains (columns 20-52), 2 mirages (64-103),
3 the storm, to the right and then upwards (108-154), 4 all together (160-192). How each piece works:
[flappy-campaign](../gameplay/flappy-campaign.md#the-desert-storm-sandfalls-and-mirages-0624). The `desert` sky since 0.6.27, its music since 0.6.31.

**Verdict (the user, 2026-12-23): "solo hay pequeñísimos problemas"**: the storms and the curtains appeared and vanished at once, and a storm was cut
dead when you left its area. Fixed in 0.6.25: the sand falls in from the top and drains away, the storm rises with its warning and settles after the gust, and its
area fades out over 6 tiles on each side. Rule for the zone: nothing made of sand pops in or out (`flappy_flight` `suave`).

What was up for judging:

- the storm: its strength (330 px/s to the right; × 1.4 since 0.6.30, at the user's request, a softer one upwards), the 1.2 s warning, how much the veil covers;
- the curtains: how hard they push down, and their rhythm;
- the mirages: whether they fool you without being unfair, and whether the tell (they tremble, no shaded side) is enough;
- the glasses (20 s) and the anchor (15 s): whether they are worth carrying;
- quicksand with the same rule as the mud: enough, or does it need its own?

## The three stages (0.6.26)

`desierto_1`, `desierto_2`, `desierto_3` (in the campaign since 0.6.31): sections and rules in [flappy-campaign](../gameplay/flappy-campaign.md#the-deserts-stages-0626).
**Verdict (the user, 2026-12-23): "Todo ok, sigue con el fondo del Desierto y el boss".** What was up for judging: whether each one is fair and fun, whether stage 2 confuses without annoying, whether the last storm of stage 3 (random direction, always announced) is too
much, and whether the prize routes are harder than the main one but worth it.

## Decisions and limits

- **Everything false is harmless.** The concept also listed false gaps (a gap that is really a wall). Left out: an invisible obstacle that takes a heart is
  a trap you cannot read. What there is instead is the reverse: a real gap that looks closed.
- The storm waits for the player, so its first warning always comes on arrival, and it blows only where the level says.
- The storm and the curtains never take health themselves; the columns do.
- An anchor does not stop falling sand: it is not wind (the Taiga's umbrella will).

## Finished: in the campaign since 0.6.31

The user's verdict on the sky and the boss ([sandblaster](../bosses/sandblaster.md)), 2026-12-23: "Todo ok, sigue con el mapa y la tienda del Desierto". Built in 0.6.29:
the map, the shop and the merchant's lines ([flappy-campaign](../gameplay/flappy-campaign.md#the-shop-0619)).

Then 0.6.30 (boss indicator, stronger sand, quicksand that hurts), the food (the cactus fig) and the music (zone, map and `sandblaster_boss`); the user: "Todo ok, mete
el Desierto en la campaña". On the music: "Me gusta la versión B" (the installed one). Next: zone 4, the [Taiga](flappy-zone-4-taiga.md).
