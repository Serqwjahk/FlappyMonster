# Cinematics (the intro, the ending and the pre-level films)

The films are **rendered by the game, live** (user's rule: never pre-rendered or animated outside it): real
sprites, real backgrounds, a real level as the set, the real world map, the real Flappy objects piloted. Scene by
scene: [story](story.md).

**Files:** `src/story/Film.lua` (the player: scenes, cue events, fades, letterbox bars), `src/story/Stage.lua` (the
pieces: monster, laugh, mirror, shards, orb, sets), `src/story/films/` (`flappy_intro.lua`, `flappy_ending.lua`, `intro.lua`, `ending.lua`, `chase.lua`, `lair.lua`, `mind.lua`, `common.lua`; `evil.lua` = the Evil Monster and his machines; `quarry.lua` = the bottom of the quarry, shared by `alive` and `salvage`), `src/story/Actor.lua` (real bodies for the pre-level films),
`src/states/story/StoryFilmState.lua` (hold any button 1 s to skip), **`assets/story/films.json`** (the timing: the
ONE source for picture and music), `assets/story/sets/crater.json`, `ladera.json`, `ladera_noche.json`, `valle.json`, `cantera.json` (the sets, real levels made
by `tools/levelgen/make_sets.py [names]`), film-only sprites `assets/images/story/film/` (`tools/art/story/make_film_props.py`), music from `tools/music/story_music.py`, sounds from `tools/sounds/story.py`.

**To change a time:** edit `films.json`, regenerate the music (`story_music.py`, then `levels.py`).
**To add a boss with a shard** (an expansion with more worlds): one line in `assets/story/shards.json` (in story order;
its world in `Worlds.LIST`, its island on the map), then `python3 tools/art/story/make_mirror_shards.py --apply` (the
mirror re-cut with one more piece) and `~/.venvs/fm-music/bin/python tools/music/story_music.py intro ending chase lair`
(the film music, longer by itself). Nothing in the films' code changes (see "Data-driven" below).
**Harness:** `story_film` (`FILM=flappy_intro|flappy_ending|intro|ending|chase|lair|credits|mind`, `SHOTS=n` captures per scene, `XTRA=1`, `NOSHOTS=1`). The credits are a film too: [credits](credits.md).

**The Flappy campaign's films** (0.6.48): `flappy_intro` plays when a Flappy save is created (`Campaigns.lua` `introFilm`);
`flappy_ending` the FIRST time the last stage of the last zone is beaten, before its results (`FlappyMapState:_play`). Since 0.6.83 it starts as soon as the Evil Monster lands in the quarry, after a white flash, not at the goal.
After those results comes the "Adventure unlocked" screen ([flappy-campaign](../gameplay/flappy-campaign.md#the-end-of-the-campaign-0683)), which leads to creating an Adventure save, whose intro starts where this
film ends. With Adventure already open there is no screen: straight to creating the save, or to the map if one exists (`FlappyMapState.hasStorySave`). Repeating the stage never replays it. They can be
watched again only in the Film Test (not in the Collection).

**Pre-level films:** a world can name a film to play the FIRST time a level is entered (`Worlds.LIST` `films =
{ [level] = film }`, `Worlds.film(id)`). `StoryMapState:_play` plays it through `story_film` and its `onDone` enters
the level (`StoryMapState:_start`); the save notes it as seen (`films`, see [save-data](../architecture/save-data.md))
and a level already cleared never plays it. Today: `chase` before `huida_del_espejo`, `lair` before `ruta_del_espejo`.
- **The chase links into the lair:** in the story `huida_del_espejo` ends in a scene inside the level (no finish;
  [story-mode](story-mode.md), `src/story/RunOut.lua`) that fades to black straight into `lair` and then the boss
  level, with no results screen or map in between; `lair` opens with the end of that same run.
- **Into the level's music:** `films.json` `next` = the level's track. The film's LAST scene is written in that
  track's tempo and key and ends on what the track's intro starts with, at its level (`chase` → `mirror_chase`: 174,
  a C# pedal; `lair` → `volcan_2`: 172, an A pedal with its B♭). The score has no tail, and `StoryFilmState:_finish`
  starts the `next` track instead of stopping the music; the level asks for its own track, finds it already playing
  and keeps it (harness `story_film` `enlace`).
- **Real physics:** in these two films the monster and the Reflection are ACTORS (`src/story/Actor.lua`): a real
  `PlayerAdventure` inside the set, driven by scripted inputs (`mx`, `crouch`, `jump()`) through a stub `Input`, the
  way the Mirror boss drives its body. So walking, braking, jumps and the double jump (and their sounds and
  animations) are exactly the game's. The edge is the game's [contrast edge](../art/contrast-edge.md). Only what
  is magic in the game too is scripted: the floating mirror, the dive and the pounce.
Test saves to watch them: `python3 tools/story/test_saves.py 2=lluvia_pinchos 3=huida_del_espejo` (overwrites those
slots; the films stay unseen, so re-run it to watch them again).

## Data-driven: how many bosses and shards there are is never written in a film

Since 0.5.99 (the user, below) the films take every count and place from data:
- `common.lua` `K.targets()` = one target per boss of the catalog (`Shards.BOSSES`, `assets/story/shards.json`, in story
  order), found in `Worlds.LIST`: a world's boss stands by its castle (`castle`, drawn by the map via `filmBoss[w]`),
  a mid-island boss (none since 0.5.100, when the Snowball Boss got its own island; the support stays) by its node
  with its map art (`art` = `nodeBoss` of `overworld.json`, drawn by `K.drawExtras`); `normal` (its normal enemy before the shard) comes from the catalog.
  `K.count()`, `K.all(v)` (one value per boss), `K.mirrorWorld()` / `K.volcanoXY()` (the world whose boss drops the
  FINAL shard), `K.FINAL` (that shard's id), `K.note(i, n)` (the rising major-scale note of piece i of n, last on the
  top tonic: 7 → 0 2 4 5 7 9 12, 8 → 0 2 4 5 7 9 11 12).
- `K.far()` = the camera of the WIDE map shots: the box of all the land in `overworld.json` (one tile of margin),
  centred between the letterbox bars, zoom = what fits it, at most 0.5 (the old one). With the jungle (7 islands) it
  is ~0.33: everything is smaller than before.
- `films.json` `plus = { bosses = n, shards = n }`: a scene that goes one by one lasts `beats` + n per boss / per
  shard (`scatter` 2 + 1/boss, `fury` 2 + 2/boss, `pieces` 2 + 2/shard, `shrink` 2 + 2/boss). `Film.beats(s)` and
  `story_music.py` `scene_beats(s)` compute the same.
- `story_music.py` reads the catalog too: `fit(notes, n, scale)` stretches (or shrinks) a melody written for 6/7 to
  `n` notes keeping its first and last (inserts the scale note nearest the middle of the widest leap); `rise(n)` =
  the ending's notes (= `K.note`). With 6 bosses it gives exactly the old notes; the descending bells of `scatter` walk
  the A harmonic minor scale down to G#; `fury`'s roots, the chase/lair bells and the `shrink` bars (one map-theme
  bar per two bosses, the dominant after them) follow `n`.

## Film test (secret, 0.5.112)

The user (2026-10-30): "un test de cinemática, de esta forma podré ver las que quiera cuando quiera", including "las
microcinemáticas in-game del Mirror". `src/states/menu/FilmTestState.lua` (state `film_test`), entered from the secret
DEBUG MENU ([menus](../architecture/menus.md#debug-menu-secret); before 0.5.163, from the sound test with ◀). The list is built from the catalogs, so new films, scenes and bosses appear by themselves:
- FILMS: every film of `films.json` (the ending twice: without and with every splinter — the Groove's ball bouncing
  the wave);
- MAP scenes: `StoryMapState.SCENES` (the Groove's theft, the crabs growing back, the ball breaking) — the map opens
  with `args.scene` / `args.sceneDone`;
- IN GAME: each `outros` race closing scene (the chase's, fast-forwarded to its column), every boss ENTRANCE (world
  bosses and secret lairs: the player is placed in the zone with `BossZones.safeSpawn` — the Mirror's dive and laugh
  among them) and the Crab Mega Mashup intro — `AdventureState` `args.onReady(st)`.
Scenes that read the save use a FAKE in-memory run (`Run.slot = nil`, so nothing is written) and the real one is
restored when the film test opens again. Harness `menu_flow` case `filmtest`.

## Details

- **Cinematics are rendered BY THE GAME** (user's rule: never pre-rendered or animated outside it; real sprites,
  backgrounds, sets, effects): `src/story/Film.lua` (player: scenes, cue events, fades, letterbox bars; with its
  music playing the film clock = the music position), `src/story/Stage.lua` (pieces: `monster`, `laugh` (the Mirror's
  laugh animation), `mirror` / `shard` / `shardSlot`, `orb` + `spark` (the flap as magic: `story/fx/` sprites from
  `tools/art/story/make_story_fx.py`), `flappyBg`, `sky`, `set` + `drawSet` = a REAL LEVEL drawn like the game does (sky,
  tiles, lava, decorations, light mood; every monster drawn in a set gets a halo), `map()` = the world map as a set
  via `StoryMapState:stage()/filmDraw(cx, cy, zoom, o)` with `filmBoss[w]` = boss size override), scenes in
  `src/story/films/intro.lua` / `ending.lua` (+ `common.lua`: the flappies' flight `flutter` / `hero` / `flock`, the Valley's path `valleyY`, the `ocean` with the quarry and its `smoke`, the volcano's `glint`, the hard-edge `wipe` between zones,
  crater and slope measurements, map targets, the carried shards `carry`, the running Reflection `reflex`, the boss's
  floating mirror `portal` and floor `mark`), state `story_film` (`StoryFilmState`: `{ film, xtra, onDone }`; SKIP = hold any
  button / finger / mouse for 1 s, hint `story.skip_hint`). Intro plays when a NEW save is created
  (`StorySlotState:_open`); ending after the final shard; `chase` / `lair` before their levels (above).

- **TIMING = `assets/story/films.json`** (per scene: bpm, beats, `cues` in beats, `in` = cut|fade|white; per film `next` = the level track it hands over to): the ONE
  source for picture and music. `tools/music/story_music.py [intro ending]` reads it and composes ON it → catalog
  `story_flappy_intro` / `story_flappy_ending` / `story_intro` / `story_ending` / `story_chase` / `story_lair` (`assets/music/story/`, no loop; verified by numbers only: track = film length,
  hits land on the cues). Change a time in films.json → regenerate the music (+ `levels.py`). Material: the map tune
  (= the monster), "la llamada" on the music box, the mirror motif + the Mirror boss theme's head in A minor (= the
  Reflection); the ending is in A major and its rising notes (one per shard, `rise`) are the pitches the `storyClink`
  sfx sings (`K.note`).

- Sets: `assets/story/sets/crater.json`, `ladera.json` (the volcano slope at dusk, like `huida_del_espejo`; a ditch
  and a lava lake), `ladera_noche.json` (the same at night, like `ruta_del_espejo`) (`tools/levelgen/make_sets.py`;
  real levels, they open in the editor). Sounds
  `assets/sounds/story/` (`tools/sounds/story.py`, ids `story*`, `shardDrop`, `shardGet`).

- Harnesses: `story_film` (both films through the real state, durations, music clock, skip; 3 captures per scene;
  `XTRA=1`), `story_flow` (`fragmento`, `fragmento_jungla`, `final`, `migrar`). Contact sheets: `FlappyMonster_pruebas/historia/`.

## History and decisions (dated notes)

Kept because they record WHY things are the way they are and what was tried and rejected. Where a note
conflicts with the sections above, the sections above describe the current behaviour.

- User's verdict after watching (3.68.2): "incredible"; fixed on request — (1) Flappy → volcano TRANSITION: the Flappy
  background slides away with its edge and the real (meadow) sky appears, a glint far away, then a cut to the WORLD
  MAP: the monster flaps across the sea from the Meadow to the volcano (the old crossfade into the volcano sky "didn't
  feel right"); cue beats unchanged, so the music still fits. (2) The monster is almost black: inside a set it gets a
  thin light-blue RIM (`Stage.monster` silhouette at 4 offsets; `o.outline`) — since 0.5.211 every shot is an `Edge.scene`
  ([contrast edge](../art/contrast-edge.md)); `o.outline` no longer forces anything, `outline = false` removes it (the reflection). (3) REFLECTION = `K.reflect(x, y, o)`:
  the monster's real mirror image (same pose, flipped, smaller with distance, moving the opposite way), drawn into a
  canvas and cut to the GLASS SHAPE with a mask shader, glass sheen on top. (4) Monster poses as in the levels
  (`K.pose`: idle = frame 3, walk = 3↔2 at 8 fps + puff + 'step' every other frame via `K.steps`, rising 2, falling
  1↔3 at 6 fps, crouch 5 at the SAME centre — it used to be pushed 18 px into the floor; `K.hop` = idle the moment
  it lands). (5) BEFORE its shard each boss is its NORMAL enemy (`K.NORMAL` then; today `normal` in shards.json, drawn by `K.drawExtras`): Gummy, Crabby
  (no claws/spike), the ship small, a snowball, Icy Crabby with its small claws, Gloomy Crabby; after shrinking too.
  Still open (user's optional idea): Evil Monster sprites standing outside its ship, the shard summoning the ship.
- 3.100.0 — the user: going from the level before the chase to the chase, and from it to the Mirror boss, was
  "anticlimactic" — "out of nowhere the Mirror is chasing me, and in the next one the boss is already there"; asked for
  short films between those levels, like the intro and ending. Made `chase` (the monster climbs the slope with its six
  shards; a laugh; the Reflection dives from a floating mirror behind it with the centre shard, laughs, eyes the six
  and crouches to pounce; it flees, jumps the lava ditch, the pounce misses by a hair) and `lair` (the end of the run:
  a double jump over the lava lake; the Reflection stops at the shore, laughs and shatters away; night falls; the
  centre shard glints far off, the laugh echoes, a trail of floating mirrors lights up toward its lair; the monster
  breathes deep and walks into the dark). Rejected on the way: the six shards circling at shoulder height read as
  WINGS (the monster has none) → they are a small ring ABOVE its head. Not yet watched by the user.
- 3.100.1 — the user watched them: (1) the film music did not lead properly into the level's music → each film's
  last scene now plays in the level track's tempo and key and hands over to it with no gap (above); (2) in `chase` the
  shards must NOT be there from the start: the monster takes them out, then they glow — and "fix the glow" (it was a
  square behind each shard) → the glow is now the shard's own shape, added in light around it, plus a few sparkles;
  (3) `lair` was confusing ("why are there mirrors in the sky?") → rewritten: at the lava lake the Reflection stops,
  laughs and jumps into a floating mirror that flies away into the distance (its lair); at night the six shards come
  out and line up pointing that way, the seventh answers with a glint far off, and the monster follows them; the
  trail of floating mirrors is gone; (4) a decoration was floating: `lava_vent` is a sub-cell decoration placed
  without `sub` (it went to sub-cell 1, half a tile up) → `make_sets.py` now gives it one; (5) the movement felt
  simulated → the actors (above). Also rejected on the way: a tight ring of shards over the head still grouped them
  in threes that read as wings → an evenly spaced arc above the head, like a floating crown.
- 3.100.2 — the user: "all good"; only, in `chase`, the monster and the Reflection dipped a little into the lava ditch
  when jumping it → they jumped too early (a single jump landed with the back of the body over the lava); they now take
  off right at the edge. Harness `story_film` `lava`: no actor sinks below the floor (the old timing sank 23.5 px).
- 3.101.1 — the user: when the chase starts both must PUT AWAY their shards (they kept running with them out) → in
  `chase` `run` they fly back into their bodies (`K.carry` `out` going to 0; the centre shard too); in `lair` nobody
  has them out until night, when only the monster takes its six out, once the Reflection is gone, to guide it. And in
  the in-level outro the Reflection could end up IN FRONT of the monster → `Chase:startOutro` makes it shatter and
  reappear behind if it was ahead, and in `outro` it never overtakes (harness `story_flow` `enlace` starts it ahead).
- 3.101.2 — the user: in `lair` the change from dusk to night was "brutal, like a cut, a stumble" (it came in from
  black with another camera and the monster put back in place) → `night` enters with a `cut` but it is the SAME shot
  (camera and monster where `escape` left them) and the dusk set dissolves into the night set over `DUSK_OUT` beats;
  `follow` starts from that camera and pans smoothly. And the level music must fade WITH the fade to black at the end
  of the chase outro → `RunOut` lowers it to zero in the same 0.7 s (`Sound.musicVolume`).
- 0.5.99 — the jungle's boss (the Giant Rhino Beetle) got its shard (id 8, third in story order) and the user asked:
  "haz que tanto la cinemática como la canción no estén hardcoded: si algún día decido añadir un pack de expansión
  con más mundos y bosses, no requiera reescribir todo esto… mi filosofía siempre ha sido pensar siempre en el
  futuro" → the catalog `assets/story/shards.json` and the data-driven films above (targets, counts, `plus`, `fit`,
  `rise`); the hard-coded world numbers (the volcano was `bossXY(6)`), the "six"/"seven" loops, `K.NORMAL` and the
  snowball special case are gone. The intro is now 53.4 s and the ending 54.8 s; the four film tracks were regenerated
  (verified by numbers only, NOT listened to). The wide map shots zoom out to fit the 7 islands (`K.far`): the user's
  verdict on how small the bosses look there is pending.

- 2026-12-18 (story review, [story-integration-review-2026-12](../design/story-integration-review-2026-12.md)): a shard
  can POWER a machine instead of growing its finder (`shards.json` `powers`; the Evil Monster's ship): in `fury` and
  `shrink` it stays at full size and its size is its energy, drawn as a halo of its island's colour
  (`assets/images/fx/light_halo.png`, `C.drawExtras`), with smoke when it goes out. The Coast's and the Caves' bosses
  on the map and in these films were still the Mega Crabby / Mega Gloomy (secret bosses since 0.5.101-0.5.237); now the
  Giant Pufferfish and the Giant Hopper, with their normal enemies before the shard. The ending's wave also shrinks
  the Queen, the Scorpion and Tifón (`StoryMapScenes.CRAB_ART`). Not watched by the user yet.

- 2026-12-18: **"Al otro lado del cristal"** (`mind`, `src/story/films/mind.lua`), before the epilogue (the mind level),
  the first time its crater node is entered; 53.5 s, five scenes, each with ANOTHER CAMERA (the user: "a really tuff
  cinematic, better than the others, with shots from different perspectives"):
  - `crater`: the wide shot, with a slow push-in;
  - `close`: the close-up, where the reflection hops late, then stops and inverts into the Reflection;
  - `inside`: the reverse shot from INSIDE the mirror. The flipped crater is seen through the glass (drawn inside
    `Stage.mirror`'s glass mask, because its frame has an opaque backing) and through the Mirror's look
    (`MirrorMind.apply`). The monster's face is covered by `MirrorMarks.cluster`, and the Reflection is huge in the
    foreground and laughs;
  - `crack`: a low, shaking shot where the glass cracks three times on El Monstruo's beat;
  - `dive`: the camera pushes ×16 into the glass, the aberration and wave grow, and it ends in static.

  The shots are drawn to a canvas and put on screen ZOOMED around a point (`shot`: nearest filter, never rotated). Its
  music `story_mind` is assembled from the game's own tracks (`tools/music/credits_music.py mind`, from each scene's
  `src`: the mind theme's intro and two loop sections, then El Monstruo's theme and climax). Verified by numbers only, not
  listened to; not watched by the user. In the Collection's CUTSCENES tab and the Film Test.

- 0.6.48 (2026-12-23): the user: "procede con todos los films y cinematicas faltantes, luego tambien procede a arreglar la
  cinematica de introduccion actual del modo aventura para que haga la correcta transicion y que se muestre lo que paso con
  el evil monster". Built from the [prequel's design](../design/flappy-prequel.md#films):
  - `flappy_intro` and `flappy_ending` (new);
  - the intro no longer opens with the old pipes: `quarry` continues the Flappy ending and shows that the Evil Monster
    survived; `salvage` (new) shows him powering his wreck with the shard. His ship is not on the map until its turn in `fury`;
  - the ending's `home` goes back over the campaign's zones instead of the old checkered background. The zones change
    behind a hard edge that crosses the screen, never a crossfade (the verdict of 3.68.2 on mixing two skies).

  Fixed while looking at captures: the Evil Monster's eyes lit up on top of the engine; the raid's prey sat on the cannon's
  mouth; `horizon` began with a jump cut (now a camera pan). The piloted `Player` / `Pipe` helpers (`flappyRig`…) are gone
  from `common.lua`. Music by a fresh agent, numbers only. **Not watched or listened to by the user yet.**

- 0.6.50 (2026-12-23), after watching them. The user's words and what was done:
  - "a veces el evil monster [...] usa el pack de animaciones del monstruito normal cuando debería usar los suyos": his film poses had the
    normal monster's flat head. Rule: **the Evil Monster ALWAYS has his own domed head**, also when he laughs, in every fight.
    `film/evil-Sheet.png` is now a full pack (17 poses of 13x16, `make_film_props.py`), by name in `evil.lua` `FRAME`.
  - "los ojos brillantes en la ocuridad salen salen en un lugar diferente de donde luego sale el monstruito [...] se ven mucho más grandes":
    `Evil.eyes(x, y, open)` draws the exact pixels of his eyes for a body standing at (x, y); the light then shows him in that same place.
  - "en la cinemática de inicio del modo aventura, la máquina se ve completa [...] debería, con los pedazos de basura de la máquina
    primera, construir la máquina más chiquita pero más poderosa": the wreck is five loose pieces (`Evil.piece`); `salvage` builds the ship in three stages
    (`Evil.ship` 1-3) and the shard turns it into the real one (4). `Evil.wreck` is gone.
  - "el final de la cinemática del modo Flappy y el inicio de la cinemática del modo aventura es un poco redundante": the claw and
    the eyes moved to the end of the campaign (`alive`, instead of `horizon`); the intro lost `quarry` and opens on the glint. The glint is only in the intro.
  - "la cantera en el modo aventura del juego es bastante diferente": one quarry everywhere. The campaign's drawing and the set `cantera`
    take the earth, stone and planks of `cantera_dinamita`; the level gets their cranes, carts and the machine's pieces as decorations.

  Music of both by a fresh agent, numbers only. **Not watched or listened to by the user yet.**
