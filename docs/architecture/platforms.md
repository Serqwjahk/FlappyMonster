# Screens, scaling and platforms (PC / Switch / Android)

The game runs on PC (Linux / Windows), Nintendo Switch (homebrew, LÖVE port) and Android. One code base; what differs
is the screen shape, the input device and how updates reach the device.

**Files:** `src/ui/View.lua` (logical resolution, gameplay lock), `libs/lovesize.lua` (scale + letterbox),
`src/ui/Clip.lua` (clipping that respects the scale), `src/ui/TouchControls.lua` (on-screen controls),
`input.lua` (keyboard / gamepad / touch → actions), `Makefile` + `resources/` (builds: `make lovefile`, `win64`,
`switch`, `switch2` (Switch 2 homebrew with kaiHEN: `resources/switch2/`, see its `dependencies.txt`; runtime, clocks, JIT and graphics path: [switch2](switch2.md)), `android`). **Harnesses:** `touch_layout`, `sp_boss MOBILE=1`, `story_flow` (three screen widths).

Actions (`input.lua`): `move_left`, `move_right`, `jump`, `crouch`, `light` (levels); `nav_up/down/left/right`,
`confirm`, `back`, `pause`, `resume`, `alt` (menus: fixed keys; `alt` is the secondary button, the `{alt}` / `{diff}` / `{del}` of
the hints); `flap` (menus and Flappy mode, which also takes `jump`). The game uses the Nintendo layout natively (on an Xbox pad A / B are swapped: a known open item).

**Remapping** (0.6.16): Settings → CONTROLS → KEYS AND BUTTONS (`src/states/menu/KeysState.lua`) changes the key and the pad
button of every LEVEL action and of the four lanes of the rhythm duel. The data and its rules are in
`src/core/Bindings.lua` (defaults, reserved keys, names); `Input.rebind` puts them into the controls and
`RhythmInput` reads the lanes.
- Choosing a key leaves the action with that one key. If it belonged to another action of the same group, that one loses it;
  if it was its only one, the two swap: no action is ever left without a key. The level and the duel are separate groups
  (the duel freezes the level), so D F J K works for the duel without touching the level.
- MENUS never change, so a player can always get back to RESET ALL. A menu must therefore never read a level action
  (`light`, `jump`…): use `confirm`, `flap`, `alt`.
- Not available: Esc, Enter, 1-6, F keys, Start, Select, the triggers and the sticks (the left stick always moves).
- Pad buttons are stored without the A / B option, which still turns all of them over; the duel's go by position.
- `Input.label` and the icons follow the choice (letters A-Z, 7-0, Ctrl, Alt, L3, R3 have an icon; any other key shows its name).
- An unknown or repeated key in `options.cfg` discards the whole set (LÖVE fails on a key it does not know).
- To add a level action: a row in `DEFAULT` and in `B.LEVEL`, an entry in `controls` (`input.lua`), its text `binds.<id>`.
- Harnesses: `touch_layout` (`teclas`, the rules), `menu_flow` (`teclas`, the screen). Not tried by a person yet.

**No lost presses** (0.6.16): `jump`, `flap`, `crouch`, `grab`, `light` and `special` also count from LÖVE's EVENTS
(`game.lua` → `Input.event`), not only from how the key is at each frame. Before, a press shorter than one frame (slow
devices, a quick tap) was lost, and a second key of the same action did nothing while the first was held. On the touch
screen a finger that lands and lifts between two frames presses its button too (`TouchControls.tap`, stale after
0.1 s, not on the pause button nor from the pause menu). Menus and sticks stay polled. The event and the polled edge fall
in the same frame, so a normal press is never doubled. Harness `touch_layout` (`toques`, `pulsadas`).

## Details

