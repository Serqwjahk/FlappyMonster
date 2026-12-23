# Flappy zone 5: the Tundra (built in 0.6.41; reviewed: "Está todo casi ok"; harder in 0.6.42; approved: "Todo ok")

Zone 4 (the [Taiga](flappy-zone-4-taiga.md)) is in the campaign. Zone 5 of the [campaign](flappy-prequel.md): the Tundra (aurora, ice spikes, a blizzard that cuts
visibility; food: a frozen fish). The user approved the direction and the zone's two power-ups on 2026-12-23
([flappy-powerups-zones-3-6](flappy-powerups-zones-3-6.md#5-the-tundra--they-are-looking-for-you)) and then said: "procede con la tundra enteramente tu solo al final lo
revisare todo en conjunto". So everything below that is not in those two pages is **Claude's call, waiting for that review**.

**The zone's idea: they are looking for you.** The Valley is about gaps, the Swamp about what rises, the Desert about what is not there, the Taiga about what falls.
Here the cold holds you still, the blizzard hides the way, and the Evil Monster's searchlights hunt for you.

## The pieces

| Piece | Rule |
|---|---|
| **Frozen sea** (`"mud": "ice"`) | the bottom edge. NOT the mud's rule a fourth time: it does not trap you, it FREEZES you |
| **Ice block** | what freezes you turns you into a floating block: no control, you fall straight down (or bob on the sea) while the window moves on. Mash 6 presses to break it. 2.4 s inside: −1 and you are out. The screen's edge reaching you, or a pillar: −1 and out. Then 1 s in which nothing freezes you again |
| **Ice spike** (`icespike`) | grows out of a pillar's mouth or face: a tip peeks out and creaks (0.7 s), it shoots out (−1), goes back. The burst shatters it |
| **Frost jet** (`frostjet`) | the same rhythm, but what comes out is cold: it freezes you. The burst does nothing to it |
| **Blizzard** (`whiteout`) | an area. While it blows you only see a circle around you, and it pushes gently. Between gusts it clears a little: look, remember, fly |
| **Searchlight** (`searchlight`) | a lamp that sweeps. The light goes through the ice; the shots do not. If it finds you it locks on and fires ice shots at you. The burst breaks it |
| `decoy` | a snowman that looks like you: lights, shots and machines go for it, 8 s or one hit |
| `full_charge` | fills the special attack (to 3 in a boss fight); cages and walls only count what you collected |

Pillars are ice. Nothing that can kill you is invisible: spikes and jets always show their stub or nozzle.

## The stages

| Stage | Idea | Gift in the hardest cage |
|---|---|---|
| 1 Ice spikes | gaps that close and open; jets that freeze you | `anchor` |
| 2 The blizzard | short sight and wind | `decoy` |
| 3 The searchlights | stay out of the light, or use the pillars against the shots | `full_charge` |
| Boss | the Ice-Breaker (below) | — |

Shop: special `decoy` 600; rotating `full_charge` 550, `anchor` 450, `ghost` 500.

## The boss: the Ice-Breaker (`icebreaker`; «ROMPEHIELOS»)

A pun like the other machines, and a real ship: an icebreaker that sails on the frozen sea, with a searchlight on its mast and a cannon under it.

**In one line:** it only sees you with its light; make it look at itself.

1. It sails at the bottom of the screen and rests at one side. It never leaves the sea.
2. Two **ice crystals** hang in the arena. They stop its shots.
3. **Searchlight** (`seek`): the light follows you, slower than you fly. While it is on you, the cannon fires aimed ice shots.
4. **The opening** (`dazzled`): with a crystal BETWEEN you and the lamp, the light goes into it. It fills up in about 1 s (1.5 in phase 2; you see it) and flashes back: the machine is blind,
   still and harmless for 4.5 s. Only then the burst and its returned bomb hurt it, one hit per opening. In plain words: hide behind the crystal.
5. The mark of 0.6.39 (`useMarks`) shows where to hide: blue = here, gold = the light is filling this crystal. Also in its intro.
6. A crystal that flashed is dark until the next light. There are two, so there is always another.
7. **Ram** (`ram_warn` 1.3 s → `ram`): horn, then it crosses the arena along the sea and throws up ice as it goes: stay high.
8. **Mortar:** snowballs in an arc, each with its mark; they freeze.
9. **Phase 2** (≤ 50 %): the lamp gets a shutter that opens and closes (the crystal only fills while it is open), and the ram comes back.
10. A `decoy` left behind a crystal opens it for free: once per snowman. That is the use promised for it.
11. **Defeat:** the lamp bursts, the hull cracks, and he flees on an ice floe, rowing. He does not die.

The user's corrections to earlier bosses apply from the start: easy to open (about 1 s in place, no exact timing), it shows what to do, and it is clear when it can be hurt.

## Look and sound

- Sky `tundra`: night, with an aurora that moves; ice hills, frozen ships far away.
- Food: a frozen fish. Map: the frozen sea by night. Music: standard and hummable, chip lead, following the user's verdict on the Desert and the Taiga (0.6.40).

## Decisions and limits

- The frozen sea is a different rule on purpose: the Taiga's page asked whether the same bottom was enough for a third time.
- The soap breaks the ice at the first press; the anchor stops the blizzard's push; the glasses clear its view; the ghost does not hide you from a light.
- The aurora is only in the sky. An aurora that did something was considered: it would be a fourth new thing in stage 1.
- It joined `Zones.LIST` as soon as it was complete, before the user's review, so that they can review it as it is played. To take it out: move its entry back to `Zones.PENDING`.
- What it became, with numbers: [flappy-campaign](../gameplay/flappy-campaign.md#the-tundra-ice-blizzard-and-searchlights-0641) and [icebreaker](../bosses/icebreaker.md).
- **Approved** (2026-12-23), with the harder stages of 0.6.42 and the boss's beam and eyes of 0.6.43: "Todo ok, empieza con la zona 6 de la misma forma que hiciste la zona 5".
