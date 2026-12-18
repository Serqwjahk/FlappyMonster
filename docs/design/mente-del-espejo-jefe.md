# The last fight with the Mirror, inside its mind (proposal, 2026-12-17)

**Status:** «You are the Mirror» BUILT (0.5.281, not played by a person): [bosses/mirror_hero](../bosses/mirror_hero.md). Before it, option A (0.5.278, "The Reflection", `mirror_mind`) was built and retired after the user's playtest. The user chose A, right after the level, with the mirror ending broken. The user wants "one last level, one last fight with the Mirror, but different,
completely different", in the theme of [the Mirror's mind](mente-del-espejo.md). They had no exact idea, so these
are options to pick from or mix.

**What it must NOT repeat** (the current fight, [bosses/mirror](../bosses/mirror.md)):
- the Reflection copying your inputs with a delay;
- portal dives;
- leaps to platforms;
- the 12/8 epic music.

**What it can use from the Mirror's mind:**
- static and screen glitches;
- censored faces (black boxes);
- the oddities (Reflection, Skipping record, Don't look at it);
- memories of the whole journey;
- the record-player static;
- the reversed motif of the call.

All the options are single player and calm-tense, not frantic: the level's mood, not a final-boss climax. They also
leave room for the user's own story idea: the Mirror always wanted to be the monster.

## A. "On the other side" (the floor is a mirror) — recommended

The arena is split in two by a glass floor. The monster is on top and the Mirror below, upside down (its gravity
inverted), and **everything the monster does, the Mirror does mirrored on the other side**: you go right, it goes
right; you jump, it "jumps" down. The two halves are NOT the same: where you have floor, it may have spikes, a pit, a
crusher or a static tear. **You damage it by steering it with your own moves into the dangers of its half**, while
staying safe in yours. Each phase changes the halves (memories of other levels appear on each side). In the last
phase the glass cracks and the halves start to swap.
- Why: it is the most "mirror" of all, and it is a puzzle that is played moving, not attacking.
- It reuses: the Reflection (`mimic`) generalised as a body that copies the player's movement, the gravity zones
  (inverted gravity, built), and static tears for the cracks.
- New: the glass floor (a special one-way tile in both directions?), and an arena built per phase.

## B. "Don't look at it" (a hunt in reverse)

A dark arena full of memories. The Mirror only moves while you have your BACK to it (the oddity, scaled up to a boss);
facing it, it freezes, but you can only face one side at a time and the exits are behind you. **It is beaten with its
own weakness: it cannot bear to see itself.** You push/turn mirror panels so that, frozen, it sees its reflection.
Each look cracks it, and the room gets more static. Phases: more panels, more paths, and in the end it no longer
freezes and you must run while facing it.
- Why: the tension of a horror game without scares, and the story (it wants to be you, not itself).
- It reuses: `watch` (OddMinds), pushable objects (carry-and-push), the darkness and flashlight if wanted.
- New: the panel that reflects, the boss's "sees itself" rule.

## C. "Uncovered" (the fight that is not a fight)

The Mirror sits in the middle of a room of memories and does not attack. Around it, pieces of the whole journey
appear and disappear (inserts like the level's), with the enemies and bosses you met, all with their faces covered.
**Each black box you remove, by touching its owner or ground-pounding it, cracks the Mirror** and shows one true
memory (the faces are the bosses' normal enemies before the shard). Static grows and the world comes apart. The danger
is the memories themselves (they act strangely), not the Mirror.
- Why: completely different and narrative; it closes "El Espejo Roto" by uncovering what it hid.
- It reuses: the black boxes (`MirrorMarks`), OddMinds, the level's pieces (the assembler), scenes with static.
- New: the box that can be removed, and its effect on the boss.

## D. "The broken record" (a time-loop fight)

The arena is ONE memory that repeats every ~20 s, and the Mirror rewinds it, with the crackle of the Skipping
record. Each loop, your **previous run comes back as a grey static ghost** (the Mirror keeping copies of you). To
reach the Mirror you need several of you at once: one ghost holds a button, another stands on a scale, and you go
through. To win, you make your own ghosts surround it. Each hit adds static and shortens the loop.
- Why: the most original; it plays with time, copies and "wanting to be him".
- It reuses: the ghost (`src/story/Ghost.lua`) and the play recorder (`src/core/PlayRecorder.lua`), ON/OFF buttons,
  the Scale, the Skipping record.
- New: ghosts that can press and hold things, and the loop director.
- Risk: the hardest to tune; it is a puzzle.

## Common to all (whichever is chosen)

- The level: it starts like the Mirror's mind (same look, intro with static) and is reached at the END of the mind
  level: its goal leads to the fight. Or it is a separate Free Play level, as the user prefers.
- Music: a version of `mente_espejo` for the fight ("the theme turned over": same melody, more tension, the reversed
  call). Offered as A/B, never installed without the user's yes.
- Victory: the mirror is restored, or ends broken for good (a story decision for the user), with a cut to static and
  then silence.
- Boss rules as always: [how-to-add-a-boss](../bosses/how-to-add-a-boss.md), its page under `docs/bosses/`, the
  harness `boss_sim`.

## Questions for the user

1. Which option (A, B, C, D), or a mix? (The recommendation is A, with C's ending: when the glass breaks, the
   faces are uncovered.)
2. Its own level at the end of the mind level, or separate in Free Play?
3. Does the mirror end restored, or broken for good?

## Rework, first round (rejected: not built on the original fight)

The user: "did you first check how the original Mirror fight works?" It had not been done. R1 is in fact the
original Mirror's own mechanic, the delayed copy, and none of the three is the INVERSE of that fight. They are kept
here only as a record.

### (was) Rework (to choose; the user's playtest of 0.5.279)

The user, playing it from the editor: "algo raro… ni muy divertido ni muy difícil ni intuitivo"; a total rework of
the arena and the main mechanic. Why the built fight fails: you never touch the enemy, you steer a copy you watch
upside down into spots you have to read under the glass, and nothing says when it is open to a hit. The options below
all have a clear loop: **it warns → it attacks → it is open → you hit it**, and you hit it yourself (a stomp or a
ground pound). Each keeps the theme: the Mirror, on the other side, made of you. In all of them: three phases every
third of its life, the shatter death and the uncovered world, the music override and the censor box on its face.

### R1. "The copy" (it walks in your footsteps) — recommended

- **The fight.** The Reflection leaves the glass: a dark, glitching copy of the monster, in the same room as you. It
  replays your moves exactly, 1.2 s late: your path, your jumps, your ground pounds. Touching it hurts.
- **The hit.** You know where it will be, because that is where you were. Turn around, jump over it and ground-pound
  its head.
- **Phases.**
  1. A delay of 1.2 s.
  2. 0.9 s, and every ground pound of the copy throws glass shards along the floor (jump them).
  3. 0.6 s and a second copy, 2 s late. Only the copy you stomp takes damage; the other one flickers.
- **The arena.** One screen. A flat floor and three low platforms: room to turn around. No pits, nothing to read
  under the glass.
- **Why.** It is pure platforming and you get it in two seconds. The danger is your own path, so you write the fight
  yourself.
- **How it is built.** It reuses the existing ghost / recorder idea. The copy is driven by a ring buffer of the
  player's positions (shared sim, travels in snapshots).

### R2. "Through the crack" (the upside-down room)

- **The arena.** Split by a horizontal glass. Under it, gravity is reversed (the existing gravity zones). Cracks in
  the glass let you through.
- **The boss.** A huge face that slides along the glass and attacks the side you are on: its hands rise or fall.
- **The hit.** Its eye opens on the OTHER side. You cross through a crack and ground-pound the eye: on the upside-down
  side, "down" is up.
- **Phases.** The cracks close and open elsewhere, the eye stays open less time, and both hands at once.
- **Why.** It turns the idea of the first build (the floor is a mirror) into something you do yourself.
- **Risk.** Some players find upside-down movement hard to read.

### R3. "The hall of mirrors" (which one is real)

- **The arena.** Four or five mirror frames along the back wall. The Reflection hides in one, and its image shows in
  all of them.
- **The tell.** The real one is a little late, or blinks. Hands reach out of the frames to grab you.
- **The hit.** Ground-pound the base of the real frame to crack it. On a wrong frame, shards fall on you.
- **Phases.** More frames, the frames swap places, and two real ones at once.
- **Why.** It is a mix of reading and reflexes. The tell is "don't look at it" from the level.
- **Risk.** It is slower, and it can feel like guessing if the tell is too subtle.

## Rework, second round: the original fight, from the other side (to choose)

**The user's idea (2026-12-17):** this battle is the "inverse" of the original. To the Mirror it is doing the right
thing, and YOU are the villain: you crashed into it and broke it, and you keep its shards.

**The original fight** ([mirror](../bosses/mirror.md), `ruta_del_espejo`, arena `arenas/jefe_espejo.json`):
- The Mirror copies you: a real player body that replays your inputs with a delay.
- Its attacks, every few seconds of copying: it shatters, appears in a floating mirror above you that follows you,
  locks and dives (a floor mark, the platforms shelter you); or it appears on a platform and leaps to ground-pound
  where you stand.
- Afterwards it is dazed ('recover'), and YOUR ground pound on it is the only hit.
- In phases 2 and 3 its attacks chain 2 and 3 times and the copy delay shortens. The broken glass rises from the
  floor and throws you up.
- It laughs at every death.

### I1. "You are the Mirror" (the roles swapped) — recommended

- **The arena.** The original arena seen from the other side: mirrored left to right, inverted colours, the same
  platforms.
- **The Reflection plays the HERO.** It has a real player body driven by the bonus bot (`src/ai/Bot.lua`: a real
  `PlayerAdventure`, it walks the arena's nav graph, jumps, double-jumps and ground-pounds; `opts.mortal`,
  `opts.dodge`). It hunts you like you hunted the Mirror: it waits for an opening and ground-pounds you.
- **You have the Mirror's attacks.** The ground-pound button shatters you, also on the ground, with a cooldown. You
  reappear in the floating mirror above it; the mirror follows it, locks, and you dive. A hit is damage.
- **It dodges like a player.** It reads the floor mark and shelters under a platform: what the original taught you,
  it uses now.
- **Miss and you are dazed** (the original's 'recover'). That is its chance: it ground-pounds you.
- **Phases, as the original's, reversed.**
  - 2: you can chain two dives, and it double-jumps out of the mark.
  - 3: the broken glass rises under YOU (the Reflection is at home: it does not hurt it).
- **The laugh, reversed.** When you die it does not laugh, it sighs with relief. When you hit it, it cries out with
  your voice.
- **The ending.** Your last dive breaks it, and the mirror is left broken (the user's choice). From its side, you
  broke it AGAIN: the villain wins.
- **How it is built.** Mostly reused: the bot, the Mirror's portal, dive and mark (`Mirror.drawPortal/drawMark`),
  and `bossglass`. New: a player ability given by the level (the warp + dive, in the player base, switched on by a
  level key) and the bot's "hunt" goal. Single player only, like the level.

### I2. "The escape, reversed" (it runs, you push)

- **The source.** The inverse of La Huida del Espejo: there it pushed you toward the deadly edge of an auto-scroll
  run.
- **The fight.** The camera runs to the LEFT. The Reflection, with a real player body (the bot with `dodge`), runs
  and jumps the obstacles. You chase it with the chase's attacks (pounce, dash, dive from a floating mirror) and push
  it toward the edge.
- **The win.** Each time it touches the edge it loses a piece. Three pieces and it breaks.
- **Its point of view.** It is escaping a monster.
- **Risk.** Less of a duel, more of a run. It needs its own auto-scroll stretch, not a one-screen arena.

## Chosen: I1 "You are the Mirror" — the design (the user, 2026-12-17: "how would the player control, move and use the real Mirror's attacks?")

**Read first:** every rule below is one of the original's (`src/world/entities/types/bosses/mirror.lua`) seen from
the other side.

| The original Mirror | Here |
|---|---|
| A copy body that replays your inputs `delay` s late (1.0 / 0.85 / 0.7 of the prop) and flips them now and then | **The HERO (the Reflection, drawn as the normal monster) copies YOU**, 1.5 s late, flipping now and then. In its mind the Mirror is the real one and the monster its reflection |
| It jumps away when you stand right above it (evade) | The hero does the same: you have to catch it, not just stand over it |
| Every few seconds it shatters → **portal**: a floating mirror above you that follows you, locks 0.35 s, dives (a floor mark warns) | **YOU shatter with SPECIAL** (X / K, R on a pad) → you appear in the floating mirror above the hero. **← → steer the mirror** (the mark on the floor follows); **SPECIAL again or ↓ dives**; it dives by itself after 1.2 s |
| or → **perch**: it appears on a platform, crouches, leaps at you and ground-pounds at the apex | **SPECIAL with ↑ held** → you appear crouched on the arena platform nearest the hero; ← → move the mark; **JUMP or SPECIAL leaps** (the arc lands on the mark; the ground pound at the apex is automatic); by itself after 1 s |
| Its ground pound on you takes 2 | Your dive landing on the hero is the HIT (one bar notch). A dive that misses leaves you dazed 0.8 s: that is the hero's chance |
| Your ground pound on it = KO, and then the hit | The hero punishes a miss: it breaks the copy, leaps and ground-pounds you (2). Its copy of YOUR moves can also land on you (1) or ground-pound you (2): your own path is the danger |
| It laughs at every death | YOU laugh (its laugh) at every hit you land; the hero still laughs when you die (the Mirror's `onPlayerDeath`, in its own colours: a sigh would need a new sound) |
| Phases at 66 % / 33 %: attacks more often, chains 2 / 3, shorter delay | The same with the hero's life: you can chain 2 / 3 attacks without the wait, the hero copies sooner (1.25 / 1.0 s) and reacts faster |
| Broken glass (`bossglass`): it rises from the floor; it hurts the player, the Mirror goes to the platforms | The same event, reversed: it launches the HERO (now in the air: a target) and you go to the platforms (it hurts you if you stay) |

- **Between attacks** a short recharge (2 s; a glass meter by your hearts). While shattered or in the mirror you
  cannot be hurt (the original was not solid then either).
- **Your body** is the Mirror's: drawn with the invert shader, 12 % faster and jumping 8 % higher (`SPEED_MULT`,
  `JUMP_MULT` of the original). Walking, jumping and ground-pounding work as always.
- **The arena:** the original's (`arenas/jefe_espejo.json`) mirrored left to right, with its platforms (they shelter
  from the portal, as there).
- **The hint at the start:** one line, translated (`hud.mirror_powers`, the keys filled in by the game), for 9 s, and a
  charge meter under it (one glass cell per attack left).
- **Built from the base:** the hero is the Mirror's copy body (no copied code: Mirror's record / replay / evade, with
  the roles as data); the player's attacks are a player part switched on by the level (`mirrorPlayer`), reusing
  `Mirror.drawPortal / drawMark`. Single player only (Free Play), like the level.

