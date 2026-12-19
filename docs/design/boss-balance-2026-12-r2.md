# Boss balance, round 2 (2026-12-19): the second boss-test session

**Status:** the user chose everything with the recommended options (2026-12-19: «hacé todo con las opciones recomendadas»). **Built in 0.5.301:** A1-A9, B1-B4, C4 (a + c) — **B4 and C4 REVERTED in 0.5.307** (the user: the Mirror and the Monster could practically never be hit; "they were better before"; only A7, the Monster-fight leap through platforms, stays). **Built in 0.5.302:** C1 a, D2, D3, D4 (and the test runner: gamescope hid every harness failure since 2026-11-12; the 14 it hid are fixed). **Built in 0.5.303:** D1 (profiles for 13 bosses). **Built in 0.5.304:** C3 (the Scorpion's three tails). **Built in 0.5.305:** C2 a (the Orrery replaces the Golem). **Everything in § 5 is built**; the next step is the user's next boss-test session. Round 1 (the first seven
bosses, what was built in 0.5.299 / 0.5.300): [boss-balance-2026-12](boss-balance-2026-12.md). Tool:
[boss-balance-test](../testing/boss-balance-test.md).

## 1. The session

`~/.local/share/love/FlappyMonster/bosstest/20261219_113045/`: attempts 36-90 (from the Great Snowball to the
Net-Copter), 47 recordings. `tools/bosstest/analyze.py` wrote `report.md` and `summary.csv`. The raw recordings were
read directly for every point of the user's notes (state traces, hits, inputs, positions).

**Two things to keep in mind when reading the numbers:**

- **The session ran on 0.5.299 code.** The game was started at 11:30:45, ten minutes before 0.5.300 was committed
  (11:40). LÖVE loads the Lua modules once at start; only `version.txt` was read again (the recordings say
  "0.5.300"). The recorded modifiers prove it: Normal `bossHp` 0.9 and Xtra 1.15 (0.5.300 has 1.0 and 1.3). So in this
  session **Extreme and Xtra always have the same health** and Normal is 10 % below the design. No boss of round 1's
  rebalance was in this session, so nothing else is affected. (The `ONEWAY_SNAP` landing fix was not active either.)
- **Easy is always the first contact.** The test plays each boss Easy → Xtra in a row, so the Easy attempt carries the
  learning. Two Easy game overs (Giant Hopper, Groove Crab) and the Groove's Normal game over are mostly that: on
  Hard the same player won both cleanly. Proposal D2 fixes the method for the next session.

Story tiers: W5 Snowy Summits (Great Snowball) · W6 Frozen Coast (Icy Mega Crabby) · W7 Caves (Giant Hopper; secret
Mega Gloomy) · W8 Star Island (Metronome Golem) · W9 the final world (the Mirror; secrets: Groove Crab → Crab Mega
Mashup, the Triple Strike Scorpion; epilogue: the Monster) · Flappy zone 1 (Net-Copter).

### Scaling table (outcome · fight seconds · deaths · damage taken per minute)

| Boss (tier) | Easy | Normal | Hard | Extreme | Xtra |
|---|---|---|---|---|---|
| Great Snowball (W5) | win · 71 · 1 · 3.4 | win · 75 · 1 · 2.4 | win · 84 · 0 · 1.43 | win · 105 · 2 · 6.27 | win · 138 · 3 · 6.98 |
| Icy Mega Crabby (W6) | win · 86 · 0 · 1.4 | win · 97 · 1 · 1.86 | win · 87 · 2 · 4.14 | win · 130 · 2 · 4.63 | win · 121 · 2 · 4.97 |
| Giant Hopper (W7) | **lost** · 102 · 3 · 7.06 | win · 62 · 1 · 4.86 | win · **31** · 0 · 3.82 | win · **28** · 0 · 2.17 | win · **32** · 0 · 1.91 |
| Mega Gloomy (W7 secret) | win · 80 · 0 · 1.5 | win · 107 · 2 · 3.36 | win · 90 · 2 · 3.98 | win · 109 · 3 · 6.59 | win · 84 · 2 · 5.75 |
| Metronome Golem (W8) | **skipped** · 89 · 3 · 8.13 | — | — | — | — |
| Mirror (W9 final) | win · 38 · 0 · **0.0** | win · 44 · 0 · **0.0** | win · 86 · 1 · 3.51 | win · 65 · 0 · 0.92 | win · 69 · 4 · 12.19 |
| Groove Crab (secret) | **lost** · 144 · 3 · 5.01 | **lost** · 135 · 3 · 4.0 | win · 156 · 2 · 3.08 | win · 212 · 3 · 3.97 | win · **311** · 2 · 2.7 |
| Crab Mega Mashup (event) | **skipped** · 13 · 0 · 0.0 (§ 2.1) | — | — | — | — |
| Triple Strike Scorpion (W9 secret) | win · 106 · 0 · 1.14 | win · 152 · 1 · 1.97 | skipped · 91 · 1 · 1.98 | win · 128 · 1 · 2.35 | win · 95 · 1 · 3.17 |
| The Monster (epilogue) | win · 38 · 0 · **0.0** | win · 36 · 1 · 4.93 | win · **27** · 0 · 4.39 | win · 44 · 0 · 4.13 | win · 50 · 2 · 9.62 |
| Net-Copter (Flappy 1) | win · 21 · 0 · 8.68 | win · 34 · 0 · 3.53 | win · 55 · 2 · 7.62 | win · 53 · 2 · 10.14 | win · 92 · 4 · **12.41** |

Against round 1's ruler (on Xtra, damage per minute rising with the world: W4 about 6-7, later worlds above): the
Snowball fits (7.0). The Icy Mega Crabby (5.0), Groove (2.7), Scorpion (3.2) and above all the Giant Hopper (1.9, 0
deaths in 32 s) are far BELOW it. The Net-Copter, a first-zone Flappy boss, is the HARDEST of the whole session per
minute on Hard, Extreme and Xtra. Easy is below 1.5/min for the Icy Crabby, Gloomy, Scorpion and Mirror/Monster
(0.0): the "sleepy" Easy of the user's note 10.

## 2. Bugs found (cause verified)

### 2.1 Crab Mega Mashup: the crabs never start (note 6)

The recording: the event intro, then Tantrum's arena. The crab did its entrance (`fall_in → land_in → roar_in`), and at
the end of its roar went to `ready` at 10.74 s. In that same step the music's intro piece ended and the director
started the fight (zone 1 → `fight`). The crab's own update, still in `roar_in`, then overwrote `fight` with `ready`. The director
calls `startFight` only once, at the start of the music piece, so the crab stayed in `ready` (`active` false: no
attacks, no contact, cannot be hit) until the user skipped. **Why only on Easy:** `bossPace` 0.8 stretches the crab's
entrance by 25 %, so it ends after the music's cut. On Normal it ends before it (the harness passes).
**Reproduced** with the current code: `run.sh mashup_rules GAME=1 DIFF=easy` → `seam✗ … no llegó a la salida`.

### 2.2 Great Snowball: stuck hopping when it dies (note 1A)

Easy recording: it died frozen in the LEFT pool (x 5098). Its escape goes left (`fleeSide`: the nearer edge). In the
water its escape is a fixed hop of `FLEE_HOP` 3.2 tiles, and the pool's left wall is 4 tiles high. It hopped against
it every 0.9 s until the level ended (x stuck at 5031 from 76.2 s to the end). It escaped every other time because it
died in the right pool, whose way out was clear. The anticipating jump (`Boss.jumpAhead`, up to 7 tiles) is skipped
while it is in the water.

### 2.3 Great Snowball: the Freezer does not freeze it in the last phase (note 1B)

A Freezer stream on a DRY ball dazes it ('dizzy') **and makes it frost-proof for 7 s** (`frostProof`). In phase 3 the
Activador often fires while the ball rolls or leaps under the Freezer. The ball is dazed dry, falls into the pool
("cae noqueada al agua") and the next stream does nothing for 7 s. Recorded: Easy 45.66 s stream on the rolling ball →
dazed → 49.57 soaked → 49.82 stream → **no freeze**; Normal 51.74 → 55.45 → 57.97 **no freeze**; Easy 54.27 a stream
in mid-leap → dazed in the air. The blue tint that marks frost-proof does not read as "it cannot be frozen now".

### 2.4 Triple Strike Scorpion: floating cracks (note 7C)

The crack sprite (`giantscorpion/crack.png`, 24×8, drawn ×4) is drawn with its BOTTOM edge on the surface (origin
0.5, 1). All 32 px of it sit above the floor, so the crack floats. The marks are on the right surface.

### 2.5 Triple Strike Scorpion: it walks away through everything when it dies (note 7D)

`dying_flee` is a pure function of time: `x = fleeX0 + dir · FLEE_V · t`. No gravity, no floor, no walls. It walks off
ledges into the air and through blocks. The Mega Crabbies (`MegacrabbyDeath.lua`) struggle, get up dazed and flee with
real physics (walking, jumping walls ahead).

### 2.6 Giant Hopper: landing on it hurts (note 2)

`GH:touch` spares a player "on top" only if the feet are within 14 px below its top **now**. A ground pound falls at
1500 px/s (25 px per step), so the feet pass the 14 px band within one step and the touch counts as a side hit.
Recorded on Easy: hits at 16.19, 53.54 and 57.95 s with the player above the boss at vy 1500, and two more right
after a bounce off its head (28.24 → 28.55, 60.03 → 60.04; the second one killed). Every Hopper in the game can be
stomped; this one punishes landing on it, and it does not look like a hit.

### 2.7 The Monster: your ↑+SPECIAL leap does not pass through platforms (note 8C)

The Mirror's leap sets `passAbove` on its body (since 3.102.0: one-way platforms above the mark are passed while
falling). That is the reason the leap exists. The player's version (`PlayerMirror`) leaps with the Mirror's numbers but never sets
`passAbove`, so the first platform under the arc stops it. Same move, two implementations: only the boss's got the
rule.

