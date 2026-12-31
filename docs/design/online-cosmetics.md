# Online cosmetics: titles, accessories, nameplates, their shop and the new spectator HUD

<!-- project_check: future-paths (names files that do not exist until they are built) -->
**Status: the idea is accepted (the user, 2026-12-31: some titles only from achievements, the rarest ones, and many others for sale; the new mode with new auto-scroll
levels; plates straight); the art preview and the way to sign in are pending. Nothing built. Goes AFTER the [accounts](online-accounts.md).** Asked for by the user on 2026-12-31: a cosmetics shop for the online
mode with titles ("saltarín"), simple accessories (glasses, a cap) and nameplates (reference: a tilted plate with an emblem, the name
large and the title under it), bought with the points earned in matches; "similar to the Flappy shop but with a tab for each category".
The plate shows in a corner while you spectate, for the player you are watching, and on the results podium. The spectator HUD is redesigned with it.

## When does anyone spectate today? (the user's question)

3 lives each (one in Last One Flying). A round ends by itself when only one player is left, so with TWO players nobody spectates
after being knocked out, except where the mode turns that rule off (Clean Flight, The Crown).

| Case | How long you watch |
|---|---|
| Joining a room whose match is running | the rest of the match |
| **Last One Flying**, 3+ players | from your fall until one is left: the best case today |
| Boss in co-op (Adventure or Flappy), out of lives | the rest of the fight |
| Clean Flight / The Crown, out of lives | the rest of the stage (69-133 s long) |
| King of the Hill, out of lives, 3+ players | what is left of the 100 s |
| Monster Hunt, out of lives, 3+ players | until it is cleared |
| Race, once you arrive | 15 s at most (10 s in Flappy) |

So it exists, but in Adventure it is rare and short. And the camera follows whichever living player comes first in a table: you cannot
choose, and nothing says who it is.

**Two answers, both proposed:**
1. **Show the plates where everybody looks every round**, not only when spectating: the level's intro card (5 s, all the players' plates
   entering one by one), the room's player list (small) and the podium.
