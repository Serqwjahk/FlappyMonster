# Effects and particles

Render-side effects in `src/fx/`: `Particles.lua` (every particle kind; `Particles.emit(kind, x, y, opts)`),
`SpriteStrip.lua` (animation strips), `RectBatch.lua` (many small draws of one image, or plain rects, in one batch: use it from about 15 in a row), `BossFx.lua`, `IceEncase.lua`, `IceDrips.lua`, `LavaFx.lua`, `Snowfall.lua`,
`WaterSurface.lua`, `NoiseMarks.lua`, `Darkness.lua`, `Silhouette.lua` + `Edge.lua` (the [contrast edge](contrast-edge.md)), `Sky.lua`, `Ambience.lua`; shared UI
celebration (confetti, fireworks) in `src/ui/Celebration.lua`.

**From the simulation** use `Entity.emitFx(kind, x, y)`: it reaches every client as an `fx` event (no options — a
variant needs its own kind name). **From drawing** call `Particles.emit` directly. Screen shake is a particle kind
(`shake_small`, `shake_big`, `shake_roar`); the level states add `Particles.shakeOffset()` to the camera.

## Breaking and dying (0.6.65)

The user, 2026-12-24: "some things break but drop the particles of the default breakable block and NOT of what actually
broke". One rule since then: **what breaks flies apart in pieces of itself and sounds like its material.**

- **Files:** `src/fx/DebrisArt.lua` (cuts the pieces out of the real sprite and reads the crumb / dust colours from its
  pixels, cached), `src/fx/TileBreak.lua` (a level block breaks: pieces + sound, single player and online),
  `Entity:breakFx` / `debrisKey` / `Entity.surfaceBurst` / `wallBonk` / `footFx` / `slideFx` (`base/Entity.lua`).
- **A new breakable tile** needs nothing: its `texture` gives the pieces, its material the sound (`breakSound`) and the way
  it falls apart (`shatter`: amounts of chunks / crumbs / dust, `splinters` for wood, `glint` for ice and metal).
- **A new entity that breaks** calls `self:breakFx()` (`true` = silent, something else already sounds). The pieces come from
  `editor.sprite`; `debris = { image, x, y, w, h, scale, material, variants }` in its definition changes them
  (`debrisVariant()` picks the variant; types with `isleArt`, or with the trait `isleSkin` when their island is in the prop `skin`, use their
  island's art; until 0.6.87 the Hopper, the Rollbug and the Balloon burst in Meadow colours on every island: `break_fx islas`). Never emit `block_break` from an
  entity: it means a LEVEL block and the online client drops it (that is why boxes broke with no debris online).
- **Enemies:** a stomp raises `enemy_pop` (dust, crumbs of its colours, small stars; before, nothing) and `dieBurst` raises
  `enemy_burst` in its own pieces (before, always Crabby red) with `enemyBurst`, or its material's sound for machines.
- **Bosses that go through the floor or ceiling** use `Entity.surfaceBurst(level, x, y, up)`: pieces of the tile that is there.
- **Online:** the `fx` event carries `look` (`type[:variant]`) next to `tile`. An old client ignores it (no protocol change).
- **The player:** `jump_dust`, `flap_puff` (air jump: magic, no wings), `bump` (head on a ceiling), `player_hit`,
  `player_die`, `shield_pop`; a ground pound adds `shake_tick`. Healing raises `heal`.
- **Tests:** `break_fx` (`SHOT=1`: grids of everything mid-break). It also fails when the code asks for an effect name that
  does not exist.
- **Decisions:** `collect` and `checkpoint` are EMPTY on purpose ("no sparkles on stars and checkpoints", 2026-09-26).
  Hit-stop only on dying (0.5.189). Sounds not listened to by anyone yet; the looks and the pound's shake wait for the
  user's verdict.

## Particles

- `src/fx/Particles.lua` — Particles.emit(kind,x,y) — **each kind is one function of the `EMIT` table**
  (`EMIT['kind'] = function(kind, x, y, opts) … end`; kinds that share a look point to the same function). To add a
  kind: one more entry, `emit` is not touched (until 0.5.182 it was one long `elseif` chain). `opts` is read-only (a
  shared empty table when nil). Kinds: gp_land, gp_start, block_break, oneup, spawn, spike_land, spike_pop, collect and checkpoint (both empty on purpose), chunk_break, enemy_pop, enemy_burst, jump_dust, flap_puff, bump, player_hit, player_die, shield_pop, heal, boss_hit, boss_blast, boss_big_blast, mortar_blast, fire_puff, ember, exhaust, smoke, sparks, mega_* (Mega Crabby), shake_small/shake_big (screen shake: states add Particles.shakeOffset() to the camera when drawing)

- **Physical particles** (`phys = true` in `Particles`): collide with the level set by
  `Particles.setLevel(level)` (Adventure/Online states): bounce off walls/ceilings,
  bounce and then REST on floors/platforms (`landingCross`), fall again without
  support, sink slowly in water; born inside a block → no collisions. Debris from a
  surface with a known normal (`opts.nx, ny`: the Mega on walls/ceilings) is born
  outside the block and looks for the material INTO the surface; on an invisible zone
  edge it uses the floor below. Impact kinds
  (block_break, spike_land, gp_land, spike_pop, mega_step/debris/dirt/slam/land) take
  the colours of the block they hit: `TileTypes.debris(def)` = tile `debris` →
  material `debris` → shades of its colour; the surface is probed around the point.
  A broken block's colours come from `Level:previousDef(c, r)` (setTileRaw/breakTile
  remember the old raw). Harness `subtiles`.