- The game draws in a LOGICAL resolution: height 720, width `WINDOW_W` = 720 ×
  aspect (clamped 4:3..21:9) — 1280 on PC/Switch, e.g. 1600 on a 20:9 phone,
  960 on a 4:3 tablet. Menus and **single-player levels** use it (widescreen gameplay,
  0.5.352: `AdventureState` → `View.gameplayFor(level)`). The view is FIXED at 1280x720
  with letterbox bands (`View.lockGameplay`, undone by `View.unlock` on exit) where every
  screen must see the same: **online** (`OnlineAdventureState`: fairness — the user chose
  this), **films** (`StoryFilmState`: composed for 16:9) and **auto-scroll levels**
  (seeing further ahead would make them easier). In a single-player boss arena narrower
  than the wide view, `src/ui/ArenaBands.lua` slides black bands in from the sides
  (0.45 s, smoothstep) that hide what a 1280 view never showed: the arena, or the
  1280-wide strip centred on it when the arena is narrower than 1280 (as before); they
  also cover, at once, the void beside a level narrower than the screen. Drawn inside
  the zoom, under the HUD; draw-only (the camera is unchanged). Harness `sp_boss BANDS=1`.
  [Design](../design/widescreen-and-touch.md). `View.apply()` in `love.load`/`love.resize`. `main.lua` sets it in `love.load` AND `love.resize` (the
  PC window is resizable; Android rotates). **Never compute layout from
  `WINDOW_W/H` at file load time** (a `local X = WINDOW_W - ...` at the top of a
  module keeps 1280 forever): compute it when drawing (see
  `OnlineRoomState:_layout`, `ModeSelectMenu` `fit()`/`panelX()`).

- `lovesize` scales/letterboxes and sets a SCREEN-pixel scissor. So:
  (1) when rendering into a canvas, `love.graphics.origin()` AND
  `setScissor()` first, restore after (scene canvas in Adventure/Online states,
  level thumbnails in ModeSelectMenu); (2) to clip UI use `src/ui/Clip.lua`
  (`Clip.push(x,y,w,h)` / `Clip.pop()`: transformed + intersected scissor).
  Don't use stencils (Switch/Android backbuffers may lack a stencil buffer).

- Mouse/touch → logical coords in `main.lua` with the same scale as lovesize.

- **The player's own layout (0.5.207, [design](../design/touch-editor.md)):** Settings → CONTROLS → EDIT TOUCH CONTROLS
  (`src/states/menu/TouchEditorState.lua`): drag each button (d-pad, jump, extra), a SIZE per button (60–160 %),
  one OPACITY (20–100 %), RESET, DONE. Saved as `Settings.touchLayout` (`{ pad/jump/extra = {fx, fy, size}, alpha,
  moved }`, fractions of the screen) in `options.cfg`. `TouchControls.layout(sw, sh[, custom])` applies it; with
  `moved`, each button answers in a circle around it (`ZONE_K` 1.35, the d-pad `PAD_ZONE_K` 1.5, nearest wins; the
  d-pad still slides) instead of the half-screen zones; `clampLayout` keeps every button inside, below the HUD strip
  (`TOP_FRAC`) and without overlaps (the dragged one first). The editor's panel sits in that top strip, where no button
  can go.
- **Touch controls in levels** (`src/ui/TouchControls.lua`, shared by Adventure/OnlineAdventure):
  drawn in SCREEN pixels after lovesize (`game.lua` calls `top:drawScreen()`): over the game in
  widescreen single player, in the black letterbox bands online on wide phones. D-pad (left: ←/→/↓,
  diagonals ↓+dir for the crouch jump; ↓ in the air = ground pound) + big jump button (right).
  **RUN = push the d-pad all the way** (0.5.352): a finger to one side farther than `RUN_FRAC`
  (0.42) of the pad's size runs, closer walks; it glows while running. Not in Flappy levels. The
  right thumb only jumps, so running jumps are easy. (0.5.190–0.5.351: a held RUN button next to
  jump, both on the right thumb; the user: "practically impossible to jump while running" —
  removed, and old saved layouts ignore its entry. Tutorial `{run}` on touch reads
  "[CRUCETA A FONDO]"; `TC.highlight('run')` lights the d-pad.) Touch zones = the whole lower
  left/right halves (finger direction from the pad centre, slide allowed); above 30 % of the
  height nothing counts (HUD/pause). Sprites `assets/images/ui/touch/dpad-Sheet.png` (7 frames
  40x40) and `jump-Sheet.png` (2 frames 32x32) from `tools/art/ui/make_sprites.py`, integer scale,
  D-pad ≈ 38 % / jump ≈ 30 % of the screen height (0.5.352, the user: "very small"; before 30 % /
  22 %; long ago the user found 40 % too big), 0.5 alpha over the game (0.7 in bands). Harness `touch_layout` (8 phone/tablet sizes) and `sp_boss MOBILE=1`.
