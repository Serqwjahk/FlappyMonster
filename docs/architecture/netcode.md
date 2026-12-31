# Online: server, protocol, prediction

The online mode is **server-authoritative**. Clients send numbered inputs; the server simulates every room at a fixed
60 Hz step and sends snapshots (30 Hz, unreliable) plus reliable tick-stamped events; each client predicts only its
own player and reconciles against the last input the server acknowledges. Everything else is interpolated in the past.

**Files**

| File | Role |
|---|---|
| `server/main.lua` | the server's entry: constants and anti-abuse limits, stubs (`Sound`, `Input`, headless images), the shared state table `S`, the console, the main loop (`guarded` per room) |
| `server/srv/util.lua` · `catalog.lua` | log, ids, client lookup, text validation · the level catalog |
| `server/srv/sim.lua` | a room's simulation: create it, lag compensation (`checkPlayerEnemyCollisions`), `stepPlayer`, `stepRoom` |
| `server/srv/broadcast.lua` | room updates, `game_init`, events, snapshots, end of a game |
| `server/srv/lobby.lua` | connections and every client message (rooms, admin, inputs) |
| `server/updates.lua` | publishes and serves game updates (see [updates-and-release](updates-and-release.md)) |
| `src/network/Protocol.lua` | `VERSION`, tick constants, input bits, own-state pack / apply / validate, player flags, `SHARED_SOUNDS` / `PRIVATE_SOUNDS`, the `Input` stub |
| `src/network/NetworkClient.lua` | the `NC` singleton: `NC:connect`, `NC:on / off`, `NC:send`, `NC.myId` |
| `src/network/Resolver.lua` | DNS lookup in a thread |
| `src/network/Predictor.lua` | local prediction + reconciliation (the re-simulation is silent) |
| `src/network/SnapshotBuffer.lua` | interpolation buffer for everything remote |
| `src/network/NameFilter.lua` · `NameWords.lua` | player-name rules, shared by client and server · its word lists (data; harness `name_filter`) |
| `src/states/online/OnlineAdventureState.lua` (+ `OnlineAdventureNet`, `…Render`, `…Hud`) | the in-match client |
| `src/states/online/OnlineFlight.lua` | the part of the in-match client that only Flappy levels use (see [Flappy levels](#flappy-levels)) |
| `src/player/OnlinePlayer.lua` | draws the other players |

**Rules when you touch anything that crosses the network**

- A new player field that affects physics goes into `Protocol.packOwnState / applyOwnState / isValidOwnState`.
- An entity sends its own data with `netPack()` / reads it with `netApply(a, b, f)` (bosses: `netPackExtra`);
  entities at rest are not sent at all (`netAtRest()` / `netRest()`).
- Any incompatible change (own state, an entity's packed fields, a new entity type, the entities a level creates)
  ⇒ `Protocol.VERSION` + 1 **and** bump `version.txt`, or old clients cannot join. The server refuses other versions
  and the client then goes to the update screen.
- The snapshot only carries entities near each player (`NEAR_X` × `NEAR_Y` around the entity's `x, y`). An entity
  that spans a large area declares `netBounds()` → `x0, y0, x1, y1` and is sent to anyone within NEAR of that box
  instead (the Cable car: its whole cable). Keep `x, y` inside the box (the client's "missing = at rest" check uses it).
- Level-wide systems that are a pure function of a clock (floods, the moving point zone, auto-scroll) send only the
  clock / state code in the snapshot (`fc`, `zc`, `sc`, `bz`).
- Network data comes from untrusted clients: the server never rebuilds metatables from it, rate-limits every
  message (`on` wrapper) and requires login.

**Harnesses:** `online_smoke` (a bot + a real client; `LEVEL=`, `MODE=`, `WATCH=`, `WANT=`, `DIFF=`),
`online_boss`, `online_helmet`. `tools/tests/run.sh` starts a fresh local server for each.

**Parts (2026-11-02):** `server/main.lua` loads `server/srv/*.lua` with `require('srv.' .. part)(S)`. They share one table `S`:
the room / player tables, the sound-stub state (`S.soundEvents`, `S.soundOwner`, `S.emitX / emitY`, `S.currentSim`), the game modules
loaded in `love.load` (`S.Level`, `S.Entities`…) and each part's functions (`S.log`, `S.pushEvent`…). A part reads constants
once at load (`local MAX_BUDGET = S.MAX_BUDGET`), and mutable state and functions from other parts always through `S`.

## Connection

- Networking: `NC:connect` resolves the server name in a thread
  (`src/network/Resolver.lua`, LuaSocket) — ENet's own DNS lookup blocks the
  main thread (froze the Switch on reconnect). Failed/closed clients destroy
  their ENet host (deferred to the next `NC:update`). Peer timeout 10 s.
- **Encrypted** (0.6.89, [secure-connection](secure-connection.md)): `client.link` (`src/network/secure/SecureLink.lua`) greets
  as soon as ENet connects and `hello` goes out on the event `secure`. No answer to the greeting in 5 s → a new connection in
  the open (`NC.insecureWhy` says why) while `SecureLink.STRICT` is false; a server with another key or a tampered packet
  never falls back: `connection_lost` with `err.server_key` / `err.insecure`. `NC:isSecure()`; the performance meter shows
  `SEC <greeting> ms · <cost> ms/s`, or `SEC no`. The server logs `· cifrada` or `· sin cifrar` with each name.

- In-match connection indicator: `src/ui/PingIcon.lua`, sprites `assets/images/ui/ping/ping-Sheet.png`
  (5 frames 20x12: 0 = red X, 1..4 bars; bottom-left, bottom-CENTRE when touch controls show): level from ENet RTT AND the age of the last snapshot (RTT freezes when packets
  stop): 4 green, 3-2 yellow, 1 red, 0 = red X (no snapshot for 1.5 s / disconnected);
  improves after 0.6 s, big drops at once. `OnlineAdventureState.lastSnapAt`.

## Server simulation and messages

- `initRoomSim(room)`: Level + `Entities.create` for each placement →
  `sim.enemies`; one `playerSims[pid] = {pa, idx, queue, score, isSpectator,...}`.

- `stepRoom`: countdown, level clock and the 10-minute limit, then **`Sim.step`** (`src/world/systems/Sim.lua`: the
  ONE step order, shared with single player since 0.5.185) with the server's hooks (`makeSimHooks`): `players` = per
  player `processPlayerInputs` → `stepPlayer` (decodes bits into the Input stub, `pa:update`,
  death→lives/respawn/spectate, `checkPlayerEnemyCollisions` with lag-compensation rewind, mode triggers), then
  `level.players = active`; `afterEntities` = test damage + the rewind history; `interactions` = collisions again.
  After the step: broken tiles to everyone, sound events merged, mode tick / end-of-round. **A new step goes in
  Sim.step**, never in one of the two loops.

- Robustness (0.5.8): each room's step + snapshot runs under `xpcall` (`guarded` in `server/main.lua`): a Lua error
  logs `ERROR en la sala …` with its traceback and ends only that match (before, it took the whole server down).
  `tools/deploy_server.sh` runs the server in a restart loop inside its screen. Inputs more than `MAX_SEQ_AHEAD` (180)
  ahead of the last processed one mean the client kept counting through a network stall: the server jumps to them
  (queue cleared) instead of dropping them — before, a 3–6 s stall froze that player for the rest of the match
  (harness `online_smoke STALL=4.5`).

- Sounds: `Sound.play(name)` on server → `{type='sound', sound, playerId}` event.
  `playerId` = the player whose step caused it (client skips its own, since the
  prediction already played it). Entity sounds get `playerId=nil` → everybody.
  Sound events carry only a name (no pitch). Sounds in
  `Protocol.PRIVATE_SOUNDS` (e.g. 'waterWarning', the drowning alarm) are never
  broadcast: only their owner hears them, from its own prediction.

- Snapshot `"s"` (30 Hz, unreliable): `p` players `{idx,x,y,facing,frame,flags,
  lives,hp,score,drown,air%,place}`, `e` entities `{x,y,facing,state,frame,alive,
  deadTimer*100,breatheT*100,flipped, ...netPack()}`, `md` mode hud, plus own
  state `o`/ack `a` for the receiver.

- Events `"ev"` (reliable, tick-stamped): sound, score, tile, fx, pickup,
  checkpoint, finish, spectate, air_collected, round_end (+ custom).

- `game_init` sends roster (idx,id,name,color) + the level JSON text + `cd` (start countdown ticks).

- Start (v64, v117): the server first waits for every starting player's `level_loaded` (8 s after the first, 20 s
  max), then sends `round_start` and simulates nothing until `startTicks` (intro card + countdown; inputs drained and
  acked); the client predicts those inputs without moving. See [start-countdown](../gameplay/start-countdown.md).

Listing the level folder is an external `ls`: a signal can cut the read ("Interrupted system call"), and that error used to end
the room's match (seen once in the battery, 2026-12-31). It retries and, failing that, keeps the previous list.
Server load (0.5.11): the level catalog keeps each level's info with its file's modtime (a rescan only loads new or
changed levels — before, every 10 s it rebuilt all 44 with previews on the match thread) and builds the
`level_catalog` message once per scan; a client gets at most one every 2 s (`GET_LEVELS_EVERY`). Update chunks go
through a bandwidth budget in `server/updates.lua` (2 MB/s per client, 8 MB/s in total, 8 queued requests per client;
what does not fit waits and leaves in `Updates.update`) — the download protocol is unchanged (harness
`online_update`). Wrong room passwords are counted per IP (`joinLocks`), not per connection. Remote players' health
bars use the room's max HP (4 on Easy).

Snapshot size (0.5.11): each player gets only the entities within `NEAR_X` × `NEAR_Y` (1400 × 1000 px) of them;
bosses always; spectators everything. The client already treats a missing entry as "at rest" (`netRest`). Before,
`laberinto_submarino` (107 moving entities) sent 2.2 KB snapshots: over the MTU (~1200 B) lua-enet cannot send
unreliable fragments, so ENet sent them as RELIABLE fragments (head-of-line blocking on `CH_STATE`, the inputs'
channel). Now ~0.4 KB. `FM_PERF=1` logs the mean / max snapshot size and how many go over 1200 B.
Blocks broken by a player are sent as `tile` events WITH that `playerId` right after their step, so that client
applies them at once; and a client predicting a ground pound onto a breakable block keeps falling (no false
impact) until the event arrives.

Network scaling: entities whose `netAtRest()` is true (e.g. hanging spikes)
are NOT sent in snapshots; the client calls `netRest()` for missing entries
(the level with 293 entities sends ~540-byte snapshots).

## Client

Client (`OnlineAdventureState`): builds `enemyRenderers` from the level (same
indices as server `sim.enemies`), applies interpolated snapshot data to them,
predicts the local player with `Predictor`, processes events at their render
tick (own-player events immediately). Player colors: `PLAYER_COLORS` in server,
delivered in roster → `self.roster[idx].color`.

- The client has no `level.players`: drawing that leaves FROM the players reads `level.shownPlayers` (`{x, y}` of
  the local and remote players on screen, filled every frame by `OnlineAdventureState`; the Mirror's twist).
- A type's `netApply(a, b, f)` gets the previous snapshot CUT to the new one's length: a variable-length list must
  stop reading at a cut (see `readP2` in `mirror_phase2.lua`).
- Any NEW field that affects physics must be added to
  `Protocol.packOwnState/applyOwnState/isValidOwnState` (and VERSION bumped),
  otherwise reconciliation desyncs.

## Flappy levels

Built on 2026-12-23 as steps 1 (0.6.52) and 2 (0.6.53, the hazards) of [flappy-online](../design/flappy-online.md). Players reach
it since step 3 (0.6.54): the online menu's FLAPPY option. Nothing here runs in Adventure levels.

**Rooms by game (0.6.54):** `create_room { game }`, `get_rooms { game }` (`'flappy'`, anything else = Adventure) and `room.game` in
`room_update`. The server refuses modes and levels of the other game, sends `level_catalog` per game (18 stages for Flappy) and
starts a Flappy room on the first stage of the campaign its host has open. `get_levels` is limited to one every 2 s, so a room without its
catalog asks again every 2.2 s (leaving a room and entering another used to leave the picker without previews). The host's unlocks (`hello.unlocked`) include the
Flappy stages, read from the Flappy saves (`src/story/OnlineUnlocks.lua`); a closed one gives `srv.stage_locked`. The `finish` event of
Clean Flight carries `pts` (the player's points; until 0.6.56, `clean`) and `grace` (s, only the first; Last One Flying too); `round_end` entries carry `hits` and `cages`.

| What | How |
|---|---|
| Special button | input bit `IN_SPECIAL_P` (a press, like jump). On touch screens the special button takes the place of RUN |
| The flight's own state | own-state field 52, `packFlight` / `applyFlight` in `Protocol.lua`: charge, mud, resin, gas, snow, ice. Sent only while `pa.flight`. The gas bubble and the resin travel as entity numbers (`netIdx`) |
| Bursts | the server sends `burst {playerId, s, x, y, dir, power}` and `burst_end {playerId, s}`; `s` is the input that fired it. The owner draws its own at once and skips the event; everybody moves bursts alone with `PlayerAdventure.moveBurst`. Only the server's burst hits anything |
| Own copies | `Interactions.ownCopies` marks charges and food `perPlayer`; `e.takenBy[pa]` remembers who took it. The pickup event carries `own` = the entity number, and `game_init.got` lists what a player who rejoins already took |
| Camera window | it CARRIES the player, so prediction needs the window of the server step that will process the input. Each tick stores the window it used; a snapshot brings the last input processed and the window, so the error is known exactly (`Predictor:windowError`) and is also applied to the pending ticks (`shiftWindow`). The ping only gives the first estimate |
| Carried by a gas bubble | the bubble is drawn on the local player (`clientCarry`), not where the older snapshot has it; one popped in the prediction stays hidden until the server agrees (`afterNet`) |

Measured with `online_flappy` on this computer: in flight, corrections of at most 10 px (250 ms ping, 10 % loss) and usually
under 6; snapshots of 374–465 bytes on average with 8 players, 515 at most; 0.4–0.5 ms of server time per step.

Tried and dropped: placing the window with the ping alone. Whoever rode its left edge was corrected by 2–4 px in nearly
every snapshot (up to 390 times in one 40 s flight; now 2–6).

### Hazards (0.6.53)

The rule: **a hazard touches a player where that player saw it.** Contacts in `Interactions.run` were already judged that way, but
Flappy hazards strike, grab and push from their own step, against their position of that moment. With 200 ms a vine
hit about 70 px away from where it was drawn.

| What | How |
|---|---|
| Asking what a player saw | `src/world/systems/Seen.lua`. `Seen.by(level, pa, e, fn, ...)` runs `fn` with the entity as `pa` saw it; `Seen.now(...)` does it for the player whose step is running (`level.viewer`). It is only for asking: what `fn` changes in the entity is lost. `level.rewind(pa, e)` gives the old state; single player has none, so there it costs nothing |
| Striking | `Entity:touching(level, test, hit)` in the base: `test` is asked through `Seen`, `hit` runs in the present |
| Grabbing or landing on the player (`e:grab(pa, level, again)`: gas, resin, cold jet, a branch's snow) | runs at the end of the PLAYER's step (`PlayerFlight`), so the client predicts it. A replayed step repeats the grab it had (`again`), and the server gets `GRAB_WINDOW` (6) steps to agree before the client lets go |
| Wind, sand, pull and waves | a client replays its pending steps with what each step had the first time (`Entities.rememberMovers`), not with the present wind |
| The tick a client reports as seen | `SnapshotBuffer:seenTick()`: never later than the last snapshot it has. After a lost packet it used to claim a world it had not seen |
| Packing an entity | `Entity:netWrite` / `Entity:netRead`: one version for the server, the client and the test |
| What a type works out only on the client | `clientStep(level, pa, dt)` (a storm's veil) and `afterNet()` (after each snapshot) |
| Exit gate | once open, it stays shut for whoever has never been inside, and for that player's bursts (`passes(who)`). Each client draws it as it is for its own player |
| What others see | `src/network/PlayerFlags.lua`, both halves together: ice block, snow on top, resin and on which side |

Two tests hold this. `flappy_net` flies the 18 stages, sends every entity through the network format and compares what each side
DRAWS and what pushes the player; `flappy_net CASE=visto` puts a player on every kind of hazard and fails if one touches a player who
had not seen it. `online_flappy` flies real stages against a real server.

Measured (120 ms ping, 2 % loss, this computer): all 18 stages finished; corrections while flying of at most 3–18 px per stage, 1–10
of them over 2 px, except once in `oceano_1` (67 px coming out of the sea; cause not found; not seen again
in its shortened version, `mar.json`). A gas grab at 250 ms: about 2 px (it was up to 86). A hit: usually 20–85 px, 129 at most.
Snapshots with 8 players: 653 bytes at most. Server time with 8 players: about 1.2 ms per step and 3 ms per snapshot round.

**Known limit, corners (measured in 0.6.54):** dragged by the camera window along a rock ceiling, a flap in the very tick the
ceiling ends works on one side and is blocked on the other: the window can be one tick apart (3.5 px). The next snapshot moves the
player 42-71 px, smoothed. Seen at the end of the cage gallery in `tundra_2` (column 210) with 60 ms and 2 % loss: once in 6 whole flights, and in half
of the runs of that stretch alone, because `FlappyPilot` flaps exactly when the ceiling ends. Not fixed: it is a tie, and
no tolerance would settle it on both sides.

### Bosses (0.6.55)

| What | How |
|---|---|
| Touching the machine | each boss only says what blow it gives, `strikeFor(pa)`; `EvilMachine:hurtPlayers` asks it through `Seen`, for each player as that player saw it. Explosions are judged in the present, as in Adventure |
| The entrance freezes everybody, its end lets them go | announced `BossZones.LEAD` (0.35 s) ahead. The server fixes ONCE, for each player, on which of their inputs it happens (`z.pins`, sent as `bq`), and both sides do it on that input (`BossZones.frozenAt`). Before this, both moments moved the player 30-70 px in every fight. Rejected: sending the ticks left and adding them to the last confirmed input; the server reads 0, 1 or 2 inputs per tick, so the step moved from one snapshot to the next and a flap right there jumped 55 px down and 55 back (test `jefe_paso`). Only on the server and only in Flappy levels: single player freezes at once, as always |
| Help (charges, food) | a copy per player. It goes when everybody flying has taken it, or `SHARE_T` (6 s) after the first; then it can come out again. The client forgets it had taken it when it sees it go |

Measured with 2 and 8 real clients (60 and 40 ms each way; 2 % loss with 2), also with nine fights at once loading the computer: the six
fights finished every time; corrections in flight under 24 px outside hits and gas; hits up to 141 px. Still open: a gas bubble breaking
in the swamp (the server decides when) moved the player up to 56 px (the test allows 64: `gas_tope`).

Still jumps: a hit (the server decides it, as in Adventure), and a branch's snow when another player takes it one step earlier.

## Entities near each player (and the flickering boss walls)

The server sends each player only the entities within `Protocol.NEAR_X / NEAR_Y` (1400 × 1000 px) of where that
player LOOKS (bosses always): the player's position, frozen while dying (the death animation jumps and falls up to
500 px below the level while the camera stays). The client treats an entity that did not come as "at rest"
(`Entity:netRest`) only if it is within that range of its own camera (minus 300 px); farther away it keeps its last
state. 0.5.62, the user: "boss walls sometimes blink for a frame" — the distance was measured from the falling body,
so the walls above stopped coming, were put to rest (= hidden) and came back on respawn.

An entity class with `netAlways = true` always travels, like a boss (the Mega Mashup director sits far from everyone: without
this the client stayed on the first seam, 2026-11-02).

## Sounds over the network

What a boss does when hit goes out with no owner (`Interactions.hit` → `asWorld`): clients do not predict boss sounds, so a
sound tagged with the hitter was dropped by the hitter's own client (the user, 2026-11-02).

**Lag compensation rule:** `checkPlayerEnemyCollisions` restores every scalar field of the entity after the check, and runs
twice per tick. So `interact` must not leave its result in a field of the entity (King Gummy's touched piece did: only one
piece took damage, immortal online), and a rewound "stomp" may hit a boss that is really invulnerable: points only when its
`hp` went down.

- Sounds decided only by the server (the causing client doesn't predict them) go in
  `Protocol.SHARED_SOUNDS` (helmetBreak, pufferPrick): the server sends them with no
  owner, so everybody hears them. New sounds: `tools/sounds/mechanics.py` (switch,
  helmet, puffer), levelled with `Sound.GAIN` to ≈ -12 dBFS (harness `sounds`).

## Projectiles

- Projectiles: there is no global projectile system; an entity owns its
  projectiles (list), exposes them as hazard boxes and sends them in
  `netPack` with a stable id so the client interpolates them (see mortar).
- **They outlive their owner** (0.5.301, the user: a shot froze and vanished when its shooter died): a non-boss type
  with `stepShots(dt, level)` + `shotsLive()` keeps stepping them in its `dead` state and is not removed until they
  finish (`Entity:update`); since 0.6.6 also when it is FLUNG (`dead_fling`, an explosion) or BURST (`dead_burst`):
  after the fling the body goes and the shots carry on alone (the user: the mortar's fire froze in the air); `Interactions.check` still applies their `projectile` / `fire` hazard boxes then. Mortar
  and data enemies have it; the player's special bursts keep moving while the player dies. Bosses do not: their
  shots vanish with them (the user's exception).

## Player names and room administration

- **Player NAMES (3.67.0)** — `src/network/NameFilter.lua`, shared by client and server: 3-14 characters, only
  unaccented letters, digits, `-` and `_` (no spaces), at least one letter, and no blocked word. `NameFilter.check(name)`
  → ok | false, 'short' | 'long' | 'chars' | 'blocked'; `typed(text)` strips what can't be typed (login field);
  `isBlocked(text)` (also applied to ROOM names → default name). Words: `BLOCKED` (found INSIDE the name), `EXACT` (only
  as the whole name or a token: short words that occur in innocent ones), `RESERVED` (admin, mod, server...), `ALLOWED`
  (innocent words containing a blocked one). Before comparing, the name is NORMALISED: lower case, leetspeak (4→a 3→e
  1→i 0→o 5→s 7→t), separators removed, repeated letters collapsed — "P_U_T_4", "puuuta", "PuT4" all match "puta".
  To maintain: add the word in lower case, no accents, no doubled letters. The client validates before sending
  (`login.name_short|long|chars|blocked`); the server validates again in `hello` (`srv.bad_name` / `srv.name_blocked`).
  Harness `lang_names nombres` (33 bad / 32 good) and `online_smoke` (a disguised name is rejected by the server).

- **Give admin (3.67.0)**: message `give_admin { playerId }` (server `adminTarget`: sender must be the admin, target in
  the room, not self) → `room.adminId = target`, announce `srv.new_host`, `room_update` to everyone; works in any room
  state. Client: first option of the player menu in the room ("DAR ADMIN" / "GIVE ADMIN", `PMENU_ADMIN`). No in-match
  UI. `online_smoke` checks the round trip (client → bot → client).

- **Levels the host can pick (0.6.51)** — the user's rules (`docs/design/flappy-prequel.md`, project 2): the host only picks
  levels the host has unlocked; guests play whatever is picked; the daily challenge is open to everyone.
  `src/story/OnlineUnlocks.lua`, loaded by client and server:
  - open = playable or done in ANY of the three Adventure slots (levels, bosses, bonuses, secrets); levels outside the story
    (`Worlds.MEMBERS`) open with their island; a level of no island (test levels, one just added) is never locked.
  - what opened once stays open: remembered in `story.sav` (`online`) when a level or a Flappy stage is completed, when a slot (Adventure or Flappy) is deleted and
    when connecting. A game over or a deleted slot does not lock anything again.
  - the client sends the list in `hello { unlocked }`; the server keeps it on the player. `set_mode` / `set_level` with a
    locked level answer `srv.level_locked` and change nothing, and `S.ensureRoomLevel` only picks among the host's levels. A
    level already chosen stays when the host changes. No list (test bots, a session opened from the debug menu) = everything
    open: it is a rule of the game, not a security barrier — the server cannot see the save. Same protocol: an extra,
    optional field.
  - `online_smoke`, `online_boss` and `online_helmet` play with everything open (`Campaign.debugOpen`), and a refused level
    is an error there: with an empty save the server kept another level and three of them passed without testing theirs.
  - Harness `online_menus`: `desbloqueos` (what each save opens), `bloqueo` (server), `candado` (the menu).

- **Watching a running match (2026-11-02)** — `join_room` on a room IN_GAME no longer fails: the player joins as a
  spectator (`addPlayerSim(..., late = true)`: no lives, `ps.late` keeps them out of this round's results), gets their own
  `game_init` (`late = true`: the HUD says `oadv.watching`) and plays from the next round like anyone in the room.
- **Rejoining after a cut (2026-11-02)** — every `game_init` carries a `rejoin` token (per player, per match). If the
  connection drops mid-match the server keeps the player in the room and in the sim, standing still (`ps.away`), for
  60 s (`REJOIN_T`, `S.checkAway` every `PING_TICK`); the room is deleted at once if nobody connected is left, and away
  players leave at the end of the round. The client keeps the token (`NC.rejoin`, cleared at `round_end` or when leaving):
  the connection-lost screen offers BACK TO THE MATCH, which logs in again by itself (`online_login { auto = true }`)
  sending `hello { rejoin }`; the server matches token + name, gives the new connection the old player id, resets its
  input sequence (`resumePlayerSim`) and sends `room_update` + that player's `game_init`. Harness: `online_menus`
  `mirar`, `volver`.
- **Records and the daily challenge (2026-11-03)** — `server/srv/records.lua`. `records.json` (server save folder) keeps
  the 10 best Race times per level (best per name) and, per UTC day, the daily board (last 7 days); written at the end of
  every Race round from its finishers (`S.recordRound`, from `sim.lua`). The daily level is one Race level without
  bosses, picked from the date (`S.dailyLevel`: a hash of `YYYY-MM-DD` over the sorted list). `join_daily` = the SOLO challenge: a private room of one (`room.solo`, in no list) with that
  level (race, fixed). `create_room { daily = true }` = a DAILY CLUB room (`S.makeDaily`: race, today's level);
  `get_rooms { daily = true }` lists only today's club rooms and plain `get_rooms` only rooms without `daily`
  (`S.roomListed`). Daily rooms can start with ONE player and their mode, level and difficulty cannot be changed
  (`srv.daily_fixed`); club rooms' finishes count for the daily board too. `get_records {}` → the index (each level with its best + the
  daily); `get_records { level }` → its top 10. Client: the online menu after login (`OnlineMenuState`: rooms · daily challenge · records), `OnlineRecordsState`. Harness:
  `online_menus META=…` `records`, `diario`.
- **Flappy records and daily challenge (0.6.56)** — the same file and messages, with an optional `game = 'flappy'` in `get_records`,
  `join_daily`, `get_rooms { daily }` and `create_room { daily }` (without it, Adventure: older clients keep working, so the protocol
  did not change). What differs is one table, `GAMES` in `records.lua`:
  - boards by POINTS of Clean flight, highest first, then fewer hits; if still equal, whoever did it first (also in Adventure now).
    Stored apart (`records.json` → `flappy = { levels, daily }`), listed in the campaign's order, bosses included.
  - rounds on EASY do not count: points come from not being hit and everything is slower there. The other difficulties do.
  - the daily stage is one of the 18 without a boss, open to everyone. Consecutive days step 7 places along the campaign, so the zone changes every day.
  - alone you can take every mote and cage, so SOLO allows higher scores than a club room, where they are shared. Not judged by the user yet.
  - Harness: `online_flappy CASE=estado` (`rec_*`, `dia_*`: the rules, without a server), `WANT=record` (a real round reaches
    the board), `online_menus` (`f_diario`, `f_club`, `f_records`, `f_desafio`).
- **Block and report (2026-11-02)** — in the room, ANY player opens another player's menu (the admin also has give
  admin / kick / ban). BLOCK is local: the name goes to `Settings.blocked` (options.cfg) and `src/network/Blocks.lua`
  shows `room.blocked_name` instead of it everywhere (room list, name over the player, HUD, banners, results, the Mega
  Mashup ranking); nobody is told. REPORT sends `report_player { playerId }` (same room only); the server appends a line
  to `reports.log` in its save folder (UTC time, room, reporter, reported name + id + the first two parts of the IP) and
  answers `reported` (`again = true` within 10 min for the same pair). Reports are read by hand: there is no moderation
  tool. Harness: `online_menus` `bloquear`.

## Protocol version history

v213: the player's jump (`PlayerAdventure.JUMP_K` 1.03, `JUMP_CUT` 0.62): the predicted physics changes, nothing new travels.
v124: an ON/OFF or Beep block that turns solid with someone inside switches anyway and pushes them out (`Level:pushOutOfCell`; the client pushes its predicted player on the `set` event): predicted physics changed.
v125: new type `orbitstars` (Orbiting stars) and the clap spikes' `dir` prop (ceilings and walls); both run on the beat clock, nothing new travels.
v126: new boss type `metrogolem` (Metronome Golem) with its netPack `{phase, landX, theta0, wavesOn}`; its pendulum runs on the beat clock.
v127: the Metronome Golem's netPack adds `landSurf, waveL, waveR`; the beat clock follows the tempo of a boss zone's own track (`bpm` in the music index).
v128: the Metronome Golem's chimes: state `chime` and its falling notes in the netPack.
v136: the diagonal belt is a solid band (`bottomAt`), the belt's start signal in its netPack, `clientStep` (the client reads the belt's direction from its own blocks), the Mirror's body (`bossBody`) ignores belts and gravity zones.
v137: the cracked rock (tile 71 `bomb_rock`: only explosions break it; the predicted ground pound does not) and the forest pack (tiles 72-74: bark, foliage, leaf platform).
v138: suspicious sand (tile 75 `sus_sand`: what is buried in it comes out when it breaks), the key (new type `key`) and the key door (door `source = 'key'`); trampolines and crab trampolines refill both jumps (predicted physics changes).
v139: the spike block (new type `spikebox`) and the dispenser pipe (new type `dispenser`, with its reserve: another entity list); mortar fire lands on belts and bodies.
v140: the spike block becomes the LOOSE SPIKE (same type `spikebox`: smaller, really hurts on touch, does not break when it lands).
v141: the loose spike is smaller (10x11 art px) and its hurt zone fits the spike (two stepped boxes).
v142: packed snow hides things (`buries`, like suspicious sand).
v143-144: the Mirror's Mind bosses (`mirror_mind`, then `mirror_hero`).
v148: two new Starway levels (`nubes_de_cristal`, `observatorio_estelar`) in the online race list.
v178: the balloon fish is 3 tiles wide and flies off (state `back`, `outDir` packed); Arrecife Globo, the user's edits (0.5.337).
v194: new types `pinechopper`, `loglob` (the Taiga's boss) and a netPack for every `Dropper` (where its load landed) (Flappy only) (0.6.35).
v195: new types `icespike`, `frostjet`, `iceshot`, `searchlight`, `whiteout`, `lightcrystal`, `snowlob`, `icebreaker` (the Tundra) and the damage cause `cold` (Flappy only) (0.6.41).
v196: new types `swell`, `quarry`, `leapfish`, `waterspout`, `cannonball`, `gunboat`, `armatoste` (the Ocean) and the power-ups `racket` and `float` (Flappy only) (0.6.44).
v198: Flappy levels over the network: input bit `IN_SPECIAL_P`, own-state field 52 (the flight), events `burst` / `burst_end`, pickup event `own`, `game_init.got` (0.6.52).
v214: the encrypted connection (`sec_hello`, `sec_ok`, `sec_no`, then everything sealed: `src/network/secure/SecureLink.lua`). A client that does not greet still gets in, in the open, until `SecureLink.STRICT`
v212: `armatoste` packs, only in its duel, from number 26 on: the thrust of the chain and its [bullet patterns](../bosses/barrage.md) (the clock, and per pattern 10 numbers and its broken bullets) (0.6.85).
v211: new type `flakshell`; `armatoste` packs six more numbers, 20-25 ([armatoste](../bosses/armatoste.md)): cannon angle, falling piece, gale and fire clocks, and the state and heat of its six weapons (0.6.84).
v210: predicted physics changes: crouched under a solid body one stays crouched (`PlayerAdventure:roofOver`), and what a block that turns solid pushes out never ends inside a solid body (`boxFree`) (0.6.77).
v209: new type `magnet` ([puzzle-rooms](../gameplay/puzzle-rooms.md); single player only, but the type list is shared) (0.6.74).
v208: new type `corner` ([puzzle-rooms](../gameplay/puzzle-rooms.md); single player only, but the type list is shared) (0.6.71).
v207: new types `launcher`, `grate` ([puzzle-rooms](../gameplay/puzzle-rooms.md)); the launcher's throw is an ordinary predicted `'launch'` (0.6.70).
v206: new types `trailgummy`, `burrow`, `plate`, `popblock`, `turnarrow`, `popspikes` ([puzzle-rooms](../gameplay/puzzle-rooms.md); single player only, but the type list is shared) (0.6.62).
v205: new types `crusher` and `roomreset` and the cracked wall's `cols` (puzzle rooms, [puzzle-rooms](../gameplay/puzzle-rooms.md); single player only, but the type list and the levels are shared) (0.6.61).
v204: 12 new mini block kinds in levels (`SubTiles.KINDS`): an older client would drop them and fall through (0.6.59).
v203: the mode `crown` (event `crown` {how = take, steal, drop; playerId, from}; `cr`, `sf`, `ox`, `y`, `wt` in its hud; `crown` in `round_end`) (0.6.58).
v202: the mode `last` (event `flyer_out`; `n`, `of` in its hud; `hp`, `air` in `round_end`), and the clean flight inside the score (`score` with a negative delta, `pts` in `finish`) (0.6.57).
v201: Flappy bosses online: `bq` in the snapshot (the input on which the boss entrance freezes or releases that player), new packed fields in `armatoste`, `swampsucker` and `swampspit`; `bosses` and `bossTypes` in `level_catalog` (0.6.55).
v200: Flappy rooms: `game` in `create_room`, `get_rooms` and `room_update`; mode `flight` (`finish.clean`, `finish.grace`, `hits` and `cages` in `round_end`) (0.6.54).
v199: hazards of the Flappy levels: new packed fields in `gunboat`, `gasbubble`, `sandfall`, `searchlight` and `netshot`; player flags `PF_SNOW`, `PF_RESIN`, `PF_RESIN_L` (0.6.53).
v197: new types `exitgate` and `junklob`; `armatoste` packs 8 more numbers (its duel) (0.6.45).
v193: new types `snowbranch`, `resin`, `logchute`, `sawblade` (Flappy only, same reason as v190) (0.6.32).
v192: the damage source `sink` shifts the encoded registry; stronger `sandstorm` and `sandfall` pushes (predicted) (0.6.30).
v191: new types `sandblaster`, `sandshot` (the Desert's boss) and a 4th field, `fake`, in `glowbomb`'s netPack (Flappy only) (0.6.28).
v190: new types `sandstorm`, `sandfall`, `mirage` (Flappy only, same reason) (0.6.24).
v189: new type `mote` (Flappy only, but the damage-source index lists every type) (0.6.23).
v188: El Monstruo's glass arena gets its exit (`mente_espejo_jefe`: a shaft and a zone-2 boss wall, another entity list) (0.6.13).
v187: El Monstruo's phase 2 — `mente_espejo_jefe` grew (the glass arena below, zone 2, the Hero's p2 props) (0.6.12).
v186: the Mirror's netPack carries phase 2 (orbit, shards, the hall and its reflections) (0.6.11).
v185: the Mirror's phase 2 — tile 83 `glass_platform`, the damage part `shard` (death-message encoding), `ruta_del_espejo` grew (the glass arena: another entity list) (0.6.10). The online client does not draw phase 2 yet.
v184: the Rodillo's rules changed again (no kick from the stomp's rebound, dizzy when stomped rolling or after 4 s), shots of flung / burst enemies keep moving (0.6.6).
v183: the Rodillo redesigned (a ball you kick; same packed fields, other predicted rules) (0.6.4).
v182: new entity types `rollbug` and `balloon` (the Globo's stomps in its `netPack`) (0.6.1).
v181: predicted physics changes: inherited ride speed capped, the metronome gives no momentum (`momentum = false`), `sepDir` forgotten when not overlapping (0.5.355).
v180: new types `swampsucker`, `swampspit` (the Swamp's boss; Flappy only) (0.5.342).
v179: new types `gasvent`, `gasbubble`, `vine`, `sparklamp` (Flappy only, but the damage-source index lists every type) (0.5.339).
v177: the pump and the ridable balloon fish (`pump`, `balloonfish`), Arrecife Globo changed (0.5.336).
v176: Templo de los Pesos, the user's edits (another entity list) (0.5.335).
v175: Caldera Roja's hidden room moved to the right end, with its geyser shaft (wider level, another entity list) (0.5.334).
v174: Caldera Roja's toll (another entity list, door `source = 'toll'`), the helmet and the power-up are hand items: a used one waits
in `gone` until its effect ends; the pickup event `kind = 'power'` is gone (0.5.333).
v173: Cavernas Cristalinas, two of three (another entity list, door prop `need`, one-time Activators) (0.5.330).
v172: Bajo el Hielo back to how it was before 0.5.328 (another entity list; `freezehole` stays, unused) (0.5.329).
v171: new type `freezehole` (its state travels when sealed; its ice cells as `tile` events of kind `set`) and Bajo el Hielo without its door (0.5.328).
v170: type `soloclear` removed again, the Canopy Trail without its bridge (the user's edits) and the Void bursts entities (0.5.327).
v169: new type `soloclear` (single player only, always at rest) and the Canopy Trail rebuilt (0.5.326: another entity list).
v168: new type `echobell`, the Echo Bell (0.5.324: single player only, always at rest online; the Templo del Eco changes).
v167: the cracked wall in Adventure (0.5.323: intact = at rest, its broken state travels; the Templo de los Pesos changes).
v166: new entity type `flagthief` (0.5.320; single player only: online it is inert and never sent).
v165: the `powerup` pickup (new entity type) and fire resistance (0.5.317: own state index 51, `PF_FIREPROOF`).
v164: swimmable lava (0.5.315: the predicted physics change and the material `lava` joins the list `pa.liquid` indexes).
v163: the online-only levels of the rework (other entity lists in `jardin_gummies`, `ciudadela_cangrejos`, `mina_inundada`).
v162: the secret bosses' paths (other entity lists in `guarida_cangrejo_rey`, `gruta_lugubre`, `isla_del_groove`).
v161: the Volcano of the rework (other entity lists in `carrera01`, `caldera_roja`, `cantera_real`).
v160: the cave pack (tiles 76-81) and the user's edits of `cavernas_cristal`.
v159: the Caves of the rework (other entity lists in `cavernas_cristal`, `templo_del_eco`, `cripta_del_silencio`, `gruta_del_farol`).
v158: the Mirror and the Monster back to 0.5.300: the Mirror's netPackExtra loses field 5 (`missed`).
v157: Crab Glacier (`glaciar_cangrejo`): a new path before the arena, deeper level: another entity list online.
v156: Glass Lake (`lago_de_cristal`) rebuilt: another entity list online.
v155: drop-through platforms can be dropped through again (the drop now ends past the 10 px `ONEWAY_SNAP` margin): predicted physics changes.
v154: new boss type `orrery` (the Orrery, boss of `santuario_del_compas` instead of the Golem): its netPackExtra (phase, cycle start, slam, notes, waves) and its stone planets as moving one-way bodies computed from the beat clock.
v153: the Triple Strike Scorpion sweeps and grabs (states `sweep_wind`, `sweep`, `grab_wind`, `grab`; its netPackExtra adds 18-20, the sweep `sweepX0`, `sweepX1`, `sweepY`).
v152: the own state adds 47-50 `carryVx`, `rideVx`, `rideVy`, riding (the momentum of what carried the player: predicted physics changes); a player squeezed between solid bodies leaves the way it is pushed or is crushed (`bodyDx`; the client predicts the movement, the server decides the damage).
v151: the Mirror's netPackExtra adds field 5 `missed` (stunned after its dive missed: its only opening, C4 of [boss-balance-2026-12-r2](../design/boss-balance-2026-12-r2.md)); the Net-Copter's fewer nets and the Groove's denser openings on Hard / Extreme+ follow `Difficulty.id()` on both sides.
v150: falling onto a one-way platform or body, feet up to 10 px below its face land (predicted physics changes); Typhoon's wind-carried hail (same list in its netPack).
v149: the bomb object can be carried LIT (`litCarried` in its netPack); the Evil Ship's roof spikes (field 7 of its netPack); the void (new type `void`, level data, never sent); entities in the air fall at real time on every difficulty and wind shelter for every wind source (predicted physics changes).
v147: the Monster's Shadow (new type `mirror_shadow`, the Mirror's Mind: single player, nothing of its own travels).
v146: camera scenes — input bit `IN_READ` (512; `IN_MAX` 1023), snapshot flag `PF_READ` (2048) ([showcase](../gameplay/showcase.md)); the Freezer's `power` mode.
v145: the dispenser pipe drops ICEBERGS (`item = iceberg`: another entity list in the levels that use it) and items expire (`life`); the Freezer freezes water (`iceTime`: tiles only, through the usual `set`/`crack`/`icebreak` events); Cryo Works rebuilt.
v135: conveyor belts: new type `conveyor` (parts with `surfaceVx`, the escalator's `topAt` ramp; its `flip` in the netPack); the predicted physics changes on a belt.
v134: the Thunder Crate: new type `thunder_crate` (state `blast`), `thunderBlast` added to `SHARED_SOUNDS`.
v133: gravity zones: new type `gravityzone`, level data built from the placements (`level.gravityZones`, [gravity](../gameplay/gravity.md)); nothing travels, but predicted gravity changes inside a zone.
v132: the timer button: new type `timerswitch`, tiles 69-70 (`timer_star`, `timer_star_snow`), snapshot field `ts` (time left ×100, nil = stopped), tile event kind `star` (a star taken; the points come in a `pickup` event).
v131: bubble columns: new types `bubbles_up`, `bubbles_down` (a Push pusher in water; nothing of their own travels).
v130: the player's HELMET (0.5.249): new type `helmet`, own-state flag `F_HELMET` (512), snapshot flag `PF_HELMET` (1024), interaction result `headbonk`, the falling spike's state `bonked` ([player](../gameplay/player.md#helmet-2026-12-07)).

v123: the star island (`estelar`): new types `gummy_star`, `crabby_star`, `crabbytramp_star`; the Starway tile pack (61-68).

v122: the Starway rhythm objects (new types `metronome`, `clapspikes`, `beatspring`): no netPack of their own, their
state comes from the beat clock (`bt`).

v121: the crystal BEEP BLOCKS (tiles 45-48) and their beat clock: the snapshot carries `bt` (the clock in centiseconds,
`BeatClock.netPack`); the client applies it with half the ping as lead and moves only when it is > 0.06 s off. Block
swaps travel as `tile k='set'` events like the ON/OFF Blocks ([tiles-and-blocks](../gameplay/tiles-and-blocks.md#beep-blocks-05221)).

v119: own state index 46 = the last hit's source (`DamageSource.encode`): the client's death message names what hit it.

v118: the start's lengths change (intro card 5 s, countdown 0): server and client must agree on `StartCountdown`.

v117: the level start WAITS for every player to load — client → server `level_loaded`, server → room `round_start { start }`; `game_init` sends `start` (nil while waiting) and `card` instead of `cd` — and the intro card before the countdown ([start](../gameplay/start-countdown.md)).

v116: own-state `landStopT` (43, before `jumpV0`), the stop after a hard landing; `landHard` is a shared sound.

v115 running: input bit `IN_RUN` 256 (held; `IN_MAX` 511, `IN_HELD_MASK` 271); walking ×0.9, running ×1.11; the player's action poses (`frame` 6-13); enemies hurt instead of killing and hazards scale (the predicted result of touching them changes).
v114 variable jump height (own state 43-44: take-off speed, held seen) and corner correction: the predicted physics changes.
v113 the carryable snowball (`snowball_ball`, new type: a reserve of every Snowball, so another entity list) and broken thin ice that grows back (a `set` tile event).
v111 Tifón (`tifon`, new type: the fortress secret boss; wind side, swap, zone bounds, marks, arcs and hail in its netPack; its `pushAt` runs on the client too) and the level `tejados_del_tifon`.
v110 records and the daily challenge (`get_records` → `records`, `join_daily`, `daily` in room updates and the room list).
v112 the daily challenge solo (`join_daily` = a room of one, `solo` in room updates) and the daily club (`create_room` /
`get_rooms` with `daily`; separate lists).
v109 report_player, joining a running match to watch, rejoining after a cut (`hello.rejoin`, `game_init.rejoin / late`).
v108 `rhythm_pose` (client → server → the rest of the room): each player's hit / miss pose in the rhythm duel.
v107 Groove Crab: new state `buck`, its trampoline launches to a fixed height with no air jump, `backT` in its netPack.
v106 jump buffer in the own state, ground pound of 1.5 tiles.

Kept in the comment at the top of `src/network/Protocol.lua` (one line per version). Current: **91**. Milestones:
v12 launches · v14 crouch jump · v16 King of the Hill · v18 Mega Crabby · v21 one invulnerability system · v22 ON/OFF
and invisible blocks, helmet, pufferfish · v24 subtiles · v25 connected floods · v27 ON/OFF blocks · v28 generic boss
intros · v32 bombs · v33 snow / ice · v36 freezer · v38 Snowball Boss, zone phases · v39-40 icy crabs · v41 Gummy
King · v43 dark levels, flashlight, Gloomy · v46 Mega Gloomy · v48-52 Hopper and island variants · v53-54 Mirror
chase · v55 apple / heal pickup · v56 moving point zone clock, difficulty chosen by the host · v57 Claudio (first data-driven type shipped) · v58 boss-fight help on Extreme / Xtra Extreme (`bossdrops` director + its reserve appended to the entity list) · v59 Xtra Extreme: one angry boss (`bossFury`) instead of two · v60 new boss defeats (they flee giant: new dying_* states) · v64 start countdown (world frozen, `cd` in `game_init`) · v65 cave Hopper in the dark = the moth (new `scared` state) · v66 Hoppers replace some Gloomies in the dark caves · v67 Giant Hopper (caves boss) · v68-69 The Groove (secret boss) · v70 The Groove phase 2 (DJ decks, bass drop; no conga) · v71 Groove Crab: crowd mood in its netPack, bursts on death (`dying_burst`) · v72 Crab Mega Mashup: the `crabmashup` director (new type, own netPack: phase, music piece and point, turns, offstage crabs, hazards, stats, scene), event props on bosses, `bossdrops` also on event levels · v73 Mega Gloomy's light meter in its netPack · v74 carrying (input bit `IN_GRAB_P` 128 = UP; a carryable entity's carrier index at position 10 of its entry), the air (`windVx`, own-state 34), Box / small box / Scale (new types), respawning bomb objects in 3 levels, island families ([carry-and-push](../gameplay/carry-and-push.md)) · v75 the Geyser pushes sharply (a 3rd `pushAt` value: the predicted physics changed), Scale pans stop on blocks · v76 the Geyser's cut height and load weight in its netPack (`pushAt` gets who it pushes) · v77 the Geyser sends its water top `jetY` (a simulated state); the Box its push factor (row + weight) · v78 Gusts in 27 levels and the Blizzard in `torre_viento` (other entity lists) · v79-89 the Rhino Beetle, the Giant Rhino Beetle and the jungle island (details in `Protocol.lua`) · v90 the Mole, the Piranha and the Carnivorous Plant (new types; the piranha sends the time to the top of its leap in its netPack) · v91 the Carnivorous Plant swallows the player (own state: flag `F_GULP` 256 and indices 35-38 `gulpMash`, `gulpBiteT`, `gulpNx`, `gulpNy`; others see `PF_GULP` 512 — [player](../gameplay/player.md#swallowed-by-a-carnivorous-plant)), hangs from ceilings and walls (prop `mount`), eats everything and bursts with a thrown bomb (plant state `bomb`, bomb state `eaten`); the Piranha swims like the pufferfish and its dry states are the pufferfish's `dry_*` (no more `flop`). · v92 mashing counts every button but the flashlight (`mashL`/`mashR`, own-state 39) · v93 point zones that ride a moving body (`ride`) and the jungle levels · v94 the frozen islands: new types `iceberg`, `avalanche`, `cablecar`, `penguin`, `snowball` (behaviour `ram`, hazard effect `launch`), tiles 50-58 (the frozen pack), `frostT` (own-state 40, freezing water), `netBounds` in the snapshot filter (big entities such as a whole cable reach every player near any part of them). · v95 the player's automatic STEP-UP (steps up to 16 px climbed walking: `src/world/level/StepUp.lua`; predicted physics changed). · v96 the activatable DOOR (`door`, new type; how open it is, in px, in its netPack) and the three doors of `templo_de_los_pesos`. · v97 the Scorpion and the Triple Strike Scorpion (new types), who holds a caught player in the own state (`gulpKind`, index 41) · v98 the Triple Strike Scorpion's body can be walked through (predicted physics changes) · v99 the Triple Strike Scorpion climbs walls (`wall` in its netPack), a player caught by its pincer is visible (no `PF_GULP`) · v100 the Groove follows a longer song (section D in its `SONG`) · v101 the Carnivorous Queen (new type; mouths and seeds in its netPack) · v102 she bites, floor vines and seeking mouths (netPack changes) · v103 Lanzas lunge and camp (netPack changes) · v104 the Queen's bite pose (netPack changes) · v105 the Groove Crab's rhythm duel (netPack changes, `rhythm_result` from the client)
