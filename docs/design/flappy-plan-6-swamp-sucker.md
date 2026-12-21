# Flappy campaign — Plan 6: the Swamp-Sucker, the Swamp's boss (approved; built in 0.5.342, waiting for the user to play it)

<!-- project_check: future-paths (this plan names files that do not exist yet) -->

The boss of zone 2 ([flappy-zone-2-swamp](flappy-zone-2-swamp.md)), after the user passed the three Swamp stages
("todo ok, sigue con el boss", 2026-12-21). Idea from the zone draft: a junk vacuum cleaner on a raft that sucks you towards
its mouth; it swallows gas bubbles, and lighting one inside it makes it choke. Recipe:
[how-to-add-a-boss](../bosses/how-to-add-a-boss.md); model: the [Net-Copter](../bosses/netcopter.md).

Names: «CHUPACIÉNAGAS» (es) / «SWAMP-SUCKER» (en). Ids (stored, never renamed): entity types `swampsucker` and `mudblob`;
stage `pantano_chupacienagas` (the zone's `boss`). All Flappy-only (`flappyOnly`, category Flappy).

## The boss (the design, 10 lines)

1. **The machine:** a log RAFT floating on the arena's mud, carrying a patched VACUUM (a dented tank, a bag that swells,
   an exhaust pipe) and a long HOSE ending in a big funnel NOZZLE that the Evil Monster (standing on the raft, the
   Net-Copter's pilot) swings around. **Moves:** the raft drifts along the mud and changes side like the Net-Copter's
   patrol (it keeps one third of the arena, then crosses); the NOZZLE follows the player's height with a lag (0.8 s;
   0.5 s in phase 2), from the mud up to the ceiling.
2. **Suck** (phase 1+): warning 0.8 s (the motor revs, the nozzle shakes, streaks of air flow into it), then it sucks
   for 3 s: the player is PULLED towards the nozzle (strong near it, weak far away, always weaker than flying away at
   full speed: you fly against it). Touching the nozzle: −1 and it spits you out. Everything in range is pulled too: gas
   BUBBLES from the arena's two vents are drawn in and SWALLOWED (its bag swells and glows green: it has gas inside).
3. **Choke (the opening):** while it has gas inside, any FIRE hit — your burst on the machine, a returned glowing bomb,
   or a bubble exploding at its mouth — lights the gas inside: a muffled bang (**2 damage**), it CHOKES for 3.5 s (stops,
   coughs black smoke, the bag sags, the Evil Monster dazed). While choking, the burst deals its charge and returned
   bombs 2. **Outside a choke it takes NO damage** (the hit clangs off with sparks): the fight is about its central
   mechanic, the gas (the user's no-bypass rule).
4. **Glowing bomb** (as the Net-Copter's `glowbomb`, reused): lobbed from the raft every ~6 s with a landing mark;
   fly UP into it to send it back. Returned while it has gas inside = a choke; otherwise it clangs off. Unreturned: −1 in a tile.
5. **Blow** (phase 2, at ≤ 50 %, alternating with suck): the vacuum reverses. Warning 0.8 s (the exhaust shakes), then
   2.5 s of wind pushing AWAY from the nozzle while it SPITS: MUD BLOBS in an arc (`mudblob`, new: −1 and a splash that makes
   you heavier for 1 s, like a little mud) and LOGS straight ahead (reuse the `vine` log art; −1; the burst breaks them).
   It can only choke after a suck (it needs gas inside), so phase 2 is: suck (get a bubble in) → blow → suck …
6. **Contact:** only the nozzle and the raft's cabin hurt (−1 + push, `contactBoxes`); never stomped (`interact` → nil).
7. **Health:** `hp` 12 for 1 player (`bossHp` scales it): about 3-4 chokes. Phase 2 at ≤ 50 %: the bag tears (a patch flaps,
   it leaks smoke) and the blow starts.
8. **Intro** (~3.5 s): the raft drifts in from the right on the mud, the motor coughs and starts, the Evil Monster laughs.
9. **Defeat:** explosions (the generic hold); the bag bursts, the tank and hose fall apart into the mud, and the Evil
   Monster FLEES to the right paddling the raft with the nozzle — he does NOT die (he comes back every zone).
10. **Damage to players:** nozzle 1, cabin 1, bomb 1, mud blob 1, log 1. `rollStart`: the first suck, the first bomb,
    the first side and the start height.

## The arena and the stage

- `flappy_lib.boss_arena` (one screen, the camera stops) with MUD at the bottom (`"mud": true`: falling is trapped, not
  hurt) and TWO gas vents at the thirds of the zone, so there are always bubbles to feed it; one short trunk for cover.
- Charges and food come from the `bossdrops` director as in the Net-Copter fight (one charge at a time).
- Stage `pantano_chupacienagas`: ~40 columns of Swamp pillars (trunks, mud, a few bubbles), the arena, the finish.
  Swamp sky; boss music `tuffi` (the rule for every Flappy boss until they have their own).
- With the boss done, the Swamp leaves `Zones.PENDING` for `Zones.LIST` only when the map, food and music are done.

## New generic pieces (golden rule 2)

- A **pull** for flying players: an entity can declare `pullAt(pa)` → (ax, ay) and `PlayerFlight` adds it (the base,
  not the boss). Gas bubbles also follow it (`gasbubble` asks the same hook).
- A boss hook `onFire(source)`: fire hits (burst, returned bomb, explosion) reach the boss through one path, so the
  choke rule lives in one place.

## Tasks

1. Art (`tools/art/bosses/make_swampsucker.py`, ×6 like the Net-Copter, the Evil Monster reused): preview → the user's verdict.
2. The pull hook + bubbles that follow it (tests in `flappy_flight`).
3. The boss, `mudblob`, sounds (`tools/sounds/swampsucker.py`), `swampsucker_rules` (one case per rule above),
   `boss_intro`, `boss_frames` (looked at), `netcopter_rules` still green.
4. The arena + stage, the zone's `boss`, `flappy_campaign`; docs (`docs/bosses/swampsucker.md`, system, reference), battery,
   release. The user plays it.

**Not judged by a person until the user plays:** feel of the pull, timings, art, sounds.

## As built (0.5.342)

All four tasks done; the page is [swampsucker](../bosses/swampsucker.md). Differences from the text above:
- The minion is `swampspit` (one type: the mud blob AND the log), not `mudblob`.
- The pull hook is `pullAt(x, y, who)` → a SPEED added to that step's movement (`src/world/systems/Pull.lua`), not an
  acceleration: it ends the moment the sucking stops.
- No `onFire` hook: the boss's own `damage(n, kind)` sorts fire kinds (`special`, `reflect`, `blast`) — the one place.
  Fire reaches the nozzle too through the new generic `targetBoxes()` (burst and `Explosions`).
- The ignite bang (−2) is a normal hit taken before the choke, so the choke still allows ONE more hit (the base rule
  «one hit per opening»): "the burst deals its charge, returned bombs 2" holds for one hit per choke.
- Pull tests live in `swampsucker_rules` (`tiron`), not `flappy_flight`.
