# Contrast edge

A light or dark edge that separates characters (the player, enemies, bosses, items) from whatever is behind them,
only where they get lost. It replaced the level-flag white silhouette (0.5.211; design and plan archived:
[design](../design/archive/entity-edge-shader.md) · [plan](../design/archive/entity-edge-shader-plan.md)).

## What

Two modes, chosen in Settings → ASSIST → **EDGE / BORDE** (`Settings.edge`):

| Mode | Default on | How |
|---|---|---|
| `shader` | PC (Windows, macOS, Linux) | **Per character, whole sprite** (0.5.213; measurement rebuilt 2026-11-15, see «How the shader mode works»). Characters draw into their own transparent canvas and, once more without side effects, their NUMBER into an ID canvas. A measure pass (rebuilt in 0.6.82) asks two questions about the character's OWN pixels, in the colours the eye gets: how much of its OUTLINE is lost against what is behind, and how much of its whole FIGURE stands out. The edge goes on when the outline is lost AND the figure doesn't read, with one yardstick for the monster (`WHOLE`) and a laxer one for everybody else (`OTHER`); it fades in `FADE` s; that state lives in a tiny GPU texture (nothing is read back). The composite draws a 2 px edge around the WHOLE sprite with that alpha: light on a dark background, dark on a light one. |
| `simple` | Android, Switch; any device without shaders | 8 offset copies of the body in one flat colour (`src/fx/Silhouette.lua`), LIGHT only, 0.3 s fade per character. Since 0.6.82 it LOOKS at what is behind, without shaders (see «How the simple mode works»): the monster gets it when enough of what is behind its body is dark; of the rest, only the dark-bodied types (`edgeDark`) can. In `dark` levels, besides, only where a flashlight or a player's halo reaches. |

Nothing is gameplay: no server change, no protocol change.

## Files

| File | Role |
|---|---|
| `src/fx/Edge.lua` | the module: `mode`, `draw`, `direct`, `over`, `simpleKind`, `open / begin / finish`, `scene`; the shaders `edge_id`, `edge_measure`, `edge_decide`, `edge_composite` |
| `src/fx/Silhouette.lua` | the simple mode's copies (`draw`, `around`) and `on` / `dim`; the forced edge of the results screen |
| `src/world/level/SceneLayers.lua` | routes edged entities and the actors into the character canvas, runs the composite, returns the final canvas |
| `src/fx/Darkness.lua` | `build` / `apply` / `lightCanvas(level)`: the light is computed BEFORE the composite |
| `src/world/entities/base/EntityTypes.lua` | the `edge` trait (default by category) and the render wrapper that calls `Edge.draw` |
| `src/player/PlayerRender.lua`, `src/player/OnlinePlayer.lua` | the player's body through `Edge.draw`; stars, bursts, name, crown, tags through `Edge.direct` |
| `src/story/Film.lua`, `src/story/Stage.lua`, `src/story/Actor.lua` | every film shot is an `Edge.scene`; a set (`Stage.drawSet`) opens its own scene inside |
| `src/story/LiveStage.lua`, `src/story/films/credits.lua` | the credits hand their background to the stage (`opts.background`) |

## Data

- Entity trait `edge`: on by default for the categories in `EntityTypes.EDGE_DEFAULT` (`Enemigos`, `Jefes`,
  `Objetos`); off for `Trampas`, `Mecanismos`, `Directores`, `Flappy`. A type overrides it with `edge = true / false`
  (definition or class). Data enemies: `"edge"` in the JSON (enemy editor: «Borde de contraste»); an old `"darkEdge"`
  reads as `edge = true`.
