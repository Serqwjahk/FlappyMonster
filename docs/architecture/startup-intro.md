# Startup intro (the mtvemo logo and the loading bar)

**What (0.6.0):** the first thing shown when the game starts. Black fades to the dark starry sky, then the name
MTVEMO (flat letters) and a LOADING BAR fade in. The bar fills with real work: the preload (below), a slice per
frame, so the screen never freezes. When it is full, the TRAMPOLINE REVEAL plays:

1. The monster falls from the sky onto the bar, which bends like a trampoline and fires it up through the name.
2. The letters fly off the top of the screen like bowling pins, then fall back into place one by one, one per note of
   the melody.
3. The monster falls on the bar again and looks at it; the bar snaps in two and the halves fall off the bottom.
4. The monster lands hard, gets up and celebrates; a shine crosses the name and three sparkles light up.
5. Fade to black, then the title.

The reveal lasts about 4.9 s plus the fade. A button or a touch skips the reveal (fades in 0.25 s and cuts the
melody). During loading a press is remembered: loading always finishes, then the reveal is skipped.

**Rules (the user, 2026-12-22):** nothing is cut or vanishes in plain view. Everything enters and leaves outside
the WHOLE window, not only outside the 320×180 design box, since taller or wider screens show more sky. The monster
keeps its eyes and expressions: it is drawn with its real sprite and poses (`PlayerSprite`).

**Files**

| File | Role |
|---|---|
| `src/states/menu/StartupState.lua` | the state (`startup`): times at the top (`T_IN`, `T_NAME`, `T_MINLOAD`, `T_FULL`, `T_OUT`, `T_SKIP`; the reveal in `R`), `fit(w, h)` (integer scale, the logical canvas covering the whole window, window edges in design coordinates), `scene(r, progress, fit)` (everything on screen at reveal time `r`: letters, bar or its halves, monster pose, shine, sparkles, each with its box) |
| `src/core/Preload.lua` | the preload, steps as data (`STEPS`): `modules` (states required later), `shaders` (one per slice: `Shaders.pending`), `anims` (every animation set but `bosses/` and `story/`: memory), `tiles` (every tile texture, kept out of the atlas), `fonts` (every character of the current language in the three fonts: `Lang.charset`), `cards` (Free Play's level cards in their thread, `FreePlayState.warmCards`; waits at most `CARDS_MAX` 6 s, then the thread goes on alone). A step that fails is logged and skipped. `Preload.runAll()` does it at once for builds without the intro |
| `assets/startup/letters.png` | the six letters, flat (gold over orange, 1 px outline, hard shadow), 24×30 cells; a second row with only their fill in white (the shine, drawn in diagonal strips: no scissor, no stencil) |
| `assets/startup/bar.png`, `sparkle.png`, `sky.png`, `stars.png` | the bar (empty row, full row), the 4-point sparkle in 4 sizes, the sky bands, the stars |
| `tools/art/ui/make_mtvemo_logo.py --apply` | writes all of `assets/startup/` (design E); `--apply-d` the old frame sheet (design D, no longer used) |
| `assets/sounds/jingles/startup.wav` | the melody (`tools/sounds/startup.py`); it starts when the first letter lands (`R.L0`), notes every 0.15 s (`R.STEP`), chord at +0.90 (`R.CHORD`: the letters hop) |

**Flow:** `game.lua` starts in `update` with `after = 'startup'`; `StartupState` then goes to `title`. It is shown only
at boot. `make <target> NO_INTRO=1` adds `nointro.flag`; then `game.lua` runs `Preload.runAll()` itself (no Free Play
cards wait) and goes straight to `title`.

**Drawing:** the scene is drawn on a canvas of logical pixels covering the window at the largest integer scale (×4
at 1280×720), then scaled up: squash, flips and the bent bar stay pixel-hard. Draw order: bar, letters, monster,
shine, sparkles. The reveal's sounds are existing game sounds, `trampoline`, `scaleLaunch`, `boxLand`, `iceCrack`,
`boxBreak` and `landHard`, once each. **Not listened to:** checked by numbers only.

**Tests:** `startup_intro` runs a cold start, without the cached Free Play cards. It checks:

- boot goes through `startup`; with `nointro.flag` it goes straight to the title and no shader is left uncompiled;
- the files exist;
- loading ends with no failed step, the bar never goes back, it is never full before `T_MINLOAD`, and the longest
  loading frame stays under 60 ms;
- frame by frame in four window sizes, nothing appears or vanishes inside the window and nothing visible jumps more
  than 40 logical px (replacements, the bar's halves, must start inside what they replace);
- every pose has eyes;
- the end state is right;
- the melody plays once, at the first landing, and each reveal sound plays once;
- the captures look right;
- both kinds of skip work.

`SHEET=1` writes a strip of 16 moments (`<save>/startup_sheet_<n>.png`). Measured on the Mac: the longest loading
frame is 8 ms, and cold Free Play cards take 0.27 s. **On the Switch it is not measured yet.**

**Decisions and history:** 2026-12-22 (0.6.0): the user asked for the loading bar and a simpler logo ([startup-loading-0.6](../design/startup-loading-0.6.md)). Proposals A-C plus C2 (with a coin) were made; the user chose B, flat capitals without the coin, for the still name. Then three reveals: head-butts, sleepyheads and trampoline. The user chose the trampoline: "que nada se corte ni desaparezca en pleno campo de visión y que el monstrito tenga sus ojos y expresiones correctamente". The previous design D is described below. Its frame sheet (`logo_anim.png` + `.json`) left the repo for `FlappyMonster_originals/startup_logo_D/`. Not yet judged by the user in the game: the reveal's feel and sounds.

Earlier: requested requested by the user on 2026-10-08 ("black screen that fades to white, revealing my logo with a
short representative melody, then fade back to black"); cutting the logo by letters to animate with the music was
the user's suggestion. History: the first version (3.89) drew the smooth original scaled down — the user: it does not fit the game's style,
make it pixel art. The first pixel version (1/8, ×4) was "considerably higher resolution than it should be": halved
to 1/16 (×8); 1/20 was tried and the strokes turn uneven. Then: "the letters are not symmetric and look deformed,
especially the two Ms and the last O" → each letter is now reduced on a grid centred on its own axis and averaged
with its mirror image (the e and the o also top / bottom), so both halves are identical; the M sits one pixel
left so it does not touch the V. Not yet judged by the user: the melody. 2026-10-25, the user: "redesign my pixel-art logo completely, it doesn't matter if it doesn't look like the
original; prettier, animated and good; propose ideas and show me before implementing". Proposals: A "Arcade"
(falling sunset letters, shine, sparkles), B "Tele" (a CRT TV with a face that switches on, letters hop below), C
"Moneda" (a spinning coin with the M·T·V monogram, the name slides out). The user: "mix the coin with the arcade"
→ D, implemented (0.5.35). The old logo (the user's drawing, its pixel letters and `make_logo_parts.py`) left the
repo: `FlappyMonster_originals/startup_logo_antiguo/` and `herramientas_retiradas/`. Not yet judged by the user in
the game: the timing with the melody.
