# Widescreen gameplay and better touch controls (proposal, 2026-12-22)

Status: **built 0.5.352** (A without online, B option 1, bigger sizes); not tried on a phone yet. Written after the
user's Android playtest notes.

## What the user saw

1. On Android the title-screen demo fills the whole screen, but a real level is cropped to 16:9 with black bands at
   the sides.
2. The touch controls are too small.
3. Running is awkward: RUN is a held button beside JUMP, so the right thumb has to hold RUN and press JUMP at the
   same time. Jumping while running is close to impossible on a phone.

## Why the bands exist today

`View.lockGameplay()` (`src/ui/View.lua`) fixes the logical screen at 1280×720 inside a level, so every device sees
exactly the same area. The calls are in `AdventureState` (`if not self.demo`, which is why the title demo is wide),
`OnlineAdventureState` and `StoryFilmState`. Menus already use the adaptive width (720 × aspect, clamped 4:3..21:9).

Facts that matter for widening:

- 1280 px = 20 tiles. A 20:9 phone at 720 logical px high is 1600 px = 25 tiles.
- There are 24 boss zones. Some are narrower than 25 tiles (19, 22 tiles), so a wide view would show outside the
  arena.
- 14 levels auto-scroll (pantano_*, valle_pilares_*, lluvia_pinchos, huida_del_espejo, la_estampida, tren_fugaz…).
  A wider view shows more of what is coming, so they get easier.
- Online, players with different screens would see different amounts: a fairness question.

## Proposal A: widescreen in levels

- Add `View.gameplayWide()`: the same adaptive width as the menus, height still 720. It is used by single player and,
  if the user wants it, online.
- **Boss arenas:** when the camera is held by a boss zone whose width is less than the view, draw bands over the
  part outside the arena. The bands slide in and out over about 0.4 s, eased with the camera (`cameraEase`). The
  bands are drawn in world space at the arena's edges, so they also hide anything spawned outside.
- **Level edges:** the camera already clamps to the level. If a level is narrower than the view, centre it and use
  the same bands.
- **Auto-scroll levels:** keep 16:9 with bands there (a level flag `fixedView`, or automatic when AutoScroll is
  active), so their difficulty does not change.
- **Films stay 1280×720** (they are composed for it).
- **Online:** either everyone uses 16:9 as now (safe), or the extra view is allowed and accepted as a small edge.
  This is the user's call.
- Touch controls then sit over the game instead of in the bands. With the size and alpha options this is how most
  phone games do it.
- Checks: hud_layout and level_shots at 16:9, 20:9 and 4:3; the boss test captures with bands.

## Proposal B: touch controls

**Running with the left thumb.** Options, from most to least recommended:

1. **Push further = run:** the d-pad gets an outer ring. A thumb past about 70 % of the radius runs, and closer in
   walks. The right thumb only jumps. This is the standard on phones.
2. **Auto-run option:** "always run" in the touch settings (a walk is rarely needed).
3. **Double-tap a direction = run** until released.
4. Keep the RUN button but move it so it can be pressed together with jump (a large button, or JUMP+RUN as a single
   "run-jump" button). Least natural.

**Sizes:** the defaults are raised. The pad goes from 30 % to about 38 % of the height and jump from 22 % to about 30 %.
The touch zones get bigger than what is drawn, so a press that misses slightly still counts. The layout editor keeps
60–160 %. A size preset can be added for phones vs. tablets.

## Other ideas (optimization / gameplay)

- Phones: the game draws at the screen's native resolution (`usedpiscale = false`, View only scales). Drawing the
  level into a 720p (or 900p) canvas and upscaling it once would cut GPU fill a lot on 1440p+ phones. Pixel art
  survives, but sub-pixel motion gets coarser: compare captures first. An option for low-end devices.
- (Haptics already exist: `src/core/Rumble.lua` vibrates on mobile.)
- Coyote time / jump buffer audit for touch (touch input is less precise than buttons).

## Verdicts

- 2026-12-22, the user: widescreen yes, **online stays 16:9** ("fair"); run = **push the pad** (option 1).
- Built 0.5.352: `View.gameplayFor` (single player wide, auto-scroll levels fixed), `src/ui/ArenaBands.lua` (bands
  over what a 1280 view never showed, 0.45 s), the RUN button removed (old saved layouts ignore it), d-pad 38 % /
  jump 30 %, overlay alpha 0.38 → 0.5. The 720p canvas idea and the touch coyote audit are still open.
- Note: long ago the user found a 40 % d-pad too big (that was in the bands, at 1280 fixed); now 38 % over the game.