## Sprite strips

- src/fx/SpriteStrip.lua animation strips (frames side by side in one PNG): SpriteStrip.load(path[, frameW]) → :frameAt(t, fps), :draw(i, x, y, r, sx, sy)

## Ice drips and snowfall

- **Ice drips** (`src/fx/IceDrips.lua`, render-only, per client): tiles with `iceDrip` and air
  below grow drops (`fx/ice_drop.png`) that fall and splash. **Snowfall** (`src/fx/Snowfall.lua`):
  level JSON `"snow": true` (editor Nivel → Clima → "Nieve cayendo"), 3 depth layers of
  `fx/snowflakes.png`, visual only. Decoration `icicle` (Carámbano, `decorations/ice/icicle.png`,
  hangs from the top of its cell). Test arena `tools/levelgen/arenas/hielo.json`.

**Under lava** (`src/fx/LavaView.lua`, 0.5.315, the user): the LOCAL player's finished scene goes through the shader
`lava_view`: heat wave in 4 px blocks, orange tint and a strong orange vignette; the HUD stays clean. Head inside = full,
only the body = 40 %, fire resistance × 0.35, flashes off = less wave, no shaders = a plain orange veil. Nothing travels:
each client looks at its own position. `LavaFx.cover` draws the lava again at 35 % over the players inside (60 % hid them,
as they also blink) and throws drops on entering and leaving;
the blink drops to 60 % instead of 25 % while inside (`invulnAlpha`).

**Heat haze** (`src/fx/HeatHaze.lua`, 0.5.317, the user: "expand the heat distortion to every considerable heat source,
especially those that hurt, only in a coherent area around them"): each frame the hot things on screen are painted into a
small mask (1/8 size) and the scene waves only there, by how hot it is (the same wave as under lava, at most ~5 px). Nothing
hot in view = no extra pass. Who is hot is DATA: a tile or decoration type's `heat = { r, a, dy, len }`, an entity's
`e:heats()`, a blast in `HeatHaze.BURSTS`. Now: open lava (fake lava too, or it would give itself away), lava falls, lava
vents, the stone brazier, mortar fireballs, the Planetarium's ember planets, and bomb / boss / mortar blasts. Left out on
purpose: torches, glowing rocks, magma Gummies and lava Crabbies (small). Fire resistance × 0.35, flashes off × 0.4; under
lava only `LavaView` applies. Drawing only: hitboxes do not move. Harness `edge_look` case `calor`.

**Lava particles** (`fx/lava_fx.png`, animations `lava_bubble`, `lava_bubble_big`, `lava_pop`, `lava_drop` of the set
`fx`): four 5x5 frames, drawn ×3 by `LavaFx`. Until 3.93 the sheet was saved ×4 (80x20) by mistake while the code cut
5-px frames, so each particle was a 5x20 slice of the first cell; fixed on 2026-10-08 (the sheet is 20x5 again and
`make_world_art.py` saves it at scale 1). How it looks in play has not been judged by the user.

- `src/fx/Particles.lua` limits (0.5.11): at 600 live particles the oldest one is marked to go on the next update
  (hard cap 1200) and finished particles are removed by compacting the list in one pass (same draw order). Before,
  `table.remove(list, 1)` shifted the whole list for every new particle once full: bursts cost n².

## Player dust and rumble (0.5.188)

`land_dust` (a low puff to both sides on a hard landing, the floor's colours) and `skid_dust` (a few motes when turning
round at speed), emitted by the player (`PlayerAdventure` → `PlayerAdventure.fx`). Every screen shake (`shake_small`,
`shake_big`, `shake_roar`; not `shake_tick`) also makes the controller vibrate with the same strength and fall-off
(`src/core/Rumble.lua`).

## Camera zoom (2026-11-17)

`src/fx/CameraZoom.lua`: `z:to(k, secs)` (smooth), `z:update(dt)`, `z:focus(sx, sy)`, `z:push()` … `z:pop()`,
`z:point(sx, sy)` for HUD text placed over the world. It scales the finished scene canvas, so the camera and the
simulation never change. Used by the goal arrival (`AdventureState.WIN_ZOOM`, see `docs/story/story-mode.md`);
reusable for any other moment (`AdventureState.zoom`).

## History

- 0.5.182 (optimisation round): the `elseif` chain became the `EMIT` table. It exposed a hidden bug: `snow_burst` was
  written TWICE. The first one (the Big Snowball's huge burst: a shockwave and ~64 particles) always won; the second,
  the light snow-dust cloud written for the **Avalanche** (14 particles), never ran. The Avalanche emits `snow_burst`
  on release and once per column at the bottom, so it has always shown the Snowball's burst. Behaviour was kept; the
  Avalanche cloud is now kind `avalanche_dust`.
- 0.5.184: the user chose the Avalanche's own cloud: `avalanche.lua` emits `avalanche_dust` (lighter, 14 particles
  instead of ~64 and a shockwave per column).

