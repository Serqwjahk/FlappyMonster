# The encrypted connection — Implementation Plan

<!-- project_check: future-paths (names files that do not exist until they are built) -->

> **For agentic workers:** REQUIRED SUB-SKILL: use superpowers:executing-plans (recommended here) or
> superpowers:subagent-driven-development, task by task. Steps use checkboxes (`- [ ]`).

**Goal:** everything that travels between the game and its server (matches and updates) goes encrypted, and the game can tell our server from an impostor.

**Architecture:** the Noise protocol (NK pattern) runs over today's ENet connection. Pure modules (`src/network/secure/`) do the cryptography; one
object per connection, the `SecureLink`, does the handshake and seals and opens packets; `libs/sock.lua` only gets two hooks, so no message or handler of the
game changes. It ships in two releases: the first can still fall back to the open connection, the second cannot.

**Tech Stack:** Lua 5.1 / LuaJIT (it must work with the JIT off), LÖVE 11.5 (`love.data.hash` for SHA-256, `love.thread`), FFI `libsodium` on the server when installed.

**Spec:** [online-accounts.md](online-accounts.md), § Encrypting and step 1 of its build order (approved by the user, 2026-12-31).

## Global Constraints

- Exactly `Noise_NK_25519_ChaChaPoly_SHA256`, prologue `FM-SEC-1`. Nothing invented; checked against published test vectors.
- The client uses only Lua (it reaches every platform by automatic update). No new native library in the game.
- The server's PRIVATE keys are never in the repo, never printed, never logged. The game carries only public ones.
- Golden rule 8: `upd_manifest` / `upd_get` / `upd_chunk` keep their shape, and the server keeps answering them in the open to old versions.
- Simulation, snapshots and handlers do not change. Tests through `tools/tests/run.sh`; a failed one is repeated once.
- Texts in `assets/lang/translations.csv`, every language. Comments and commits in Spanish. Commit by explicit path with `git -c core.fileMode=false`.
- Every push is followed by `tools/deploy_server.sh`.

## What this plan settles that the design left open

- **Two releases, so that nobody is stranded.** The updater itself goes through the new channel: if the encryption failed on some device (a Switch, say), a version without
  a way back could not even download its own fix. **Release A** tries it and, if it fails, goes on in the open and writes why in `update/boot.log`. **Release B** removes the way back, only when the
  user has seen A connected and encrypted on a PC, an Android and a Switch. Until B an attacker can force the open connection: **passwords do not start before B.**
- **Two public keys in the game:** the one in use and a SPARE whose private half is only on the user's Mac. If the server's machine is lost, the spare goes in; without it every player would have to reinstall.
- **No replay window:** the reliable channel demands consecutive numbers, the state channel only rising ones (ENet already drops what arrives late).
- **`libsodium` is optional on the server:** without it, it uses the same Lua modules and says so in the log. The Mac's tests cover the Lua way; the Linux server, the native one.
- **Randomness on the client:** the system's. A homebrew Switch may not offer it to Lua; there it is mixed from several sources (Task 1). It would weaken the secrecy of that connection, not the check of who the server is.

## Files

| File | Responsibility |
|---|---|
| `src/network/secure/ChaChaPoly.lua` | ChaCha20-Poly1305 (RFC 8439) |
| `src/network/secure/X25519.lua` | the key exchange (RFC 7748) |
| `src/network/secure/Random.lua` | 32 random bytes from the system |
| `src/network/secure/Noise.lua` | HMAC, HKDF and the NK handshake, both sides; no network |
| `src/network/secure/HandshakeThread.lua` | the client's heavy sums, in a thread |
| `src/network/secure/SecureLink.lua` | one connection: handshake, `seal`, `open`, state, times |
| `src/network/secure/ServerKeys.lua` | the public keys: `MAIN`, `SPARE`, `DEV` |
| `server/srv/secure.lua` | the server's private key, its native or Lua backend, what is allowed in the open |
| `tools/tests/secure_net/` | the harness (cases below), its published vectors in `vectors.json`, and the DEV private key in `dev_key.txt` |
| Changed | `libs/sock.lua`, `src/network/NetworkClient.lua`, `src/update/Updater.lua`, `server/main.lua`, `server/srv/lobby.lua`, `tools/deploy_server.sh`, the five `online_*` harnesses |

## Review Focus

1. **A public Wi-Fi with an impostor, or a tampered packet** → the connection closes with a clear text; nothing altered is ever run, shown or installed. *Tasks 3, 5.*
2. **A bad network (120 ms, 10 % lost, a 4.5 s freeze)** → the match goes on as today, with no false "tampered" alarm. *Task 4.*
3. **A Switch without a JIT** → the menu does not freeze while connecting, and the match does not lose frames. *Tasks 1, 3, 6.*
4. **A game two versions old** → still updates in the open, twice if needed, and ends up encrypted. *Task 5.*
5. **The server started without its key, or with another one** → it says so and does not go live; it never makes up a new one by itself. *Task 6.*

