# Achievements — Implementation Plan

<!-- project_check: future-paths (names files that do not exist until they are built) -->

> **For agentic workers:** REQUIRED SUB-SKILL: use superpowers:executing-plans (recommended here) or
> superpowers:subagent-driven-development, task by task. Steps use checkboxes (`- [ ]`).

**Goal:** 132 achievements with a trophy in the main menu, a screen with sections and filters, and a banner over
everything, in three releases: progress ones, deeds and jokes, online.

**Architecture:** one catalog (data) and one store that unlocks, saves and queues banners. Progress is checked when a
level finishes, from the save and the result. Deeds come from facts the simulation tells to a hook that is nil unless
a counted level is running, and a small pure module turns facts into achievement ids: single player runs it locally,
the server runs one per player and sends only the ids.

**Tech Stack:** Lua / LÖVE 11, Python for the art and the sound. No new libraries.

**Spec:** [achievements.md](achievements.md) (approved by the user, 2026-12-26). Its tables hold every id, name, text,
mode, kind and points: this plan does not repeat them.

## Global Constraints

- 132 rows, 1,500 points, 20 hidden; ids exactly as in the spec and **final once released**.
- P is saved when the level finishes (golden rule 7); D and N on the spot, whatever happens next.
- Nothing counts in Free Play, Boss Rush, the endless Flappy mode, the editor, menu demos, films, live stages, intro
  cards or the boss test. The debug menu's ADVENTURE entry does count: it opens the normal story.
- Simulation code never touches graphics, sound or saving for this: it only tells facts. The level's grade
  (`Entity.onKill`, `stats.kills`) must not change by a single point.
- Texts only in `assets/lang/translations.csv`, every language; Spanish in neutral Latin American
  ([i18n](../architecture/i18n.md)). Icons and sound are files. No stencils; layout computed when drawing.
- The monster has no wings: not in an icon, not in a text.
- Releases 1 and 2 leave `Protocol.VERSION` alone; release 3 raises it by 1. `version.txt`: the next free number when
  each release goes out (another session may have used one).
- Another session may be working in this folder: commit by explicit path, never its files.
- Tests through `tools/tests/run.sh`. Commits in Spanish, `git -c core.fileMode=false`, with the session's
  `Co-Authored-By` line. After every push, `tools/deploy_server.sh`.

## What this plan settles that the design left open

- **Online:** the server decides and sends the achievement's id, not the fact; the client only stores it. One set of
  rules for both, and nothing about kills travels.
- **More files:** `Checks`, `Rules`, `Facts` and `Blame` apart from the four of the design, so that the rules can be
  tested without playing a level.
- **The tutorial** gives its own achievement, deeds and counters, but not "Not a Scratch" or "Stargazer": too easy there.
- **A bomb nobody touched** has no author: an enemy it blows up does not count.

## Review Focus

1. **An enemy type with its own way of dying** (Crabby stuck in the ground, Beetle on its back, Penguin, data enemies
   with several hits, a frozen one, the plant with a bomb inside) → told exactly once, with its author, and never when
   it survives the hit. *Task 8.*
2. **The app closed right after a deed, or a damaged file** → what was earned is there on the next start; with the file
   and its copy unreadable, the game starts with an empty list and keeps the broken file apart. *Task 1.*
3. **Several at once** (beating the story on Xtra Extreme gives six or more) while screens change, the window is
   resized or a film starts → all shown, one by one, none lost, nothing blocked. *Task 3.*
4. **The same thing done again** (retry, Game Over, room reset, replayed level, a second save slot) → never counted
   twice when it is one enemy, never taken away. *Tasks 5 and 8.*
5. **Long names in both languages at 960 px, by gamepad and by touch** → nothing overlaps or is cut, no filter leaves
   the cursor stuck, and a tap on the banner reaches what is under it. *Tasks 3 and 4.*

## Files

