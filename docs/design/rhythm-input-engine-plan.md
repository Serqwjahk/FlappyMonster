# Rhythm duel input engine: implementation plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** every press in the Groove Crab's duel registers and is judged with Funkin's timing, on keyboard, gamepad and touch.

**Architecture:** LÖVE's input events go into a small queue (`RhythmInput`), one entry per key, button or finger. Pure
functions (`RhythmJudge`) hold the ratings and the calibration maths. `RhythmDuel` drains the queue once per frame; a new
settings screen uses the same two modules to measure the audio delay.

**Tech stack:** LÖVE 11.x / LuaJIT; Python + NumPy for the click track; tests through `tools/tests/run.sh`.

**Spec:** [rhythm-input-engine](rhythm-input-engine.md)

## Global constraints

- Window ±160 ms on every difficulty. Ratings: ≤ 45 ms = 1, ≤ 90 = 1, ≤ 135 = 0.5, ≤ 160 = 0.25.
- `failAt`, `koAt`, `scroll`, `chart` and `kills` of `GC.DUEL` do not change. `rhythm_result` keeps `{ bar, acc, failed }`; `Protocol.VERSION` stays.
- Keyboard: arrows and WASD only. Gamepad face buttons by position, never swapped by "A / B".
- `love.graphics` only in draw / render. No layout from `WINDOW_W/H` at load time.
- Every player-facing text is a row in `assets/lang/translations.csv` with es and en. Sounds are committed files.
- Code comments and commit messages in Spanish; commits end with the session's `Co-Authored-By` line. Use `git -c core.fileMode=false`; stage only the files of the task.
- Nothing of Funkin's art, music, charts or name in our UI, outside the credits.

## Review focus

1. Pause menu open (online the duel keeps running): arrows used in the menu must not play notes or cost strays → Task 2 `pausa`.
2. A worn keyboard that sends one key twice within 60 ms: the second press after a hit is free → Task 2 `rebote`.
3. The last note of a duel, pressed late but inside ±160 ms after the last bar ends: it counts → Task 2 `ultima`.
4. A stick resting near its threshold: one push gives one press → Task 1 `entrada`.
5. Calibrating with the sound muted: the screen says so instead of saving a random number → Task 4 `calibrar`.

## Files

| File | Responsibility |
|---|---|
| Create `src/ui/RhythmInput.lua` | events → queue of `{ lane, t }` |
| Create `src/ui/RhythmJudge.lua` | ratings, clock following, calibration maths (pure) |
| Create `src/states/menu/RhythmCalibrateState.lua` | the calibration screen |
| Create `tools/sounds/rhythm_calibration.py` → `assets/sounds/ui/rhythm_calibration.wav` | the click track |
| Modify `game.lua`, `input.lua`, `src/ui/RhythmDuel.lua`, `src/world/entities/types/bosses/groovecrab.lua` (`GC.DUEL`) | wiring, judgement, touch layout |
| Modify `AdventureState.lua`, `OnlineAdventureState.lua`, `OnlineAdventureHud.lua` | hide the touch controls, block input when paused |
| Test `tools/tests/rhythm_duel/main.lua`, `tools/tests/menu_flow/main.lua` | |

---

### Task 1: input queue and judgement

**Files:** create `src/ui/RhythmInput.lua`, `src/ui/RhythmJudge.lua`; modify `game.lua`; test `tools/tests/rhythm_duel/main.lua`.

**Interfaces — produces:**
- `RhythmInput.key(k)`, `.button(joystick, b)`, `.axis(joystick, axis, value)`, `.touch(id, lx, ly)` (logical coordinates): queue a press if it maps to a lane (1 left, 2 down, 3 up, 4 right). Pads only if `Input.isPad(joystick)`.
- `RhythmInput.take() → { { lane, age }, … }` in order, emptying the queue; `age` = seconds since the event. Entries older than `RhythmInput.STALE = 0.1` are dropped.
- `RhythmInput.clear()`
- `RhythmJudge.WINDOW = 0.16`; `RhythmJudge.rate(err) → name, value` (`'perfect'`, `'good'`, `'bad'`, `'awful'`; `nil` outside); `err` in seconds, sign ignored.
- `RhythmJudge.follow(clock, target, dt) → clock`: today's smoothing from `R.update` (advance by dt; snap beyond 0.25 s; otherwise ease `min(1, dt * 8)`).

- [ ] **Step 1: write the failing cases** in the harness and add them to its list and header.