---

### Task 1: The primitives

**Files:** Create `ChaChaPoly.lua`, `X25519.lua`, `Random.lua`; harness `tools/tests/secure_net/main.lua` (skeleton as `break_fx`) with its lines in `battery.txt`, `changes.txt` and `README.md`.

**Interfaces — Produces:**
- `ChaChaPoly.seal(key32, n, ad, plain) -> string` (ciphertext .. 16-byte tag) · `ChaChaPoly.open(key32, n, ad, sealed) -> string | nil`. `n` = a whole number < 2^53, written as Noise does: 4 zero bytes + 8 little-endian.
- `X25519.base(secret32) -> public32` · `X25519.dh(secret32, public32) -> shared32 | nil` (nil when the result is all zeros).
- `Random.bytes(n) -> string, source` (`'system'` | `'mixed'`).

- [ ] **Step 1: failing tests.** Case `vectores`: RFC 8439 § 2.8.2 (its 12-byte nonce needs an internal `sealNonce(key, nonce12, ad, plain)`, which `seal` uses); RFC 7748 § 5.2 (both vectors, and the iterated one, 1 000 times) and § 6.1 (Alice and Bob).
  Case `sellar`:

```lua
for _, n in ipairs({ 0, 1, 15, 16, 17, 63, 64, 65, 1200, 65536 }) do
    local s = CP.seal(KEY, 7, 'ad', data(n))
    check('sellar', #s == n + 16 and CP.open(KEY, 7, 'ad', s) == data(n), n .. ' bytes')
    check('sellar', not CP.open(KEY, 8, 'ad', s) and not CP.open(KEY, 7, 'xx', s) and not CP.open(KEY, 7, 'ad', flip(s, 1)), n .. ' alterado')
end
check('sellar', CP.open(KEY, 7, '', 'corto') == nil and X.dh(KEY, ('\0'):rep(32)) == nil, 'entradas malas: nil, sin error')
```

  Case `azar`: 1 000 blocks of 32 bytes, all different; on the Mac the source is `'system'`.
- [ ] **Step 2:** `tools/tests/run.sh secure_net` → fails: module not found.
- [ ] **Step 3: implement.** ChaCha20 with `bit`; Poly1305 with 6 limbs of 22 bits (the sums stay under 2^53, so plain Lua numbers do); X25519 as TweetNaCl does (16 limbs of 16 bits). Tags are compared without stopping at the first difference.
  `Random`: `/dev/urandom` (Linux, Mac, Android); Windows, FFI `SystemFunction036` of `advapi32`; otherwise SHA-256 over the clock with its decimals, 64 measurements of the time a short loop takes, table addresses, and a seed kept in the save folder that is replaced each time.
- [ ] **Step 4: case `coste`** with `jit.off()`, on the Mac: `seal` ≤ 0.5 ms per KB, `dh` ≤ 30 ms (measured beforehand: ChaCha20 alone 0.12, `dh` 16). It goes in the battery with `solo:`.
- [ ] **Step 5:** `run.sh secure_net` → `TODO OK`. Commit: `Cifrado: las piezas (ChaCha20-Poly1305, X25519), con los vectores de sus RFC`.

### Task 2: The Noise handshake

**Files:** Create `Noise.lua`, `tools/tests/secure_net/vectors.json`.

**Interfaces — Consumes:** Task 1. **Produces:**
- `Noise.initiator(serverPublic32, backend?, e?) -> hs` · `Noise.responder(serverSecret32, serverPublic32, backend?, e?) -> hs` (`e` = a fixed ephemeral secret, only for the tests; `backend = { seal, open, base, dh, random }`, the Lua ones by default).
- `hs:write(payload) -> message` · `hs:read(message) -> payload | nil` · `hs:split() -> { send = key32, recv = key32, hash = h32 }`, each side with its own `send`.

- [ ] **Step 1: failing tests.** Case `noise`: the `Noise_NK_25519_ChaChaPoly_SHA256` entry of the public "cacophony" vectors, copied to `vectors.json` with its origin; `initiator` and `responder` take an optional `prologue` for it. Both handshake messages, the hash and every
  transport message, byte by byte. And with new keys: both sides agree; with the wrong server key `responder:read` gives nil; with any byte of either message changed, nil; with a prologue `FM-SEC-2`, nil.
- [ ] **Step 2:** run → fails.
- [ ] **Step 3: implement** §§ 5 and 7 of the Noise specification, rev. 34, only for NK (`-> e, es` / `<- e, ee`). HMAC over `love.data.hash('sha256')`.
- [ ] **Step 4:** run → `TODO OK`. Commit: `Cifrado: el saludo Noise NK, con sus vectores públicos`.

