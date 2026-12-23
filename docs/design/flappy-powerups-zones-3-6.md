# Flappy power-ups for zones 3–6, and their shops (concepts, 2026-12-23)

Status: **APPROVED by the user on 2026-12-23** ("aprobado todo"): the eight power-ups, each zone's shop, the motes and the burst cap. The motes and the cap
are built (0.6.23); the power-ups come with their zones (Order of work, below). The user asked for "all the concepts of useful and important items / power-ups for the next zones and
levels, how to use them there, and which ones each zone's shop would have". Everything here was Claude's proposal unless marked *(user)*.
Rules and existing catalog: [powerups](powerups.md); how the shop works: [flappy-campaign](../gameplay/flappy-campaign.md#the-shop-0619);
the zones: [flappy-prequel](flappy-prequel.md#zones). Icon sketches (12x12, the wheel's size):
`~/FlappyMonster_pruebas/powerups_zonas/vista_previa.png` (yellow frame = the shop's special, green star = new).

The stages of zones 3–6 are not designed yet: the stage and boss ideas below are only the minimum needed to show what each item is for.

## What every new one must respect

- **Never required, never a bypass.** Each stage can be finished without any. A timed one covers at most about a fifth of a stage (stages last
  80–105 s), so it helps with one hard stretch, not with the whole stage.
- **It does not open the prize.** Cages and cracked walls count only the charge collected in the stage.
- **It does not trivialise a boss.** Each one says below what it does in a fight.
- **It works in every zone, and shines in one.** The inventory travels, so an item that only works in its own zone would be a trap.
- **It could work online** (no slow time, no global effects) *(user)*.

## The eight new ones

| Id | Name (es / en) | Lasts | Effect |
|---|---|---|---|
| `sight` | Gafas / Glasses | 20 s | You see what is really there: mirages turn into an outline, and sand, snow or spray no longer hides anything |
| `anchor` | Ancla / Anchor | 15 s | The wind does not move you, for better or worse: tailwinds do not help you either |
| `umbrella` | Paraguas / Umbrella | 15 s | Whatever falls from above slides off: snow, icicles, logs, stones |
| `soap` | Jabón / Soap | 20 s | Whatever grabs you lets go at the first flap: mud, resin, ice, a load of snow |
| `decoy` | Señuelo / Decoy | 8 s, or one hit | Leaves a snowman that looks like you: machines aim at it instead |
| `full_charge` | Carga plena / Full charge | at once | Fills the special attack |
| `racket` | Raqueta / Racket | 12 s | Any machine shot can be returned by hitting it while rising, not only the glowing ones |
| `float` | Flotador / Float | 20 s | Touching the bottom (mud, quicksand, sea) bounces you up instead of catching you |

### Details, limits and what they do in a fight

| Id | Limits | In a boss fight | Where it hooks in the code |
|---|---|---|---|
| `sight` | Mirages have a tell without it (they shimmer and have no shaded side) | Marks the false copies, if a boss makes any; no damage | Drawing only: nothing in the simulation changes |
| `anchor` | Gas bubbles still carry you: they are not wind | A boss's wind or suction is halved, never cancelled | `systems/Push`, per player; what blows wind already declares it (`windShelter`) |
| `umbrella` | Only from above; pillars, sides and shots still hurt | A bomb dropped by a machine bounces off, and closes it | A trait on falling things, asked where damage is taken |
| `soap` | Not the gas bubbles: they carry you, and popping them by accident would be worse than not having it | The same | The shared "mash to get out" rule (`mashPresses`): one press is enough |
| `decoy` | One at a time | The boss wastes its next attack on it; the Swamp-Sucker swallows it | `nearestPlayer`, the one place where machines choose a target |
| `full_charge` | For cages and walls, the bottled part does not count | Fills up to 3 of 5 | `addCharge`, keeping the bottled part apart |
| `racket` | Falling onto a shot still hurts | A returned ordinary shot takes 1; the glowing ones, what they take today | The `reflectable` rule in `Interactions` |
| `float` | Not the empty bottom edge of the Valley | The same | `systems/FlightMud`, and the sea when it exists |

## Zone by zone

Each stage's cage gift (one per stage, in the hardest cage *(user)*) is what helps in the NEXT stage, so the player learns the item where it matters.

### 3 The Desert — "do not trust what you see, or the air"

| Stage idea | What it asks | Item that helps | Cage gift |
|---|---|---|---|
| 1 Ruined columns, curtains of falling sand, quicksand below | Reading gaps | `umbrella`, `float` later; `heart` now | `sight` |
| 2 Mirages: false columns, false gaps, false charges | Spotting the tell | `sight` in the densest stretch | `anchor` |
| 3 The sandstorm: gusts that push, always announced | Flapping against the wind | `anchor` for the gusts between columns | `shield` |
| Boss: a machine that blows sand | Fighting while pushed | `anchor` (half the push), `strength` from the Swamp | — |

**Shop:** special `sight` 400 · rotating `anchor` 450, `magnet_items` 300, `heart` 400.

### 4 The Taiga — "look up"

| Stage idea | What it asks | Item that helps | Cage gift |
|---|---|---|---|
| 1 Branches that drop their snow when you pass | Not stopping under them | `umbrella` | `soap` |
| 2 Resin on the trunks, tight gaps between pines | Precision | `soap`, `small` | `umbrella` |
| 3 The sawmill: saws, and logs falling down chutes | Timing | `umbrella` for the logs (not the saws) | `strength` |
| Boss: a logging machine | Logs from above, saws from the side | `umbrella` for one of its two attacks | — |

**Shop:** special `umbrella` 500 · rotating `soap` 350, `small` 350, `heart` 400.

The umbrella ties in with the merchant's story (official *(user)*): he sold one to the Evil Monster, who never paid for it. His quip:
"Este modelo ya lo vendí una vez. Todavía me lo deben." / "I've sold this model before. I'm still owed for it." Possible payoff, for the film of the
final battle: the Evil Monster falls into the quarry holding that old umbrella.

### 5 The Tundra — "they are looking for you"

| Stage idea | What it asks | Item that helps | Cage gift |
|---|---|---|---|
| 1 Ice spikes under the aurora; ice that freezes you | Clean flying | `soap` | `anchor` |
| 2 The blizzard: you see little and the wind pushes | Going slowly | `sight` or `anchor`: one solves the view, the other the wind | `decoy` |
| 3 Searchlights: machines fire at whoever they light up | Staying out of the light | `decoy` to cross one, `ghost` for the spikes | `full_charge` |
| Boss: a machine that fires snow and ice | Aimed shots | `decoy` buys one free attack | — |

**Shop:** special `decoy` 600 · rotating `full_charge` 550, `anchor` 450, `ghost` 500.

### 6 The Ocean — "everything you have learned"

| Stage idea | What it asks | Item that helps | Cage gift |
|---|---|---|---|
| 1 Waves: the floor rises and falls | Reading the rhythm | `float` | `float` |
| 2 Waterspouts and spray | Wind and poor visibility at once | `anchor`, `sight` | `heart` |
| 3 The archipelago on the horizon, the Evil Monster's fleet | Many shots | `racket` | `racket` |
| Final boss, over the quarry | All of it | `racket`, `full_charge`, `heart` | — |

**Shop:** special `racket` 650 · rotating `float` 450, `full_charge` 550, `heart` 400.

## Shops at a glance

| Zone | Special (only there) | Rotating (2 of 3) |
|---|---|---|
| 1 Valley *(built)* | `shield` 300 | `heart` 400, `magnet_points` 150, `magnet_items` 300 |
| 2 Swamp *(built)* | `strength` 450 | `small` 350, `ghost` 500, `magnet_all` 500 |
| 3 Desert | `sight` 400 | `anchor` 450, `magnet_items` 300, `heart` 400 |
| 4 Taiga | `umbrella` 500 | `soap` 350, `small` 350, `heart` 400 |
| 5 Tundra | `decoy` 600 | `full_charge` 550, `anchor` 450, `ghost` 500 |
| 6 Ocean | `racket` 650 | `float` 450, `full_charge` 550, `heart` 400 |

- Two new ones per zone. An item costs the same in every shop.
- Specials give a reason to go back: `sight` for the blizzard means a trip to the Desert, `strength` for a boss means a trip to the Swamp (and the merchant
  notices when you return).

## Two problems found in what is already built

Found while checking the code for this proposal. **Both fixed in 0.6.23**, as proposed (the user).

1. **The points magnet does nothing in the campaign.** It only attracts pickups that give points and nothing else (the stars), and none of the eight
   current stages has one: they only contain charges and food. So `magnet_points` (250) is wasted money, and `magnet_all` (500) does the same as
   `magnet_items` (300). **Proposal:** add *magic motes*, a points pickup laid in arcs along the risky line of each stage (25 points each, 4–6 per arc), in
   zones 3–6 from the start and in the eight current stages as an addition. It also raises the income: a Normal stage holds at most 150–240 points in
   pickups today, plus 500 once for an A (an S gives a life, not points), so a 500-point item takes about three stages.
   **Built** in the eight current stages: 10–12 per stage, 6 before each boss (300 and 150 points at most); they do not count for the grade. How:
   [flappy-campaign § Magic motes](../gameplay/flappy-campaign.md#magic-motes-0623). At 250 points a points magnet barely paid for itself: **150 since 0.6.24** (the user).
2. **Strength plus a full charge almost kills a boss in one hit:** 5 × 2 = 10 of the 12 HP on Normal, and on Easy it is enough to beat it alone. The
   [design](powerups.md#strength-and-the-special-attack-designed-together) said no more than about half. **Proposal:** cap one burst at half of the boss's total HP. It must be done
   before `full_charge` exists, which would make it worse.

## Considered and dropped

| Idea | Why not |
|---|---|
| A portable checkpoint | In Flappy you reappear where you died, so it would do nothing |
| Buying a life | Lives already come from S grades; with enough points a Game Over would never happen |
| Reviving once | In practice the same as `heart` |
| A bomb that clears the screen | Skips the stage's hard part, which is a bypass |
| A burst that pierces everything | Too close to `full_charge`; can come back if the sawmill needs it |
| Slow time | Cannot work online *(user)* |

## Order of work, once approved

Each zone brings its two new power-ups, built with its stages and tested there: `sight` + `anchor` (Desert), `umbrella` + `soap` (Taiga), `decoy` + `full_charge`
(Tundra), `racket` + `float` (Ocean). The motes and the burst cap are done. **`sight` and `anchor` built in 0.6.24**, with the Desert's test stage ([flappy-zone-3-desert](flappy-zone-3-desert.md)); **`umbrella` and `soap` in 0.6.32**, with the Taiga's ([flappy-zone-4-taiga](flappy-zone-4-taiga.md)); **`decoy` and `full_charge` in 0.6.41**, with the Tundra ([flappy-zone-5-tundra](flappy-zone-5-tundra.md)); **`racket` and `float` in 0.6.44**, with the Ocean ([flappy-zone-6-ocean](flappy-zone-6-ocean.md)): all of them are built. Steps for each one: [powerups § How to add](../gameplay/powerups.md).

## Decisions

Approved as proposed, the three questions (2026-12-23): the eight power-ups and the shops, the motes (also in the eight current stages), the cap at half of a boss's HP.

Only playing can tell whether the durations and the prices are right.
