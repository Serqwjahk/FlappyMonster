# Boss balance, round 1 (2026-12-19): what the first boss-test session shows

**Status:** proposals 1-7 of § 4 BUILT in 0.5.300 (the user, 2026-12-19: «hacé todas las propuestas menos la del director de vidas»; § 4.8 not built). The analysis of the user's first `love . --bosstest` session, the user's written notes about that
session, what was fixed straight away (0.5.299) and the **rebalance proposals for the user to choose**. No proposal in
§ 4 is built. Tool: [boss-balance-test](../testing/boss-balance-test.md).

## 1. The session

`~/.local/share/love/FlappyMonster/bosstest/20261219_094612/`: 36 of 90 attempts, from King Gummy Easy to the Great
Snowball Easy. That attempt crashed in its last phase (the Freezer, § 2.1). So 7 bosses × 5 difficulties were played
plus the start of the eighth. Every attempt was won except the Giant Rhino Beetle on Hard and Extreme (game over).
`tools/bosstest/analyze.py` wrote `report.md` and `summary.csv`. On top of those, the raw recordings were read
directly for the Beetle (pounds on the pans, leap landings, camping counter), Typhoon (where the player and the boss
were) and the Evil Ship (what killed the player).

Story tiers of the bosses played: W1 King Gummy · W2 Giant Pufferfish (boss) and Mega Crabby (secret) · W3 Giant Rhino
Beetle (boss) and Carnivore Queen (secret) · W4 Evil Ship (boss) and Typhoon (secret).

### Scaling table (outcome · fight seconds · deaths · damage taken per minute)

| Boss (tier) | Easy | Normal | Hard | Extreme | Xtra |
|---|---|---|---|---|---|
| King Gummy (W1) | win · 58 · 0 · 0.0 | win · 52 · 0 · 2.3 | win · 53 · 0 · 1.1 | win · 57 · 0 · 3.2 | win · 64 · 1 · 3.8 |
| Giant Pufferfish (W2) | win · 63 · 1 · 4.7 | win · 60 · 1 · 3.0 | win · 62 · 0 · 1.9 | win · 60 · 1 · 6.0 | win · 62 · 3 · **10.7** |
| Mega Crabby (W2 secret) | win · 128 · 0 · 0.5 | win · 133 · 0 · 0.0 | win · 114 · 0 · 0.5 | win · 112 · 1 · 2.1 | win · 133 · 1 · 3.6 |
| Giant Rhino Beetle (W3) | win · 173 · 1 · 2.4 | win · 127 · 1 · 1.9 | **lost** · 141 · 3 · 3.8 | **lost** · 284 · 4 · 4.4 | win · **380** · 4 · 5.5 |
| Carnivore Queen (W3 secret) | win · 34 · 0 · 1.7 | win · 34 · 0 · 1.7 | win · 35 · 0 · 0.0 | win · 114 · 0 · 1.1 | win · 122 · 0 · **0.5** |
| Evil Ship (W4) | win · 55 · 0 · 1.1 | win · 61 · 0 · 1.0 | win · 61 · 2 · 5.9 | win · 74 · 3 · 7.3 | win · 100 · 5 · 9.0 |
| Typhoon (W4 secret) | win · 88 · 0 · 1.4 | win · 64 · 1 · 3.8 | win · 74 · 0 · 0.8 | win · 80 · 0 · 3.0 | win · 194 · 4 · 6.2 |

Boss health per difficulty, as recorded (`bossHp` × the base, rounded):

| Boss | base | Easy | Normal | Hard | Extreme | Xtra |
|---|---|---|---|---|---|---|
| King Gummy | 14 | 11 | 13 | 14 | 16 | 16 |
| Giant Pufferfish | 6 | 5 | 5 | 6 | 7 | 7 |
| Mega Crabby | 10 | 8 | 9 | 10 | 12 | 12 |
| Giant Rhino Beetle | 10 | 8 | 9 | 10 | 12 | 12 |
| Carnivore Queen | 8 | 6 | 7 | 8 | 9 | 9 |
| Evil Ship | 10 | 8 | 9 | 10 | 12 | 12 |
| Typhoon | 6 | 5 | 5 | 6 | 7 | 7 |