### 2.8 Mega Gloomy: the level's Gloomies come to the arena (note 3)

Boss sounds are noise of radius `Noise.R.boss` 22 tiles (and the fight makes many). The level's Gloomies hunt by ear,
hear the fight through the closed boss walls, walk to the arena and stay against its walls playing their detect /
attack sounds. Nothing in `Noise` knows about boss zones.

### 2.9 Projectiles die with their owner (note 9)

The "monstruito" is the player: its special attack (`PlayerAdventure.bursts`) is a list inside the player, stepped in
`updateBursts`. When the player dies the list stops being stepped (the burst freezes, then vanishes). The same
pattern (a projectile list inside its owner) is in `DataEnemy` (data enemies' shots) and the `mortar`. Reserve-minion
projectiles (the Net-Copter's `netshot`, `glowbomb`) are entities of their own and are not affected.

## 3. Boss by boss

- **Great Snowball (W5).** Well scaled: 71 → 138 s, 3.4 → 7.0/min, Hard the only odd cell (1.4/min, 0 deaths). Phase 3
  suffers from § 2.3: the freeze, its only opening, is unreliable.
- **Icy Mega Crabby (W6).** All damage is its claw (Xtra: 9 of 10 hits). Fine on Easy-Hard. On Extreme / Xtra it sits under the
  world-5 boss (5.0 vs 7.0/min). Not in the user's notes: no change proposed beyond D1.
- **Giant Hopper (W7).** The worst scaling of the session: Easy lost, Xtra won in 32 s with 0 deaths and 1 hit taken.
  The fight is a loop the recordings show every 4 s from Hard up: it hops next to you → you ground-pound the
  FLOOR beside it (a loud noise within 7 tiles) → `scared` 2 s → double jump + pound on it → `hurt` → repeat. 6 hits ×
  2 = 12 HP in under 30 s. The light / sight / flare design (its identity) plays no part: the scare is free, and a
  pound is both the weapon and the key. Plus § 2.6.
- **Mega Gloomy (W7 secret).** Scales correctly (1.5 → 6.6/min). The user did not like it ("better than the Hopper"):
  no specifics. § 2.8 makes it noisy.
- **Metronome Golem (W8).** Abandoned after 89 s on Easy: 3 deaths (2 by the arena's spikes, 1 slam), **639 hits
  blocked by invulnerability** (the player stood in danger for a long time), 2 hits landed on it in 89 s. The user
  wants it replaced (§ 5, C2).
- **Mirror (W9 final boss).** Easy / Normal: **0 damage taken**, 38-44 s. The loop (Easy, 6 of its 7 hits): it
  leaps at you, you jump, its dive lands UNDER you, it re-perches on the spot where it landed (`perch`, 0.75 s) and you
  ground-pound it there → KO 1.4 s → it perches again on the same spot → … Xtra still has it (5 of 11 hits in `leap`
  / `perch`), but Xtra also kills (4 deaths, its pound). Its arena attacks are the best of the fight; the perch after
  a dive hands them back as free hits.
- **Groove Crab (secret).** Long: 135-311 s, 3-7 openings per fight (one every ~45 s on Xtra). Damage per minute goes
  DOWN with difficulty (5.0 → 2.7): more health, the same pressure. The Easy / Normal game overs are the learning bias.
- **Crab Mega Mashup.** § 2.1: never played.
- **Triple Strike Scorpion (W9 secret).** Too passive: it `rest`s 25-30 % of every fight; only its tail spikes ever
  hurt (2-5 hits a fight, 1.1-3.2/min). Every tail looks the same, so a coil (the tell) does not read; strikes cluster on
  the same spot. §§ 2.4, 2.5.
- **The Monster (epilogue).** The shortest fights in the session (27-50 s). Its invulnerability after a hit is **1 s**
  (the Mirror's KO gives 3 s): on Hard, 6 hits came 1.0-1.3 s apart. It deals 1-4 hits a fight. Its hits taken came
  mostly in `perch` (the same loop as the Mirror). § 2.7.
- **Net-Copter (Flappy zone 1).** Too hard for a first boss from Hard up: 7.6-12.4/min, the top of the session.
  Its nets (`netshot`, 3-7 hits a fight) and the pillars / falls of the arena do it. Easy's 8.7/min is the
  learning bias of a 21 s fight.

## 4. The general notes (10, 11, 12)

### 4.1 Difficulty per boss, not a global speed (note 10)

What the difficulty changes today on every boss: `bossPace` (Easy 0.8, Normal 0.85, Hard 1, Extreme / Xtra 1.2 — the
whole ground behaviour faster or slower), `bossHp`, hazard damage, player health / invulnerability, food and lives,
and on Xtra the fury. Only some bosses add their own per-difficulty tables (the Beetle's `FLIP_T` / `CAMP_DOWN`, the
Queen's extra mouth, the Crabby's claw, the Hopper's moths…). The data shows the three cases the user describes:

- **slowing a boss down makes it sleepy, not accessible** (Easy at 0-1.5/min on five bosses);
- **speeding one up breaks some fights** (Net-Copter, Pufferfish in round 1) and does nothing to others (Hopper,
  Scorpion, Groove), because their difficulty is not their speed: it is their openings, their tells, how many things
  they throw.

→ D1.

### 4.2 Solid things squeezed together (note 11)

How a player and a solid body (a box, the Mirror's body, any `solidFull` part) separate today
(`PlayerCollision`, the "bodies" block):

- When they already overlap, the player leaves **by the side where it is LESS inside**, 3 px per step, and checks
  only TILES on that side, not other bodies.
- When something pushes it deeper, the shallow side flips: the player jumps across to the other side (the
  "teleport").
- Between two bodies there is no free side. Each body pushes it towards the other in turn (the jitter / pass-through).
- Boxes already refuse to move INTO a player (0.5.69), but bosses' bodies, the Mirror's body, carried objects and
  thrown objects do not ask.
- Nothing defines what happens when there is no room: no crush rule (only the auto-scroll has one).

→ D3.

### 4.3 Momentum when a support moves or disappears (note 12)

How riding works today:

- A player standing on a moving body (box, scale pan, cable car, metronome platform, sled) moves with it **by
  position**: `rideBody` adds the body's `stepDx / stepDy` each step.
- The player's own `vx / vy` never include the support's speed. So the moment it stops standing on it (it jumps,
  walks off, or the support breaks or disappears), the support's motion is gone: it stops dead in the air.
- Only the conveyor belt passes its speed on (0.5.254), and only to OBJECTS; "players keep their own movement".
- Entities ride by the same position rule (the Box's `carry = under.stepDx`), with the same loss.

Example from the note: standing on a box flying through the air when it breaks, the player keeps only its own
(usually zero) speed and falls straight down.

→ D4.

## 5. Proposals

**A. Bugs (no design choice needed; build them first).**

1. **Mashup (§ 2.1):** the director starts a crab's fight as soon as its entrance ends if its music turn has already
   begun. Entrances (every boss's intro states) run at real time on every difficulty: pace only changes the fight.
   Test: `mashup_rules GAME=1 DIFF=easy` (fails today) + a case in the battery.
2. **Snowball escape (§ 2.2), in the Boss base:** a fleeing boss that is blocked or in water jumps as high as the
   wall ahead needs (`jumpAhead`'s height, up to `FLEE_JUMP_MAX`). If it still has not moved for 1 s, it flees the
   other way. Every fleeing boss gets it.
3. **Snowball freeze (§ 2.3):** a Freezer on a dry ball still dazes it but no longer makes it frost-proof; only a
   real freeze (after it thaws) does. A dazed ball that falls into water can be frozen.
4. **Scorpion cracks (§ 2.4):** drawn into the surface (the sprite's top at the surface).
5. **Scorpion death (§ 2.5):** the Mega Crabby's: tails limp, it struggles, gets up dazed, flees on the ground with
   real physics (gravity, `jumpAhead` over walls).
6. **Giant Hopper stomp (§ 2.6):** "on top" judged with where the feet WERE (the previous step), as the player's own
   landing does. Landing on it never hurts: it is a bounce, as on every Hopper.
7. **The Monster's leap (§ 2.7):** your ↑+SPECIAL leap sets `passAbove` like the Mirror's. The mark goes on the
   floor under the opponent, through platforms.
8. **Noise and boss zones (§ 2.8), in `Noise`:** while a boss zone is closed (fighting), noise made inside it is heard
   only inside it, and noise from outside does not get in.
9. **Projectiles outlive their owner (§ 2.9), in the base:** when a player or a non-boss entity dies, its live
   projectiles are handed to the level, which keeps stepping them until they finish (hit, range, wall). Bosses keep
   today's rule: their shots vanish with them (the user's exception).

**B. Numbers (from this data).**

1. **Net-Copter down from Hard:** fewer nets per volley and a longer net tell on Hard / Extreme / Xtra; target ≈ 6/min
   on Xtra (it is the first Flappy boss).
2. **Groove Crab on Extreme / Xtra:** openings more often (its decks every ~30 s instead of ~45 s) so Xtra stays under
   ~180 s; Easy / Normal unchanged until measured without the learning bias.
3. **Triple Strike Scorpion:** rests halved (25-30 % of the fight → ~12 %), more attacks; goes with C3.
4. **The Monster:** invulnerability after a hit 1 s → 3 s, like the Mirror; it hunts from the platforms more often
   (`huntEvery` 2 → 1.5 s) and its punish chains one more attack from Hard.

**C. Redesigns (the user chooses).**

1. **Giant Hopper: the scare must be earned.** Keep its identity (light = bait, noise = weapon):
   - a. *It gets used to your ground pounds:* the same counter as the Beetle's camping. The first pound near it scares
     it, then each scare by a pound raises the counter and pounds stop working for a while. The reliable scares come
     from the ARENA: hanging stalactites / bells the player knocks down near it, and its moths killed near it (already
     loud).
   - b. *The opening is light, not noise:* noise only interrupts its crouch. The opening is dazzling it. You lure it
     (it hunts your flashlight) into a light crystal or under a lantern you drop, and it is blinded and hittable.
   - Both: stomping it unscared is a safe bounce (A6). Health and pace by difficulty measured again after.
   - **Recommended: a** (keeps the fight, removes the loop).
2. **Metronome Golem: a different W8 boss.** Keep the beat clock, the slam on the switch beat and the notes from a
   perch. Drop the pendulum chase. Three concepts:
   - a. *The Orrery (El Planetario):* a giant star clockwork in the centre of the arena. Planets orbit it on the
     beat and are both platforms and hazards (ride one up, dodge the next). Each phrase a ring of planets changes
     orbit. On beat 1 of every second phrase its core opens at the top: reach it by riding a planet and stomp it. It
     uses the arena's height (the user's earlier request).
   - b. *The Conductor (El Director):* a floating figure with a baton that conducts the level's own rhythm objects.
     Each phrase it calls one section: Beep blocks swap, clap spikes on the backbeat, falling notes, star springs. Its
     opening is the cadence at the end of each section, when it bows on the floor.
   - c. *The Pulsar Twins:* two stars, one on the beat and one off it, swapping places with the Beep blocks. Only the
     one on the current half of the bar can be hit. A fight about reading the beat.
   - **Recommended: a.**
3. **Triple Strike Scorpion: the three tails** (needs art; previews before building):
   - each tail its own colour and role: amber = sting (the marks), red = sweep along the floor (jump it), violet =
     grab (pulls a box or the player);
   - the coil glows in that colour with its own rattle;
   - new combined attacks: *fence* (two tails pin the sides, the third strikes the middle), *cage* (the three arch over
     you with one gap), strikes from the wall while it climbs;
   - never the same spot twice in a row;
   - rigid chitin segments (stretch ≤ ×1.1, plates with joints, a bigger stinger) instead of the jelly chain;
   - its leap landing on a player crushes (1; 2 from Hard), as other bosses' landings do (note 7A).
4. **Mirror and Monster: no free hits.** The loop is "it re-perches where its dive landed, under you". Pick one or more:
   - a. after a dive it perches on ANOTHER platform (it warps, as in its glass escape), never where it landed;
   - b. a guard: with a player above it during `perch` or the first instant of copying, it shatters away and
     counter-attacks (chance by difficulty: Easy 30 % → Xtra 90 %);
   - c. only real openings knock it out: its `recover` after its own missed attack and after the glass hurts it; a
     pound in `perch` / `fight` only bounces.
   - Easy: the full move set (its attack chains are the fight) with longer tells, instead of fewer attacks; target
     ~2/min on Easy.
   - The same rules for the Monster.
   - **Recommended: a + c.**

**D. The system (the user's notes 10-12; the test).**

1. **Difficulty profiles per boss (§ 4.1):**
   - every boss declares what each difficulty changes, as data (`DIFF` table, knobs read through one base function):
     tells (warning times), openings (how long it stays hittable), pressure (waits, how many things per attack),
     extras (patterns that exist only from Hard / Xtra) and health;
   - `bossPace` goes to 1 on every difficulty once a boss has its profile: Easy = longer tells, longer openings, less
     damage, never slower; Xtra = more patterns and combos, not just speed;
   - boss by boss, starting with the ones this data measured.
2. **The next session:** BossTest plays each boss's difficulties in a shuffled order (or Normal first), so Easy stops
   carrying the learning. The analyzer marks the openings of every boss (today `hits_in_openings` is 0 for most:
   they do not report being open).
3. **Squeezed solids (§ 4.2), one rule for everything solid:**
   - nothing solid moves INTO a player or another solid: bosses' bodies, the Mirror's body, carried and thrown
     objects ask like the box does;
   - separation keeps the side the contact came from and checks bodies as well as tiles;
   - with no room on either side something gives: the player takes 1 (crush) and pops up to the nearest free spot, a
     box breaks, an enemy dies;
   - harness cases: box-box-player, player between the Mirror and a wall, a box falling on a player between boxes,
     two boxes pushed into each other.
4. **Momentum is kept (§ 4.3), one rule for every support:**
   - each moving support exposes its velocity (from `stepDx / stepDy`);
   - whoever stops standing on it (jumps, walks off, the support breaks or disappears) keeps that velocity: objects
     and enemies in their `vx / vy`, the player as carried momentum (like a launch: air control can change it, it
     fades the same way);
   - a jump from a rising support goes higher;
   - the same in single player, on the server and in the online prediction (`stepDx` already travels);
   - audit with one test each: a flying box that breaks under the player, jumping off the cable car, off a box on a
     conveyor, off the sled, off a scale pan, a box on a box that stops.

## 6. What cannot be judged without a person

Whether the Hopper's fight is fun once the loop is gone; the replacement W8 boss's concept and art; the Scorpion's
tail colours and shape (previews first); how Mirror / Monster feel with the new guard; Easy's feel with profiles
instead of slow motion; the momentum rule's feel on moving platforms (it changes how every jump off a moving thing
feels).
