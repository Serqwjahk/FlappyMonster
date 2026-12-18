# "Dentro de la mente del espejo": the Mirror's mind level (proposal, 2026-12-17)

**Status:** BUILT in 0.5.274, not played yet: the level `assets/levels/mente_espejo.json` (Free Play) with its music
`mente_espejo` (0.5.273, [music-history](../audio/music-history.md)). What was built is described at the end ("Built").

## The user's idea

A special level where the player goes INSIDE the mirror and sees "reality" as the Mirror sees it. The Mirror always
wanted to be the monster, to be like him.

- **The map** is quite large: pieces and fragments of the game's levels stitched together, somewhat out of order, as
  one level. An amalgam of memories.
- **The look**:
  - everything in greyscale, but not completely: the original colours stay, faint;
  - the whole screen under a distortion shader with some chromatic aberration;
  - pieces of the camera plane, the foreground and the background "broken" with static, or "cut".
- **The sound**: every sound effect with a slight distortion and echo.
- **The inhabitants**: enemies and objects act strangely. Most have blurred black squares covering their faces or
  parts of their bodies.

## Opinion

It is the best possible place for the game's lore. The story is "El Espejo Roto": every boss is a normal enemy grown
by a shard of the Mirror, and the Reflection is a copy with inverted colours. A level made of the player's own
journey, remembered wrong by someone who wanted to be him, closes that circle. It also costs little new art, because
it re-uses the whole game. The risks and how to avoid them:

1. **"Calm but not uncomfortable" applies to the level too.** The music was tuned to be eerie without dissonance. The
   visuals should follow: distortion and aberration SOFT and CONSTANT, with glitches as accents, never strobing or
   shaking all the time. It needs an accessibility switch: the existing ASSIST options (screen shake, flashes) reduce
   it.
2. **Readability:** with grey on grey, the player must still see what hurts. **Proposal: hazards and pickups keep
   more colour than the scenery** (the Mirror remembers what hurt and what mattered). This is not a rule of
   repainting: the desaturation shader takes a per-object "keep" value.
3. **Platforms:** Switch and Android support shaders but no stencils (golden rule 9). With no shaders the level must
   still be playable: `Shaders.get` returns nil and the level is drawn plain. Per-entity blur boxes use pre-made
   images (assets), not a blur shader.

## The map: an amalgam of memories

- **A tool assembles it from pieces of real levels** (`tools/levelgen/`, like the other builders). It copies
  rectangles of tiles, entities and decorations from existing level JSON files into one big level, and never
  touches the source levels. The stitching between pieces is a SEAM of static (the "cut").
- **Order:** proposal = the story, in reverse, like a memory going back. It starts in the volcano (where the Mirror
  was) and ends in the meadow (where the monster started). The pieces inside each island are a bit out of order. Each
  piece keeps its own island's tiles and materials, so the colours that survive the greyscale tell where you are.
- **Size:** about 8 pieces of roughly 40-60 tiles each, one per island plus the Mirror's lair, with 2-3 checkpoints.
  It is long, but every piece is something the player already knows.
- **Optional, a memory that does not exist**: a final piece built for the level, the inside of the mirror frame. The
  Reflection waits there, see below.

## The look (render only: golden rule 1)

- **Screen shader `mirror_mind`** (registered in `src/fx/Shaders.lua`, compiled at startup):
  - desaturation to about 25 % colour, with hazards and pickups keeping more;
  - a slow, small wave distortion;
  - chromatic aberration of 1-2 screen pixels, horizontal;
  - now and then (every few seconds, at random) a band of rows shifted sideways for a few frames: the glitch.

  It needs the scene drawn to a canvas first. Check the cost on Switch with the perf scenes
  (`docs/testing/performance.md`).
- **Broken pieces on three planes** (camera / foreground, playfield, background): a new DECORATION type "tear". It is
  an animated rectangle of static with ragged edges, from pre-made frames in `assets/images/` (golden rule 4). Some
  tears cut a piece of the background and show it offset or missing. Being decorations, they are data placed in the
  editor; they never touch the route (decorations never help the route).
- **Black boxes over faces:** a generic, render-only overlay. Each entity type can say where its "face" is
  (`faceBox` in its type table or enemy JSON; by default the top 40 % of its hitbox). Over it goes a black box with
  soft, pixel-stepped edges (an image, not a blur) that jitters by one pixel. Bosses get it too. Golden rule 2: the
  base draws it, a level flag switches it on.

## Sound

- The level JSON gets a sound-effects mode: `"sfx": "mirror"` (name to decide) = the existing ECHO (`Sound.setEcho`,
  already used by the caves) + a slight distortion.