| File | Responsibility |
|---|---|
| `src/achievements/Catalog.lua` | the rows, sections and order; nothing else |
| `src/achievements/Achievements.lua` | the store: unlock, count, mark, save, what is new |
| `src/achievements/Checks.lua` | is a P row met? pure functions over a save and a result |
| `src/achievements/Credit.lua` | runs the save checks over every slot, once per row |
| `src/achievements/Rules.lua` | facts → achievement ids; pure, one per player (release 2) |
| `src/achievements/Platform.lua` | `unlock(row)` and `sync(rows)` that do nothing: Google Play later |
| `src/core/Facts.lua` | the hook the simulation tells facts to (release 2) |
| `src/world/systems/Blame.lua` | who threw, kicked, lit or pushed what, and what killed whom (release 2) |
| `src/ui/AchievementBanner.lua` | the queue and the banner |
| `src/states/menu/AchievementsState.lua` | the screen |
| `tools/art/ui/make_achievements.py` · `tools/sounds/achievement.py` | 132 icons, `hidden.png`, 8 tab icons, the trophy · the sound |
| `tools/tests/achievements/` | the harness (same links and `conf.lua` as `tools/tests/collection/`), `CASE=` one case |

---

# Release 1: the list, the trophy, the banner and progress

### Task 1: catalog and store

**Files:** create `Catalog.lua`, `Achievements.lua`, `Platform.lua`, `tools/tests/achievements/`; modify
`game.lua` (`love.load`, `love.quit`), `assets/lang/translations.csv`, `tools/tests/battery.txt`, `tools/tests/README.md`.

**Produces:**

```lua
-- a row: { id, section, mode, points, kind = 'P'|'D'|'N', hidden = true|nil, step = 1|2|3, playId = nil,
--          check = 'world', arg = 'pradera' }           P  (table in Task 5)
--          goal = 100, key = 'stomps' | set = 'gummies' } N  (a counter or a set)
Catalog.SECTIONS  -- { 'story', 'bosses', 'secrets', 'flappy', 'online', 'combat', 'jokes' }
                  -- step: P = 1 (74 rows; `platino` = 3), Online = 3, the other D and N = 2
Catalog.STEP      -- 1, 2 or 3: rows of a later step do not exist for anybody (removed in Task 13)
Catalog.LIST, Catalog.get(id), Catalog.total() → n, points
Achievements.load()                      -- once, in love.load, after Settings.load()
Achievements.unlock(id) → true if new    -- writes at once, queues the banner, calls Platform.unlock
Achievements.count(key, n)               -- n = 1 by default; unlocks its row at the goal
Achievements.mark(set, value)            -- a set: the same value twice counts once
Achievements.has(id), .date(id), .progress(id) → have, goal
Achievements.isNew(id), .anyNew(), .seen()      -- the dots; seen() clears them all
Achievements.save()                      -- counters: at the end of a level, on leaving it or the screen, and in love.quit
Achievements.onUnlock = nil              -- function(row), set by the banner
```

File `achievements.dat` through `SaveFile`: `{ version = 1, got = { [id] = { t = os.time(), new = true } },
count = {}, set = { [name] = { [value] = true } }, credited = {} }`. Unknown ids are kept.

- [ ] **Step 1: failing tests.** `catalogo`: 132 rows, 1,500 points, 20 hidden, 75 P / 43 D / 14 N, 22 / 26 / 12 / 19 /
  13 / 19 / 21 by section, points multiple of 5 and ≤ 200, unique ids, `ach.<id>.name` and `.desc` in every language,
  names ≤ 30 characters. `almacen`: `unlock` twice → true, then false, one call to `onUnlock`; reload → same date;
  `count('stomps', 99)` → not unlocked, one more → unlocked; `mark` twice → 1. `roto` (Review Focus 2): file broken →
  read from `.bak`; both broken → empty, `achievements.dat.damaged` exists, no error; an id from the future survives a
  load and a save.
- [ ] **Step 2:** `tools/tests/run.sh achievements` → FALLA (module not found).
- [ ] **Step 3: implement.** Rows generated once from the spec's tables with a throwaway script; texts written by hand
  from the "What to do" column. Screen texts: `ach.title`, `ach.points`, `ach.mode`, `ach.show`, `ach.all`,
  `ach.unlocked`, `ach.missing`, `ach.hidden`, `ach.empty`, `ach.credited` (`{n}`), `ach.section.<section>`,
  `ach.mode.<mode>`, `menu.desc_achievements`.