2. **A new Adventure mode, "Last Monster Standing":** Last One Flying's rule on the ground. One life each, on auto-scroll levels; whoever falls watches the
   rest. It reuses `last.lua`'s rules and gives spectating a real place in Adventure. Its own release.
   - **New levels for it (the user's idea).** Of today's four auto-scroll Adventure levels one is the Mirror chase, so only three serve. Three new ones, about 90 s each,
     on different islands, that get harder in three stretches.
   - **They need an end:** if several reach the end of the level alive, the camera stops in a small closed arena with spike rain that grows until one is left.

## The pieces

**Titles.** Text only, translated (`cosmetic.title.<id>` in `translations.csv`). About 16. Many are bought; the RAREST are earned with
achievements and cannot be bought (decided by the user). The very rarest hang from ONLINE achievements, the ones the server can verify.

**Accessories.** Two slots, HEAD (cap, straw hat, party hat, bow) and FACE (round glasses, sunglasses, eyepatch, moustache). About 10. One small PNG each,
seated with `headOf` (it already seats the helmet and the crown on every pose) with the antennae painted over. The helmet and the crown hide the HEAD one
while worn. No wings, ever. They do not change the hitbox. Online only: the story's films and bosses keep the plain monster.

**Nameplates.** A pixel-art plate (about 80×22 art px at ×4) with a pattern and an emblem. About 10. Straight, not tilted as in the reference: rotated pixel
art breaks the style rules; it gets its life from sliding in with a bounce. A free one from the start.

```
┌──────────────────────────────┐
│ ╔════╗        Effylia        │   name: large, white with shadow
│ ║ ♛  ║       Saltarín        │   title: small, under it
│ ╚════╝  ~ pattern ~          │
└──────────────────────────────┘
```

## The spectator HUD

```
 WATCHING                                  [mode panel]                     TIME 1'20
                                                                      3 left · 2nd

                              (the match, following Effylia)

 ┌───────────────────────┐
 │ ♛   Effylia           │  ♥♥♡  x2   SCORE 000340
 │     Saltarín          │                              ◀ 2/3 ▶ change · MENU leave
 └───────────────────────┘
```

- ◀ ▶ (or tapping the sides) changes who you watch; if they fall or arrive, it moves on to the next one after 1.5 s.
- The SCORE and TIME at the top left stop showing YOUR score: the one that counts is that of the player you are watching.
- The plate slides out and in when changing. A blocked player shows the usual "blocked player" name and no title.
- During a boss fight the health bars keep the top; the plate is at the bottom, out of their way.

**Results:** under each step of the podium, that player's plate (it replaces the loose name), and the monster wears its accessories. Places 4-8 stay as
rows, with the title as the small second line where the mode does not use it.

## The shop

A fourth option in the online menu (ROOMS · DAILY CHALLENGE · RECORDS · **SHOP**), the same one from Flappy and Adventure.

```
        [ TITLES ]  [ ACCESSORIES ]  [ PLATES ]             ● 1 250
 ┌──────────────┐   ┌──────┐ ┌──────┐ ┌──────┐ ┌──────┐
 │ your monster │   │ cap  │ │ bow  │ │ hat  │ │ ???  │
 │ with it on   │   │ 300  │ │ WORN │ │ OWNED│ │ 🏆   │
 │ [your plate] │   └──────┘ └──────┘ └──────┘ └──────┘
 └──────────────┘    "What it is…"                BUY / WEAR / TAKE OFF
```

Tabs with L / R or a tap. What is selected is tried on at once in the preview. Buying asks for confirmation, as in the Flappy shop, and uses its merchant and music.

## Points

- Your match score goes to one **online wallet**, shared by Flappy and Adventure and separate from the Flappy campaign's.
- **Score alone is not fair between modes:** Clean Flight starts at 500, Last One Flying does not show points at all and Race gives almost none. So every
  finished round also pays for taking part (50) and for winning (100), and the score counts up to 500. A normal round gives about 100-600.
- Prices: titles 200-600, accessories 400-1200, plates 500-2000. To be tuned by playing.
- Paid only when the round ends: leaving early pays nothing (golden rule 7). The server works out the amount and sends it with the results, where it is
  counted up on screen. Alone in a room, only the daily challenge pays, once a day.

## Approaches

Where the purchases live. The user (2026-12-31) prefers accounts to a file on the device, so the first draft's "on the device" is discarded.

| Way | For | Against |
|---|---|---|
| **The account on the server** ([accounts](online-accounts.md)). **CHOSEN** | reliable, follows you between devices, cannot be edited | accounts have to be built first |
| On the device (`online.sav`) | simple | editable; lost with the device |
| On the server, by name | no accounts | anybody typing your name would have what is yours |

**How it travels:** `{ title, head, face, plate }` in `hello` and in a `set_look` message when it changes; from there to the room list, the match roster and the
results. Never in the snapshots, so matches do not weigh more. An unknown id counts as nothing worn.

**A catalogue as data** (golden rule 3): `src/cosmetics/`, one row per item: id, category, price or achievement, image. A new one = a row, its text and its PNG.

## Build order

1. (After the accounts.) Catalogue, wallet in the account, the shop with titles and plates; plates in the spectator HUD (redesigned, choosing who to watch), the podium and the intro card.
2. Accessories, with their tab.
3. Greetings.
4. The mode "Last Monster Standing" and its three levels, for the user to play before release.

The art goes first as a preview in `~/FlappyMonster_pruebas/cosmeticos/` for the user's approval.

## Also proposed

- **Greetings** (asked by the user how they would work): four faces of the monster (happy, laugh, surprise, sad). One button opens them and a direction picks one.
  A bubble with the face comes out of your name for 2 s.
  - Where: while spectating, on the podium and in the room. Not while playing.
  - Who sees it: whoever is spectating with you, on a small list at the side (name + face); whoever is playing only sees a small face at the edge, so it does not distract.
  - One every 3 s, checked by the server. No text, so nothing to moderate. Blocked players' faces are not shown, and an option turns them all off.
  - Later, more faces could be a fourth tab of the shop.
- The **next round's vote** by the spectators, so that waiting is useful. For later.

## Left to the user

The art, on its preview. The greetings, as explained above. Everything else is decided.