- LÖVE's audio effects (`love.audio.setEffect`) may be missing on the Switch homebrew build and some Android devices.
  Fallback = echo only, which already works everywhere. The music already carries its record-player static, so the
  effect is for the sound effects only.

## The inhabitants: strange behaviours (to choose)

Each one is a TRAIT in the entity base (golden rule 2) that any enemy can switch on. None is new art. All of them
also work on the server, because they are simulation.

| # | Behaviour | What the player sees | Why it fits |
|---|---|---|---|
| 1 | **Reflection** (`mirrorMimic`) | the enemy copies the player's moves MIRRORED: he goes right, it goes left; he jumps, it jumps | the Mirror imitating the monster |
| 2 | **Skipping record** (`rewindLoop`) | the enemy repeats 2-3 s of its movement and, with a crackle, jumps back to the start of the loop, like a scratched record | the music's record-player static |
| 3 | **Echo** (`afterimage`) | a translucent copy follows its path one second behind (harmless, or harmful in late pieces) | the level's sound echo, made visible |
| 4 | **Don't look at it** (`freezeWhenWatched`) | it only moves while the monster has his BACK to it; facing it, it freezes | the eerie side without a scare |
| 5 | **Wrong size** (data, `scale`) | memories at the wrong size: a giant Gummy, a tiny Crabby | the bosses were normal enemies that grew |
| 6 | **False memory** (`fakePickup`) | a star or a piece of food that dissolves into static when touched (only some: they never punish, golden rule 7 holds) | the Mirror remembers things that were not there |
| 7 | **Bosses in the background** (decoration) | the giant silhouettes of the bosses go by in the background plane, covered by static and black boxes; they do not interact | the shards' memory |
| 8 | **Its monster** (scripted) | a dark copy of the monster, with inverted colours, walks ahead of the player in the background now and then; in the last piece it reaches the exit first and waits there, turning to look at him | the Mirror wanted to be him |

Personal pick for a first version: **1, 2, 4 and 8**. Together they tell the idea (copy, memory, unease, wanting to
be him) without clutter. 5 and 7 cost almost nothing and add a lot of atmosphere.

## How it would be built (order)

1. The music (done: `mente_espejo`).
2. The look: the screen shader + the level flag + the plain fallback. Captures with the visual harnesses.
3. The black boxes (`faceBox`) and the tears (decoration + static frames).
4. Sound: the `sfx` mode with echo and distortion.
5. The behaviours that were chosen, one trait at a time, each with its test.
6. The assembling tool and the level; then the user's pass in the editor.

## The user's decisions (2026-12-17)

1. **Free Play only** for now.
2. Behaviours **1, 2, 4, 5 and 6**: Reflection, Skipping record, Don't look at it, Wrong size and False memory. Not 3
   (Echo) or 7 (bosses in the background). 8 (Its monster) was chosen first and then dropped by the user.
3. **The story in reverse**, plus small inserts from other levels with no clear order.
4. **Colour:** everything mainly pale and greyscale, with the colours still slightly distinguishable. The same for
   everything, so no extra colour for hazards or pickups.
5. **Single player only.**
6. **Added by the user: a vignette** that softly darkens the edges of the screen.

## Open decisions (the original questions, answered above)

1. **Where does it live?** After the Mirror, as a post-game secret level? Before the last boss? Free Play only for
   now?
2. **Which behaviours** from the table?
3. **Order of the memories:** the story in reverse (proposal), random, or chosen by the user?
4. **How much colour survives**, and should hazards and pickups keep more (proposal: yes)?
5. **Online:** single-player only at first (proposal), or online too?

## Built (0.5.274, not played)

- **Look:** `src/fx/MirrorMind.lua` (level key `mirror`; the scene goes through the shader in `SceneLayers`):
  - pale greyscale keeping 24 % of the colour;
  - a soft wave and about 1.5 px of chromatic aberration;
  - glitch bands every 2.5-7.5 s (none, and half the wave, with Flashes off in ASSIST);
  - the vignette.

  Without shaders the level is drawn plain.
- **Black boxes:** `src/fx/MirrorMarks.lua`. 80 % of enemies, objects and traps get one, chosen by their spot. It sits
  on the top of the entity's VISIBLE body, which is measured once per type by drawing it and reading the opaque
  pixels.
- **Tears:** decorations `mirror_tear_small|wide|tall` (they float), on the three planes.
- **Sound:** the level's `echo` plus `Sound.setMirror` (pitch × 0.97 and an OpenAL distortion where available).
- **Behaviours:** `src/world/systems/OddMinds.lua` and the editor group **Espejo** (`docs/entities/overview.md`):
  - `odd` = mimic / rewind / watch;
  - `scale`;
  - `fake` on pickups.

  Test: `mechanics espejo`.