- [ ] **Step 4:** `run.sh achievements` → OK; `run.sh project_check` → OK. Commit.

### Task 2: icons, trophy and sound

**Files:** create `tools/art/ui/make_achievements.py`, `assets/images/ui/achievements/*.png`,
`assets/images/ui/achievements/trophy-Sheet.png` (20×20, two frames, like the gear), `tools/sounds/achievement.py`,
`assets/sounds/ui/achievement.wav`; modify `assets/sounds/index.json`, `docs/art/generators.md`.

- [ ] **Step 1: failing test** `iconos`: every row has its 16×16 PNG with something in it, no two are identical, plus
  `hidden`, the 8 `tab_*` and the trophy; every icon has at least 40 opaque pixels that contrast with the box colour
  `(84, 104, 164)`, on which they are drawn (the black monster was lost on a dark box in the mockup).
- [ ] **Step 2: draw.** From the game's sprites where one fits (cropped, never rescaled), the rest drawn in the
  script. The trophy as in the preview. An extra sheet with all of them and their names goes to
  `~/FlappyMonster_pruebas/logros/iconos.png`; look at it whole and fix what cannot be told apart.
- [ ] **Step 3: sound** `achievement`: a short jingle under 1 s, loudest 100 ms near −12 dBFS, in `index.json`.
- [ ] **Step 4:** `run.sh achievements CASE=iconos`, `run.sh sounds` → OK. Commit.

### Task 3: the banner

**Files:** create `src/ui/AchievementBanner.lua`; modify `game.lua` (`love.update`, `love.draw`), and one field,
`holdBanner = true`, in `UpdateState`, `StartupState` and `StoryFilmState`.

**Produces:** `Banner.push(row)`, `Banner.pushText(icon, text)`, `Banner.update(dt, hold)`, `Banner.render()`,
`Banner.rect()` → x, y, w, h or nil. `Banner.IN, STAY, OUT = 0.25, 2.5, 0.25`.

- Real `dt` (before the 0.05 clamp of `love.update`, with its own clamp of 0.1). `hold` = the top state has
  `holdBanner`: nothing new comes out; one already showing finishes.
- Drawn in its own `lovesize.begin/finish` **after** `top:drawScreen()`. It does not handle touch at all.
- Look: as in the preview, icon box 80 px, `FONT_MED`, height 104; width by the name, never more than
  `WINDOW_W - 32` (two lines if it does not fit). Plays `achievement` when each one enters.

- [ ] **Step 1: failing tests.** `cola` (Review Focus 3): push 6, change state twice, resize to 960 and back → the six
  come out in order, 3 s each, none repeated; with `hold` none starts; `avisos_texto`: every name in every language at
  960, 1280 and 1600 stays inside the screen and does not touch the icon; `toque`: a tap inside `Banner.rect()` reaches
  the state below.
- [ ] **Step 2:** run → FALLA. **Step 3:** implement. **Step 4:** run → OK; look at captures over a level, the pause,
  a transition and the touch controls. Commit.

### Task 4: the trophy and the screen

**Files:** create `src/states/menu/AchievementsState.lua`; modify `src/states/menu/TitleState.lua`, `game.lua` (state
`achievements`), `tools/tests/menu_flow/main.lua`.

**Produces:** `TitleState:_trophyRect()` → `16, WINDOW_H - s - 16, s, s` (`s` as the gear); `trophySel`, `trophyHover`;
`enter{ select = 'achievements' }` returns with the trophy selected. `_versionRect()` → the 180×50 at the top right,
the text right-aligned 14 px from the edge.

- Trophy: LEFT / RIGHT swaps gear and trophy, UP to the list's last button, DOWN to the first, as the gear does today.
  The footer shows `menu.desc_achievements`. The dot when `Achievements.anyNew()`.
- Screen: what the spec's "Screen" section says, with `StoryCollectionState` as the model. Cards 98 px high, gap 12;
  columns `floor((w + 20) / (420 + 20))`, at most 3, which gives 2 / 2 / 3 at 960 / 1280 / 1600. Focus goes tabs ↔
  steppers ↔ grid with UP / DOWN; LEFT / RIGHT acts on the one that has it; Q / E (L / R) change tab from anywhere, as
  in Settings. `Achievements.seen()` on leaving, not on entering.