### Task 3: One secure connection

**Files:** Create `SecureLink.lua`, `HandshakeThread.lua`, `ServerKeys.lua`, `server/srv/secure.lua`, `dev_key.txt`; modify `libs/sock.lua` (`Server:update`, `Client:update`, `Client:send`, `sock.newClient`).

**Interfaces — Consumes:** Task 2. **Produces:**
- `SecureLink.client(host) -> link` · `SecureLink.server(keys, backend) -> link`.
- `link.state`: `'hello' | 'open' | 'failed'`; `link.err`; `link.ms` (how long the handshake took); `link:poll()` each frame (picks up the thread).
- `link:seal(bytes, channel) -> packet` · `link:unseal(packet, channel) -> bytes | nil`.
- `ServerKeys.forHost(host) -> { public, ... }`: `MAIN, SPARE`; `DEV` only when `FM_SERVER` is set. Never `DEV` for the real host.
- In sock: `client.link` (nil = as today). With a link, `send` and `receive` go through it, and the event `secure` fires on both sides when it opens.

**Packets.** Handshake: ordinary messages `sec_hello { v = 1, m, key }` and `sec_ok { m }` on the reliable channel (`key` = the first 8 bytes of the public key used). A server that does not have that key answers `sec_no {}` and the client tries the next one of `forHost`; with none left, `server_key`.
 Everything after: 4 bytes of the counter `k` (little-endian) + the sealed message; `n = 2*k + channel`.
`k` starts at 0 on each channel and side. Reliable: `k` must be the one after the last; state: greater than the last. 20 bytes more per packet.

- [ ] **Step 1: failing tests**, two links without a network. Case `enlace`: 500 messages mixed on both channels and in both directions arrive whole. Case `orden`: state 1, 3, 2, 4 → 2 is refused and the link stays open; the same reliable packet twice → `failed`; a state packet
  passed off as reliable → nil. Case `alterado`: one bit changed in the reliable channel → `failed`; in the state one → that packet is ignored. Case `clave`: a server with another key → the client ends in `failed` with `err = 'server_key'`; with the SPARE's key → opens on the second try.
  Case `claves_reales`: `forHost` of the real host never contains `DEV`; no private key among the files that git tracks except the one of `dev_key.txt`.
- [ ] **Step 2:** run → fails.
- [ ] **Step 3: implement.** The client works out `e` and `es` in the thread as soon as it starts (it overlaps with the DNS) and `ee` when `sec_ok` arrives; without threads, on the spot. A received packet that does not open never reaches `bitser`.
  Server backend: `ffi.load('sodium')` with `crypto_scalarmult_curve25519`, `crypto_scalarmult_curve25519_base`, `crypto_aead_chacha20poly1305_ietf_encrypt` / `_decrypt` and `randombytes_buf`; without it, the Lua one and a line in the log.
- [ ] **Step 4: case `red`:** a server and a client with `sock` on a free port: they open, send 200 messages of 1 B to 60 KB, and a third client without a link talks to the same server in the open. With `libsodium` present, the same messages between native and Lua, both ways round.
- [ ] **Step 5:** run → `TODO OK`. Commit: `Cifrado: SecureLink, una conexión sock que se saluda, sella y abre`.

### Task 4: Matches

**Files:** Modify `NetworkClient.lua` (`_open`, `update`, `disconnect`), `server/main.lua`, `server/srv/lobby.lua` (`on`), the five `online_*` harnesses, `translations.csv`, `Protocol.lua` (`VERSION` + 1), `src/ui/PerfOverlay.lua`.

**Interfaces — Consumes:** Task 3. **Produces:** `SecureLink.STRICT` (`false` in release A); `NC:isSecure() -> boolean`; in the harnesses `tools/tests/lib/bot_client.lua`: `BotClient.new(port) -> sock client with its link`.

- [ ] **Step 1: failing tests.** `online_smoke`: at the end, `NC:isSecure()` is true and the server's log says `cifrada`. `secure_net` case `abierto`: with `STRICT = false`, a server that does not know `sec_hello` → after 3 s the client goes on in the open and records why; with `STRICT = true` → `connection_lost` with the
  text `err.insecure`. Case `servidor_estricto`: with `STRICT`, a `hello` in the open with the right version gets `srv.version`, and `get_rooms` in the open nothing.
- [ ] **Step 2:** run both → fail.
- [ ] **Step 3: implement.** `hello` goes out on the event `secure`, not on `connect`. A wrong key (`server_key`) never falls back, not even in release A: it is not a fault but an impostor. `CONNECT_TIMEOUT` stops at ENet's `connect`; from there the handshake has its own 6 s (`HANDSHAKE_MAX`).
  Texts (Spanish / English, and the other languages): `err.insecure` "No se pudo abrir una conexión segura" / "Could not open a secure connection"; `err.server_key` "Este servidor no es el de Flappy Monster" / "This is not the Flappy Monster server".
  The meter (Settings → performance) adds a line: `SEC 48 ms · 0.9 ms/s` (the handshake and what sealing costs per second), or `SEC no`.
