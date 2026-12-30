# Switches used too early, and signs that show what they talk about (2026-12-18)

**Status: the user chose (2026-12-18): A + B for 6-1 and for every level where it applies; interactive signs as in § 3
(online as proposed); interact = UP; review every sign and switch first (§ 5). BUILT 0.5.291: the system (§ 3, see
[showcase](../gameplay/showcase.md)) and 6-1. The review (§ 5) waits for the user's picks.** **The texts and which signs exist were reviewed again on 2026-12-30: [signs-and-secrets-audit](signs-and-secrets-audit.md) replaces § 5 where they differ.** Asked by the user after playing 6-1
`fabrica_criogenica` (points 4 and 8 of their notes; the bugs of that round are in
[level-rework-2026-12](level-rework-2026-12.md) § 17).

## 1. The problem

A level needs the player to go back to a switch (the sluice of 2-1, the control room of 6-1, the wreck of 2-4...).
Players press every switch they find, by instinct, so they press it BEFORE they meet the thing it solves: when they
arrive, the way is already open, the sign that explained it makes no sense and they never learn what happened. The
answer so far (suspicious sand, the key, the key door, 2026-12-16) works, but the user does not want to repeat that
formula in every level: "other ways, similar in concept but original".

In 6-1 the control room is on the only way to the dock, so nearly every player presses it first.

## 2. Ways to get the same result (for any level)

Each one makes sure the player meets the PROBLEM before the SOLUTION, or understands the solution when they use it.

| # | Idea | How it works | Cost |
|---|---|---|---|
| A | **The problem is on the way, the solution behind it** (geography) | the route reaches the obstacle first; the switch is only reachable FROM there (a one-way drop, a climb that starts at the obstacle, a door that opens from its side). For 6-1: the inside route comes out at the DOCK at sea level, and the roof with the control room is only reached by the ledges up the outside wall, which start at the dock | level data only |
| B | **The switch shows what it does** | pressing an important switch moves the camera to what it changed for a moment (the dock gun firing, the gate opening) and back. Even pressed early, the player SEES the effect and knows where to go | the camera system of § 3 |
| C | **Early is harmless and visible** | the effect is temporary (the 6-1 ice lasts 18 s): pressed early it fades before the player arrives, so they must come back; with B they know why | already true in 6-1 |
| D | **A part that lives at the problem** | the machine is broken: its missing part (a fuse, a crank handle, a valve wheel) lies at the obstacle and must be carried to the switch. Same family as the key, but the object is part of the machine and is found where the machine is needed | a new carryable + a socket (generic: "Activator that needs an item") |
| E | **The switch needs the lesson** | the switch is reachable only with the mechanic that the obstacle teaches (cross frozen water to reach it, ride a penguin sled to it...) | level data only |
| F | **The switch is dead until the problem is seen** | an Activator with power only after the player passes a trigger zone ("the power comes back when you see the dock") | invisible logic: probably confusing, not recommended |

Recommendation: **A as the rule for level design** (no new code, nothing to learn), **B for every switch that changes
something out of sight**, D now and then for variety. C comes for free.

## 3. Interactive signs and short camera moves (the user's point 8)

The user's proposal, with what it needs:

- **Two kinds of sign.** NORMAL (as today: the text appears when you come near). IMPORTANT: walking past shows only an
  **interact prompt** (the button icon of the current device, pulsing, plus a "!" over the sign); pressing it starts
  a short scene.
- **The scene:** the game pauses (single player), the camera glides to one or more points the sign names, stays a
  moment on each, and comes back. The text is drawn as part of the HUD (a dialogue box at the bottom, the sign's
  style), so it stays readable wherever the camera is. A button skips it; the sign can be replayed.