```lua
function CASES.notas()                       -- las cuatro valoraciones y sus bordes
    local J = require 'src/ui/RhythmJudge'
    local ok = true
    for _, c in ipairs({ { 0, 'perfect', 1 }, { 0.045, 'perfect', 1 }, { -0.046, 'good', 1 }, { 0.09, 'good', 1 },
                         { 0.091, 'bad', 0.5 }, { -0.135, 'bad', 0.5 }, { 0.136, 'awful', 0.25 }, { 0.16, 'awful', 0.25 } }) do
        local n, v = J.rate(c[1]); ok = ok and n == c[2] and v == c[3]
    end
    check('notas', ok and J.rate(0.161) == nil, 'perfecto / bien / mal / fatal / fuera')
end
function CASES.entrada()
    local I = require 'src/ui/RhythmInput'
    local pad = {}
    Input.isPad = function(j) return j == pad end
    local function lanes() local s = ''; for _, p in ipairs(I.take()) do s = s .. p.lane end; return s end
    I.clear()
    I.key('left'); I.key('a'); I.key('d'); I.key('s'); I.key('w'); I.key('j')
    check('entrada', lanes() == '11423', 'dos teclas del mismo carril cuentan las dos; WASD bien; J no es nada')
    I.button(pad, 'a'); I.button(pad, 'b'); I.button(pad, 'x'); I.button(pad, 'y'); I.button({}, 'a')
    check('entrada', lanes() == '2413', 'botones por su posición; lo que no es un mando, nada')
    for _, v in ipairs({ 0.4, 0.55, 0.45, 0.52, 0.2, 0.6 }) do I.axis(pad, 'leftx', v) end
    check('entrada', lanes() == '44', 'palanca temblando junto al umbral: una pulsación por empujón')
    I.touch('a', WINDOW_W * 0.1, 50); I.touch('b', WINDOW_W * 0.1, 600); I.touch('c', WINDOW_W * 0.9, 300); I.touch('d', -20, 300)
    check('entrada', lanes() == '1141', 'cada dedo cuenta, en toda la altura; en la banda, el carril de su lado')
end
```

- [ ] **Step 2:** `CASE=notas tools/tests/run.sh rhythm_duel` → fails, module not found.
- [ ] **Step 3: implement `RhythmJudge`.** Compare with a 1e-9 tolerance so the edges above hold. File header: the credit from the spec, with the repo URL and "Apache License 2.0".
- [ ] **Step 4: implement `RhythmInput`.** Keys: `left/a`, `down/s`, `up/w`, `right/d`. Buttons: `dpleft/x`, `dpdown/a`, `dpup/y`, `dpright/b`. Axes `leftx`, `lefty`: press at 0.5, re-arm below 0.3, one state per direction. Touch lane = `clamp(floor(lx / WINDOW_W * 4) + 1, 1, 4)`. Stamp with `love.timer.getTime()`.
- [ ] **Step 5: wire `game.lua`.** `love.keypressed(k, sc, isrepeat)`: ignore repeats for the duel. Add `love.gamepadpressed` and `love.gamepadaxis`. In the first `love.touchpressed`, after the `Notify` and `Transition` checks, skip touches where `CornerButtons.hitPause(lx, ly)`.
- [ ] **Step 6:** `CASE=notas` and `CASE=entrada` → `RESULTADO: OK`.
- [ ] **Step 7:** commit.

### Task 2: the duel uses them

**Files:** modify `src/ui/RhythmDuel.lua`, `groovecrab.lua` (`GC.DUEL`: `window = 0.16` in all five), `input.lua` (remove the four `rhythm_*` actions), `OnlineAdventureState.lua`, `assets/lang/translations.csv`; test `rhythm_duel`.

**Interfaces**
- Consumes: Task 1.
- Produces: `R.press(lane, t)` (`t` = song time, default `c.clock`); `R.setBlocked(on)`; `R.playing() → bool` (a duel exists and is not `done`; true also in the warning bar). `c.score` = sum of values, `c.strays` = count.

- [ ] **Step 1: write the failing cases.** `play` already takes a `pressFor`; add a helper `mash(diff, hz)` that presses the four lanes `hz` times per second for the whole duel.

