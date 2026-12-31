# The Flappy finale, release 2: the machine (plan)

**Design:** [flappy-final-boss-rework](flappy-final-boss-rework.md) § Part 1. The user approved the art on 2026-12-30 ("Aprobado, empieza con la pelea"). Built in one session, with one independent review at the end.
Release 1: [plan 1](flappy-final-boss-plan-1.md).

## Decided for the build

- **Life** 24 (+9 per extra player). First half: a burst takes 2 per charge (at most a third of the bar), the racket 2. No hit goes below 50 %.
- **Second half counts in units, not in life.** Each of the 5 weapons and the engine has `W` units: 2 with one or two players, +1 for every two more. A charge takes one unit, a burst touches ONE weapon.
  The bar is worked out from the units left, so it always falls in equal shares.
- **Its bomb homes in on it** when returned: the machine no longer stops, and a good return must not miss.
- **Motion:** it travels between points of its half while it fires; every second attack it changes side (`swap`), by the lane the player is NOT in. The charge is the one that goes through the player's lane.
- **Pairs:** the logs, the gale and the fire vents run on their own clock, on top of another attack, only from the written list `T.PAIRS`.
- **A burst goes through what is not glowing** while something glows; with nothing glowing it clangs on the whole machine.

## Parts

| Part | Files | Proof |
|---|---|---|
| 1. Sheets | `tools/art/bosses/make_armatoste_machine.py --apply` | preview, `boss_frames` |
| 2. Sounds | `tools/sounds/oceano.py` | `sounds`; not listened to |
| 3. First half: motion, `swap`, flak, chain, pairs | `armatoste.lua`, `traps/flakshell.lua` | `armatoste_rules` |
| 4. The turn and the second half | `armatoste_rage.lua` | `armatoste_rules` |
| 5. Drawing | `armatoste_draw.lua` | `boss_frames` |
| 6. Generic hooks | `glowbomb` (homing), `cannonball` (`lifeT`), `Racket` (`racketBoxes`), `PlayerFlight` (the burst reaches `onSpecialHit`) | the other bosses' rules |
| 7. Elsewhere: film pieces, map and achievement icons, wreck | `make_film_props.py`, `make_flappy_map_ocean.py`, `make_achievements.py` | `story_film`, looking at them |
| 8. `Protocol` 211, docs, `bossPar`, review, release 0.6.84 | | `run.sh all` |

## Most likely to go wrong

1. A weapon glows where nobody can reach it (against the ceiling, behind a lane): the test pilot must win with bursts it really fires, from its real charge.
2. The player runs out of charges in the second half: a weapon blown off leaves one, and `bossdrops` keeps giving them.
3. A pair that cannot be dodged: the pilot's hits are counted per attack.
4. A burst or a racket ball that skips the turn, or kills the machine before its last stand.
5. Online, a burst that hits a weapon whose glow has just ended on the server but not on screen.
