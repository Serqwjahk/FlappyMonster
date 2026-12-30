# Signs, switches and short camera scenes (the showcase)

The user (2026-12-18): signs that talk about something out of sight, and switches whose effect is far away, left
players lost ("the player does not even know what just happened"). Design and the user's choices:
[signs-and-switch-order](../design/signs-and-switch-order.md).

## What

- **Important sign** (`hint` with `important`): walking past shows only a tag over the sign — a big "!" and the
  interact button (UP, the `grab` action) — pulsing. Pressing UP next to it (on the ground, carrying nothing, nothing to
  pick up in reach) starts a **showcase**: cinema bars, the camera glides to each `look` point, stays `lookTime` s,
  and comes back; the sign's text is shown at the bottom of the screen (HUD, the sign's bubble style), so it reads
  wherever the camera is. JUMP / confirm skips it. It can be replayed. Normal signs are unchanged (text when near).
- **A switch shows what it does** (`reveal` on anything connected to an Activator): when a player hits the Activator
  and the connected thing is OFF screen, the camera goes to show it the first time (per level attempt), with the
  world RUNNING (you see the Freezer fire, the door open). A door that counts (`need`) is shown once per Activator,
  even when it is already on screen (0.5.332: from the geode's right switch it was at the very edge, behind rock).
- **ON/OFF blocks:** an Activator listed in the level key `revealBlocks` ({col,row}; editor: Conectar → select the
  Activator → «Enseñar sus bloques al pulsarlo») shows the centre of its blocks the same way. A type with an area can
  say where the camera looks (`revealPoint()`: the flood, the middle of its area).
- **A pressure plate or a burrow** (a SOURCE, [puzzle-rooms](puzzle-rooms.md)) shows what it moves the same way, when a player
  is the one who presses the plate, and always for the burrow.
- Rule for levels (the user): an important switch moves ONE thing, or a group with one purpose.
- Freezer mode **`power`** ("Encendido con su Activador"): with its Activator ON it cycles like any Freezer (every
  `interval` s, the first at once); OFF, still. The mode `switch` (one shot per change) confused the user.

## Files

- `src/ui/Showcase.lua` — the scene (camera path, skip, bars and text) and `Showcase.revealPoints` (what an Activator
  shows). Camera and drawing only.
- `src/world/entities/types/items/hint.lua` — props `important`, `look` (points), `lookTime`; `Hint.readable`,
  `Hint:showcase`, the tag (`HintBubble.drawTag(x, top, a, mark)` in `src/ui/HintBubble.lua`, shared with the reset button
  of a [puzzle room](puzzle-rooms.md), which passes its icon as `mark`).
- `src/world/entities/base/EntityTypes.lua` — prop `reveal` for every `activatable` type (and `awake`).
- `src/world/level/LevelTiles.lua` — `Level:hitTile` notes toggled Activators in `level.toggleLog` (only when a state
  asks for it).
- `src/states/adventure/AdventureState.lua` — `self.showcase`, `_revealToggles`, the camera, the HUD hidden.
- `src/states/online/OnlineAdventureState.lua` / `Net.lua` / `Render.lua` — the same for the local player.
- `src/network/Protocol.lua` — input bit `IN_READ` (512, `IN_MAX` 1023), snapshot flag `PF_READ` (2048).
- `src/player/PlayerAdventure.lua` — `reading`: no control (`frozen`) and `isInvulnerable`.
- `src/player/OnlinePlayer.lua` — others see a small sign over a reading player.

## Single player / server / online client

- **Single player:** a sign's scene PAUSES the world (only the camera moves); a reveal keeps it running with the
  player `reading` (frozen, cannot be hurt). The HUD is hidden during a scene.
- **Online:** the world cannot pause. Both kinds are local to the player who started them: the client sends neutral
  input plus `IN_READ` every tick; the server (`server/srv/sim.lua`) and the client's prediction (`Predictor`) set
  `pa.reading` from it, so both agree (no corrections). Snapshots carry `PF_READ` so others see the sign icon.
  Reveals start from the `tile` event of a toggled Activator whose `playerId` is the local player.
- Signs never travel (they are drawing only); `reveal` / `important` / `look` are level data.

## How to extend

- **What a sign may say** (the user, 2026-12-30: signs gave too much away). One of three things: a BUTTON (which key does it), a rule that CANNOT BE SEEN, or a
  PROBLEM without its answer ("Three locks and no key"). Never the solution, never a whole mechanic that is learned by trying, never what is already on screen.
- **No text shows a secret exit or the way to it**: no sign near one looks at it (`project_check`, case `carteles`), and the Collection's clue names only the island.
- A sign that needs to show something: `important = true` and drag its `look` points in the editor onto what the
  player must SEE — the obstacle, not the solution (the closed door, not where the bomb is).
- Something a switch moves far away: tick «Mostrar al activarse» on it.
- Another source of scenes (an NPC, a boss intro): build a `Showcase.new{ points, text }` and set the state's
  `showcase` (online also sets `IN_READ` through `_collectInput`).

## Tests

`run.sh showcase_rules` (the real game: the sign scene of 5-1 with the world paused, the switch reveal of 6-1 with the world
running), `mechanics minicinematica` (camera path, skip, `Hint.readable`, `revealPoints`), `mechanics cryo_power`,
`online_smoke LEVEL=assets/levels/fabrica_criogenica.json WANTREAD=1` (online: reading, safe, no corrections).

## Decisions and history

- 2026-12-30 (0.6.81): the audit of all 170 signs, one by one: 107 removed (7 beside secret exits, 75 in puzzle rooms, 23 fillers, 2 without text), 28 trimmed, 63 left. It changes part of the review of 2026-12-18.
  See [signs-and-secrets-audit](../design/signs-and-secrets-audit.md).
- 2026-12-18: the review of every sign and switch applied (the user: "apply everything"): see
  [signs-and-switch-order](../design/signs-and-switch-order.md) § 5.
- 2026-12-18: the user's choices — signs as proposed, UP as the interact button, online local scenes with the player
  frozen and safe; A + B for 6-1 (the dock first, the roof only from it; the switch shows the dock gun).
- The first tag over important signs (a small button and a small "!") was too small next to the sign: now a dark
  tag with the "!" doubled and the button icon about 40 px.
- To judge in play: the tag's visibility, the scene's speed (0.8 s travel, 1.8 s hold), the bars.