- Rows of a step not built yet are neither listed nor added to the total.

- [ ] **Step 1: failing tests.** `menu_flow` `trofeo`: keyboard, pad, mouse and touch open it and BACK returns with it
  selected; the footer does not cover it at 960; the secret code and the 7 taps still open the debug menu; the old
  bottom-left corner no longer does. `achievements` `pantalla`: every tab × MODE × SHOW shows exactly the rows the
  catalog says; an empty one shows `ach.empty` and the cursor still leaves it (Review Focus 5); a hidden one shows
  `???` and none of its texts; dates and progress; captures at 960, 1280 and 1600 in both languages.
- [ ] **Step 2:** run → FALLA. **Step 3:** implement. **Step 4:** `run.sh batch "achievements" "menu_flow"` → OK; look at
  the captures. Commit.

### Task 5: progress when a level finishes

**Files:** create `src/achievements/Checks.lua`; modify `AdventureState.lua` (`result`, `exit`, `enter`, `win`,
`resetRoom`, the `nextLevel` hand-over), `StoryMapState.lua`, `FlappyMapState.lua`, `StoryCollectionState.lua` (its
"owned" rules move to `src/story/Collect.lua` as `Collect.museum(data)` → have, total), `FlappyRun.lua`
(`rescuedCount(id, data)`), `RunCore.lua`, `AdventureModeSelectState.lua`, `TutorialOfferState.lua`.

**Produces:**

```lua
-- ctx = { campaign = 'story'|'flappy'|'tutorial', data = slot, level = id, result = result(), summary = …, bonus = true|nil }
Checks.SAVE   = { [name] = function(ctx, arg) }   -- need only ctx.campaign and ctx.data (Credit uses these)
Checks.FINISH = { [name] = function(ctx, arg) }   -- need ctx.result
Achievements.finished(ctx)                        -- runs both lists, unlocks, then save()
-- added to AdventureState:result(): hp, lit (flashlight ever on), dark, resets, motes, motesTotal, boss, rooms
-- new argument of the level: counts = 'story'|'flappy'|'tutorial' (nil: nothing counts), onFail = function(deaths)
RunCore: R.addFails(id, n)      -- data.fails[id]: deaths of visits that did not finish; cleared when it does
```

"Finished" in a save means `done[id]` **or** `best[id]`: a Game Over clears `done` and keeps `best`.

| Rows | Check | Rule |
|---|---|---|
| `isla_<world>` | `world` | every node of `Worlds.nodes(w)` finished, and its bonus `won` if it has one |
| `fin_*` | `story` | `ruta_del_espejo` finished and `Difficulty.ORDER` of the slot ≥ the row's |
| `jefe_*` (23) | `level` | that level finished; the level of each boss: `Worlds` / `Zones` (`jefe_groovecrab` = `isla_del_groove`, `jefe_crabmashup` = `mashup_cangrejos`, `jefe_mirror_hero` = `mente_espejo`) |
| `jefe_furia` | `bossOn` | slot on `xtra` and any level with a boss finished |
| `diez_s` · `isla_nota` · `zona_nota` | `grades` · `average` | 10 `best` with S · one world or zone wholly finished with `Score.average` ≥ 85 |
| `salida_1`, `salida_todas` | `exits` | 1 · 13 of `Worlds.allSecrets()` with `exit` in `data.found` |
| `puzle_<world>` · `coleccion` | `picture` · `museum` | `Collect.puzzles()` · `Collect.museum(data)` full |
| `vuelo_*` · `zona_<zone>` · `primera_jaula` | `flight` · `zone` · `cage` | last stage and difficulty · every node and every cage · any cage |
| `sin_rasguno` · `vuelo_limpio` · `jefe_intocable` | `clean` | `hits` 0 and `deaths` 0; story level with no boss · any Flappy stage · any level with a boss |
| `todas_estrellas` · `todas_motas` | `all` | total > 0 and all of them |
| `por_los_pelos` · `a_ciegas` · `puzle_a_la_primera` | `thread` · `blind` · `firstTry` | `lives` 1 and `hp` 1 · `dark` and not `lit` · puzzle level with `resets` 0 and `deaths` 0 |
| `sin_rival` | `rival` | bonus won with `score` ≥ 2 × `botScore` |
| `terco` · `drama` | `stubborn` · `drama` | `fails` + `deaths` ≥ 10 · `summary.rating` < 25 |
| `tutorial` | `tutorial` | goal reached with `counts = 'tutorial'` |