- Values (in `Edge.lua`; they come from the exam below, don't tune one alone: change it and run `edge_exam`):
  - `WHOLE` { 0.20, 0.14, 0.80, 0.87 } for whoever must be read WHOLE (players and film monsters: anything that is not an
    entity, or `owner.edgeWhole`), `OTHER` { 0.50, 0.38, 0.30, 0.38 } for entities: share of the outline lost that turns the
    edge on / off · share of the figure seen below which it goes on / above which it goes off. In between it keeps what it had.
  - `T_LO` 2.5 / `T_HI` 6.5: the difference (below) that can't be told apart / that is seen well. `FLARE` 0.025: the room light a
    screen reflects, added before comparing (near black everything looks alike).
  - `HOLD` 0.6 s: a decision lasts at least that long. `FADE` 0.3 s, `W` 2 px, `MAX_A` 0.9, `LIGHT` white, `DARK` navy.
  - `DEPTH` 9 px (how far inside the rim the outline test looks: past a 1-art-pixel dark border, into the body), `L_LO` 0.12 /
    `L_HI` 0.3 (light here: doesn't count / counts fully — a `dark` level's ambient is 0.055, so nothing is revealed outside the
    flashlight), `SLOTS` 255 character numbers (when they run out, the one longest undrawn is reused). Internal: `K` 12
    (tiles per side of a character's zone), `MAXI` 15 (samples per tile side: zones up to 180 px are read pixel by pixel,
    bigger ones every 2-3 px with the neighbour test widened to match).
- **Light sources get no edge** (the user, 2026-11-12: the cave Hopper with its lantern IS the light): `Edge.selfLit(e)`
  = the entity's `lights()` gives a light centred on it this frame (inside its box with a margin). Lights it gives far
  away (the Mortar's fireballs) don't count. Generic, for any type with `lights()`.
- The level JSON field `outline` is still read but does nothing.

## How the shader mode works

Per scene (`SceneLayers.draw`, a film shot `Edge.scene`, a set `Stage.drawSet`), between `Edge.begin/open` and
`Edge.finish`:

1. **Draw.** `Edge.draw(owner, x, y, fn)` draws the body into the character canvas, then once more with the `edge_id`
   shader into the ID canvas (red = the owner's number, `replace` blend: the one drawn last wins where they overlap,
   as in the character canvas). Its ZONE is its outer bounds (or `edgeW × edgeH`, default 100 × 130, around x, y) plus
   a margin of `max(16, 0.4 × size)`, in scene pixels; the same owner twice in a scene gets one zone covering both.
2. **Measure** (`edge_measure`, into a 192 × 192 canvas, `rgba16f` when available). Each character gets a cell of
   K × K = 12 × 12 fragments; each fragment walks its tile of the zone (clipped to the scene). Colours are compared as they
   reach the EYE (`eye()`): water tint of the place (`waterOf`: it is painted later, over everything) × light map per channel
   → linear light + `FLARE` → CIELAB with the hue axes at 30 %.
   - OUTLINE: a sample outside every character with one of ITS OWN pixels (its number in the ID canvas) `band` px away.
     LOST by `1 − max(difference of that rim pixel, of the owner's pixels 3 / 6 / 9 px further in)` against the background at
     the sample (`smoothstep(T_LO, T_HI)`), times `smoothstep(L_LO, L_HI, light)`.
   - FIGURE: every one of its own pixels, against the scene pixel right BEHIND it.
   Other characters never count: not their outline, not their body.
3. **Decide** (`edge_decide`, one pixel of the 256 × 1 state texture per number, ping-pong): sums its cell; lost ≥ on AND
   seen < on → wants the edge, lost < off OR seen > off → doesn't, in between (or no outline seen this frame, or changed less
   than `HOLD` s ago) → keeps what it wanted; alpha moves towards it by `dt / FADE`; the colour is light when ≥ 60 % of the
   outline has a dark background, dark at ≤ 40 %, kept in between. State: r = alpha, g = light edge, b = wanted, a = how long.
4. **Composite** (`edge_composite`): every transparent pixel with a character pixel within `W` px takes that pixel's
   number and blends the edge colour with its alpha × `MAX_A`. Then `Edge.over` content goes on top.

Cost of 0.6.82 against the version before (Mac, GPU-synced, `edge_exam BENCH=1`): the same within noise (3.5 / 3.6-3.9 ms a whole frame of
`fortaleza_malvada`, 7.6-7.9 / 7.5-9.4 `laberinto_submarino`; the simple mode, 1.9 / 2.8). Older: Cost (this PC, Vía Estelar, GPU-synced): ~1.0 ms per frame vs 0.95 ms before the 2026-11-15 rebuild, +2 draw calls per
character. Not yet measured on Switch / Android (they default to the simple mode).

## How the simple mode works

1. Every `PEEK_T` (0.25 s), right before the characters are drawn, `Edge.peekScene` (called by `SceneLayers`) copies the scene very reduced — one
   point per 16 px (`PEEK`): 80 × 45 — and multiplies it by the light map. One draw, no shader.
2. `PEEK_WAIT` (3) frames later `Edge.peekRead` reads it into memory. Not at once: reading a canvas the GPU hasn't finished makes the
   game wait for it.
3. Per character and copy, `Edge.behind` gives the share of points behind its box that are DARK (lightness under a limit, same `FLARE` as the
   shader, water tint added). `BEHIND_WHOLE` { 23, 0.36, 0.26 } = the limit, the share that turns the edge on, the share under which it goes
   off; `BEHIND_DARK` { 20, 0.60, 0.45 } for entities with `edgeDark` (class field, or a function: Magma Gummy, Lava Crabby, the
   volcano Hopper). Any other entity: never. `HOLD` as in the shader mode.
4. Where there is no copy (film shots, a level just opened by other means): the old rule, `Edge.simpleKind`.

A new enemy with a DARK BODY: `Class.edgeDark = true`, or it will have no edge on Switch / Android.

## SP / server / client

Same code in single player, the online client and every demo (menu background, intro card, credits): it all goes
through `SceneLayers`. The server never draws. Online hit-stop (`reuse`) redraws the composited canvas of the last
real frame.

## How to extend

- **A new character type**: nothing. Its category decides; set `edge = false` if it is not a character.
- **A render that draws things that are not the body**: `Edge.direct(fn, ...)` for what goes BEHIND the characters
  (shadows, the floor, the back stun stars) and `Edge.over(fn, ...)` for what goes ON TOP (front stars, names, tags, bars,
  spotlights, target marks, weather). In shader mode `over` draws into a third canvas laid over the composited scene.
  Additive drawing into the empty character canvas would be read as a sprite. `BossFx.target/sleepZ/anger` and the front
  `stars` already go `over`, the back `stars` `direct`.
- **A render with side effects** (records deltas, emits particles, uses `math.random`): fine. In simple mode the 8
  copies run with the owner's fields snapshotted and restored, `Particles.emit` muted and a separate RNG. An `Edge.draw`
  inside the copies, or of the same owner inside itself (a subclass calling its base render), draws without copies.
- **A subclass with its own `render`** is wrapped too (`rawget`), so it gets the edge in both modes.
- **A new scene that is not a level** (a film shot, a screen with characters): wrap its drawing in `Edge.scene(fn, o)`;
  characters drawn by `Edge.draw` inside get the edge (only when drawn on that scene's canvas: a reflection or a boss's
  own canvas keeps its draws). `o.simple = 'light'` forces the simple mode's edge (films); a level drawn inside
  (`SceneLayers`, the credits) suspends it.

## Tests

**`run.sh edge_exam`, the exam** (0.6.82): the monster in 82 real spots judged BY EYE before looking at what the shader said
(`tools/tests/edge_exam/juicio.txt`: 42 need the edge, 40 don't; many are borderline on purpose) — 9 of 10 must agree — and a
walk through 8 levels in which no change may be undone within half a second; in both modes (85 % is enough for the simple one). Editing a level can move what is behind a spot: look
at the spot, then correct its line. `DUMP=1 PART=1/5 SPOTS=36` (the 5 parts at once, 10 s) saves some 4,100 screens and
7,000 characters of every level for `exam.py`; `EDGED=1` with the edge drawn. `CENSUS=1 PART=1/5` compares
the two modes on two characters of every type of every level and on random spots of the monster.

`run.sh edge_look` (all cases: modes, simple rules, side effects, the trait, the setting, the composite pixel by pixel,
scenes, nested sets, the credits background; since 2026-11-15 the real level and the real sprite: `estelar` — Vía
Estelar, the monster on the night sky with the edge every frame while still and with the camera shifted 0..23 px, a
Star Gummy pressed against it without one —, `monstruo_estelar` — the monster sprite at ×6 in 3 poses × 12 positions
on five backgrounds: starway navy, near black and cave grey edged, mid grey and light not —, `cruce` — two
characters whose zones overlap, each judged by its own pixels —, `de_dia` — a forest level by day, no edge on the
monster or the first five edged entities; `SHOT=1` captures five levels in both modes). `Edge.measureOf(owner)`
returns the last measure (outline pixels, lost share, dark-background share, share of the figure seen) for tests. `mechanics` `filo_propio`,
`tapa_base`. `level_shots EDGE=simple`, `perf EDGE=shader|simple`.

## Decisions and history

- 0.5.348: in simple mode, with the atlas, the character is drawn ONCE recording (quiet, like the copies) and the 8 copies
  are replayed from the record (`Atlas.replayFlat`), instead of running its draw code 8 more times
  (docs/testing/performance.md § Outline copies recorded once). All 8 copies are now the same picture; before, a draw
  that used the random generator could jitter between copies (each copy had its own quiet random).

- 0.5.346: in simple mode the 8 copies no longer set the `silhouette_flat` shader when the scene has the draw atlas: they
  draw each image's flat copy with the tint as the color (`Atlas.flatBegin`, docs/testing/performance.md § Atlas). Same
  picture (alpha within 1/255), and the copies batch with everything else instead of 2 draw calls per character.

- 3.68.x: the white edge of the monster was 8 offset white copies, on or off for the whole sprite by level flags;
  `darkEdge` added a warm edge to two volcanic enemies. It "worked, but not very well" (the user, 2026-11-12).
- 2026-11-12, the user's idea: a reusable per-pixel shader comparing each character with what is behind it. Chosen
  approach: the layer pass (one composite) over per-sprite shaders (would need hooks in every render). The user
  asked for both edge colours, the cinematics and the intro card on the same system (no forced `outline`), and a simple
  mode for modest devices switchable in settings.
- **Rejected (the user, 2026-11-12):** a dark edge on snow by day in simple mode. "The Gummies and snowy Hoppers
  already have dark outlines in the sprite exactly for that; it doesn't help and doesn't look quite right." Simple mode
  only draws the light edge; shader mode doesn't edge them because their outline already contrasts.
- Measured on PC at 1280×720: draw time shader / simple: menu 4.2 / 2.7 ms, a level 4.0 / 2.7 ms, a boss 4.8 / 3.0 ms;
  textures +7 MB (the character canvas and the scene's partner). Not yet measured on Switch / Android.
- Final review (2026-11-12) found and fixed before release: films lost the forced simple-mode edge (a `local` declared
  after use), nested `Edge.draw` crashed in simple mode, the light map stayed stale when a level left darkness (scenes),
  subclasses with their own render had no edge in simple mode, overlays (front stars, names, spotlights) went UNDER the
  characters in shader mode (→ `Edge.over`), and draws into another canvas inside an open scene were stolen.
- 0.5.212, the user: "it should need much more darkness to trigger" → `T_LO` / `T_HI` 0.08 / 0.22 → 0.03 / 0.10. The
  near-black monster now only gets the edge against an almost black background (caves, dark levels, the darkest night
  skies); medium contrasts (dusk, night mountains) no longer get a partial edge.
- 0.5.213, the user: "make it the whole sprite, I'm not convinced by only the darker parts: it does it or it doesn't
  (but with the fade)". Shader mode now decides per character (share of the outline lost ≥ `NEED`) and draws the
  whole outline with a fade kept on the GPU per character number. The simple mode already worked like that.
- Not judged by a person yet: the look, the thresholds (partial edges at medium contrast, e.g. the intro card at dusk),
  and the frame rate on real devices.
- 0.5.214, the user: "the shader must not only compare luminance but also the colour contrast — both dark but a
  different enough colour: no edge — and separate the enemies' dark border (almost all have one) from their coloured
  body". The contrast is now max(luminance difference, Cb/Cr colour difference × `CK`); the outline is judged as before
  but with that contrast, and the BODY (the sprite minus its dark perimeter pixels) is compared pixel by pixel with what
  is behind it: if half of it stands out, no edge. A red Gummy with a black border in a dark cave: no edge; the
  monster (black with a small white face): still edged. `edge_look` `cuerpo_color`, `cuerpo_igual`, `color_puro`,
  `cara_clara`. Not judged by a person yet.
- **2026-11-15, the user's report** (Vía Estelar, the black monster on the near-black navy night sky, `light: "none"`):
  "the outline isn't working right: in a dark place I DON'T have it; sometimes it appears and sometimes it doesn't in
  the apparently exact same place and moment; and it DOES appear when it's not needed, not only on me, on other
  entities too". Causes found (`edge_look` reproduced all three before the fix):
  1. The 0.5.214 BODY test counted the monster's white face as "body that stands out": with the face, ~half of the
     non-border pixels contrast, so `VIS` (50 %) judged the monster visible and switched the edge off exactly where it
     was needed (starway navy 20,18,54: never; near black: on or off depending on the walk pose — the flicker).
  2. The measure read 24 × 24 loose samples spread over the zone: the 2 px outline band got a handful of them, and
     which ones changed when the character or the camera moved one pixel.
  3. The zone counted every character inside it: a neighbour's outline and body decided this character's edge (an
     enemy next to the dark monster got an edge it didn't need; the monster next to a bright enemy lost its own).
  Fix: the measure is now per pixel (K × K fragments per character), only the owner's pixels count (ID canvas), and
  the body test became "is there contrast at the rim or up to `DEPTH` px inside it" — a thin dark border with a
  coloured body still reads as visible (`cuerpo_color` keeps passing), the black monster doesn't, its face only
  "recovers" the outline right around it. Hysteresis `NEED` / `NEED_OFF` and on the light / dark colour. Removed:
  `BORDER`, `VIS`, the 24 × 24 grid. Before / after captures: `FlappyMonster_pruebas/filo_contraste/`. Not judged by
  a person yet: the look in motion and on real devices.
- **0.6.82, the user (2026-12-30):** "that shader almost NEVER works as it should: it almost always turns the edge on when it is NOT
  needed, and when it IS needed there is no contrast at all […] often it doesn't put the edge on the monster in front of a very dark
  wall or background where only its face shows, and it does when it is far more visible". He asked for a rework with "a super exam of
  thousands of screens". Done like that: thousands of random spots of all 115 levels, cropped without the edge; a sample
  judged by eye, blind; and the formula fitted to it. What was wrong:
  1. The difference was between RGB numbers, not what is SEEN. Blue night skies where the monster reads came out as "lost"; dark
     earth, stone and brick, where only the face shows, did not. In the middle zone it was a coin toss (57, 67, 40, 32 % edged).
  2. Coloured light counted as grey, and the water tint didn't count.
  3. Only the outline was looked at: a white-bodied Crabby got an edge for its thin black legs.
  Of the 82 judged spots the old shader got 68 (11 missing, 3 superfluous), the new one 78 (3 and 1); on the walk, 6 flickers → 0.
  About 21 % of the monster's spots and 2 % of everybody else's now carry the edge.
- Rejected on the way (0.6.82): plain CIELAB with the hue at full weight (black on saturated navy brick measures as very
  different and looks the same; slate grey the opposite) — the hue at 30 % agreed best —; one yardstick for all (the monster needs
  the edge long before a Crabby does).
- **0.6.82, the simple mode** (the user, the same day: "check the simple edge of Android and Switch too, to make sure it behaves"). The exam
  on it: the rule by level and height put an edge on 1 of 3 enemies that didn't need it, and on the monster it was missing on
  dark stone by day and superfluous in clear nights. Now it looks at the scene: it agrees with the shader on 91 % of the monster's
  spots (82 before) and 99.5 % of the other characters (68); by eye, 72 of the 82 spots (63). Same time per frame on the Mac. An average of the brightness was a bit worse
  than the share of dark points (93 / 94 %).
- Not judged by a person yet: 0.6.82 in motion and on the user's screen (a dim screen hides more than the one it was judged on), and the simple
  mode's copy and reading on a real Switch and phone (F3 meter: a hitch 4 times a second would be the reading → raise `PEEK_WAIT` or `PEEK_T`).
