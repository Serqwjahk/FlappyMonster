# Flappy zone 6: the Ocean (the last zone; built whole in 0.6.44, reviewed by the user, changed in 0.6.45)

Zone 5 (the [Tundra](flappy-zone-5-tundra.md)) was approved on 2026-12-23 ("Todo ok, empieza con la zona 6 de la misma forma que hiciste la zona 5"). Zone 6 of the
[campaign](flappy-prequel.md) is the arrival: open sea, waves, spray, the Evil Monster's fleet, the archipelago on the horizon, and the final boss over the quarry (food: a coconut).
The direction and the two power-ups were approved with [flappy-powerups-zones-3-6](flappy-powerups-zones-3-6.md#6-the-ocean--everything-you-have-learned). Everything below that is not in
those two pages is **Claude's call, waiting for the user's review**, like zone 5.

**The zone's idea: everything you have learned.** The floor is no longer still, the wind and the blindness come together, and he brings everything he has left.

## The pieces

| Piece | Rule |
|---|---|
| **Sea** (`"mud": "sea"`) | the bottom edge. It grabs you like the mud and pulls you down faster, but its surface MOVES: `FlightMud.surfaceY(level, x)` |
| **Swell** (`swell`) | an area where the sea rises and falls, always with the same rhythm. `tide`: all of it at once. `roll`: hills of water that travel. A foam line shows how high it will reach. Whoever is caught goes up and down with the water |
| **Leaping fish** (`leapfish`) | bubbles (0.7 s), then it jumps out of the water in an arc and falls back. −1. The burst knocks it out |
| **Waterspout** (`waterspout`) | a column of water from the sea to the sky that comes and goes along its stretch. It pulls you in; touching it is −1 and throws you out. The burst cuts it for a while |
| **Spray** (`whiteout`, `look = spray`) | the blizzard's rule with salt water: you only see around you, and it pushes. Hail becomes drops of water |
| **Gunboat** (`gunboat`) | a junk boat of the fleet, floating on the sea (it goes up and down with the swell). Three guns: `aim` (to where you are), `fan` (three at once), `lob` (in an arc). The burst sinks it |
| **Cannonball** (`cannonball`) | what it fires: −1. Pillars stop it, the burst breaks it |
| `racket` | 12 s: ANY machine shot is returned by hitting it while rising. Falling onto one still hurts. A returned shot sinks a gunboat, breaks a searchlight, and takes 1 from a boss when that boss can be hurt |
| `float` | 20 s: touching the bottom (mud, quicksand, snow, both seas) bounces you up instead of catching you. Not the empty edge of the Valley |

Pillars are sea rock with barnacles and seaweed. Nothing floats without a reason: boats sit on the water, the fish and the spout come out of it.

## The stages (harder than the Tundra by numbers: `flappy_campaign` `escala`)

| Stage | Idea | Gift in the hardest cage |
|---|---|---|
| 1 The waves | the low gaps drown and dry: read the rhythm; fish jump out | `float` |
| 2 The waterspouts | wind, blindness and columns that wander | `heart` |
| 3 The fleet | many shots; the archipelago is already on the horizon | `racket` |
| Boss | the Armatoste, over the quarry | — |

Shop: special `racket` 650; rotating `float` 450, `full_charge` 550, `heart` 400.

## The final boss: the Armatoste (`armatoste`; «EL ARMATOSTE», "The Contraption")

"Armatoste" is a big clumsy contraption: a flying heap built from what was left of the five machines before it, held up by the Netcopter's rotor.

**In one line:** it does everything the others did, and it falls the way the first one did: give it back its own bomb.

1. It flies at one side of the arena and crosses only when it charges.
2. **The opening** (`stalled`): it keeps throwing ONE glowing bomb per round. Returned (rise into it), it goes into the engine, which glows in the same colour. The rotor stops, it hangs tilted,
   smoking and harmless for about 4 s. The burst lands once per opening. (0.6.45: the bomb itself takes no life.)
3. A mark shows it: blue on the engine, gold on the bomb when it is within reach. Its intro is the lesson: a bomb falls on its own engine.
4. Each third of its life is a phase, and at each change one piece breaks off and falls.
   - **Phase 1, the fleet's guns:** a `volley` of cannonballs in a fan with a hole in it, and the `charge` with the Pine-Chopper's saw, with its line drawn.
   - **Phase 2, over the beach:** also the `suck` of the Swamp-Sucker's nozzle, with junk coming from behind.
   - **Phase 3, desperate:** also the Ice-Breaker's searchlight (`light`) with aimed shots, and everything a little faster.
5. The `racket` returns its ordinary shots too: 1 each, at any time.
6. **Defeat:** the last piece falls, then the rotor. The Evil Monster opens the old umbrella, it turns inside out, and he FALLS INTO THE QUARRY. He does not die: that is why Adventure happens.

Under the arena there is no sea: the coast of the fortress island and its **quarry** (`quarry`, an area that dries the sea). Its bottom is the Valley's empty edge.
Music: `tuffi`, which the user reserved for this fight.

## Look and sound

- Sky `ocean`: bright day, big clouds, rolling water, and the archipelago on the horizon.
- Pillars, food (coconut), map (the archipelago seen from the sea), merchant lines about the end of the trip.
- Music for the stages and the map: by a fresh agent, standard and hummable, chip lead.

## The user's review (2026-12-23) → 0.6.45

1. The cage's route could be entered from its far end, in every zone → the [exit gate](../gameplay/flappy-campaign.md#exit-gates-0645).
2. "el camino para liberar al flappy enjaulado es increiblemente dificil de pasar sin perder vidas, balacealo un poco" → the three stages' cage routes eased
   ([stages](../gameplay/flappy-campaign.md#the-oceans-stages)).
3. The final boss was the easiest of the game → no damage from the bomb, more attacks and a second part, the duel ([armatoste](../bosses/armatoste.md)). The boss section above is the first design.

## Decisions and limits

- The user's corrections apply from the start: easy to open and it says how, weather fades in and out, what blinds really blinds and hides something that hurts, everything touches its base, the pilot's face is never blank.
- What it became, with numbers: [flappy-campaign](../gameplay/flappy-campaign.md#the-ocean-tides-waterspouts-and-the-fleet-0644) and [armatoste](../bosses/armatoste.md).
- The glint of the volcano and the campaign's ending film are Plan 7, not this page.
- `Campaign.READY` (locking Adventure until this campaign is finished) stayed off until the user decided (on since 0.6.49).