A row looks only at levels of its own mode (`any`: story and Flappy). The tutorial gives its own row and, from release 2,
deeds and counters, but no other P row.

- [ ] **Step 1: failing tests.** `reglas`: each check with a made-up save or result just below, exactly at and above its
  limit. `final`: real levels through `story_map` and `flappy_map`, finished by the harness → the right rows and no
  others; a level left halfway → nothing, but its deaths are added to `fails`; retry and Game Over keep what was earned
  (Review Focus 4); the two halves of `mente_espejo` add up hits and deaths; a bonus won last completes its island;
  the tutorial counts at the goal and not on leaving. `no_cuenta`: Free Play, editor, boss test, Boss Rush, menu demo
  and film test finish a level → nothing.
- [ ] **Step 2:** run → FALLA. **Step 3:** implement. **Step 4:**
  `run.sh batch "achievements" "story_flow" "flappy_campaign" "collection"` → OK (`story_flow` with
  `TEST_TIMEOUT=2400` on the Mac). Commit.

### Task 6: players who already have a save

**Files:** create `src/achievements/Credit.lua`; modify `game.lua`.

**Produces:** `Credit.run()` → n: every row with a check in `Checks.SAVE` that is not in `credited`, over the 3 + 3
slots; unlocks quietly, notes it in `credited` whether met or not, and pushes one banner: `ach.credited` if n > 1, the
normal one if n = 1. In `love.load`, after `Achievements.load()`.

- [ ] **Step 1: failing test** `credito`: a save with two islands and three bosses → those rows, one banner; run again →
  0; a slot cleared by a Game Over (`best` without `done`) still counts; deleting the slot takes nothing away; a row
  added to the catalog later is credited on the next start; a damaged slot is skipped; a new player → 0 and no banner.
- [ ] **Step 2:** run → FALLA. **Step 3:** implement. **Step 4:** run → OK. Commit.

### Task 7: release 1

- [ ] New page `docs/gameplay/achievements.md` (usual skeleton) and its line in `docs/README.md`; `CLAUDE.md` map and
  how-to ("An achievement"); `save-data.md`, `menus.md`, `asset-layout.md`, `sound.md`, tests README.
- [ ] **Can they be done?** Test `posible`: `a_ciegas` in a dark level of the story with real input, and `sin_rival`
  against the real bot on Normal; it prints the level used. The three grades (`diez_s`, `isla_nota`, `zona_nota`) cannot
  be played by a test: compare them with the user's own saves on this computer (read only) and say so at the hand-off.
  What cannot be done gets a lower number, in the catalog, the texts and the spec.
- [ ] `run.sh all` → `TODO OK`. One independent review of the whole release against the spec; fix what it finds.
- [ ] `version.txt`, commit, fetch, push, deploy. Hand-off: 74 achievements live; for the user to judge: icons, names,
  sound (nobody has listened to it), whether the banner gets in the way.

---

# Release 2: deeds, funny kills and jokes

### Task 8: who killed whom

**Files:** create `src/core/Facts.lua`, `src/world/systems/Blame.lua`; modify `base/Entity.lua`, `base/Interactions.lua`,
`base/BombCore.lua`, `systems/Explosions.lua`, `systems/Carry.lua`, `level/LevelTiles.lua`, `PlayerCollision.lua`,
`PlayerGroundPound.lua`, `rollbug.lua`, `beetle.lua`, `carnivoreplant.lua`, `snowball_ball.lua`, `thundercrate.lua`,
`IntroScene.lua`, `AdventureState.lua`.

**Produces:**

