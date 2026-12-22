# Startup with a real loading bar and a simpler logo (0.6.0 proposal)

Status: **approved direction, logo C2 chosen; not implemented** (2026-12-22). Current intro: [startup-intro](../architecture/startup-intro.md).

## What the user asked (2026-12-22)

> "Simplificar el logo de MTVEMO a algo más al estilo del juego. El fondo actual de la intro pero aparece «mtvemo»
> simple sin animación con un fade in. Y abajo una barra de carga [...] precargar todo lo necesario, miniaturas de
> niveles, etc. Al terminar de cargar habrá una transición animada donde ahora sí el logo (simplificado) se anima
> similar al actual."

## How we read it

The current sequence is black → sky → coin and letters fall with the melody → shine → black → title (~5.8 s). Nothing
loads during it. The new sequence:

1. **Fade-in (0.4 s):** the same starry sky. "mtvemo" fades in, still. Underneath it, a thin loading bar.
2. **Loading (as long as it takes):** the bar fills with real work, a few milliseconds per frame, so the screen never
   freezes. The name stays still. A short line under the bar names the current step (translated).
3. **Reveal (~2 s, when loading ends):** the bar fades out and the simplified logo animates in the spirit of the
   current one. The letters hop one by one on the notes of the melody and the coin, if the chosen design has one,
   spins once. The current melody is kept. Then fade to black and the title.

Skipping (a button or a touch) only skips the **reveal**; the loading cannot be skipped. The title then opens with
everything already warm, so the menus, the world map and the first level open with no hitch.

## Logo proposals (previews only, not in the game)

`~/FlappyMonster_pruebas/logo_mtvemo/vista_previa.png` (all three side by side) and one file per proposal at
1280×720 (`A_minusculas.png`, `B_plano.png`, `C_moneda_plana.png`). For comparison, the current logo is
`actual.png`.

All three drop the gradient with 4 colours and the 3D extrusion. They keep two flat tones, a 1 px outline and a hard
drop shadow, like the in-game UI.

- **A, lower case:** "mtvemo" in a small lower-case pixel font, cream on top and gold below. It is closest to "mtvemo
  simple".
- **B, flat:** the current block capitals, two tones (gold and orange), with no relief and no coin.
- **C, flat with a coin:** B plus a small flat coin with the M. It keeps the current identity and loses the
  extrusion.
- **C2 (CHOSEN):** the user: "la C, la moneda plana con las letras planas, quizá con una font más como la que el
  juego usa". C with the letters drawn from the game's font (Press Start 2P, 8 px at ×3) and the coin's M in the same
  font. Preview `C2_moneda_fuente_juego.png`.

## What the bar loads (real work, in this order)

| Step | What | Why |
|---|---|---|
| Shaders | `Shaders.warm()` (already at boot), moved into the bar | first-use compile hitch (Switch, Android) |
| Images | every `assets/images/**` image the menus, the world map, the HUD and the common entities use, through one shared cache (new module `Images.lua` in `src/core/`, `Images.get(path)`; the ~134 `love.graphics.newImage` calls move to it gradually) | the first time a sprite is used it is decoded on the spot: hitches on Switch, where the JIT is off |
| Animations | parse `assets/anim/*.json` and `assets/enemies/*.json` once | JSON decoding is slow without the JIT |
| Fonts | draw every glyph of the current language once in each size | the first draw of a glyph builds its texture |
| Sounds | decode the static SFX (`Sound`) | first-play stall |
| Level index | read the header of every level (name, world, size) for Free Play and the world map | today it is read when the menu opens |
| Level thumbnails | draw each level's miniature once into a small image, saved to the save folder (`thumbs/<level>-<hash>.png`); later boots load the cached ones and only redraw the ones that changed | Free Play and the editor show miniatures at once |

Cost limits: one step runs ≤ 8 ms per frame. Switch memory is limited, so preloading covers what menus and maps
use plus the common entities, not every boss. The first boot after an update rebuilds the thumbnails, so it is
slower; later boots are quick. Measure on the Switch .nro before deciding the final list.

## Files (planned)

- `src/states/menu/StartupState.lua`: three phases (`fade`, `load`, `reveal`) and the step list. The work steps go
  in a new `Preload.lua` in `src/core/` (data: a list of `{ id, label, run = function(budget) ... return done end }`).
- `Images.lua` (new, in `src/core/`): the shared image cache.
- `tools/art/ui/make_mtvemo_logo.py`: the chosen design E (replaces D with `--apply`) and its reveal frames.
- `assets/startup/`: new frame sheet, `logo_still.png` (the still name), bar art.
- `assets/lang/translations.csv`: the step labels.
- Tests: extend `startup_intro`. The bar reaches 100 % and every step runs once. Skipping during loading does
  nothing and skipping during the reveal works. The thumbnails are cached: the second boot redraws none. No frame
  takes > 20 ms during loading. Also the `NO_INTRO=1` builds: they must still preload, with no logo.

## Open questions for the user

1. ~~Which logo~~: C2.
2. Should the reveal keep the current melody?
3. Should the step line under the bar ("Cargando miniaturas...") be shown, or only the bar?

## History

- 2026-12-22: proposal written; previews A-C made. The user chose C with the game's font → C2. Nothing implemented.
