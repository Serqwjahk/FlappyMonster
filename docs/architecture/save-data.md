# What is saved, and where

Everything lives in LÖVE's save directory (identity `FlappyMonster`; on Linux
`~/.local/share/love/FlappyMonster/`). Files are plain Lua tables or small text files, loaded without an environment
(they cannot run code). **Never give a save file a name that shadows a game module** (`settings.lua`, `game.lua`…):
the save directory is searched before the game's own files.

| File | Written by | Contents |
|---|---|---|
| `options.cfg` | `src/core/Settings.lua` | language, last accepted online name (`onlineName`), music and sound volume 0-10 (`musicVol`, `sfxVol`), `muted`, `tutorialOffered` (the tutorial offer was shown), A / B swapped (`swapAB`), rhythm delay in ms (`rhythmOffset`, the Groove Crab's duel), performance meter on (`showPerf`), the keys and buttons the player changed (`bindings`, only what differs: `src/core/Bindings.lua`) |
| `freeplay_cards.dat` | `src/world/level/CatalogWorkerThread.lua` | Free Play level cards (a cache, `bitser`: can be deleted; recomputed for each game version or changed level file) |
| `<difficulty>_highscore.dat` (`SCORE_FILE`) | `src/states/flappy/PlayState.lua` | Flappy best score, one file per Flappy difficulty |
| `story1.sav` … `story3.sav` | `src/story/Save.lua` | one story slot each: difficulty, lives, per-level best (rating, grade, points, time), done nodes, shards, bonus results, world rewards, points, play time (`playTime`), Game Overs (`gameOvers`), pre-level films already seen (`films`), extra lives already taken per level (`taken`; by placement index, so a REBUILT level — `Save.REBUILT` = { [id] = revision } — has its entry forgotten once on load, `rebuilt` = the revision each one last saw, 2026-12-16), the same for the best TIME of a level made LONGER or with other rooms (`Save.RETIMED`, `retimed`; 0.6.71, and the Frozen Coast's two puzzle levels in 0.6.76: the map shows `-:--` until it is finished again; a new slot is born with both up to date), worlds open without the previous boss (`open`, from a migration), collectibles (`collect[id]` = true or a state such as `'stolen'`), secret exits used (`found[level]`), `version` |
| `flappy1.sav` … `flappy3.sav` | `src/flappy/FlappySave.lua` | one Flappy campaign slot each ([flappy-campaign](../gameplay/flappy-campaign.md)): `version`, difficulty (easy / normal / hard), zone (`world`) and stage (`node`), lives, done stages, per-stage best, points, play time, Game Overs, flappies freed per stage (`rescued[stage][placement]`, version 2), power-ups (`inventory[id] = count`, version 3: [powerups](../gameplay/powerups.md)), the shops' points `wallet` (version 4, older slots load with 0; separate from the `points` record: [flappy-campaign](../gameplay/flappy-campaign.md)), and, optional, the shops' stock turn `shopTurn` and what the merchant remembers: `shopMet`, `shopStory`, `shopLast`, `shopSeen[zone]`, `shopFalls`, `shopFar[zone]`, `shopWon[zone]` ([the shop](../gameplay/flappy-campaign.md#the-shop-0619)) |
| `ghosts/<level>.dat` | `src/story/Ghost.lua` | Free Play: the best time of a level without a boss and its recording. `rev` = the level's revision (`Save.RETIMED`): one of a shorter version is ignored and replaced |
| `story.sav` | `src/story/Save.lua` | global: unlocked difficulties, cleared difficulties, `adventure` (Adventure unlocked by finishing the Flappy campaign: `src/flappy/Campaign.lua`), `adventureNews` (unlocked but not announced yet; removed when the screen is seen), `adventureNew` (the NEW badge; removed on entering Adventure), `online` (levels ever unlocked, the ones this player can pick as an online host: `src/story/OnlineUnlocks.lua`) |
| `achievements.dat` (+ `.bak`, `.damaged`) | `src/achievements/Achievements.lua` (through `src/core/SaveFile.lua`) | one for the player, not per slot: `got[id]` = `{ t = date, new = not seen yet }`, `count[key]`, `set[group][value]`, `credited[id]` (already looked up in the old saves); ids it does not know are kept ([achievements](../gameplay/achievements.md)) |
| `*.sav.bak`, `*.sav.damaged` | `src/story/Save.lua` | copy written before each save; a file found unreadable (with its copy) is kept here |
| `update/state.lua`, `update/slots/<version>/`, `update/boot.log` | `main.lua`, `src/update/Updater.lua` | downloaded versions (see [updates-and-release](updates-and-release.md)) |
| `perf.log` | `src/ui/PerfLog.lua` | only with the performance meter on: one line per level played (at most 64 KB) |
| `recordings/*.csv` | `src/core/PlayRecorder.lua` | only with `FM_RECORD=1` (development) |
| `assets/nav/<level>.json` (in the save dir) | `src/ai/BotNav.lua` | bot navigation graphs rebuilt on the device when the shipped one is stale |
| `editor_playtest.json` | the editor (F5) | the level being play-tested |

**The story rule (user's rule, enforced by `story_flow`): nothing gained in a level is saved until the level is
finished.** Leaving through the pause menu keeps only what was LOST (lives); pickups, shards, points and grades are
written by `Run.complete` / `Run.addShard` / `Run.addCollect` / `Run.findSecret` from `onFinish`. Any new thing a level can give must follow it.

Old saves are migrated on load: `Save.migrate` (slot `version` < `Save.VERSION`, today 4 — version 4 = the secrets: `collect` / `found` start empty and
the levels a secret exit leads to stop being done, `Save.UPGRADE` —; from 3: the world index and the
`worldReward` keys are remapped by id through `Save.WORLDS`, the per-version world lists with the boss that closed
each world; every world that was open in the old version stays open in `open[id]` — the jungle inserted in 0.5.99, the
user's "keep their progress, jungle open", and the ice island split in two in 0.5.100; details in [story-mode](../story/story-mode.md#worlds-and-saves)), then
`Shards.migrate` (shards of bosses already beaten are granted).

Going to Google Play: cloud saves would wrap `src/story/Save.lua` and `src/core/Settings.lua` — both already funnel
every read and write through two functions each.

## Story slots

- `fails[level]` (story and Flappy slots, 0.6.79; missing = 0): deaths in visits that did not finish that level, for the
  achievement `terco`. Cleared when the level is finished. It is something LOST, so it is saved without finishing: on
  leaving the level (an app killed in the middle of one loses that visit's).

- `src/story/Save.lua`: 3 slots `story1..3.sav` + global `story.sav` (unlocks) in the save dir — Lua tables loaded
  without an environment; never a `.lua` name. `src/story/Run.lua`: the open slot; `state(w, k)` = done / open /
  locked (levels open in order, the next world when the boss is beaten), `complete(id, result)` saves, `frontier()`.
- Crash safety (0.5.8): every write goes first to `<file>.bak`, then to `<file>`, so one of the two is always whole;
  reading falls back to the `.bak`. With both unreadable the slot shows empty but the broken file is copied to
  `<file>.damaged` first (a new game there no longer destroys it). `Save.write` returns false when the write failed.
  Harness `story_flow` (`roto`). Lost lives are saved on every death, not only when leaving the level.