```lua
Facts.sink = nil                       -- function(name, by, data); set by a counted level, nil when it leaves
Facts.tell(name, by, data)             -- by = the PlayerAdventure that caused it, or nil
Blame.HOLD = 3
Blame.own(e, pa)                       -- a weapon: thrown, kicked or lit by pa, until somebody else does (nil clears)
Blame.mark(e, pa)                      -- a victim pushed or launched by pa: lasts HOLD s (ticked in Entity:update)
Blame.of(e) → pa | nil                 -- its owner, or whoever pushed it in the last HOLD s
Blame.kill(e, { cause, by, group }, method, ...)   -- calls e[method](e, ...) with that fate
-- fact 'kill': by, { type = e.type, cause, group }
-- causes: stomp pound shatter blast thunder roll beetle snowball plant lava spikes void block special goal
```

- `killed(e)` in `Entity.lua` keeps calling `Entity.onKill` exactly as today and also tells `kill`; `stomp` and
  `shatter` tell it too, without touching `onKill`. With no fate given: cause = what `onDeadlyGround` / `droppedOnSpikes`
  / `inLava` / `inVoid` last found (they note it on the entity), by = `Blame.of(e)`.
- `counted` enemies (already beaten before a room reset) and `demo` levels tell nothing.
- `Explosions.blast`: `group` = a new table per explosion, by = `Blame.of(source)`, cause `thunder` for the Thunder
  Crate; what it pushes gets `Blame.mark`, a bomb it lights gets `Blame.own`; blocks it breaks carry the author.
- `Level:playerHitTile(col, row, from, pa)` and `breakTile` pass the author on: cause `block`.
- The live Bomb that lights itself because the player came near has no author; touched, kicked or stomped, it does.
- `IntroScene` keeps and restores `Facts.sink` with the hooks it already keeps.

- [ ] **Step 1: failing tests.** `muertes` (Review Focus 1): for **every** type of the `Enemigos` category and every
  way it can die (stomp, pound, blast, roll, beetle, snowball, plant, lava, spikes, void, block, special, frozen and
  shattered) → one `kill` with the right cause and author; survives → none. `sin_autor`: the same by themselves or by
  another enemy → `by` is nil. `tres_segundos`: pushed and dead after 2.9 s → author; after 3.1 s → nil. `cadena`: a
  thrown bomb lights another → same author, different `group`. `nota`: `stats.kills` and the grade of ten real levels
  played by the same bot and seed, identical to the ones before this task (recorded in Step 1).
- [ ] **Step 2:** run → FALLA. **Step 3:** implement. **Step 4:**
  `run.sh batch "achievements" "mechanics" "flyers" "puzzle_rules" "crawler_drop" "enemy_data"` → OK. Commit.

### Task 9: rules, combat rows and counters

**Files:** create `src/achievements/Rules.lua`; modify `AdventureState.lua`, `StompChain.lua`, `flagthief.lua`,
`carnivoreplant.lua`, `PlayerGulp.lua`, `WinCelebration.lua`, `Catalog.lua` (`STEP = 2`).

**Produces:** `Rules.new(pa, out)` with `out = { deed(id), count(key, n), mark(set, value) }`; `rules:fact(name, by, data)`;
`rules:step(dt, level)`; it ignores facts whose `by` is not its `pa`, except `gummy_lost`, which has no author (puzzle levels are single player). AdventureState makes one when
`args.counts` is set, with `out` wired to `Achievements`, and calls `Achievements.save()` on finish and on exit.