- **What it shows is chosen per sign** (the user: do not do it blind): the sign's props get a list of camera points
  (picked in the editor like a conveyor's `corner`) and the time on each. Each sign that needs one is reviewed first:
  where it is, what it explains, what the player must see (and what NOT to give away: show the closed door, not where
  the bomb is).
- **The same camera move for B** (a switch showing its effect): an option per Activator link, "show when pressed".
- **Interact button:** UP, as in many platformers (it is already "grab"; the sign takes it only when nothing
  carryable is in reach). In the touch layout, the same button as grab.
- **Online:** the world cannot pause. Proposal: the scene is local (only that player's camera moves), the player is
  frozen and cannot be hurt while it plays, and others see a small "reading" icon over them.
- **Later:** the same system can drive NPCs (a character you talk to, who shows you something).

## 4. Questions for the user

1. For 6-1, which fix: **A** (the dock first, the roof only from the dock), **A + B**, or another?
2. Interactive signs: build them as in § 3? Online as proposed (local scene, player frozen and safe)?
3. Interact button UP, or a new button?
4. After that, a review of every existing sign (where, what it explains, whether its target is visible) before
   choosing which become important ones.

## 5. The review of every sign and connected switch (2026-12-18)

The user's rule while choosing (2026-12-18): **an important switch moves ONE thing, or several of one group with one
purpose** (otherwise it gets too complicated). Done in 6-1 (the control-room Activator → only the dock gun).

All 20 levels with signs or connected switches were listed (script over `assets/levels/*.json`). Most signs explain a
button or something IN FRONT of the player (the tutorial, Vía Estelar, Púlsar, the first signs of worlds 1-2): they stay
normal. The ones that talk about something OUT OF SIGHT, and the switches that act far away, are the candidates:

**Signs that would become important (camera shows the target, never the solution):**

| Level | Sign | What the camera would show | Not shown |
|---|---|---|---|
| 2-4 `arrecife_globo` | `tut.reef_gate` (102,10): "this puffer is out of air, there is a pump in the wreck" (0.5.336; before, the reef door) | the fish (106,11), then the wreck's cracked deck | the pump |
| 2-1 `playa_rebotes` | `tut.dig` (126,17): "the sluice is in the hut, locked; the key is buried" | the locked hut with the sluice | which sand block hides the key |
| 5-1 `cumbres_escarcha` | `tut.snowkey` (132,11): "the key is buried in a snow pile" | the grotto with the three piles (from the crevasse) | which pile |
| 1-3 `bosque_interruptores` | `tut.seals` (115,21): "three locks: treetops, hollow tree, thorns" | the three seals on the gate (the switches are named in the text; showing them would spoil the search) | the switches |

**Switches whose effect is far away (`reveal` on what they move):**

| Level | Switch | Moves | Proposal |
|---|---|---|---|
| 2-4 `arrecife_globo` | none since 0.5.336 (pump and balloon fish) | | |
| 2-1 `playa_rebotes` | (114,14) in the hut | the flood of the dry lagoon | reveal the lagoon filling |
| 4-1 `fabrica_morteros` | (74,4) the control booth | the shutter (114,16) — the booth is reached BEFORE the shutter: the early-press case | reveal the shutter opening |
| 4-1 `fabrica_morteros` | (110,4) | the door (79,7) behind the player | reveal |
| 6-3 `bahia_de_las_mareas` | (159,8) | the whole sea (0.5.318; its two doors are gone) | reveal, looks at the goal |
| 6-4 `bajo_el_hielo` | (137,17) | the door (125,11) | reveal (the user's level) |
| `via_estelar` | (278,11), (334,35) | the tower doors (364-366,43), far away | reveal |
| `mente_espejo` | (408,5) | the door (426,19) | leave (the Mirror's Mind is meant to confuse) |
| 3-3 `templo_de_los_pesos` | three switches, one door each | the three doors at (93-95,29) | reveal each door (one switch = one door already) |
| 5-boss `lago_helado` | two switches → two Freezers | the boss mechanic, in the arena (visible) | leave |

**Switches that break the one-purpose rule:**

| Level | Switch | Moves | Why | Proposal |
|---|---|---|---|---|
| `tutorial` | (302,5) | the door (299,13) AND the geyser (277,13) | the geyser has no `id` (default 1) and the door uses 1: an accident | give the geyser another id (it is not meant to be linked) |
| 3-2 `rio_revuelto` | (150,20) | the flood, the geyser and 45 ON/OFF blocks | "the valley played backwards": one purpose, one group | keep (the rule allows a group with one purpose); check the geyser is meant |

**ON/OFF blocks** (`blockLinks`: 1-3, 4-B, 3-3, 7-4) are tiles, not entities: `reveal` does not cover them yet. If the
user wants the camera to show blocks changing (e.g. 1-3's seals), it needs a per-link option ("show these blocks").

**The user: apply everything (2026-12-18). BUILT 0.5.292:** the four signs are important (2-4: the reef door, then
the wreck's deck; 2-1: the hut with the sluice; 5-1: the grotto with the piles; 1-3: the gate's seals); `reveal` on the
doors of 2-4, 4-1 (both), 6-2 (both), 6-4, Vía Estelar (both) and the Temple of Weights (three), and on 2-1's lagoon
flood; ON/OFF blocks are now covered too (`revealBlocks`, below) for every Activator of 1-3 (the seals: each one, far
in the woods, shows its column of the gate opening), 3-3, 7-4 and 3-2. Left out: the 4-B bonus (its blocks are always
on screen, and the bot keeps playing while you would stand), the Mirror's Mind and the Frozen Lake's arena.
- **Correction (point 3):** the tutorial's switch does NOT move the geyser. The geyser is not a connectable type (it
  has no `id` and ignores Activators); the review script counted any geyser in the level. Nothing to change. Same for
  3-2: its switch moves the flood and the blocks, not the geyser.
- **ON/OFF blocks:** an Activator listed in the level's `revealBlocks` (editor: select the Activator with Conectar →
  «Enseñar sus bloques al pulsarlo») shows the centre of ITS blocks when none of them is on screen, the first time.
- A type with an area says where the camera looks (`revealPoint`: the flood shows the middle of its area, not its
  corner).