- **The level:** `tools/levelgen/mente_espejo.py` builds it, 523 x 22, 18 pieces:
  - 8 main pieces in reverse story order (caldera_roja, cavernas_cristal, fabrica_criogenica, cumbres_escarcha,
    fabrica_morteros, senda_del_dosel, arrecife_globo, valle_soleado), each the opening of its level;
  - 10 inserts of 10-13 columns, which must be walkable (floor within ±2 rows, no water, headroom);
  - each seam has a checkpoint and static tears;
  - `scenes` + `followScenes` give each piece its own sky, never dark;
  - oddities and false memories at random (fixed seed);
  - 900 s time limit.

  First tries rejected by the solver: tempanos_a_la_deriva (icebergs), playa_rebotes (trampolines), an insert of
  taller_trampas (a water pit). Every stretch passes `level_solve` (seam to seam). Perf: garbage per frame like a
  normal level (10.6 KB), drawing about 3 ms.
- Previews: `~/FlappyMonster_pruebas/mente_espejo/vista_previa_*.png`.

## Second round (0.5.275, the user's playtest of 0.5.274)

1. "The background changes all at once." Now, when the player walks into another piece, the whole background (the
   sky) fades to PURE STATIC and from it to the new sky. `Scenes.follow` with `mirror` raises `level.staticFade` to 1
   in 0.45 s, the scene swaps there (unseen) and it falls in 0.7 s. `MirrorMind.skyStatic` draws
   `assets/images/fx/mirror/static_screen-Sheet.png` over the sky only: the ground and characters stay clear. Test:
   `mechanics espejo_fondo`.