- The EXTRA button above the jump button: the flashlight in dark levels, the SPECIAL ATTACK in Flappy levels
  (`TC.update(active, 'light' | 'special')`, 0.5.169). Flappy levels also have the power-up BAG in the top HUD band
  (`FlappyHud.bagRect`: opens the quick wheel — [powerups](../gameplay/powerups.md)).

- Testing other screens: run the REAL main.lua from a scratch app with a
  custom window size and `love.system.getOS = function() return 'Android' end`
  (Input.isMobile), plus a local server/bot for the online menus.

- Vibration (0.5.188): `src/core/Rumble.lua` — `Rumble.play(strength, seconds)` drives every gamepad that supports
  it (`Joystick:setVibration`, both motors) and, on Android / iOS without one, `love.system.vibrate` for the strong
  hits only (the manifest already has VIBRATE). Off with Settings → VIBRATION. Never verified on a Switch or a phone.
- Input devices (0.5.10, review): `Input.lastDevice` (keyboard / mouse / gamepad / touch; a stick move > 0.6 counts as
  gamepad; the Switch starts on gamepad; Android's Back arrives as escape and no longer switches to keyboard, which
  hid the touch controls). `Input.usingPad()` decides the labels: `Input.label(action)` and `Input.hints()` (the keys
  of every menu hint: `{ok} {back} {arrows} {lr} {ud} {up} {down} {diff} {del} {alt}` (`{alt}` = the light button as a
  menu's secondary action: the Collection on the story map), keyboard words from the `keys.*`
  language keys, pad = Nintendo layout `[A]` confirm / `[B]` back / `[Y]` light) — before, labels went by platform
  only, so a PC pad showed `[Enter]` and the Switch / Android showed PC keys written into the texts. Hints are hidden
  while using touch. Pads: `love.joystickremoved` releases the pad and the next connected one is used (a re-plugged
  or swapped pad used to stay dead). Menu arrows REPEAT when held (`nav_*`: after 0.38 s, every 0.09 s; in
  `Input.pressed`). With a pad: X / Y deletes a letter in text fields and confirming an empty name reopens the
  system keyboard; X / Y (twice) deletes a story slot. Touch: the update screen skips on a tap, the hub's
  "connecting" window cancels on a tap, the room list selects on a tap / joins on a second tap / scrolls by dragging.
  Harnesses `free_play` (`ayudas`), `online_menus` (`lista_dedo`, `sala_volver`, `crear_mando`).
- 0.5.13, the user (Android): the touch buttons flickered and the hints asked for pad buttons. Cause: Android exposes
  the ACCELEROMETER as a joystick; since 0.5.10 any joystick axis switched `lastDevice` to gamepad. Now only real pads
  count (`Input.isPad` = connected and `isGamepad()`; the pad used is `Input.firstPad()`), and `conf.lua` sets
  `t.accelerometerjoystick = false` (reaches devices with a new install). Key hints are not drawn at all while using
  touch (`MenuList.footer`; results say "Toca para continuar"). Harness `free_play` (`acelerometro`).

## Checking a Switch build without the console

`tools/lichii/lichii_nro.sh [-s seconds] [-f "15 30"] [-k "27:c 31:Down"] <game.nro> [game arguments]` opens a **Switch 1** `.nro` in the Lichii
emulator for when the real console is busy: hidden screen, no network, no sound, its own SD card and settings, 4 GB memory cap. It needs
the Lichii AppImage, `bwrap`, `spectacle`, python-xlib and devkitPro's gdb. `--bosstest <level> <difficulty>` starts inside a boss level.

- **Why a LÖVE game needs it** (2026-12-31, Lichii 2026.12.6): the emulator gives homebrew no real `argv[0]`. Without one, love-nx's
  `get_app_arguments` never ends and fills the memory; with the emulator's fixed word `homebrew`, LÖVE cannot start its filesystem. RomFS
  and the SD card were not the problem. The script writes the path the console gives (`sdmc:/switch/...`) into the game's memory before its
  first instruction, through the emulator's debugger. `-n` skips that, to see whether a newer Lichii no longer needs it.
- **Not checked yet**: sending keys (`-k`).
- **Trust it for**: does it boot, does it draw, Lua errors, saving. **Not for**: performance, sound, feel, memory limits, the online mode
  (no network here), Switch 2 builds.
