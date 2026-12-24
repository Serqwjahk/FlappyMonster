# Online Flappy (project 3 of the Flappy prequel)

**Status: APPROVED by the user on 2026-12-23. Steps 1 (0.6.52), 2 (0.6.53) and 3 (0.6.54, the first version to play) of 5 are built, and so are 4 (the bosses, 0.6.55) and 5 (daily challenge and records, 0.6.56). The second mode, "Last one flying", is built too (0.6.57). So is the third, [The Crown](flappy-mode-crown.md) (0.6.58).** Parent: [flappy-prequel](flappy-prequel.md).

The user asked for it on 2026-12-23 ("Si, empieza con la propuesta del Flappy online") and approved it the same day ("Si,
aprobado, empieza con la base de red"). The approval covers all that is recommended here: "Cleanest flight" by points,
co-operative bosses, own charges and food, shared motes and cages, no power-ups. "Decided" marks what was settled before that.

## Goal

Up to 8 players fly the campaign's stages together, with the same flight, hazards and bosses as in single player.

**Not in it:** new stages or art for the stages, the endless mode, anything that changes a campaign save (a cage opened online does
not count in the campaign), power-ups and the wheel (they belong to a save slot: see [Rules](#rules)).

**It fails if** a stage is easier for whoever has the better connection, if one player can leave another
without what they need, or if winning is only a matter of time (the user, on the campaign's grades: "incredibly
unbalanced", because time and points gave an S to everybody).

## What the player sees

```
main menu: ONLINE ─► name ─► FLAPPY / ADVENTURE ─► ROOMS · DAILY CHALLENGE · RECORDS ─► room ─► stage ─► results
```

- **Decided:** the FLAPPY / ADVENTURE choice comes before the online menu's options. BACK returns to it.
- Each game has its own room list, daily challenge and records. A room belongs to one game for as long as it exists.
- In a Flappy room the host picks a stage from a list by zones (3 stages + the boss, six zones).
- **Changed by the user (2026-12-24):** ONLINE is the third button of the main menu and needs nothing unlocked; inside, ADVENTURE
  keeps its lock until the Flappy campaign is finished.
- **Decided (project 2):** the host can only pick what the host has unlocked; guests
  play whatever the host picks; the daily challenge is open to all. The check is made on the Flappy saves:
  a new player has only the first stage open to host, and can play any stage as a guest.

## How to compete: three approaches

The camera flies at a fixed speed (the 18 stages last 69–133 s) and nobody can get ahead of it, so everybody reaches the goal at almost the
same moment. Today's Race would hand out the places almost by chance.

| | A. **Cleanest flight** (recommended) | B. **Last one flying** | C. **Team only** |
|---|---|---|---|
| Rule | all fly the whole stage; most points wins, and points come from not being hit and from prizes | one life; the last one in the air wins | the team reaches the goal or not |
| For | nobody waits; beginners and experts fly together; uses the cages and the prize routes | tense, very "Flappy" | the least work |
| Against | needs a points table to tune | whoever falls first watches for up to two minutes; good players all survive and tie | nobody wins; little reason to repeat |

**Recommendation: A for the 18 stages and co-operative play for the 6 bosses** (as Adventure's boss levels do). B is one more mode file
once A works, so it can come at the end if the user wants it.

### Points of "Cleanest flight" (starting values, to tune)

| What | Points |
|---|---|
| Clean flight, in the score from the start (since 0.6.57; before, given at the goal) | 500, −75 per hit, −150 per life lost, never more than those 500 |
| Opening a cage | 200, to whoever opens it |
| Magic mote | 25 (12 per stage), to whoever takes it |
| Charges, machines destroyed | what they give today |

Whoever reaches the goal ranks above whoever does not. Arriving first gives nothing. A tie goes to fewer hits; if still
equal, the win is shared. The round ends when everyone still flying has arrived, or 10 s after the first.

## Rules

| Matter | Proposal | Why |
|---|---|---|
| Lives | 3 lives, the same HP as in single player; back in the air inside the window after falling; out of lives = spectator | what online does today |
| **Charges and food** | **each player has their own copy** | if shared, whoever flies in front leaves the rest without attack or healing, and a boss could run out of charges |
| **Motes and cages** | **shared: the first one gets it** | this is what they compete for. Flying in front gets there first but sees the danger later |
| Special attack on a rival | passes through, does nothing | a push into a pillar would feel like lag |
| Players against each other | pass through each other | the gaps are too narrow for eight bodies |
| Being trapped (gas, resin, ice, net) | each player gets out alone, as in single player | |
| Exit gates | let out whoever comes from inside, but stay closed for whoever comes from outside | otherwise a second player reaches the cage from behind, which the user ruled out |
| Power-ups | none | they come from each save's inventory: unfair between players |
| Difficulty | the host picks it, as today | |
| Bosses | co-operative; their life already grows with the number of players | |

**The final boss's duel** aims at one player: the nearest, as in the code today. With several players he should change
target at each attack, so nobody can hide behind the rest. That is the only boss rule this proposal changes.

## What has to be built

Facts checked in the code on 2026-12-23 (version 0.6.51, protocol 197).

**Already there:** `PlayerFlight.lua` is shared simulation; the auto-scroll window, the return in mid-air and the 1280-px
view already work online; stages are kept out by a single line (`LevelCatalog.lua`, `lv.flappy`).

**Missing:**

1. **The special button.** `Protocol` has no input bit for it.
2. **The flight's own state.** `packOwnState` carries none of it: charge, bottled charge, snow, mud, resin, gas, ice.
   Without it, the client's prediction and the server disagree after every correction.
3. **The bursts.** An event with place, direction and power; each client moves the burst on its own.
4. **How others are seen:** trapped, frozen, with snow on the head. New player flags.
5. **The entities.** The snapshot already carries place, state, `deadTimer` and frame for all of them, and the six bosses send
   their own data. Around 25 hazards and items send nothing else. Those that draw only from those fields need no work; each one
   has to be checked, and this has **not** been done yet. It is the biggest unknown of the project.
6. **Own copies** of charges and food: a pickup taken by one player stays for the rest.
7. **The mode** `flight` (`src/world/modes/`), its texts, icon and results screen (hits and cages per player).
8. **Screens:** the FLAPPY / ADVENTURE choice, the stage list by zones, the Flappy HUD online.
9. **Records by points**, highest first. Today's are by time; the two kinds are stored apart.

Each step that changes the messages raises `Protocol.VERSION`, so everyone has to update.

## Order of work

Each step leaves the game playable and the battery green. Until step 3 nothing shows in the menus.

| Step | What | How it is checked |
|---|---|---|
| 1 ✓ | Button, own state, bursts, own copies; `valle_pilares_1` with real clients | new test `online_flappy`: 2 and 8 clients flown by `FlappyPilot`, with and without lag; count the corrections |
| 2 ✓ | The entities, zone by zone, until the 18 stages work | the same test on every stage; `flappy_net` compares what single player and the online client draw for each entity, call by call (instead of captures judged by eye); snapshot size under 1200 bytes |
| 3 ✓ | The mode, the choice, the stage list, HUD and results. **First version to play** | `online_menus`, and the user with a second person |
| 4 ✓ | The 6 bosses in co-operative play, the duel with several players | `online_flappy WANT=boss` on the six, with 2 and 8 clients, and with one left alone; `flappy_net BOSS=1` and `CASE=jefes` |
| 5 ✓ | Daily challenge and records; "Last one flying" (built in 0.6.57) | `online_menus`, `online_flappy CASE=estado` and `WANT=record` |

**What tests cannot say:** how it feels with a real connection, and whether the points are fair between people. Both
need the user playing with somebody else after step 3.

**Main risk:** hazards that grab the player (gas, resin, ice, net) are decided by the server, so with lag the player
sees the grab a moment late. Adventure solves the same problem for the Carnivorous Plant and the Freezer. Measured in step 1 with
a gas bubble: the player jumps 18–32 px with a normal ping and up to 86 px with 250 ms (a tile is 64), smoothed on screen. Whether that
feels acceptable is for the user to say after step 3. **Since 0.6.53** the client predicts those grabs too, and the jump with a
gas bubble at 250 ms is about 2 px.

## Docs to update when built

[flappy-campaign](../gameplay/flappy-campaign.md), [game-modes](../gameplay/game-modes.md),
[netcode](../architecture/netcode.md), the six bosses' pages, [player](../gameplay/player.md) and the tests README.

## Still to decide (the user)

Nothing new; the values of the three modes, after playing with other people.

## History

- 2026-12-23: first draft; approved by the user the same day.
- 2026-12-23 (0.6.52): step 1 built. How it works and what was measured: [netcode](../architecture/netcode.md#flappy-levels).
  Found on the way, for later steps: the HUD is still Adventure's and the hint bubble ends up under it (step 3); others do not yet see who is
  trapped, frozen or snowed on (step 2); exit gates do not yet stop whoever comes from outside (step 2); a pickup that a boss drops
  again must forget who took it (`takenBy`, step 4).
- 2026-12-23 (0.6.53): step 2 built (the user: "Si, empieza con los peligros zona por zona"). Rules and measurements:
  [netcode](../architecture/netcode.md#hazards-0653). The main finding: Flappy hazards struck players at the place where the hazard was
  on the server, not where each player saw it. For later steps: the look of power-ups on other players does not travel (there are none
  online).
- 2026-12-23 (0.6.54): step 3 built (the user: "Si, empieza con el paso 3"). Rules and points: [game-modes](../gameplay/game-modes.md#clean-flight-flappy-rooms);
  screens: [menus](../architecture/menus.md#online-screens). Two decisions made while building, for the user to confirm: FLAPPY opens its room
  list directly until the daily challenge and records exist (step 5), and being the only one left flying does not win: the goal
  still has to be reached. The points are the proposal's, not tuned yet: that needs people playing.
- 2026-12-24 (0.6.55): step 4 built (the user: "Si, empieza con los seis jefes en cooperativo"): [game-modes](../gameplay/game-modes.md#clean-flight-flappy-rooms),
  [netcode](../architecture/netcode.md#bosses-0655), [the duel](../bosses/armatoste.md). The first charge taken in a fight would never have gone away
  online, so no more help would have come: fixed. Not judged by people yet: how hard the bosses are with several players.
- 2026-12-24 (0.6.55): the user: "creo que deberiamos poner el boton de online como tercera opcion entre Flappy y aventura […] De lo
  contrario, si no desbloqueas el modo aventura actualmente no puedes acceder al online" → [menus](../architecture/menus.md#adventure-lock).
- 2026-12-24 (0.6.56): step 5 built (the user: "Si, inicia con el paso 5"): [netcode](../architecture/netcode.md) (Flappy records and daily challenge),
  [menus](../architecture/menus.md#online-screens). Decided while building, for the user to confirm: Easy does not count on the boards,
  and solo and club scores share the daily board. "Last one flying" is still undecided.
- 2026-12-24 (0.6.57): the user: "Me parece bien, añade el segundo modo que propones y piensa en otro mas". That confirms the two decisions
  of 0.6.56 (Easy does not count on the boards; solo and club share the daily board). "Last one flying" built:
  [game-modes](../gameplay/game-modes.md#last-one-flying-flappy-rooms). The other mode: [The Crown](flappy-mode-crown.md), a proposal.
- 2026-12-24 (0.6.57): the user, on Clean Flight: "creo que seria mejor poner los puntos "extra" que tienes por volar bien dentro del propio
  HUD de puntos del juego, de esta forma queda algo mejor y no tienes 2 lugares diferentes que muestran "puntaje" diferente". Until then
  the panel at the top showed "Clean flight: 425" next to the score, and it was added at the goal. **Rule for every mode: one score on
  screen, in its usual place.**
- 2026-12-24 (0.6.58): The Crown built (the user: "Si, construye La Corona").