```lua
function CASES.aporrear()                    -- pulsarlo todo sin parar nunca gana
    for _, d in ipairs({ 'easy', 'normal', 'hard', 'extreme', 'xtra' }) do
        for _, hz in ipairs({ 3, 5, 8, 12 }) do
            local r, c = mash(d, hz)
            check('aporrear', r and not c.ko, ('%s a %d Hz: %.0f %%'):format(d, hz, r.acc * 100))
        end
    end
end
```

Other cases, each one `check`:
  - `valor`: every note +110 ms on Normal → `acc` = 0.5 ± 0.02; every note +60 ms on Xtra → `acc` > 0.99 and `ko`.
  - `medio`: with `dt = 1/30`, a key event read this frame is judged at `clock - dt/2` (compare the error seen by `R.press`).
  - `vacio` (replaces today's): a press with no note within ±160 ms leaves `meter` alone; the same press with a note of another lane inside costs `lose / 2` and `strays == 1`.
  - `rebote`: a second press of the same lane 30 ms after its hit → `strays == 0`; 100 ms after, with the note still inside the window → `strays == 1`.
  - `pausa`: `R.setBlocked(true)`, queue two presses, update → no hits, no strays, and nothing arrives after unblocking.
  - `ultima`: the last note pressed at +140 ms → counted in `score`, even when it falls after `endT`.
  - `margen`: update to the new window.

- [ ] **Step 2:** run the harness → the new cases fail.
- [ ] **Step 3: implement.**
  - `readInput` becomes: for each `RhythmInput.take()` entry, `R.press(lane, c.clock - age - dt / 2)`. Delete the touch polling and `touchDown`. When blocked, or not playing, `RhythmInput.clear()`. Touch entries count only when `TouchControls.visible()`.
  - Hit: value `v` → `score += v`, `meter += v * gain - (1 - v) * lose`, text `rhythm.<rating>`.
  - Stray: costs only while any note, judged or not, is inside the window; free within 0.06 s of a hit in the same lane. `strays += 1`, `meter -= lose / 2`.
  - `acc = clamp((score - 0.5 * strays) / n, 0, 1)`.
  - Clock through `RhythmJudge.follow`. The duel ends when `clock >= endT` **and** every note is judged, or when the meter is empty (the boss waits `DUEL_WAIT` = 1 s, enough).
  - Update the file header comment; add `score` and `strays` to `logLine`.
  - `OnlineAdventureState`: `RhythmDuel.setBlocked(self.showPause)` before its update.
- [ ] **Step 4: texts.** `rhythm.perfect` EN → `SICK!`; new `rhythm.bad` (`MAL`, `BAD`) and `rhythm.awful` (`FATAL`, `AWFUL`).
- [ ] **Step 5:** `tools/tests/run.sh rhythm_duel` → `RESULTADO: OK`. Keep the `jugadores` table for the docs. Then `tools/tests/run.sh groovecrab_rules` → OK. `grep -rn "rhythm_left\|rhythm_right" src input.lua` → empty.
- [ ] **Step 6:** commit.

### Task 3: touch layout

**Files:** modify `RhythmDuel.lua` (`R.draw`), `AdventureState.lua` (lines 760 and 1397), `OnlineAdventureState.lua` (line 539), `OnlineAdventureHud.lua` (`drawScreen`); test `rhythm_duel`.

**Interfaces — produces:** `R.laneX(lane) → x` (centre, logical pixels), used by the strums, notes and splashes.

- [ ] **Step 1: failing case `carriles`:** with `TouchControls.visible` returning true, `R.laneX(l) == WINDOW_W * (l - 0.5) / 4` for the four lanes (rounded down); returning false, today's `x0 + (l - 1) * 84 + 42`.
- [ ] **Step 2: implement.** On touch: dancers drawn first, a dark band per lane instead of the central one, thin lines between lanes over the full height, and the meter on the line between lanes 2 and 3. Remove the old four rectangles.
- [ ] **Step 3:** in both states, touch controls are inactive and not drawn while `RhythmDuel.playing()`. The pause button stays.
- [ ] **Step 4:** case passes. `SHOT=1` renders both layouts (`duelo.png`, `duelo_tactil.png`); look at them: nothing overlaps the meter, the pause button is free.
- [ ] **Step 5:** commit.

### Task 4: delay calibration

**Files:** create `RhythmCalibrateState.lua`, `tools/sounds/rhythm_calibration.py` and its WAV; modify `RhythmJudge.lua`, `game.lua` (state `rhythm_calibrate`), `SettingsRows.lua`, `translations.csv`; test `rhythm_duel`, `menu_flow`.

**Interfaces — produces:** `RhythmJudge.calibrate(taps, beat) → ms | nil, reason`: `taps` = audio times in seconds, `beat` = 0.6. Each tap's error is against its nearest beat; the result is the median error in whole ms, clamped to ±300. Reasons: `'few'` (under 12 taps), `'uneven'` (median absolute deviation above 40 ms).

- [ ] **Step 1: failing case `calibrar`:** 16 taps at +85 ms with ±15 ms noise → 85 ± 10; the same with two taps 250 ms off → still 85 ± 10; 16 random taps → `nil, 'uneven'`; 8 taps → `nil, 'few'`; early taps (-40 ms) → -40 ± 10.
- [ ] **Step 2: implement `calibrate`** → case passes.
- [ ] **Step 3: the click track.** 100 BPM, 20 clicks from t = 0 every 0.6 s (the first 4 are a lead-in at a higher pitch), 12.6 s, mono, in the style and level of `tools/sounds/ui.py`. Verify by numbers: each onset within 1 ms of its beat.
- [ ] **Step 4: the screen.**
  - Enter: `Sound.stopMusic()`, load the WAV as a `'stream'` source (same latency path as the music), play it. Clock = `RhythmJudge.follow` over `source:tell()`.
  - Taps: `RhythmInput.take()`, any lane, at `clock - age - dt / 2`; those before the fifth click are ignored. Space counts too (`RhythmCalibrateState:keypressed` queues it with `RhythmInput.key('left')`).
  - Shows the instruction, a dot per tap and, at the end, the measured value. Success saves with `Settings.setRhythmOffset`; failure keeps the old value and offers to repeat.
  - Muted: shows the notice and does not start.
  - Leaving: `escape`, `start` or an on-screen button that does not count as a tap. Always stops the source, clears the queue and returns to `settings` with `{ tab = 'audio', row = 'rhythmCalibrate' }`.
  - Look: `MenuScene` + `MenuButton.panel`, like `TouchEditorState`.
- [ ] **Step 5: the row** `rhythmCalibrate` (`kind = 'action'`) right after `rhythmOffset`. Texts in es and en: `settings.row_rhythmCalibrate` (`CALIBRAR EL RITMO` / `CALIBRATE RHYTHM`), its `desc_`, and `calib.title`, `calib.tap`, `calib.done` (`{ms}`), `calib.uneven`, `calib.few`, `calib.muted`, `calib.again`, `calib.back`.
- [ ] **Step 6: `menu_flow`.** Add `rhythmCalibrate` to `want`. New check `calibrar`: open it from the row, leave, land on the same row with `rhythmOffset` unchanged; with `Settings.muted` it does not start.
- [ ] **Step 7:** both harnesses pass; look at a capture of the screen. Commit.

### Task 5: credits, docs and release

**Files:** `assets/story/credits.lua` (block `nieve`), `assets/legal/THIRD_PARTY_LICENSES.txt`, `docs/bosses/groovecrab.md`, `docs/architecture/menus.md`, `docs/story/credits.md`, `docs/design/README.md`, both design pages, `tools/tests/README.md`, `tools/README.md`, `version.txt`.

- [ ] **Step 1: credits.** Film line: `Friday Night Funkin' (rhythm timing)  ·  The Funkin' Crew Inc.  ·  Apache 2.0`; check in a `story_film` capture that the block still fits its scene. Licenses file: a `---` entry with the copyright line from Funkin's `LICENSE.md`, the URL, "rules and values re-implemented in Lua, modified", pointing at the Apache 2.0 text already in the file. (Their repo has no NOTICE file at its root, checked 2026-12-22.)
- [ ] **Step 2: docs.** `groovecrab.md`: files, difficulty table without the window column, ratings, strays, calibration, the new simulated-player table, and a history entry with the user's request. Design pages: status built. Harness rows in the tests README.
- [ ] **Step 3:** `tools/tests/run.sh project_check`, then `tools/tests/run.sh all` → `TODO OK`.
- [ ] **Step 4: release** as `CLAUDE.md` says: `version.txt` → 0.6.14, commit, fetch and check `origin/master`, push, `tools/deploy_server.sh`; report the version and commit it prints.
- [ ] **Step 5: hand-off.** Say what only a person can judge: the feel on a laptop keyboard, a phone, a gamepad and the Switch; how the click sounds; whether Hard and above are now too easy. Ask the user to play `prueba_duelo_ritmo`.
