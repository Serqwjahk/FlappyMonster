# The encrypted connection

Since 0.6.89 the matches and the updates travel encrypted, and the game knows that it is talking to OUR server. Design and
order of work: [online-encryption-plan](../design/online-encryption-plan.md). What it protects from: somebody on the same Wi-Fi
(or in between) reading, changing or repeating what is sent, or pretending to be the server — for instance to install altered
code through an update. What it does not hide: that somebody is playing, when, and how much is sent.

## How it works

- **Greeting**: `Noise_NK_25519_ChaChaPoly_SHA256`, prologue `FM-SEC-1`. The game carries the server's PUBLIC keys; only who holds
  the private one can answer. Every connection makes new keys, so an old recording cannot be opened later even with the
  server's key (forward secrecy).
- `sec_hello { v, m, key }` (`key` = first 8 bytes of the public key wanted) → `sec_ok { m }`, or `sec_no {}` (I do not have that one)
  and the client tries the next of `ServerKeys.forHost`. These three are ordinary messages, on the reliable channel.
- **Then every packet**: 4 bytes with its number `k` (lowest first) + the sealed bytes: 20 bytes more. Each channel and direction has
  its own count; the nonce is `2k + channel`. Reliable channel: `k` must be the next one, or the connection is cut
  (`tampered`). State channel: `k` only has to grow; one that is late, repeated or does not open is ignored.
- **A device that gets the sums wrong is not an impostor**: when a greeting ends in `server_key` or `tampered`, the client first checks its own
  sums against published values (`Noise.check`). If they are wrong the error is `broken`, which in release A may go on in the open:
  otherwise that device could not even download its own fix. The server checks its backend when it starts: a `libsodium` that
  fails is not used, and the log says so.
- **Greetings per address**: 20 at once and 2 per second (`Secure.limiter`, `server.allowHello`); the rest get no answer, because each one costs
  the server sums. Connecting again does not reset it.
- The greeting's sums run in a thread (`HandshakeThread.lua`), so the menu does not freeze; without threads, on the spot.
  In `overlay` mode (Switch), `SecureLink.threadWorker` passes `overlayBase` to `HandshakeThread.lua`, which installs the same
  `package.loaders[2]` lookup as `main.lua` and `CatalogWorkerThread.lua` (a LÖVE thread starts a fresh Lua state and does not
  inherit it). The thread body runs under `pcall` and reports errors over the channel as `{ fail = 'thread', why = ... }`
  instead of raising a fatal `love.threaderror`.

## Files

| File | What |
|---|---|
| `src/network/secure/ChaChaPoly.lua`, `X25519.lua`, `Random.lua` | the primitives, in pure Lua (Switch and Android have no libsodium) |
| `src/network/secure/Noise.lua` | the greeting; `Noise.LUA` = the backend table `{ seal, open, base, dh, random }` |
| `src/network/secure/SecureLink.lua` | one connection: greets, seals, opens, counts. Does not know about sockets |
| `src/network/secure/ServerKeys.lua` | the public keys the game accepts: `MAIN`, `SPARE`, and `DEV` only for tests |
| `libs/sock.lua` | carries it: `client.link`, `server.linkFactory`, events `secure` and `secure_failed` |
| `server/srv/secure.lua` | `libsodium` through FFI if it is installed (else the Lua modules), and the server's key |
| `src/network/NetworkClient.lua`, `src/update/Updater.lua` | the two users: they send their first message on `secure` |
| `tools/server_key.sh`, `tools/deploy_server.sh` | make the keys · check the key before stopping the service |

With a `link` that is not open, `Client:send` sends nothing: it never falls back to the open by itself.

## The keys

| Key | Private half | Public half |
|---|---|---|
| `MAIN` | on the server, `~/.config/flappy-server/noise.key` (600); an encrypted copy on the user's Mac, `main.key.enc` | in the game |
| `SPARE` | only on the user's Mac, `~/.config/flappy-server/spare.key` | in the game |
| `DEV` | in git, `tools/tests/secure_net/dev_key.txt`: worth nothing | in the game, only with `FM_SERVER`, never for the real host |

