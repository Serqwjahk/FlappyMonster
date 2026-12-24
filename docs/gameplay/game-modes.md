# Online game modes and point zones

An online room plays a **mode** on a **level**. A mode is one file in `src/world/modes/` (registry
`src/world/modes/Modes.lua`, API documented at the top of `ModeTypes.lua`): which levels it accepts
(`requires(info)`), its HUD texts, which tile triggers it uses, how the round ends and how players are ranked.
Today: **race** (reach the finish), **hunt** (kill the most enemies), **koth** (King of the Hill: score by standing
in point zones) in Adventure rooms, and **flight** (Clean Flight), **last** (Last One Flying) and **crown** (The Crown), all below, in Flappy rooms. The list is generated in [reference/decorations-and-modes](../reference/decorations-and-modes.md).

A level can whitelist modes with `"modes": [...]` and set `"matchTime"`; `"peaceful": true` (test galleries) is
never listed. The level info every mode decides from comes from ONE function, `Modes.entityInfo`, used by the server
catalog, the editor and `level_check`.

**A mode belongs to one game** (0.6.54): `game = 'adventure'` (default) or `'flappy'`. A room is of ONE game for as long as it
exists and only offers that game's modes (`Modes.forGame`, `Modes.DEFAULTS`); a level only accepts the modes of its own
(`LevelCatalog.info`: `info.game`, from the level's `flappy` flag).

**Point zones** (`src/world/systems/PointAreas.lua`, entity `pointarea`) are also used offline by the story's bonus
matches against the bot ([bonus-and-bot](../story/bonus-and-bot.md)).

**To add a mode:** a file in `src/world/modes/` + its id in `Modes.lua` `TYPES`, texts `mode.<id>.*` in every
language column of `assets/lang/translations.csv`, an icon PNG in `assets/images/ui/icons/`, its accent `color` and its menu `button` colour (the tab in
the game-mode menu; `src/ui/menu/MenuButton.lua` names). **Harnesses:** `online_smoke MODE=…`, `level_check`,
`bot_nav` (KOTH data rules).

## Modes: which levels, the in-match panel, hidden triggers

Game modes: `requires(info)` decides which levels a mode lists
(`info` = {enemies, killable, finish, bosses, autoScroll, pointAreas}); a level
may also whitelist modes with JSON `"modes": [...]` (editor: Nivel tab → Modos
de juego) and set `"matchTime"` (s) for timed modes. Mode defs may set
`emptyHint` (shown when no level qualifies). `m.level` is available to modes.
Mode defs also carry the in-match objective panel (always visible): a compact
3-line panel (MODE / objective / status) at the top between the score and the
lives when it fits (`topFree = WINDOW_W - 832`), otherwise a single thin line
below the score. HIDDEN during a boss fight (the boss bars own the top centre:
y 48 + 72/boss); only a `big` countdown is drawn, below the bars. Texts: `objective` (one sentence) and
`hudLine(md) -> text, urgent, big` (status line from the server hud `md`;
`big` = giant number below, e.g. countdowns). Tile triggers a mode doesn't
list in `triggers` are hidden: `Modes.hiddenTriggers(mode)` →
`level.hiddenTriggers` (Level:render skips those tiles; thumbnails via
`drawPreview(..., mode)`), e.g. the finish is invisible in Hunt/KOTH.

- Hunt rejects levels whose stompable ENEMIES respawn (`info.respawning`; since 2026-12-16 only the category
  `Enemigos` counts: a stompable mechanism that comes back, the timer button, no longer hides Hunt). The level
  info for modes comes from ONE function, `Modes.entityInfo(entities)` (server,
  editor Nivel tab, level_check).

- Levels with bosses are Race-only (`hunt.requires` rejects `info.bosses > 0`).
- A Race on a level with a boss is CO-OP (one boss for everyone, the server's) and is SHOWN as **Cooperativo / Co-op**:
  a mode may have `variant(info)` → its texts come from `mode.<id>.<variant>.<field>` first (`ModeTypes.forLevel(m,
  info)`; race: variant `boss`, keys `mode.race.boss.*`). The id stays `race` and the rules do not change. Used by the
  room card, the match HUD and the results screen (0.5.60, the user: "the mode is called race but it is played co-op,
  it is confusing").

## Clean Flight (Flappy rooms)

`src/world/modes/flight.lua`, texts `mode.flight.*`, icon `flight`. Everybody flies the whole stage; the most points win, and
points come from not being hit and from prizes, never from time (the camera gives everybody the same speed). Starting values,
approved with the proposal ([flappy-online](../design/flappy-online.md)) and **still to be tuned by playing**:

| What | Points |
|---|---|
| Clean flight | every player STARTS with 500 in the score; −75 per hit, −150 per life lost, never more than those 500 |
| Opening a cage | 200, to whoever opens it (`cage.lua` notes `openedBy`) |
| Motes, charges, machines | what they give in single player |

- **One score, in its usual place** (0.6.57; the user: "no tienes 2 lugares diferentes que muestran "puntaje" diferente"). A hit takes the
  points at once: a `score` event with a negative delta, a red "-75" over the player and the score in red for a moment. What motes and
  cages gave is never taken. Nothing is added at the goal, so the totals are the same as before for whoever arrives.
- A hit is counted as in single player: health lost without dying. The hit that kills counts as the life, not twice.
- Whoever reaches the goal ranks above whoever does not. Then points, then fewer hits; if still equal the win is shared.
  Nobody at the goal: nobody wins.
- The round ends when everyone still flying has arrived, or 10 s after the first. Being the last one left does not end it
  (`lastStanding = false`): the goal still has to be reached.
- Mode fields added for it: `lastStanding`, `detail(entry)` (second line of each player in the results: hits and
  cages) and the third argument of `hudLine` (this player's number; no mode uses it since 0.6.57).
- **Boss stages are CO-OP** (0.6.55; variant `boss`, texts `mode.flight.boss.*`): the points are the same, but everyone who reaches the
  goal wins and there are no tie notes. Being the last one flying still means reaching the goal. If the others leave, the
  fight goes on.

- **Records and daily challenge** by these points: [netcode](../architecture/netcode.md) (Flappy records and daily challenge).

**Tests:** `online_flappy` (`CASE=estado` runs the rules without a server; `WANT=results,cage` a whole round; `WANT=boss` a boss stage),
`online_menus` (`juego`, `f_*`).

## Last One Flying (Flappy rooms)

`src/world/modes/last.lua` (0.6.57), texts `mode.last.*`, icon `last` (`tools/art/ui/make_mode_icon_last.py`). What it shares with Clean Flight
(counting hits and lives, arriving, the 10 s after the first) is in `FlightRules.lua`, not copied.

- **One life each**, with the usual hearts. A life picked up does not give another chance.
- Whoever is left alone in the air wins and the round ends (the server's generic `last_standing`).
- Several at the goal: more hearts, then fewer hits, else the win is shared.
- Everybody fell: whoever lasted longest (`ps.air`); in the same step, shared. Alone in the room and without arriving, nobody wins.
- Only the 18 stages without a boss: bosses are co-operative. The daily challenge and the records stay with Clean Flight.
- **Points do not count here, so they are not shown:** the score's place says how many are left ("LEFT 2/3", mode field `counter(md)`),
  and the results have no points column (`noScore = true`) but hearts and hits, or how long each one flew.
- When someone falls, the rest get a banner with the name and how many are left (event `flyer_out`).

**Tests:** `online_flappy` (`ult_*` in `CASE=estado`; `MODE=last WANT=last` a whole round, `DROP=s` with a bot that falls), `online_menus` (`f_modo`).

## The Crown (Flappy rooms)

`src/world/modes/crown.lua` (0.6.58, design: [flappy-mode-crown](../design/flappy-mode-crown.md)), texts `mode.crown.*`, icon `crownmode`. The only Flappy
mode where players do something to each other. Starting values, **to be tuned by playing**:

| What | Value |
|---|---|
| Wearing the crown | 10 points per second, in the normal score |
| Crossing the goal with it | 100; it stays with that player and gives no more |
| Motes and charges | what they give in single player. Cages and clean flight give nothing |

- **Taking it:** touch it (56 px) while it is loose. Nobody can during the first 3 s (it blinks, half transparent): players
  start in a line and the first one is closer.
- **Stealing it:** a special-attack burst that touches the wearer passes it to whoever fired, with no damage and no push. It is judged where
  the SHOOTER saw the wearer (`m.seenAt`, from the players' positions kept in `sim.enemyHist`). Whoever has just got it is safe for 1.5 s: the crown
  blinks and bursts go through.
- **Dropping it:** a hit, being trapped (gas, resin, ice, mud), dying or leaving. Whoever lost it waits 1 s.
- **Where it floats:** it is kept relative to the camera window (`ox`), so it looks still and lag does not move it, and it glides toward the height of the
  next gap (`FlappyPilot.target`), so it never stays inside a pillar.
- Rank: as in Clean Flight (`FlightRules.rankPoints`). Being the last one flying does not end the round. Only the 18 stages without
  a boss; not on the records nor in the daily challenge.
- **Drawing** (client only): `src/fx/CrownView.lua`. Worn, each player draws it on the head in every pose, with the antennae over it
  (`PlayerAdventure.drawCrown`, field `crowned`), as the helmet does; it flies from head to head in 0.22 s. The host's little crown over the name is hidden in this mode
  (`ownCrown`), so there is only one crown on screen. Everybody shares the camera window, so no arrow is needed for a wearer out of view.
- New mode hook: `onBurst(m, ps, burst)`, called by the server for each step of a burst (`PlayerAdventure.onBurstFly`).

**Tests:** `online_flappy` (`cor_*` in `CASE=estado`; `MODE=crown WANT=crown,steal,drop` real rounds with bots that chase it), `online_menus` (`crown_results`).

## King of the Hill and point zones

**King of the Hill** (`src/world/modes/koth.lua`, icon 'hill'): timed (`matchTime`, default
150 s; hud `tl` = centiseconds left, big countdown ≤10 s). Any mode whose hud sends `tl`
turns the HUD TIME clock into a countdown (`roundEndAt` = levelTime + tl, smooth). Points come from
**Point Areas** (`src/world/systems/PointAreas.lua`, entity `pointarea`: rect via
`corner` handle, props points/interval/contested/`ride` (0.5.99: the zone RIDES the moving body right under it — a
Scale pan — and moves up and down with it, `PointAreas.follow` every step in single player, the server and the
client; the jungle bonus "El Claro de la Balanza"); placeholder entity like
`flood`). `PointAreas.update(level, dt, players, award)` is authoritative (SP
and server: server adds ps.score/scoreT and pushes `score` {kind='zone'} +
`fx` 'points' + sound 'pointGain'); `clientUpdate` only drives the visuals
(occupancy, local progress bar via `drawProgress`). The level draws the zones
in `Level:render`. Rank: score, lives, earlier scoreT; nobody scored → no
winner; generic `last_standing` still wins. Hunt rejects levels with zones.
Balance (data, in the level JSONs): Point Areas give 4 points per second
(points 4, interval 1); enemies give 40% of their usual points (floor: 15→6,
10→4) and ALL of them respawn (`respawn` > 0).
KOTH levels: cumbre_cangrejo, rebote_real, marea_alta (`modes: ["koth"]`; they
list no mode until the user places a Point Area in them).

- (5) ONE ACTIVE POINT ZONE (`src/world/systems/PointAreas.lua`; the user: with several at once everybody sits in their own): with ≥ 2 zones in a level their rects are the STOPS of one zone that travels: `HOLD` 18 s at each (`FIRST` +6 at the first, the most central), `MOVE` 2.5 s travelling (no points). A pure function of `level.zoneClock` (`PointAreas.state/isActive/target/live`); SP and server advance it in `update`, the server sends it (`zc` in the snapshot), the client applies it. Drawing: active zone as before, other stops a faint outline (the next one blinks 3 s before), the travelling rect, and an edge ARROW when the zone is off screen. BOT: goes to `PointAreas.target` (the active one, or already the next when it is about to leave), never holds a stop the zone left, re-evaluates the ON/OFF plan per stop, and enters a zone whose floor is gone (broken ice). lago_de_cristal's lake zone now reaches the lake bottom (swimming in the hole counts). Harness `bot_nav` (60 s, follows the stops).
