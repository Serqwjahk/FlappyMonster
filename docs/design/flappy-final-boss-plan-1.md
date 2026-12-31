# The Flappy finale, plan 1: the ending and the "Adventure unlocked" screen

**Goal:** the campaign's last stage ends when the Evil Monster falls into the quarry, and opening Adventure is announced once.

**Architecture:** a boss class may say when ITS stage is over (`stageOver()`); only `AdventureState` (one player) asks, so the server and online keep the goal without a line changed. The
announcement is a state of its own fed by two flags in the global save. **Spec:** [flappy-final-boss-rework](flappy-final-boss-rework.md).
Built in one session, task by task; one independent review at the end.

## Constraints

- No protocol change. No level file changed. Texts: a row in `translations.csv` with every language. Images: real files from a generator (rule 4).
- Free Play and the boss tests end on the fall without the film; online keeps the goal; the film only the first time.
- Nothing hurts the player from the last hit on. A death already under way finishes first (with no lives left it is Game Over, as at any goal).

## Review focus

1. He is beaten while the player is dying → the stage still ends, after the respawn.
2. The player flies to the goal while he is falling → nothing until he lands (no double ending).
3. The game is closed between beating him and seeing the announcement → it appears the next time the main menu opens, once.
4. RETRY on the results of the first win → the boss again, and the announcement is not lost.
5. Whoever already had Adventure open never sees the announcement or the NEW mark by surprise.

## Tasks

**1. The fall ends the stage** — `armatoste.lua`, `AdventureState.lua`, `FlappyMapState.lua`; harness `flappy_finale` (new).
- `AR:stageOver()` → true once he has landed in the quarry in his defeat (`fleeing` / `dead` and `landed`), never in `p2_fall`.
- `AdventureState`: `_stageBosses()` = the zones' bosses with `stageOver`; with any, `_checkGoals` ignores the goal, `endOnBoss` waits for them too, and when all are over: `args.bossFilm` → a white flash of 0.5 s and
  `onFinish`; otherwise `win()`.
- From his `dying_hold` on, the player gets invulnerability every step.
- `FlappyMapState:_play` passes `bossFilm = true` only for the last stage of the last zone, the first time.
- Cases: `pelicula`, `repetida`, `meta_cerrada`, `muriendo`, `intocable`, `juego_libre`.

**2. The flags** — `src/flappy/Campaign.lua`, `save-data.md`.
- `Campaign.finished()` when it really opens Adventure → `story.sav` `adventureNews = true` (to announce) and `adventureNew = true` (the mark).
- `newsPending()`, `newsSeen()`, `isNew()`, `entered()`. The old saves' silent unlock sets none.

**3. The screen** — `src/states/flappy/AdventureUnlockedState.lua` (`adventure_unlocked`), `tools/art/ui/make_adventure_unlocked.py`, `assets/images/ui/unlock/`, texts, `game.lua`.
- Gift falls and bounces → shakes → bursts (`newsSeen`) → the world map, the padlock breaks → title, line, buttons START / LATER. A press skips to the end; the next one chooses.
- `args = { back = state, map = its args, test = bool }`. START → `Campaign.entered()` and `story_slots { campaign = 'story' }`; LATER → `back`.
- Case `aviso`, with captures at 960, 1280 and 1600 in both languages.

**4. The way there** — `FlappyMapState`, `StoryResultsState`, `TitleState`, `FilmTestState`.
- Results → `adventure_unlocked` when `newsPending()`; RETRY goes to the map (`args.retryTo`). Main menu opening with news pending → the screen. `NEW` on the Adventure button while `isNew()`. Film test entry.
- `menu_flow` `zonas_mapa` follows the new path; cases `cerrado`, `reintentar`, `nuevo`.

**5. Docs, battery, review, release** — [armatoste](../bosses/armatoste.md), [flappy-campaign](../gameplay/flappy-campaign.md), [cinematics](../story/cinematics.md), [menus](../architecture/menus.md),
[save-data](../architecture/save-data.md), harness README; `run.sh all`; an independent review; 0.6.83.
