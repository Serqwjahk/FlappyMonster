# Flappy zone 4: the Taiga (test stage, waiting for the user to play it)

Zone 3 (the [Desert](flappy-zone-3-desert.md)) is in the campaign. Next in the [campaign](flappy-prequel.md): the Taiga (pines, snow falling from branches,
logging machines; food: pine nuts). The user approved the direction and the zone's two power-ups on 2026-12-23
([flappy-powerups-zones-3-6](flappy-powerups-zones-3-6.md#4-the-taiga--look-up)) and then said "empieza con la zona 4".

**The zone's idea: look up.** The Valley is about gaps, the Swamp about what rises, the Desert about what is not there. In the Taiga things come down on you.

**Deep snow** takes the place of the bottom edge: the rule of the mud and the quicksand, already approved, with its own look and sounds. The pillars are pines.

| Stage (planned) | Idea | Gift in the hardest cage |
|---|---|---|
| 1 Snowy branches | they drop their load when you pass under: go fast, or make them drop and wait | `soap` |
| 2 Resin | sticky patches on the trunks, tight gaps: precision | `umbrella` |
| 3 The sawmill | saws on rails, logs falling from chutes: timing | `strength` |
| Boss | a logging machine: logs from above, saws from the side (not designed yet) | — |

Shop: special `umbrella` 500; rotating `soap` 350, `small` 350, `heart` 400.

## The test stage (0.6.32)

ONLY the new pieces: `assets/levels/_flappy_taiga.json` (`tools/levelgen/levels_flappy_taiga_test.py`), in the debug menu (FLAPPY TAIGA (TEST)) while the user
judges it, with 3 umbrellas and 3 soaps to try (they belong to no save). About one minute: 1 branches (columns 21-53), 2 resin (65-100), 3 the sawmill
(113-150), 4 all together (162-189). How each piece works: [flappy-campaign](../gameplay/flappy-campaign.md#the-taiga-branches-resin-and-the-sawmill-0632).
Provisional: the art, the sounds (not listened to), the sky (the snowy one of the Frozen Mountains) and the music (the Valley's).

What is up for judging:

- the branches: whether the warning (0.5 s) is enough, and whether a load of snow is a real threat (it takes no heart itself: it sinks you and
  four flaps shake it off) or should take one;
- the resin: 5 presses to get free; whether it annoys more than it threatens;
- the logs (0.8 s warning) and the saws (their size and speed);
- deep snow with the same rule as mud and quicksand: enough for a third time, or does this zone need its own bottom?
- the umbrella (15 s) and the soap (20 s): whether they are worth carrying.

## Decisions and limits

- Snow and resin do not take health on contact: what they push you into does (trunks, deep snow, the left edge of the screen). Logs and saws take 1.
- The umbrella stops only what comes from above: not trunks, saws or side shots. A bomb bounces off it and closes it.
- The soap does not pop gas bubbles: they carry you, they do not grab you.
- The Desert's falling sand and the Sand-Blaster's curtain are stopped by the umbrella too, as announced when that zone was designed.
- A branch and a patch of resin always touch a trunk (`flappy_flight` `nieve_honda` checks the stage).

## Next, when the user says so

The three stages → the sky → the boss's design → the boss and its stage → map and shop → food and music → campaign.