Extreme and Xtra use the same `bossHp` (1.15), so their health is always equal. Bosses with a small base health also
come out equal on Easy and Normal (the user noticed it on Typhoon: § 4.6).

## 2. The user's notes and what was done (0.5.299)

### 2.1 Crash: the Freezer during the Great Snowball fight (fixed)

`cryo.lua:382: attempt to perform arithmetic on field 'appearAt' (a function value)`. The Freezer kept the clock of its
drop from the ceiling in a field named `appearAt`. Since `Entity:appearAt` became a method (the reserve system), a nil
field reads the method from the class: the first frame of any Freezer with a `phase` > 0 crashed. It was not specific
to Easy: any fight that reaches the Freezers crashed. The field is now `descendAt`.

The recorder also had a fault: the level's `exit` ran after the attempt had been closed and wrote a 1-line `.jsonl`
next to each `.jsonl.gz`. Now nothing is written after `finish`. The analyzer also reads a `.jsonl` without its `.gz`
as an attempt that did not finish (`crash`).

### 2.2 Easy slowed the whole world down (fixed)

`Difficulty.dt` scales the whole time step of every enemy, trap and boss (`bossPace` 0.7 on Easy). Jumps and falls
were scaled too: on Easy everything flew in slow motion. Now:

- **Physics is the same on every difficulty.** An entity in the air under gravity (not on the ground, not a flyer,
  with `vy`) runs at real time. Pace only stretches what it decides on the ground: walking, warnings, waits, attacks.
  This also applies to Extreme / Xtra: a boss's leap no longer flies 1.2× faster there.
- **Easy is less slow:** `bossPace` 0.7 → 0.8, `enemyPace` / `trapPace` 0.8 → 0.9. Normal stays 0.85 for bosses.

### 2.3 Giant Rhino Beetle (fixed: two bugs; numbers proposed in § 4.3)

Raw data of the five attempts:

- **It passed through the pans.** Of 65 leaps aimed at a pan, 21 ended on the floor UNDER the pan (the target was the
  lowered pan, 1 tile above the floor). The others landed on it or pushed it down with their own slam. Cause: the leap fixed `passY`
  (the height it lands at) to the pan's height when it chose the target. If the pan rose before it landed (the player
  stepped off, so the weight changed), everything above that old height was "passed through", the pan included.
  → **The leap now follows the pan it aims at** (`markPan`: its current top every step), and a boss falling onto a
  MOVING body has a 12 px margin (a rising pan could pass the boss's feet within one step).
- **"It takes forever to jump to the scale"**, and with it **"the game does not notice I am on the pan"**. The
  camping counter (`camp`, 0.5.94: the beetle learns not to fall for the bait) went up by +10 for each launch and
  there was no cap. In Easy it reached 16-21 after the first two launches and stayed there; at −0.3/s it needed 30-40
  s off the pans to forget. Meanwhile, standing on a pan made it jump onto YOUR pan (or throw chunks) instead of the
  other one. Then, by the bug above, it fell through to the floor. The pound on the other pan had nothing to launch:
  the user saw it as "the pound does not register". (In the pounds checked, a launch failed only when the beetle was
  not on the other pan's plank: on the floor under it, in the air or getting up.)
  → **The counter is capped at one launch's worth (10)** and is forgotten faster on easier difficulties:
  `CAMP_DOWN` Easy 1.0 · Normal 0.6 · Hard 0.4 · Extreme/Xtra 0.3 per second. After a launch it falls for the bait
  again after about 4 s off the pans on Easy and about 13 s on Extreme/Xtra.
- The recorder now saves the scale's tilt `d` with each mechanism sample (pans can be measured next time).

### 2.4 Evil Monster: the ship's roof and the void (built)

- **Roof spikes:** after its intro, the ship shows spikes on its roof (the same spike sprite as underneath, pointing
  up, on the dome). It retracts them only when it is stuck after a dive and at the start of the rise, which is when
  it can be stomped. Touching them is a hazard like floor spikes: Easy/Normal −1, Hard/Extreme −2, Xtra death.
  Their state travels in the netPack (field 7).
- **The void** (new generic object `void`, "Vacío"): an area drawn in the editor like the gravity zone. A player who
  enters it dies at once, on every difficulty, through invulnerability, shield and helmet: falling off the map.
  The fortress arena has one under its breakable floor (cols 94-111, rows 14-15). The data showed why: in Easy the
  player sat in the spikes under a broken block for **459 blocked hits** and could climb back up. Any level can use
  it to stop players leaving the map. Recommendation: yes, use it wherever a fall should be final.

### 2.5 Bombs (fixed)

- **A lit bomb can be picked up**; in the hands its fuse keeps burning (throw it in time, or it explodes on you).
- **A carried bomb hit by an explosion now really lights.** Before, it only changed its sprite: the carried entity
  skips its own step, so the fuse never ran, and putting it down restored its 'rest' state. Now it burns in the hands
  with its full fuse, so it can still be thrown; one that was already burning gets its fuse shortened, as on the
  ground. Online: whether the carried bomb is lit travels in its netPack.

### 2.6 Wind shelter in every level (built), Typhoon (proposals in § 4.6)

Only Typhoon checked for shelter; the Gust (27 levels) and the Blizzard ignored walls. Shelter is now a rule of the
air system (`systems/Push`): any wind source with `windShelter` (Gust, Blizzard; Typhoon uses the same function) does
not reach a point with a block or a solid body (box, pan, a boss) within 3 tiles upwind. The geyser jet, the
avalanche, the bubbles and the whirlpool are not wind and are not blocked. **Still to do:** teaching it (§ 4.6 C).

## 3. What the data says, boss by boss

- **King Gummy (W1).** Fine as a first boss: about 55 s on every difficulty, at most 1 death on Xtra. Damage taken
  per minute does not rise from Normal to Hard (2.3 → 1.1): Hard adds little.
- **Giant Pufferfish (W2).** The hardest boss of the seven per minute on Easy (4.7) and on Xtra (10.7, 3 deaths), harder
  than both W4 bosses. Its spikes (13 hits) and projectiles (14 hits) do all the damage. Its health is small (5-7) and
  the fight is always ~60 s: the danger comes from density, not length. **Tier inversion: a W2 boss must not hurt
  more than W3/W4.**
- **Mega Crabby (W2 secret).** Too safe and slow: 0-0.5 damage/min from Easy to Hard, ~120 s fights, ~65 s of attacks
  but only 3-4 s of openings a fight. It is a "wait for the window" boss with little pressure. Only its claw ever hurt.
- **Giant Rhino Beetle (W3).** The outlier: the only game overs, and 380 s on Xtra (6 openings in 6 minutes). Most of
  it was the two bugs above (the pan launch is its ONLY opening). Its hits on the player come from the body (charge,
  leaps onto you: 33) and the thrown chunks (34). Re-measure after the fixes before touching its numbers (§ 4.3).
- **Carnivore Queen (W3 secret).** Far too easy: 34 s and 0-1 hits from Easy to Hard; 0.5 damage/min on Xtra; never a
  death. The weakest boss of the seven, and a secret boss is meant to be harder than its world's boss.
- **Evil Ship (W4).** Easy/Normal trivial (1 hit). From Hard up, every death (2/3/3, plus 2 from the floor spikes on
  Xtra) is its DIVE: the dive kills on contact on every difficulty, while every other hit in the game takes 1. A
  sharp, binary wall: Hard 5.9/min against Normal 1.0.
- **Typhoon (W4 secret).** Easy-Extreme fine but flat (0.8-3.8/min, ~75 s); Xtra 194 s with 4 deaths, half of them
  from its own bombs' explosions and the floor spikes. The players stayed in the left 40 % of the arena: Typhoon hovers
  in the middle third keeping 5.5 tiles from you, so the right half never matters (the user's note C).
- **Food/lives director.** Food arrives as designed (Beetle Xtra: 22 drops, 22 heals in 380 s). Lives never came: on
  Extreme there are none by design, and on Xtra the player never dropped to 1 life, the only time it gives one. That
  is the deferred director rework ([bossdrops-rework-pending] in the user's notes): to be decided with § 4.8.

## 4. Proposals (the user chose 1-7, built in 0.5.300; 8 not wanted)

**What was built** (details in each boss page): 1 the Evil Ship's dive is a hazard · 2 Pufferfish on Extreme/Xtra: one
spine ring fewer, +0.15 s warnings · 3 Beetle `FLIP_T` +0.5 s on Hard+, one chunk when angry · 4 Mega Crabby: waits
×0.75, front claws hurt on Hard+ · 5 Queen: health 12, waits ×0.8, one more Lanza from Hard · 6 Typhoon: wind-carried
hail, crosses the arena every 2-3 attacks, first blow from the sheltered side, the middle gap is a void pit, health 9,
a sign before the first Gust of the story · 7 `bossHp` Normal 1.0, Xtra 1.3.

**Correction to § 2.3** (the user): "the game doesn't see me on the pan" was NOT the camping counter. Climbing from the
wall ledge onto the RAISED pan, the top of the jump left the feet 3.6 px inside the plank (the recording: feet at
451.6, plank at 448); it looked like standing on it, and the ground pound fell through to the floor. Every one-way
surface now takes feet up to 10 px below its face when falling (`PlayerCollision` `ONEWAY_SNAP`, 0.5.300).


The target, from the user's brief: hard but never unfair, and coherent by tier and difficulty. As a ruler: on Xtra,
damage taken per minute should rise with the world, ~3-4 (W1) → 4-5 (W2) → 5-6 (W3) → 6-7 (W4) → …, with each world's
secret boss slightly above its world's boss; on Easy, no boss above ~2/min.

1. **One-hit deaths only on Xtra.** The Evil Ship's dive becomes a hazard (−1 Easy/Normal, −2 Hard/Extreme, death
   on Xtra), like spikes. It stays the most dangerous thing in its fight, but Hard stops being a binary wall.
2. **Giant Pufferfish down on Extreme/Xtra:** fewer projectiles per volley and a slightly longer spike warning on those
   two (≈ −30 % damage/min, to ~4.5 on Xtra), so W2 ≤ W3.
3. **Giant Rhino Beetle: measure first.** The two fixes should give back the openings. If it is still over ~200 s on
   Xtra: `FLIP_T` +0.5 s on Hard and up, and one thrown chunk fewer when angry.
4. **Mega Crabby more pressure:** shorter waits between attacks (−25 %) and its claw sweep reaching one tile further
   on Hard and up, so the 2 minutes are spent dodging and not waiting.
5. **Carnivore Queen up to a W3 secret:** health 8 → 12, a faster spit/bite cycle (−20 % waits) and from Hard a second
   mouth hunting at a time; target 70-90 s on Normal.
6. **Typhoon** (the user's notes A-C):
   - A. *Physical wind hazards:* a. the wind carries debris (roof tiles and the boxes it lifts fly across as 1-damage
     projectiles you can shelter from); b. phase 2: a gust strong enough to push you off the roof, with a **void**
     below the roof edges or a gap in the middle; c. lit bombs pushed by the wind become a threat to plan around.
   - B. *Health:* base 6 → 9, so the steps show (7 / 8 / 9 / 10 / 11 with § 4.7).
   - C. *The whole arena:* every 2-3 attacks it crosses to the FAR side of the arena (away from you) and the next
     blow comes from there, so the shelters on both sides matter. Teaching shelter: the first blow of the fight always
     comes while you stand next to a chimney, and a hint sign in the first level with Gusts.
7. **Extreme ≠ Xtra in health:** Xtra `bossHp` 1.15 → 1.3 (today they are always equal), and Normal 0.9 → 1.0 so
   Normal is "the boss as designed". Easy stays 0.75.
8. **Director:** on Xtra give a life when a player has died twice in the same fight (not only at 1 life left); on
   Extreme, food only, as today. (To be decided with the deferred rework.)

**Next session:** after the user's choice and those changes, play `love . --bosstest lago_helado` (the rest of the
list, from the Great Snowball on), then replay the Beetle and Typhoon to measure §§ 2.3 / 4.6.

## 5. What cannot be judged without a person

How the roof spikes look on the dome and whether they read as "do not stand here"; whether Easy now feels lively
rather than sleepy; whether the new shelter rule changes the feel of the 27 Gust levels and the Blizzard towers; how
it feels to carry a burning bomb.
