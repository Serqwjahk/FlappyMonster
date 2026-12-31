# An encrypted connection and accounts: signing in, progress kept on the server, what cheating it can stop

**Status: APPROVED by the user (2026-12-31, "Sí, apruebo el diseño"). Nothing built. Plan of step 1: [online-encryption-plan](online-encryption-plan.md); it settles two releases (the first with a
way back to the open connection, so that nobody is stranded), a spare key and `libsodium` as optional.** The first draft avoided passwords because the connection is not
encrypted. The user: "maybe it is better to really encrypt client / server [...] and so have a service that is not only safer but more robust, with passwords,
account recovery, etc.". That is this draft. The user, 2026-12-31, when asked where cosmetics should live: "it may be time for the
account system already; when the game is on the Play Store we will have to set that up for mobile, but until then, and for PC / Switch, there should be a way to
sign in, keep the progress reliably and avoid cheating". Goes BEFORE the [cosmetics](online-cosmetics.md): their wallet lives in the account.

## Today

- A player is a name typed at the login. Anyone can type any name; it is only refused while somebody else is online with it.
- Progress is only on the device (`story*.sav`, `flappy*.sav`, `story.sav`, `achievements.dat`). Losing the device loses it.
- The connection is plain ENet over UDP, **not encrypted**: a password sent through it can be read on the way.
- **The updater has the same weakness, and there it matters more:** it downloads the game's own code through that connection, and the list of hashes that checks it
  arrives the same way. Somebody controlling the network (a public Wi-Fi) could send altered code and the game would run it. Encrypting fixes both.

## Encrypting

| Way | For | Against |
|---|---|---|
| TLS (the usual one, as a native module such as `lua-https`) | the standard | not in LÖVE 11.5 nor in our Switch runtimes (checked: no TLS library in either `love.elf`): it has to be compiled for the PCs, Android and both Switches, and everybody has to REINSTALL. `lua-https` does web requests, not our ENet connection |
| **A standard encrypted channel written in Lua over today's ENet. Recommended** | the same on every platform; arrives by automatic update; covers matches, accounts and updates | in Lua it is slower and does not hide its timing as native code does: hence the split below |
| Encrypting only the password | small | the updater and everything else stay open |

**What it is:** the Noise protocol, NK pattern (X25519, ChaCha20-Poly1305), a published design, not one of our own; checked against its official test vectors. The server's public key travels inside the
game: whoever is not our server cannot pass for it. Each connection has new keys, so a recording cannot be opened later.

- **Client:** in Lua. **Server:** `libsodium` through FFI (native, and the server is only our Linux machine): that is where the key that must not leak lives. `libsodium` has to be installed there.
- **Cost, measured on the Mac with the JIT off, as on the Switch (2026-12-31):** ChaCha20 0.12 ms per KB; one key exchange 16 ms. A client moves some 15-20 KB per second. Even if a Switch were 8 times slower
  (an assumption), and with the authentication on top, that is a few per cent of the CPU and a pause of some tenths of a second on connecting, which goes in a thread. **To be measured on a real Switch before release.**
- Snapshots and inputs can get lost or arrive out of order: each packet carries its number, and repeated ones are refused.
- **Updates:** old versions need today's open messages (golden rule 8), so the server keeps answering them; new versions only update through the encrypted channel. The update that brings the encryption
  still arrives the old way, once. Not covered: somebody getting INTO the server. That would need releases signed on the user's Mac; proposed for later.

## How to sign in

**Name and password, and the device remembers you.** The first draft's codes stay as a help, not as the only way.

1. CREATE ACCOUNT: name (it becomes yours), password (8 or more) and, optional, an e-mail. It shows a RECOVERY CODE to write down.
2. The device stays signed in (a session key, not the password): from then on, one button.
3. Another device: name and password, or an 8-character code shown on the first one, lasting 10 minutes. On a Switch, much quicker than typing a password.
4. Forgotten password: a code to the e-mail, or the recovery code. Without either, the account cannot be recovered, and the game says so when creating it.
5. ACCOUNT screen: change password or e-mail, see the devices and sign them out, DELETE ACCOUNT.
6. PLAY AS A GUEST stays: any free name, no wallet, no cosmetics, no records.

- The server never keeps the password, only its Argon2id hash (`libsodium`), worked out in a thread so that no match stutters. Attempts are limited per account and per IP.
- **The e-mail is optional** because it is personal data: it brings a privacy policy and the Play Store's data form. It needs a service to send the mails, still to be chosen.
- **Later, Google Play:** one more way into the same account, not another system.

## What is saved, and what cheating it stops

| What | Who decides | Can it be faked? |
|---|---|---|
| Points wallet, purchases, what is worn | **the server** (it already works out the score of every round) | no |
| Online achievements and records | **the server** | no |
| The name | the server | no more impersonating |
| Story, Flappy campaign, offline achievements | the device; the server keeps a **copy** | **yes**: it is played offline and the server cannot see it |

So accounts make the online part reliable. The story gets a safe copy that follows you between devices, not protection: for that the server would have to play
every level again. What follows from it: **the rarest titles come from ONLINE achievements**, which the server verifies; those of the story are given on the device's word.

**The copy of the progress:** uploaded after finishing a level when there is a connection, and when signing in. Playing offline never needs an account. If the
device and the server have different progress, the game shows both (level, play time, date) and asks which to keep; the other one is kept as a backup for 30 days. Never mixed by itself.

## On the server

- One file per account in the save folder, written in two steps like the game's saves, with a daily backup on the server.
- **A second copy outside it** (the user, 2026-12-31: "ok"; the place is Claude's proposal): the user's Mac fetches it once a day when it is on, encrypted, and keeps the last 30.
- Records already stored go by name: whoever claims a name first gets its records.
- The **Play Store requires** that an account can be deleted from the game and from a web page: DELETE ACCOUNT goes in from the start; the page, with the Play build.
- New protocol: the messages for creating, signing in, linking, recovering, deleting and the copies.

## Build order

1. The encrypted channel, for matches and updates. No visible change; measured on a real Switch.
2. Accounts: create, sign in, link, recovery code, guest, delete; reserved names; the backup.
3. Recovery by e-mail.
4. The copy of the progress.
5. Then the [cosmetics](online-cosmetics.md).

## Left to the user

1. The service that sends the e-mails (only for step 3).
