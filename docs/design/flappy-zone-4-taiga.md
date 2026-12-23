# Flappy zone 4: the Taiga (stages, sky, boss, map and shop approved; food and music built, 0.6.37)

Zone 3 (the [Desert](flappy-zone-3-desert.md)) is in the campaign. Next in the [campaign](flappy-prequel.md): the Taiga (pines, snow falling from branches,
logging machines; food: pine nuts). The user approved the direction and the zone's two power-ups on 2026-12-23
([flappy-powerups-zones-3-6](flappy-powerups-zones-3-6.md#4-the-taiga--look-up)) and then said "empieza con la zona 4".

**The zone's idea: look up.** The Valley is about gaps, the Swamp about what rises, the Desert about what is not there. In the Taiga things come down on you.

**Deep snow** takes the place of the bottom edge: the rule of the mud and the quicksand, already approved, with its own look and sounds. The pillars are pines.

| Stage | Idea | Gift in the hardest cage |
|---|---|---|
| 1 Snowy branches | they drop their load when you pass under: go fast, or make them drop and wait | `soap` |
| 2 Resin | sticky patches on the trunks and drips inside the gaps: precision | `umbrella` |
| 3 The sawmill | saws on rails, logs falling from chutes: timing | `strength` |
| Boss | the Pine-Chopper: logs from above, a saw from the side ([design](flappy-plan-8-pine-chopper.md)) | — |

Shop: special `umbrella` 500; rotating `soap` 350, `small` 350, `heart` 400.

## The test stage (0.6.32)

**Played by the user on 2026-12-23: "Todo ok, sigue con las tres etapas de la Taiga".** ONLY the new pieces: `assets/levels/_flappy_taiga.json` (`tools/levelgen/levels_flappy_taiga_test.py`), in the debug menu (FLAPPY TAIGA (TEST)) until the zone
enters the campaign, with 3 umbrellas and 3 soaps to try (they belong to no save). About one minute: 1 branches (columns 21-53), 2 resin (65-100), 3 the sawmill
(113-150), 4 all together (162-189). How each piece works: [flappy-campaign](../gameplay/flappy-campaign.md#the-taiga-branches-resin-and-the-sawmill-0632).
Its own `taiga` sky since 0.6.34. Provisional: the art, the sounds (not listened to) and the music (the Valley's).

What was up for judging:

- the branches: whether the warning (0.5 s) is enough, and whether a load of snow is a real threat (it takes no heart itself: it sinks you and
  four flaps shake it off) or should take one;
- the resin: 5 presses to get free; whether it annoys more than it threatens;
- the logs (0.8 s warning) and the saws (their size and speed);
- deep snow with the same rule as mud and quicksand: enough for a third time, or does this zone need its own bottom?
- the umbrella (15 s) and the soap (20 s): whether they are worth carrying.

## The three stages (0.6.33)

`taiga_1`, `taiga_2`, `taiga_3`, in `Zones.PENDING` (Free Play → FLAPPY tab): sections and rules in
[flappy-campaign](../gameplay/flappy-campaign.md#the-taigas-stages-0633). Its own sky since 0.6.34; its food and music since 0.6.37. **Verdict (the user, 2026-12-23): "Todo ok, sigue con el fondo de la Taiga y el boss".** What was up for judging: whether each one is fair and fun;
whether the resin drips of stage 2 are seen in time; whether the snow on stage 1's ledges and the saws on stage 3's are too much; whether the prizes are worth it.

- **Resin drips** were added while building stage 2. With resin only on the faces of the trunks, a pilot flying through the middle of the gaps never touched it
  once (0 of 38 patches): the stage's mechanic could be ignored. A drip hangs from the upper mouth of a gap or grows from the lower one, so the middle is no
  longer the way. A pilot blind to the drips now sticks 4 times and dies a third of the way in; one that sees them finishes with 3 HP.
- **Stage 1's ledges carry two branches each, not three**: three loads at the three lowest points killed the pilot at two of four flying heights.

## Decisions and limits

- Snow and resin do not take health on contact: what they push you into does (trunks, deep snow, the left edge of the screen). Logs and saws take 1.
- The umbrella stops only what comes from above: not trunks, saws or side shots. A bomb bounces off it and closes it.
- The soap does not pop gas bubbles: they carry you, they do not grab you.
- The Desert's falling sand and the Sand-Blaster's curtain are stopped by the umbrella too, as announced when that zone was designed.
- A branch and resin always touch a trunk (`flappy_flight` `nieve_honda` checks the test stage; `flappy_campaign` `taiga`, the three real ones).

## Next, when the user says so

The user's verdict on the [Pine-Chopper](../bosses/pinechopper.md) and its stage, 2026-12-23: "Todo ok, sigue con el mapa y la tienda de la Taiga". Built in 0.6.36: the map, the shop and the
merchant's lines ([flappy-campaign](../gameplay/flappy-campaign.md#the-shop-0619)).

The user's verdict on the map and the shop, 2026-12-23: "Todo ok, sigue con la comida y la música de la Taiga". Built in 0.6.37: the food, pine nuts (`food_taiga.png`), and the music:
`flappy_taiga` "Mira Arriba", `map_flappy_taiga` "Nieve Honda" and `pinechopper_boss` "¡Árbol Va!" ([music-history](../audio/music-history.md)), by a fresh agent, verified by numbers only.

Left: their verdict on those (and which variant, A violin or B chip) → into the campaign (`Zones.PENDING` → `Zones.LIST`).
