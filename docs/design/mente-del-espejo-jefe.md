# The last fight with the Mirror, inside its mind (proposal, 2026-12-17)

**Status:** option A BUILT (0.5.278, not played): [bosses/mirror_mind](../bosses/mirror_mind.md). The user chose A, right after the level, with the mirror ending broken. The user wants "one last level, one last fight with the Mirror, but different,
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

## Rework (to choose; the user's playtest of 0.5.279)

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

