# Flappy campaign — Plan 8: the Pine-Chopper, the Taiga's boss (approved; built in 0.6.35)

The boss of zone 4 ([flappy-zone-4-taiga](flappy-zone-4-taiga.md)), after the user passed the three Taiga stages ("Todo ok, sigue con el fondo de la Taiga y
el boss", 2026-12-23). From the approved draft ([flappy-powerups-zones-3-6](flappy-powerups-zones-3-6.md)): a logging machine, logs from above, saws from the
side, and the umbrella helps with one of the two. Recipe: [how-to-add-a-boss](../bosses/how-to-add-a-boss.md); base:
[the Evil Monster's machines](../bosses/system.md#the-evil-monsters-machines).

Names: «TALAPINOS» (es) / «PINE-CHOPPER» (en). Ids (stored, never renamed): entity types `pinechopper` and `loglob`; stage `taiga_talapinos` (the zone's
`boss`). All Flappy-only.

**The idea in one line:** the zone taught you to look up; now make IT forget to: drop a snowy branch on its boiler while it charges under it.

Concept art: `FlappyMonster_pruebas/talapinos/vista_previa.png` (`tools/art/bosses/make_pinechopper.py`; the same machine, now 52x40).

## The boss (the design, 10 lines)

1. **The machine:** a sawmill that walks. A log cabin on two STILTS that stretch, so its body goes up and down; a huge SAW in front, the open mouth of the BOILER
   on top, a pile of logs behind and the Evil Monster driving. The concept is 64x50 at ×6; the final art goes down to about 52x40, so that there is always
   room to fly over or under it. **The stilts never hurt:** you can fly between them.
2. **Two pines hang** in the arena, at a third and two thirds of its width, each with one snowy branch (the stages' `snowbranch`, same rules: it drops 0.5 s after
   you pass near, and refills in 4 s). The machine rests at the sides, never under a branch.
3. **Logs** (from above): it throws 3 logs up out of the screen; dotted marks show where they will fall for 0.8 s, then they fall one after another (−1).
   The umbrella sheds them; the burst breaks them. Phase 2: 5 logs in a row that leave one gap.
4. **Saw** (from the side): warning 1 s (it revs, sparks, a dotted line at its height), then it CROSSES the arena at the height it locked when the warning began
   (420 px/s, −1). You dodge over or under. On its way it passes under both branches.
5. **The opening:** a load of snow that lands on the machine puts the boiler out: it stops where it is, JAMMED, 4.5 s (4 s in phase 2), saw still and harmless. Only
   then can it be hurt: the burst deals its charge, a returned bomb 2 (one hit per opening, the base rule). The rest of the time everything clangs off.
   The player's whole job is timing: wait by a branch while the saw comes, set it off, get out.
6. **Never stuck without charge:** at 1 s of the jam the boiler coughs out one GLOWING BOMB (the Net-Copter's) towards the player: fly up into it and it goes back for 2.
   It also lobs one while resting, so that the player learns to return it.
7. **Phase 2** (≤ 50 %): he opens an UMBRELLA over the boiler, the one the merchant says he never paid for. Snow slides off it, but the first load
   turns it inside out, and the next one jams the machine. A returned bomb or a burst also shuts it. It opens again after each jam.
   The saw now comes BACK at another height (announced again), so one attack passes under each branch twice: enough for two loads.
8. **Contact:** saw and cabin −1 and a push; harmless while jammed. Never stomped. `hp` 12 for 1 player (`bossHp` scales it): 3-6 openings.
9. **Intro** (~4 s): it walks in cutting a pine down, stops under a branch, and the snow falls on it: it coughs, shakes it off, and the Evil Monster shakes his fist at the
   branch. That is the lesson, shown before the fight. **Defeat:** the boiler bursts, the logs roll away and he FLEES floating off under
   the umbrella. He does NOT die.
10. **Damage to players:** saw 1, cabin 1, log 1, bomb 1; the snow, none (it sinks you, as in the stages). `rollStart`: first side, first attack. Its height is always
    the player's, its marks always announced.

## The power-ups in the fight

- **Umbrella:** sheds the logs, and the snow you set off yourself; useless against the saw. It does not stop the branch from dropping on the machine.
- **Soap:** the snow that catches you goes at the first flap.

## The arena and the stage

- `flappy_lib.boss_arena` (one screen, the camera stops), deep snow below, the two hanging pines. Charges and food from the `bossdrops` director.
- Stage `taiga_talapinos`: ~40 columns (branches, one drip, a chute and a saw), 6 motes, the arena, the finish. The `taiga` sky.
- Its own music, `pinechopper_boss` (by the music agent, with the zone's).

## New pieces (golden rule 2)

- `Dropper`: what it drops can land on a BODY that asks for it (a hook, `onDropped(what)`), not only on players and ground. The branch is not copied.
- The thrown log extends `Dropper` too (a site that falls once at a given column), with the chute's log and sprite.
- The umbrella over the boiler follows the player's rule (what falls slides off, a bomb shuts it).
- [Can it be hurt now](../bosses/system.md#can-it-be-hurt-now-what-the-player-is-shown-0630): the arrow and the red bar only while jammed.

> Tuned in 0.6.39 after the user played it (longer warning, slower saw, branches that refill, a mark under them): the numbers in force are in [pinechopper](../bosses/pinechopper.md).

## Decided against

- **Resin in the fight:** a stuck player in front of the saw is a hit without an answer.
- **Hurting it by setting fire to it, or with its own logs:** the Swamp-Sucker already chokes on what it swallows, and the zone's own idea is the branch.

## Approved and built (0.6.35)

The user approved it on 2026-12-23 ("Si, aprobado, construye el Talapinos y su nivel"). Page: [pinechopper](../bosses/pinechopper.md). Different from the lines above:
the intro does not cut a pine down (only the branch falls on it) and lasts 4.6 s; the first side is always the right one; the logs do not roll away in the defeat; the music is the
Net-Copter's until `pinechopper_boss` is composed.

## Tasks

1. Final art. 2. `onDropped` in `Dropper`. 3. The boss, `loglob`, sounds, `pinechopper_rules` (one case per line above). 4. Arena, stage, the zone's `boss`, docs,
battery, release. The user plays it.

**Cannot be judged without a person:** whether luring it under a branch is understood and fun, the timings, art, sounds.