| Rows | From |
|---|---|
| `bomba`, `bomba_doble` | `kill` with `blast` or `thunder`; two with the same `group` |
| `caja_trueno`, `escarabajo_lanzado`, `bola_nieve`, `planta_come`, `a_la_lava`, `a_los_pinchos`, `sin_suelo` | `kill` with `thunder`, `beetle`, `snowball`, `plant`, `lava`, `spikes`, `block` |
| `rodillo_strike` | two `kill` with `roll` and the same `group` (the Roly-poly's `swept`, one per kick) |
| `racha` | fact `chain { n }` from `StompChain.award`, n = 4 |
| `planta_bomba`, `planta_escape` | `plant_bomb` (`Plant:snapOn` when `onEaten`), `plant_escape` (`gulpEscape`, kind 0) |
| `ladron` | `thief` (its last stomp), with no death since the level started |
| `traca` | `celebrate { n }` from `WinCelebration.new` (its `queue`), n ≥ 4 |
| `pisotones_100` · `vencidos_1000` | counters: `kill` with `stomp` or `pound` · any `kill` with an author |
| `todos_gummies` · `todos_crabbies` | sets of `type`: `gummy` and `gummy_` cave, fortress, ice, jungle, magma, star · `crabby` and `crabby_` cave, fortress, ice, jungle, lava, river, star (`crabby_ice_icicle` and `crabby_ice_snow` count as `crabby_ice`; the Trampoline Crabby and the bosses do not) |

- [ ] **Step 1: failing tests.** `combate`: each row with its facts, and with the nearest thing that must not give it
  (two enemies with two bombs, 3 stomps, a bomb nobody threw). `real`: the same in a simulated arena with real input.
- [ ] **Step 2:** run → FALLA. **Step 3:** implement. **Step 4:** run → OK. Commit.

### Task 10: jokes, Flappy and menu deeds

**Files:** modify `Rules.lua`, `HardLaunch.lua`, `penguin.lua`, `PlayerAir.lua`, `door.lua`, `trampoline.lua`,
`trailgummy.lua`, `Explosions.lua` (`author` in the damage source), `PlayerFlight.lua`, `Racket.lua`, `PlayerPowerups.lua`,
`RhythmDuel.lua`, `FlappyShopState.lua`, `StoryMapState.lua`, `StoryFilmState.lua`, `MenuScene.lua`,
`AchievementsState.lua`, `AdventureState.lua`.

| Row | From |
|---|---|
| `techo` · `pinguino` · `sombrero` | `HardLaunch.player` when it crashes · the penguin's own `getUp` at `RIDE_T` with a rider · `payHelmet` |
| `aire` | breathing again in the phase `drowning` with less than 1 s of `DROWN_AUDIO_DUR` left |
| `causas` · `muertes_100` | fact `died { kind, author, sinceCheckpoint, toGoal }`, whose `by` is the one who died: set of `DeathCause` kinds, 6 · counter |
| `checkpoint` · `tan_cerca` · `fuego_amigo` | `died` ≤ 3 s after a checkpoint is touched · < 5 tiles from a `finish` cell · `author` (of the explosion) is `by` |
| `perdon_gummy` | fact `gummy_lost` from `TrailGummy:boom` while walking: counter, 25 |
| `boing` | 10 `tramp` facts with no ground in between |
| `quieto` · `claudio` | `step`: 120 s with no input, not paused nor in a scene · 5 s within 2 tiles of `claudio` |
| `carga_plena` · `raqueta` · `catalogo` | `fireSpecial` with `power` 5 and not `resim` · `Racket.step` when the machine or boss it hits dies · set of `usePowerup` ids, the 16 of the Flappy mode |
| `segundo_cliente` · `solo_aqui` · `historia_mercader` | `_buy` · set of the 6 `special` ids · chapters told, also from the save (`shopStory`) in `Credit` |
| `duelo_ritmo` · `tostadora` · `madrugada` | the duel's `result.acc` ≥ 0.95, won · bonus lost · a level finished with the device's clock from 2:00 to 4:59 |
| `creditos` · `director_tecnico` · `no_cuenta` | film `credits` to its end, neither held to skip nor from the film test · the menu's scene ends with `meta` · 10 openings of the screen |

- [ ] **Step 1: failing tests.** `bromas`, `flappy`, `menus`: each row by the real path, and its nearest miss (skipped
  credits, 4 charges, 9 bounces, a pause in the middle of the 2 minutes, a death at 5 tiles).
- [ ] **Step 2:** run → FALLA. **Step 3:** implement. **Step 4:**
  `run.sh batch "achievements" "flappy_campaign" "menu_flow" "rhythm_duel" "powerup_wheel" "penguin_rules"` → OK. Commit.

### Task 11: can they be done? Release 2

- [ ] **Test** `posible`: in a level of the campaigns with its own enemies, the player may be placed near the start of the
  move, and from there only real input: `racha`, `bomba_doble`, `rodillo_strike`, `traca`, `boing`, `a_la_lava`,
  `a_los_pinchos`, `planta_come`, `planta_bomba`, `caja_trueno`; `duelo_ritmo` with a player that errs by ±45 ms. Same
  rule as in Task 7 for what cannot be done.
- [ ] **Test** `sitios`: Claudio in `tutorial`, the thief in `canon_trampolines`, the Toll Mouth and a helmet in
  `caldera_roja`, a penguin, a hard launch under a ceiling, and each of the 7 + 8 kinds in some story level (`crabby_jungle` is only in
  `senda_del_dosel` today).
- [ ] Docs, `run.sh all` → `TODO OK`, one independent review, version, push, deploy, hand-off.

---

# Release 3: online

### Task 12: deeds online

**Files:** modify `server/srv/sim.lua`, `src/states/online/OnlineAdventureNet.lua`, `src/network/Protocol.lua`,
`docs/architecture/netcode.md`.

- The server makes one `Rules` per player (`ps.rules`, `out.count` and `out.mark` empty), sets `Facts.sink` only around a
  room's step and clears it after, and sends `{ type = 'deed', playerId, id }` once per player, id and round. `died` and
  `checkpoint` are told from its own death and checkpoint code; `empujon` from `Sim.poundPlayers`.
- It travels with the room's other events, so everybody's client receives it and only its owner's uses it.
- The client unlocks it only if `playerId` is its own and the row exists and is kind D. The client's own prediction
  never tells facts: its `Facts.sink` is nil.
- Deeds that cannot happen online, on purpose: `ladron`, `traca`, `duelo_ritmo`, `tostadora`, `segundo_cliente` and the
  menu ones. `madrugada` is the client's own, on arriving at the goal.

- [ ] **Step 1: failing tests** in `online_smoke` (`CASE=logros`): two real clients; A blows up an enemy → A gets `bomba`,
  B nothing; the same deed twice in a round → one event; a client that leaves and comes back gets it once; two rooms at
  the same time do not mix; an invented id or somebody else's is ignored.
- [ ] **Step 2:** run → FALLA. **Step 3:** implement, `Protocol.VERSION` + 1. **Step 4:** run → OK. Commit.

### Task 13: winning, the daily challenge, the crown and "Now What?"

**Files:** modify `server/srv/sim.lua` (`buildResults`: `starters = sim.startPlayers`, `daily = room.daily`),
`OnlineAdventureNet.lua`, `Achievements.lua`, `Catalog.lua` (no more `STEP`).

**Produces:** `Achievements.round(ev, me)`, called on `round_end`:

| Rows | Rule |
|---|---|
| `online_1` | `starters` ≥ 2 and I am in `entries` |
| `gana_<mode>`, `todos_modos` | `starters` ≥ 2, at least 2 `entries` left, I am the **first** entry and `winner`, no `tie`, not `daily`, no boss zone in the level |
| `coop_jefe` | event `boss_clear` with `starters` ≥ 2 and another player still in |
| `diario_1`, `diario_7` | `daily` and I `finished`; set of its dates, 7 |
| `roba_corona` | event `crown` with `how = 'steal'` and `playerId` mine: counter, 10 |
| `platino` | after every unlock: all the other rows are unlocked |

- [ ] **Step 1: failing tests.** `rondas`: each row and its nearest miss: second in a Race, alone, everybody else gone, a
  tie, a daily won alone, a boss stage. `platino`: 131 → unlocked; it stays when a row is added.
- [ ] **Step 2:** run → FALLA. **Step 3:** implement. **Step 4:**
  `run.sh batch "achievements" "online_smoke CASE=logros" "online_flappy" "online_boss"` → OK. Commit.

### Task 14: release 3

- [ ] Docs: the system page, `netcode.md` (version history), `known-debt.md` (Google Play: what is ready and what is left:
  `Platform.lua`, `playId`, the 512×512 icons from the generator with `--play`); the spec moves to the archive with its
  status on top, and this plan with it.
- [ ] `run.sh all` → `TODO OK`, one independent review of everything, version, push, deploy (it drops online players),
  hand-off with what only a person can judge.