- [ ] **Step 4: the bad network.** `online_smoke` with `LAG=120 LOSS=10`, with `STALL=4.5` and with `PERF=1`; `online_boss`, `online_menus` (`volver`: rejoining makes a new link) and `online_flappy` → all pass, with 0 links in `failed`. Snapshots over 1 200 B: not one more than before in `PERF=1` (20 bytes more each).
- [ ] **Step 5:** commit: `Cifrado: las partidas en línea van cifradas (protocolo N)`.

### Task 5: Updates

**Files:** Modify `Updater.lua` (`_open`, the timers), `server/srv/lobby.lua` (the open list); tests in `online_update` and `update_boot`.

**Interfaces — Consumes:** `SecureLink`, `STRICT`. **Produces:** `S.OPEN_OK = { upd_manifest = true, upd_get = true, hello = true }`: the only thing a strict server answers in the open (`hello`, only to say `srv.version`).

- [ ] **Step 1: failing tests** in `online_update`: `cifrada` (downloads a version through the link and every hash matches); `vieja` (a client without a link downloads the same, in the open); `impostor` (a server with another key and a manifest with altered code: nothing is downloaded or written, the game starts with its version);
  `cortada` (the link breaks half way: nothing is installed and the next start tries again); `sin_red` (no server: at the title in no more time than today, `CONNECT_MAX` 6 s).
- [ ] **Step 2:** run → fail.
- [ ] **Step 3: implement.** `upd_manifest` goes out on `secure`. In release A, a fault goes on in the open and leaves its line in `update/boot.log`; a wrong key never does.
- [ ] **Step 4:** `run.sh online_update` and `run.sh update_boot` → `TODO OK`. The time to download 40 MB through the link on the Mac, JIT off, goes in the page: it must not be over twice today's. If it is, the piece's opening goes to a thread before going on.
- [ ] **Step 5:** commit: `Cifrado: las actualizaciones bajan por la conexión cifrada`.

### Task 6: The real key and release A

**Files:** Modify `ServerKeys.lua`, `server/srv/secure.lua`, `tools/deploy_server.sh`; create `tools/server_key.sh`; docs.

- [ ] **Step 1:** `love server --genkey <file>`: writes a private key (permissions 600), refuses if the file exists, and prints ONLY the public one. The server reads the one in `FM_SERVER_KEY` (default `~/.config/flappy-server/noise.key`). Without a file: a server on a test port uses `DEV`; the real one (`--headless` on port 22122 without `FM_PORT`)
  **does not start** and says which command makes it. Test in `secure_net` (`llave`): the three cases, and that the log never contains the private one.
- [ ] **Step 2: with the user's go-ahead**, `tools/server_key.sh`: makes MAIN on the server, through ssh, and SPARE on the Mac (`~/.config/flappy-server/spare.key`), and brings an encrypted copy of MAIN to the Mac. The two public ones go in `ServerKeys.lua`. `libsodium` is installed on the server (it asks for the user's password: the user does it).
- [ ] **Step 3:** `deploy_server.sh` checks BEFORE stopping the service that the key is there and is the one of `MAIN`; if not, it stops without touching anything. `--status` says `cifrado: nativo | Lua | sin llave`.
- [ ] **Step 4: docs.** New page `docs/architecture/secure-connection.md` (what · files · packets · keys and how to change them · the two releases · tests · decisions); `netcode.md`, `updates-and-release.md`, `known-debt.md`, `tools/tests/README.md` and the index.
- [ ] **Step 5:** `run.sh release` → `TODO OK`; `version.txt` + 1, commit, push, deploy. Then, from the Mac, a real match against the real server: the meter says `SEC` with its time.

### Task 7: Release B, with no way back

**Waits for the user:** release A seen as `SEC <time>` on a PC, an Android and a Switch, the match feeling the same, and the connection not freezing the menu.

- [ ] **Step 1:** `SecureLink.STRICT = true`. The cases `abierto` and `servidor_estricto` run with the real value.
- [ ] **Step 2:** a client of release A and one from before the encryption update against a strict server → both end up on B (`online_update`: `de_a_a_b`, `de_vieja_a_b`).
- [ ] **Step 3:** docs, `run.sh release`, push, deploy. The accounts can start.

## Not in this plan

Accounts, passwords and their hashes (the next plan). Releases signed on the user's Mac (it would cover somebody getting into the server; in the design, for later). Hiding who talks to the server or how much: whoever watches the network still sees that somebody is playing.