2. "Death traps: pits you cannot climb out of, and spike paths impossible with little life or on Xtra Xtremo."
   - The solver only checked that SOME path existed.
   - `level_solve` now has `NOHURT=1` (any damage fails the path) and `STARTS=` (the goal from MANY cells), and
     `DUMP` marks standing cells.
   - `tools/levelgen/mente_espejo.py --check` tests each stretch (one piece, seam to seam): it can be crossed without
     damage, and from every standing spot the explorer reaches, the goal can still be reached.
   - The fixes go to `tools/levelgen/mente_espejo_fixes.json` and the build applies them. Pits below the common floor
     are filled up to it; a hole higher up gets its floor raised one row per pass. A stretch that cannot be crossed
     without damage loses its floor spikes, and all its spikes if that is not enough.
   - Result: 6 trap spots fixed (one high hole, one pit, four at the bottom of the reef's water), and two stretches
     de-spiked (the inserts at columns 174 and 460).
3. "Some rescaled entities come apart: bombs, mortars." Two causes, both fixed generically:
   - The scaled drawing placed itself with the scaled hitbox, so the scale was applied twice. Now it draws with its
     original hitbox.
   - Things drawn far from the body (the mortar's fire, the scorpion's tail, the orbiting stars) flew off-centre.
     Those types now carry `noScale` and do not offer the size option.

   Test: `mechanics espejo_escala` (every type at ×1 and ×1.8). Arena: `tools/levelgen/arenas/escalas.json`
   (`make_escalas.py`, `level_shots HITBOX=1`).

## The user's edits (2026-12-17, 0.5.276)

The user retouched the level in the editor: about 100 tiles, a stack of boxes at column 463, two avalanches at 437 and
450, and one Gummy removed. **From now on `assets/levels/mente_espejo.json` carries hand edits: never rebuild it with
`mente_espejo.py --write --force`** (it would wipe them). Changes go through the editor, or through a script that
patches the file. Checked after the edits: `level_check` clean, and every stretch passes `level_solve`.

## Third round (0.5.277)

- **The intro** (the user): instead of the title card and the countdown (`src/states/adventure/MirrorIntro.lua`, any
  `mirror` level; not in the demo or when testing from the editor):
  - the whole screen starts covered in static, which fades away (0.8 → 3.2 s) while the music's intro starts;
  - the camera is close to the monster (the existing zoom, ×2.4), and it looks to the sides with the new pose
    `act_look_side` (pose 14: the plain body `idle_blink.png` with its eyes moved aside, data only in
    `assets/anim/player.json`; facing left mirrors it), then looks up;
  - the camera pulls back (6.8 → 8 s) and the player gets control.

  The world is frozen meanwhile and there is no HUD or pause; jump skips to the pull-back. Test: `hud_layout`,
  case `espejo_intro` (captures `hud_espejo_intro_*.png`).
- **"After a background change, it suddenly changes to another one without the transition"**: the seams between
  pieces belong to no scene. Stepping on one went to the level's base sky, and on leaving it the piece's scene came in
  ALL AT ONCE (a nil `sceneIdx` was taken for "the first scene"). Now a seam keeps the scene you came from, and "the
  first one" only happens once (`level.mmSceneSet`). Test: `mechanics espejo_fondo` (now also through a seam).
- The last fight with the Mirror: options in [mente-del-espejo-jefe](mente-del-espejo-jefe.md).

## Fourth round (0.5.280, the user's playtest of 0.5.279)

- **"Playing from Free Play the zoom does not come back and the fight is impossible"** (the boss level also has the
  intro): skipping with jump set the time to exactly `OUT`, and the pull-back only started when the time CROSSED it.
  The skip never zoomed out. Now the pull-back starts the first time the time is at `OUT` or later, and once the intro
  is over `AdventureState` brings any zoom left back to 1 anyway. Test: `hud_layout espejo_intro` now also skips and
  checks the zoom returns to 1 (it fails without the fix).
- **Crash: the coast ice geyser image (`costa-ice.png`) did not exist**: an entity with `isle: auto` took the island of the scene
  in force when it was DRAWN. A snow geyser frozen as ice, seen after the scene changed to the coast, asked for a coast
  ice geyser, which does not exist. Now `Isles.resolveAll` fixes `auto` at load time to the island of the scene at the
  entity's column (`Isles.atColumn`) in levels with scenes. Test: `mechanics islas_escenas`.


## Fifth round (0.5.293, 2026-12-18): the Mirror is the protagonist, new oddities, more distortion

The user's notes:
- **The protagonist is the Mirror** (the user set `"mirrorPlayer": true` on the level in the editor): the final fight
  is the Mirror (you) against the monster, so the mind level is played as the Mirror too. Consequences:
  - inverted colours and the Mirror's body (×1.12 speed, ×1.08 jump: `PlayerMirror.updateMirror`); its attacks only
    work against a `mirrorFoe`, so here there are none;
  - the intro: the Mirror's rehearsal (`MirrorIntro` `practice`) is only for a level with its rival
    (`MirrorIntro.hasFoe`); the mind level keeps the old intro (static, looking around), now as the Mirror.
- **"Reflection" (`mimic`) removed** ("it sounded good, but in practice it did not convince me"). Its 14
  placements became the new oddities: `stutter` (missing frames), `backwards` (walks backwards) and `wrongmem` (for an
  instant, it is drawn as another enemy). "Stares" was proposed and dropped: `watch` already does it.
- **Shadows of the real monster** (the user's idea): `mirror_shadow`, intangible, they run and jump around; touching
  one makes it dissolve ominously into static. 14 placed, about one per piece, on flat ground (5 tiles of floor, 3 of air).
- **More distortion** (`src/fx/MirrorMind.lua`): a ROW of tiles that slides sideways and back (never the player's
  row), DOUBLE VISION (a faint offset copy that comes and goes), BURSTS of big static (the tears at ×5-×10). With
  Flashes off (ASSIST): no bursts, the row and double vision at half. (The image FREEZING for 0.07-0.16 s was built and
  removed the same day by the user.) They are
  timed events of the live game only (a harness still without a level gets the plain look).
- **More and bigger static**: a new decoration `mirror_tear_big` (64x40 art px), and 78 more tears in the level (per
  piece: a big one in the background plane, a big one high up behind, a wide or tall one).
- **The black boxes are an AMALGAM** (`MirrorMarks.face`): 3-6 boxes per face that keep changing position, size and
  shape, each at its own rate (3-9 changes per second); the first, the biggest, always covers the middle.

The level was patched by a script (its hand edits stay). Tests: `mechanics espejo` (stutter catches up, the shadow),
`hud_layout espejo_rarezas` (the Mirror as protagonist, the plain intro, 14 shadows, the mortar shown as another
enemy; captures `hud_espejo_rarezas_*.png`). Not played yet: the feel of the effects (too much? too little?) needs the
user.

Same day, the user's follow-up: **remove the freezing image**, and **missing frames and wrong memory more common,
almost general, for almost every entity**. Now any `mirror` level gives them by itself to about 80 % of enemies and
traps (wrong memory: enemies only), chosen apart by spot; `odd = 'plain'` opts one out
([entities overview](../entities/overview.md#the-mirrors-oddities-2026-12-17)). Wrong memory also comes more often
(every 1.6-3.4 s instead of 2.2-4.5).

**0.5.295 (2026-12-18):** the fight in reverse has NO intro (the rehearsal was removed; only the countdown, no title
card), and neither the mind level nor the fight records or shows the Free Play race GHOST ("it does not look right").
