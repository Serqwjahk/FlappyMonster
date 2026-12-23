# Flappy campaign — Plan 7: the Sand-Blaster, the Desert's boss (approved; built in 0.6.28)

The boss of zone 3 ([flappy-zone-3-desert](flappy-zone-3-desert.md)), after the user passed the three Desert stages ("Todo ok, sigue con el
fondo del Desierto y el boss", 2026-12-23). From the approved draft ([flappy-powerups-zones-3-6](flappy-powerups-zones-3-6.md)): a machine that
blows sand, you fight while pushed, the anchor halves the push, the glasses mark its false copies. Recipe:
[how-to-add-a-boss](../bosses/how-to-add-a-boss.md); model: the [Swamp-Sucker](../bosses/swampsucker.md).

Names: «SOPLADUNAS» (es) / «SAND-BLASTER» (en). Ids (stored, never renamed): entity types `sandblaster` and `sandshot`; stage
`desierto_sopladunas` (the zone's `boss`). All Flappy-only.

**The idea in one line:** it blows a storm to hide, and when the sand settles there are several of it: find the real one while its fan cools.

Concept art: `FlappyMonster_pruebas/sopladunas/vista_previa.png` (`tools/art/bosses/make_sandblaster.py`).

## The boss (the design, 10 lines)

1. **The machine:** a junk hovercraft that floats on its own air. A huge caged FAN in front, a HOPPER full of sand on top that feeds it, a patched
   canvas skirt below, and the Evil Monster driving at the back. It has four posts (left / right third, low / high), always
   faces the player, and never settles within 4 tiles of anyone. The concept is 60x50 at ×6; the final art goes down to about 48x40, so that two
   posts one above the other leave room to fly between them.
2. **Patrol:** it hovers at its post, swaying, for 3-4 s and lobs a GLOWING BOMB (the Net-Copter's, reused) with its landing mark.
3. **Blow** (the storm): warning 1.2 s (the fan spins up, arrows, the first sand, as in the stages), then 3 s of wind AWAY from the fan (220 px/s,
   always weaker than flying, 330) while it fires SAND BALLS straight ahead (`sandshot`: −1; the burst breaks them; columns stop them).
   The veil covers the arena as in stage 3. Phase 2: halfway through, the fan reverses once and the wind PULLS (announced by the arrows).
4. **The mirages:** hidden by the storm it changes post. When the sand settles there are 2 machines (3 in phase 2). The false ones have the stages' tell:
   they TREMBLE and have no shaded side. Touching one is harmless: it dissolves into sand. The first storm of the fight leaves no copy, to teach line 5.
5. **The opening:** after blowing, the fan is red-hot and, without its cage, COOLS for 4.5 s (4 s in phase 2). Only then, and only the real one, can be
   hurt: the burst deals its charge, a returned bomb 2 (one hit per opening, the base rule). The rest of the time everything clangs off.
   So the fight is the zone's lesson (do not trust what you see, or the air) and nothing bypasses it.
6. **A wrong guess costs, but does not hurt:** the burst goes THROUGH a false copy and dissolves it (as with the stages' mirages); you lose the charge, not health.
   While cooling, every machine lobs one bomb: only the real one's is real. So with no charge there is always a way to hurt it, and one more clue.
7. **Curtain** (phase 2, at ≤ 50 %, between storms): the hopper cracks and it crosses the arena along the top POURING a curtain of sand under it
   (the stages' push down, no damage) towards the quicksand. It fades in and out as the stages' curtains do.
8. **Contact:** fan and cabin −1 and a push (the real one only). Never stomped. `hp` 12 for 1 player (`bossHp` scales it): 3-5 openings.
9. **Intro** (~4 s): a storm crosses the empty arena, and when it settles the machine is there; the fan coughs, the Evil Monster laughs. **Defeat:** explosions, the
   last copies crumble, the hopper bursts, and the Evil Monster FLEES holding on to the fan as a propeller. He does NOT die.
10. **Damage to players:** fan 1, cabin 1, bomb 1, sand ball 1. `rollStart`: first post, first bomb, first storm. Which one is real is drawn at random every time.

## The power-ups in the fight

- **Anchor:** halves the wind (`ANCHOR_PULL`, already built). It never cancels it, and does nothing against the curtain (it is not wind).
- **Glasses:** the copies become an outline and the veil clears, for 20 s: about two openings. They deal no damage; you still have to land the hit.

## The arena and the stage

- `flappy_lib.boss_arena` (one screen, the camera stops) with quicksand below and one short hanging column for cover.
- Charges and food from the `bossdrops` director, as in the other two fights.
- Stage `desierto_sopladunas`: ~40 columns (a curtain, one plugged gap, a gust), 6 motes, the arena, the finish. Desert sky.
- Its own music, `sandblaster_boss` (by the music agent, with the zone's music).

## New pieces (golden rule 2)

- The copies are part of the BOSS'S STATE (their posts travel in `netPackExtra`), not entities: they cannot be hit, targeted or counted by mistake. Their look comes
  from one shared "false" drawing (tremble, no shade, outline with glasses) taken out of `mirage`, not copied.
- The wind uses `pullAt` / `Pull.mouth`; the veil, the arrows and the curtain reuse the drawing and rules of `sandstorm` and `sandfall`.

## As built (0.6.28)

The user approved it on 2026-12-23 ("procede directamente con el boss y su nivel"). Page: [sandblaster](../bosses/sandblaster.md). Different from the lines above:
the machine keeps 3 tiles from players, not 4 (with 4 there were not enough free posts for the copies); hovering lasts 2 s in phase 2; the last hit of an opening
leaves it 0.9 s; the music is the Net-Copter's until `sandblaster_boss` is composed.

## Tasks

1. Final art, preview → the user's verdict. 2. The shared "false" drawing and the storm's veil for a boss. 3. The boss, `sandshot`, sounds,
`sandblaster_rules` (one case per line above). 4. Arena, stage, the zone's `boss`, docs, battery, release. The user plays it.

**Cannot be judged without a person:** whether the real one is found in time without being obvious, the push, timings, art, sounds.