- **To make them** (once): the user runs `tools/server_key.sh`. It asks before touching the server, never overwrites a key, asks for
  a password for the copy (and checks that the copy opens), and writes the public halves in `ServerKeys.lua`. No private half is ever printed.
- The real server (`--headless`, port 22122, no `FM_PORT` nor `FM_SERVER`) **does not start** without its key or with one the game
  does not accept; it never makes one by itself. At home: with a window, or `FM_PORT=22122 love server --headless`, it uses `DEV`.
- `tools/deploy_server.sh` checks, with the code about to be installed and BEFORE stopping anything, the key and that `libsodium` is there and
  works (`FM_ALLOW_LUA=1` skips only the second). `--status` says
  `cifrado: nativo (libsodium) | Lua | sin llave`.
- **The server's disk is lost**: get MAIN back from the copy: `openssl enc -d -aes-256-cbc -pbkdf2 -iter 600000 -in main.key.enc`, into the
  server's file, with permissions 600.
- **MAIN is stolen**: put SPARE on the server (games already installed accept it at once, on the second try), release a version
  with a new SPARE and the old MAIN taken out. Until a game updates, it would still accept the stolen one.
- **Both are lost**: no installed game can be updated through the game any more: they would have to be downloaded again.

## The two releases

`SecureLink.STRICT` decides. **A** (`false`, 0.6.89): a server that does not answer the greeting in 5 s → the client goes on in the open and
says why; the server still attends old games. **B** (`true`): encrypted or nothing; in the open the server only answers
`upd_manifest`, `upd_get` and `hello` (to say `srv.version`), which is how old games get to B. In both, a server with another
key or a tampered packet never falls back. During A, somebody in the middle can still force the open connection by blocking the
greeting: **passwords do not start before B**.

## How to see it

Settings → performance: `SEC 48 ms · 0.9 ms/s` (how long the greeting took, and ms of sealing and opening per second), or `SEC no`. The
server's log says `· cifrada` or `· sin cifrar` next to each name. An update in the open leaves a line in `update/boot.log`.

Measured on the Mac: greeting 45-90 ms; without the JIT, like a Switch, 0.22 ms per KB and 9 ms per key operation (four in a greeting, in the
thread). **Not measured on a Switch or an Android phone.**

## Tests

`secure_net` (vectors from the RFCs and from cacophony, two links, real sockets, the game's client against wrong servers, the key and
its scripts; `FM_SODIUM=<path>` also runs native against Lua), `update_boot` (`hilo_cif`: `HandshakeThread` loads `Noise` from the
overlay slot), `online_smoke FM_TEST_STRICT=1` (a whole match with release B's
rules), `online_update` (impostor, cut half way, in the open). Every `online_*` harness plays encrypted
(`tools/tests/lib/bot_client.lua`), and a tampered packet in the server's log makes it fail.

Not tested by the battery: the native backend, where `libsodium` is not installed (the Mac); by hand with `FM_SODIUM`.

## Known and left for later

- A reliable message over 4 KB (`maxPacketSize`) cuts an encrypted connection as `tampered`; today the largest, `hello`, is about 2 KB.
- Closing while greeting leaves its thread waiting up to 30 s. Packets of the state channel that do not open are not counted against the sender.
- A server with a window, or with `FM_PORT=22122`, on the real machine would use `DEV` and nobody could enter.
- An update refused because of an impostor only says so in the console, not in `update/boot.log`.
- Idea for release A: remember that this install once connected encrypted, and from then on never fall back.

## Decisions

- 5 s for the greeting in release A (3 s in the plan): with 10 % of the packets lost and 120 ms, 4 of 76 greetings took longer than 3 s and
  would have gone on in the open without need (the review, 2026-12-31).

- Noise NK and not TLS: LÖVE 11 has no TLS and the game's connection is UDP (ENet). Our own code only joins published pieces, each
  checked against its published vectors.
- Keys pinned in the game and not certificates: there is one server, and it has no certificate to renew.
- The state channel tolerates losses: on a bad network a lost snapshot is normal, not an attack.
- `sendToAll` seals once per client: each connection has its own keys.
- The Lua X25519 does not run in strictly constant time: it is only used with keys that live for one greeting on the client. The server's
  long-lived key needs `libsodium` (`libsodium23` in Debian/Ubuntu): `deploy_server.sh` insists.
