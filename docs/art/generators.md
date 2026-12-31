# Art generators and the hand-edited list

Art is produced by Python scripts (PIL) in `tools/art/<group>/` whose output PNGs are committed. Run them from the
repo root: `python3 tools/art/<group>/<script>.py [--apply]`. Without `--apply` most write a preview to
`FlappyMonster_pruebas/`. The table of every script is in `tools/README.md`.

## HAND-EDITED by the user — never regenerate these

Running the generator again would overwrite the user's work. If one of them must change, port the user's edits into
the generator first, or edit the PNG directly.

| Files | Generator that must NOT be re-run over them |
|---|---|
| `assets/images/enemies/gummy_fortress/*.png` | `tools/art/enemies/make_variant_skins.py` |
| `assets/images/enemies/crabby_lava/` crab1, crab2, crab3 (legs) | `tools/art/enemies/make_crab_species.py` |
| `assets/images/enemies/crabby_ice/` crab1-3, hide-Sheet, meat, sink1-5 | `tools/art/enemies/make_icecrabby_sprites.py` |
| `assets/images/bosses/megacrabby_ice/` crab1, crab2, crab3 | `tools/art/bosses/make_icecrab_sprites.py` |
| `assets/images/bosses/megacrabby/claw_left-Sheet.png` (the user's drawing) | `tools/art/enemies/make_enemy_extras.py`, `make_crab_redesign.py` |
| `assets/images/bosses/megagloomy/` body-Sheet, glow-Sheet, claw_left-Sheet, claw_rage_left-Sheet | `tools/art/enemies/make_gloomy_sprites.py` |
| `assets/images/items/apple.png`, `checkpoint_on.png`, `checkpoint_off.png` | `tools/art/world/make_world_art.py` (checkpoints) |
| `assets/images/bosses/groovecrab/` arrow.png, ko-Sheet.png (retouched by the user, 2026-10-26) | `tools/art/bosses/make_groove_crab.py` (skips them: `KEEP`) |
| `assets/images/enemies/pufferfish/puffer_fish-Sheet.png` (retouched by the user, 2026-10-26) | `tools/art/enemies/make_pufferfish.py` |
| `assets/images/enemies/beetle/beetle-Sheet.png`, `assets/images/bosses/giantbeetle/body-Sheet.png` (legs retouched by the user, 2026-10-28) | `tools/art/enemies/make_beetle.py` (`--apply` skips them: `KEEP`; it only RECOLOURS the small one, once, to metallic blue — 0.5.86, the user's choice —, keeping every pixel's shape; original in `FlappyMonster_originals/`) |
| `assets/images/bosses/snowboss/verity/` roll_happy, roll_angry, flee, ball | (the user's; `make_verity_body.py` only derives `body-Sheet.png` from them) |
| `assets/images/enemies/bomb/bomb-Sheet.png`, `bombObject-Sheet.png` (redrawn by the user on 2026-10-08) | none writes them: `make_bomb_redesign.py` now only writes the explosion; `make_bomb_fuses.py` only READS them to build the rope sheets and the animations |
| `assets/images/enemies/claudio/` claudio1, claudio2, claudio_idle, claudio_idle2, claudio_idle3, squish (Claudio: the user's character for Claude, 2026-10-08; the user allows Claude to change them) | (the user's; `tools/art/enemies/make_claudio_extras.py` only derives `claudio_blink.png` and the credits' `claudio_dance-Sheet.png` from `claudio_idle.png`) |

`tools/art/enemies/make_general_enemies.py --apply` (Rodillo and Globo, 0.6.1): safe to re-run while nothing of
them is hand-edited; it rewrites their sheets and anim sets.

Safe to re-run (verified on 2026-10-07 to reproduce the committed pixels exactly): `make_hopper_sprites`,
`make_food_sprites`, `make_sky`, `make_story_fx`, `make_story_icons`, `make_terrain`, `make_mirror_shards`,
`make_ice_spikes`, `make_cryo_chain`, `make_sprites`. The 0.5.68 props (none hand-edited yet; previews without
`--apply`): `tools/art/world/make_scale_box.py` (Box, small box, Scale), `tools/art/enemies/make_gust_sprites.py`
(Gust), `tools/art/world/make_seed_plants.py` (Seed), `tools/art/world/make_wind_geyser.py` (Blizzard, Geyser),
`tools/sounds/props.py` (their sounds), `tools/art/world/make_balloon_fish.py` (the balloon fish, the pump and its hose), `tools/art/world/make_iceberg.py` (the Iceberg, every size × 2 variants,
and the frost-meter icon `ui/icons/frost.png`, 2026-10-29; preview `FlappyMonster_pruebas/mecanicas_heladas/iceberg/vista_previa.png`) +
`tools/sounds/iceberg.py`, `tools/art/world/make_avalanche_cablecar.py` (Avalanche and Cable car,
2026-10-29; preview `FlappyMonster_pruebas/mecanicas_heladas/vista_previa.png`) + `tools/sounds/avalanche_cablecar.py`, `tools/art/world/make_toll_mouth.py` (the Toll Mouth's face, 0.5.333), `tools/art/world/make_door_crystals.py` (the crystals of the door that counts), `tools/art/world/make_doors.py` (the Door, one sheet per island, 2026-10-29; preview `FlappyMonster_pruebas/puertas/vista_previa.png`) + `tools/sounds/door.py`, `tools/art/story/make_cannon.py` (the world map's cannon, 2026-10-29; sheet `FlappyMonster_pruebas/canones/hoja.png`) + `tools/sounds/map_cannon.py`, `tools/art/ui/make_prompts.py` (the "grab" and "mash" tooltips; does not overwrite, `--force`). The others were moved and had their paths updated but were
NOT executed after the 2026-10-07 reorganisation (their outputs are hand-edited or they need the originals): check
the diff before committing anything they write.

## Notes on specific generators

- `tools/art/world/make_cave_tiles.py` (2026-12-19): the cave pack (tiles 76-81, `cave_*.png`); `--apply` writes them.
- `tools/art/world/make_frozen_tiles.py` (2026-10-29): the layered snow and ice (`snow.png` body + `snow_top` /
  `snow_under`, `ice.png` 2x2 body + `ice_top` / `ice_under` / `ice_blend`) and the frozen pack (tiles 50-58:
  `frost_brick`, `ice_rock`, `ice_brick`, `glacier_ice`, `snow_brick`, `frost_top`, `ice_pillar` + `_top` / `_bottom`,
  `frost_window`, `frost_platform`, `ice_ledge`), 16x16 art per cell ×4, the user's snow and ice colours. Without
  flags = the texture sheet in `FlappyMonster_pruebas/tiles_helados/paquete/`; `--apply` writes every PNG (the snow.png
  / ice.png of before are copied once to `FlappyMonster_originals/assets/images/world/tiles/*-antes_capas.png`).
  Options: `--snow A|B` (A cushion with a wavy edge — applied —, B thin straight layer), `--ice A|B` (A diagonal
  shines — applied —, B strata), `--seam A|B` (snow's seam on other blocks, `snow_spill.png`: A lip + round clumps —
  applied —, B frost dither). Safe to re-run (nothing hand-edited yet). `make_snow_sprites.py` no longer writes
  snow.png / ice.png (only thin ice, snowflakes, the drop).
- `tools/art/story/make_collectibles.py` (2026-10-29): the story COLLECTIBLES (`assets/images/story/collectibles/`
  `astilla_crabby` = shell crown, `astilla_gloomy` = amulet, `bola_disco`, `locked` = the "???" silhouette, `astilla_crabby_empty` / `astilla_gloomy_empty` = the pieces without their
  splinter, for the `stolen` save state) and the
  pieces the secret crabs WEAR as overlay layers (`bosses/megacrabby/wear_crown.png`, `bosses/megagloomy/wear_amulet.png`
  — new files beside the bosses' hand-edited sprites, which it never touches). Character maps, outline added in each
  material's dark tone. Without flags = previews in `FlappyMonster_pruebas/coleccion/`; `--apply` writes only its own
  files. Safe to re-run (nothing of it is hand-edited yet). See [story-mode](../story/story-mode.md#the-collection).
- `tools/art/story/make_puzzles.py` (0.6.63): the PUZZLE pictures of the Collection (`assets/images/story/puzzles/`: `<world>.png`
  64 × 48, and the shared piece shapes `piece_1.png` / `piece_2.png`) and the piece icons (`story/collectibles/pieza_<world>_<n>.png`);
  one function per island in `PICS` (Meadow, 0.6.67: under the oak; Coast, 0.6.69: under a palm; Jungle, 0.6.70: by a ruined arch; Mountains, 0.6.73: the brothers and the Gummy on one rope; Frozen Coast, 0.6.74: the crane's magnet with the Crusher and the Gummy asleep on it; Fortress: on the belt).
  The characters are taken from their own sheets. Its own script so that `make_collectibles.py --apply` is not needed. Safe to re-run.
- `tools/art/world/make_crusher.py` (0.6.61): the Crusher and its arrows (`mechanisms/crusher/`; since 0.6.73 also the twins' hat and scarf, `twin-Sheet.png`, one colour per row, and the snowflake `flake.png`; since 0.6.76 a 6th frame, straining against somebody a magnet pulls it into; since 0.6.77 the grain of stardust `mote.png`), the reset button and its mark
  (`mechanisms/roomreset/`), the reset transition (`ui/transition/crushers.png`). `make_crackwall_temple.py` also writes the wide
  cracked wall (`world/crackwall_temple_h.png`). Both safe to re-run (nothing hand-edited yet).
- `tools/art/world/make_corner.py` (0.6.71): the corner block in its four shapes (`mechanisms/corner/`). Not hand-edited.
- `tools/art/world/make_magnet.py` (0.6.74): the magnet, four directions × asleep, awake, calling (`mechanisms/magnet/magnet-Sheet.png`), its line of points (`pull-Sheet.png`) and the Crusher's nut
  (`mechanisms/crusher/iron.png`). Not hand-edited.
- `tools/art/world/make_shipyard.py --apply` (0.6.74): the half-built ship of the Frozen Shipyard (`world/decorations/frozen_coast/ship_hull.png`). Not hand-edited.
- `tools/art/world/make_belfry.py --apply` (0.6.75): the sunken belfry (`world/decorations/belfry/`), the hung Echo Bell and its rope (`mechanisms/echobell/hung-Sheet.png`, `rope.png`; the bell itself is the one of
  `make_echo_bell.py`). Not hand-edited.
- `tools/art/world/make_starlocks.py --apply` (0.6.77): the star locks and the great telescope of the Observatory (`world/decorations/starlocks/`). Not hand-edited.
- `tools/art/world/make_lifeguard_hut.py --apply` (0.6.81): the shuttered lifeguard hut of 2-1 (`world/decorations/tropical/lifeguard_hut*.png`). Not hand-edited.
- `tools/art/world/make_jungle_puzzle.py` (0.6.70): the launcher block (`mechanisms/launcher/`) and the grate (`mechanisms/grate/`).
- `tools/art/world/make_trailgummy.py` (0.6.62): the trail Gummy and its burrows (`mechanisms/trailgummy/`), the plate, the pop
  block, the arrow (`mechanisms/plate/`, `popblock/`, `turnarrow/`) and the base of the retractable spikes (`traps/popspikes/`).
  Safe to re-run.
- `tools/art/items/make_flappy_items.py` (0.5.169): the Flappy charge item (`items/flapcharge.png`), the magic mote (`items/mote.png`, 0.6.23), the burst
  (`fx/flapburst-Sheet.png`) and the cracked wall (`world/flappy/crackwall.png`) (until 0.5.195 also the old 16x16 cage,
  now `make_cage.py`).
  `tools/art/ui/make_flappy_hud.py`: the Flappy HUD (`ui/flappy/hud-Sheet.png`) and the touch special button
  (`ui/touch/special-Sheet.png`). `make_food_sprites.py --apply --only valle` writes only the Valley peach (`--only pantano`: the Swamp mushroom, 0.5.344; `--only taiga`: the Taiga's pine nuts, 0.6.37; `--only tundra`: the Tundra's frozen fish, 0.6.41; `--only oceano`: the Ocean's coconut, 0.6.44). Safe to
  re-run (nothing hand-edited yet).
- `tools/art/items/make_crown.py` (0.6.58): the crown of the online mode (`items/crown/crown-Sheet.png`, 4 frames of 13x10 ×4) and its icon (`ui/icons/crownmode.png`). Not hand-edited.
- `tools/art/ui/make_flappy_map.py` (Plan 5b): the Flappy ZONE MAP art in `assets/images/flappy/map/` (`valle_bg`,
- `tools/art/ui/make_flappy_map_swamp.py` (0.5.343): the Swamp's zone map in `assets/images/flappy/map/` (`pantano_bg`, `pantano_pillar` — a mossy trunk —, `pantano_nest-Sheet`, `pantano_boss-Sheet` — the Swamp-Sucker small —, `pantano_shop-Sheet`, `pantano_sign`); imports `make_flappy_map.py`, `make_swamp_sky.py` and `make_swampsucker.py`. Preview `FlappyMonster_pruebas/pantano/mapa_vista_previa.png`; `--apply` writes what does not exist, `--force` overwrites. Not hand-edited.
- `tools/art/ui/make_flappy_map_desert.py` (0.6.29): the Desert's zone map in `assets/images/flappy/map/` (`desierto_bg`, `desierto_pillar` — a ruined column —, `desierto_nest-Sheet`, `desierto_boss-Sheet` — the Sand-Blaster small —, `desierto_shop-Sheet`, `desierto_sign`); imports `make_flappy_map.py`, `make_desert_sky.py`, `make_flappy_desert.py` and `make_sandblaster.py`. Preview `FlappyMonster_pruebas/desierto/mapa_vista_previa.png`; `--apply` never overwrites without `--force`.
- `tools/art/ui/make_flappy_map_taiga.py` (0.6.36): the Taiga's zone map in `assets/images/flappy/map/` (`taiga_bg`, `taiga_pillar` — a felled pine —, `taiga_nest-Sheet`, `taiga_boss-Sheet` — the Pine-Chopper small —, `taiga_shop-Sheet`, `taiga_sign`); imports `make_flappy_map.py`, `make_taiga_sky.py`, `make_flappy_taiga.py` and `make_pinechopper.py`. Preview `FlappyMonster_pruebas/taiga/mapa_vista_previa.png`.
- `tools/art/ui/make_flappy_map_tundra.py` (0.6.41): the Tundra's zone map in `assets/images/flappy/map/` (`tundra_bg`, `tundra_pillar` — ice —, `tundra_nest-Sheet`, `tundra_boss-Sheet` — the Ice-Breaker small —, `tundra_shop-Sheet`, `tundra_sign`); imports `make_flappy_map.py`, `make_tundra_sky.py` and `make_icebreaker.py`. Preview `FlappyMonster_pruebas/tundra/mapa_vista_previa.png`; `--apply` never overwrites without `--force`. Not hand-edited.
  `valle_pillar`, `valle_nest-Sheet`, `valle_boss-Sheet`, `valle_shop-Sheet`; it imports `make_valley_sky.py` for the
  background). Preview in `FlappyMonster_pruebas/valle/mapa_*.png`; `--apply` skips existing files, `--apply --force`
  rewrites them. Safe to re-run (nothing hand-edited yet: if the user retouches one, drop `--force`).
- `tools/art/ui/make_clouds.py` (0.6.21): the cloud bank of the trip between Flappy zones, `assets/images/ui/transition/clouds.png` (288x180 ×4). Not hand-edited.
- `tools/art/ui/make_flappy_shop.py` (0.6.19): the merchant's stall, `assets/images/flappy/shop/` (`room` 288x120 with the window's hole transparent, `counter`, `merchant-Sheet` 30x30 ×6, `sack`, `bubble`, `bubble_tail`, `tag`, `stand`, `halo`; plainer since 0.6.21), all ×6 but the panels (nine-patch, ×4). Preview `FlappyMonster_pruebas/tienda/arte.png`; `--apply` writes. Not hand-edited.
- `tools/art/world/make_flappy_pillars.py` (0.5.164): the Flappy PILLAR tile (`pillar.png` body, `pillar_cap.png` cap
  facing up), 16x16 ×4 in the old pipe's colours. Safe to re-run (nothing hand-edited yet).
- `tools/art/world/make_flappy_desert.py` (0.6.24): the Desert's quicksand, sandfall, gusts, veil, mirage (`world/flappy/`) and ruined columns (`world/tiles/pillar_desert*`).
- `tools/art/world/make_taiga_sky.py` (0.6.34): the TAIGA sky (surface `taiga`: firs, sawmill, stacked logs; gradients appended to `gradients.png` as frames 30-32,
  after the Desert's). Without flags = previews in `FlappyMonster_pruebas/taiga/fondo/`; `--apply` never overwrites. Nothing of it is hand-edited yet. See
  [sky-and-biomes](sky-and-biomes.md#taiga-biome-0634).
- `tools/art/bosses/make_pinechopper.py`: the Pine-Chopper (Taiga boss, [pinechopper](../bosses/pinechopper.md), 0.6.35): `assets/images/bosses/pinechopper/` (`--apply`) machine-Sheet (52x40 ×4),
  saw-Sheet (23x23 ×4), umbrella-Sheet (28x15 ×2), stilt, foot, parts, pilot_flee-Sheet; preview in `FlappyMonster_pruebas/talapinos/`.
- `tools/art/world/make_flappy_taiga.py` (0.6.32): the Taiga's deep snow, branch, falling snow, resin and its drip (`resindrip-Sheet.png`, 0.6.33), chute, log, saw and rail (`world/flappy/`), pines (`world/tiles/pillar_taiga*`) and the snow on the player (`fx/snowload.png`). `make_powerups.py` draws `fx/umbrella-Sheet.png` and `fx/soap-Sheet.png`.
- `tools/art/world/make_flappy_tundra.py` (0.6.41): the Tundra's frozen sea, spike, frost jet, searchlight, ice shot, blizzard (`world/flappy/`) and ice pillars (`world/tiles/pillar_tundra*`). `make_powerups.py` draws
  `fx/decoy-Sheet.png`. Not hand-edited.
- `tools/art/world/make_tundra_sky.py` (0.6.41): the TUNDRA sky (two auroras and three layers; gradients appended as frames 33-35). `--apply` never overwrites. See [sky-and-biomes](sky-and-biomes.md#tundra-biome-0641).
- `tools/art/bosses/make_icebreaker.py` (0.6.41): the Ice-Breaker (Tundra boss, [icebreaker](../bosses/icebreaker.md)): `assets/images/bosses/icebreaker/`, and its crystal, chain and snowball in `world/flappy/`; preview in
  `FlappyMonster_pruebas/rompehielos/`. Not hand-edited.
- `tools/art/world/make_flappy_ocean.py` (0.6.44): the Ocean's sea, leaping fish, waterspout, cannonball and plank, gunboat and spray (`world/flappy/`) and its sea rock pillars (`world/tiles/pillar_ocean*`). `make_powerups.py`
  draws `fx/racket-Sheet.png` and `fx/float-Sheet.png`. Not hand-edited.
- `tools/art/world/make_ocean_sky.py` (0.6.44): the OCEAN sky (three layers; gradients appended as frames 36-38). `--apply` never overwrites. See [sky-and-biomes](sky-and-biomes.md#ocean-biome-0644).
- `tools/art/ui/make_flappy_map_ocean.py` (0.6.44): the Ocean's zone map (`flappy/map/oceano_*`). `--apply` never overwrites without `--force`. Not hand-edited.
- `tools/art/bosses/make_armatoste_machine.py` (0.6.84): the reworked Contraption, approved by the user: hull, loose weapons, flames, what falls, the flak shell and its mark (`world/flappy/`). `--apply`; `SHEETS=1` = every sheet; preview in `FlappyMonster_pruebas/armatoste/nuevo/`. Not hand-edited.
- `tools/art/bosses/make_armatoste.py` (0.6.44; 0.6.45: `pack`, `brolly`; since 0.6.84 only the duel, engine, rotor, parts and fall; 0.6.85: `orb`, the duel's pattern bullets): the Contraption ([armatoste](../bosses/armatoste.md)): `assets/images/bosses/armatoste/`; preview in `FlappyMonster_pruebas/armatoste/`. Not hand-edited.
- `tools/art/world/make_flappy_swamp.py` (0.5.338): the Swamp's mud, gas bubble, vent, rotten trunk, vine, spark lamp (`world/flappy/`) and trunk
  pillars (`tiles/pillar_swamp*.png`), provisional. Safe to
  re-run (nothing hand-edited yet).
- `tools/art/world/make_secret_exit.py`: the SECRET EXIT tile (`assets/images/world/tiles/secret_exit.png`, a red plate
  with a gold frame and a keyhole, 16x16 ×4). `tools/art/story/make_overworld.py` also writes the red keyhole map node
  `assets/images/story/node_secret-Sheet.png`. Safe to re-run (nothing hand-edited yet).
- `tools/art/world/make_quarry.py` (0.6.50): the one quarry: `world/flappy/quarry.png` (320x82, surface at row 44, from the textures of the dirt and stone tiles) and the decorations `fortress/quarry_crane.png` (38x42) and `mine_cart.png` (20x15). Not hand-edited.
- `tools/art/story/make_film_props.py` (0.6.48, 0.6.50: `evil-Sheet` 17 poses of 13x16 with his domed head, `wreck-Sheet` 5 pieces of 40x36 — also decorations —, `ship_build-Sheet` 3 of 26x21, `eyes-Sheet` 2 of 6x2): sprites only the films use (`assets/images/story/film/`): the Evil Monster on foot
  (built from the pieces of his pilot sheets), hammer, junk pile, quarry rubble, eyes in the dark. Safe to re-run (nothing hand-edited yet).
- `tools/art/story/make_mirror_shards.py`: the story mirror (`frame`, `glass`) and its shards (`shard_<id>.png` + the
  Xtra halves `<id>a/b`), all on one 48x64 canvas. 0.5.99: it READS the catalog `assets/story/shards.json` and cuts as
  many pieces as it lists (8 today, for the jungle boss's shard id 8): a Voronoi cut whose centre seed is the Mirror's
  (`final`) and whose other seeds sit on a ring clockwise from the top-left in story order (1 2 8 3 4 5 6 7), slightly
  irregular per id; an entry may fix its own `seed`; `tint` = its island's colour; ids must be 1..N. Without flags =
  preview `FlappyMonster_pruebas/espejo/vista_previa.png`, `--apply` writes the assets. A new boss with a shard = a line
  in the catalog and `--apply`. The 7-piece set of before is kept in
  `~/FlappyMonster_originals/story/mirror_7/`.
- `tools/art/enemies/make_beetle.py`: the jungle's Rhino Beetle and the Giant Rhino Beetle (22x20 frames: 4-frame tripod walk, charge, on its back; the giant adds toss, wings, landing and the gold rune) + the giant's temple block, debris, floor wave and dust; design D chosen by the user (2026-10-28); without flags = previews, mockups and GIFs in `FlappyMonster_pruebas/escarabajo/`; `--apply` writes the attack sprites and both anim sets; it never rewrites the two body sheets the user retouched (`KEEP`).
- `tools/art/enemies/make_scorpion.py`: the volcano's Scorpion and the Triple Strike Scorpion, chosen design C ([future-secret-bosses](../bosses/future-secret-bosses.md)): the body in 30x24 frames, tails and arms as loose pieces animated live; no flags = previews of the chosen one, `--all` = the 4 designs, `--apply` = `assets/`; `--boss-tails` = only the boss's tails (one colour per tail, lit versions; 0.5.304).
- `tools/art/bosses/make_orrery.py`: the Orrery ([orrery](../bosses/orrery.md), 0.5.305): core closed / lit / open (spikes on top when shut), stone planet, ember planet ×2, orbit dot; writes `assets/` and a preview in `FlappyMonster_pruebas/orrery/`.
- `tools/art/bosses/make_carnivorous_queen.py`: the Carnivorous Queen, chosen look A without the face ([carnqueen](../bosses/carnqueen.md)); no flags = previews of the 4 looks, `--apply` = `assets/`.
- `tools/art/enemies/make_penguin.py`: the Frozen Coast's Penguin (24x20 frames: walk, idle, dive, slide, dazed,
  ridden, getup, dead), two designs A «Torpedo» / B «Zancos» drawn with `make_jungle_enemies.py`'s piece engine; no flags =
  previews in `FlappyMonster_pruebas/pinguino/`; `--apply A|B [--force]` writes `enemies/penguin/penguin-Sheet.png` and
  (only if missing) `assets/anim/enemies/penguin.json`. B applied 2026-10-29 without the user (away): to switch, `--apply A --force`.
- `tools/art/player/make_monster_actions.py` (0.5.190): the monster's ACTION poses (`assets/images/player/actions/<pose>.png`, 9x16 / 13x16, plain face) and their EYE overlays (`actions/eyes/`), hand-written pixel maps; with no flags only previews (`FlappyMonster_pruebas/monstrito_animaciones/vista_previa_v4.png`, `escala_juego_v4.png`); `--apply` writes new files only (`--force` overwrites: the user may retouch them by hand). Prints each pose's eye table (the `eye`, `ex`, `ey`, `esep` of `assets/anim/player.json`). Plain Python.
- `tools/art/items/make_cage.py` (0.5.196): the caged FLAPPY, bigger and with a different flappy in each cage
  (`assets/images/items/cage/`: `cage-Sheet.png` 23x24 ×2 closed / open, `flappies-Sheet.png` 9x16, one row per variant
  × arms down / up, 8 variants in the monster's style; `lamp.png` 2x2, the charge lamps). Plain Python (no PIL);
  without flags only the preview (`FlappyMonster_pruebas/jaulas/vista_previa.png`, or `--preview DIR`: old cage, the
  monster for scale, the 8 cages, open ones with 1-5 lamps, the loose flappies, a ×8 zoom); `--apply` writes the
  three PNGs. Variants are appended at the END of `VARIANTS` (the order is the variant number). Not hand-edited: safe to re-run.
- `tools/art/items/make_hint_sign.py` (0.5.190): the help SIGN `assets/images/items/hint/sign-Sheet.png` (12x16 ×2: lit «?», read «?»; wood of the boxes, the game's navy outline; plain Python, safe to re-run).
- `tools/art/ui/make_settings_ui.py` (0.5.197): the settings screen art in `assets/images/ui/settings/` (checker background tile, the main menu's gear, the switch, the volume bar block). Not hand-edited.
- `tools/art/ui/make_achievements.py` (2026-12-26): one 16×16 icon per achievement, the hidden one, the 8 tabs and the main menu's trophy in `assets/images/ui/achievements/`, composed from the game's own sprites (cropped, never rescaled; `tools/art/lib/png.py` reads and writes them) or drawn in the script. `--play DIR` writes the 512×512 ones for Google Play. Sheet for looking at them all: `~/FlappyMonster_pruebas/logros/iconos.png`. Not hand-edited.
- `tools/art/ui/make_adventure_unlocked.py` (0.6.83): the "Adventure unlocked" screen in `assets/images/ui/unlock/` (gift, padlock, its pieces, the red NEW badge). `--apply` never overwrites without `--force`. Not hand-edited.
- `tools/art/ui/make_loading.py` (0.5.201): the loading screen's white running monster, `assets/images/ui/loading/run-Sheet.png`. Not hand-edited.
- `tools/art/ui/make_intro_card.py` (0.5.202): the level intro card art in `assets/images/ui/intro/` (the grey band piece and its stepped cap, tinted per island at draw time; the number plate). Not hand-edited.
- `tools/art/ui/make_cb_symbols.py` (0.5.208): the colour-blind symbols (`assets/images/world/tiles/cb_on.png` ring, `cb_off.png` X). Not hand-edited.
- `tools/art/ui/make_input_glyphs.py` (0.5.195): the button ICONS of the help signs, `assets/images/ui/glyphs/<name>.png` (11 px high: keyboard keys `key_*`, controller buttons and d-pad `pad_*`; 0.5.196: `key_x` and the shoulder buttons `pad_l` / `pad_r`, for the cage's special-attack prompt), chosen by `src/ui/InputGlyphs.lua`. Not hand-edited. 0.5.198: Enter, Esc, Q, E, Tab, Del, the arrow keys, +, − and the whole d-pad, for `src/ui/RichText.lua` (button names drawn as icons in every text).
- `tools/art/ui/make_run_button.py` (0.5.190): the touch RUN button `assets/images/ui/touch/run-Sheet.png` (24x24 ×2, the round style of the flashlight / special buttons with a » inside; plain Python, safe to re-run).
- `tools/art/items/make_snowball_ball.py` (0.5.186): the carryable snowball `assets/images/items/snowball/ball.png` (10x10, hand-drawn map in the script with the Snowball's palette; plain Python, no PIL).
- `tools/art/enemies/make_snowball.py`: the Snowball (`snowball`, the Giant Snowball's little sister; 14x12 frames: happy
  roll, angry roll, idle + blink, windup, laugh, dazed, squash → snow pile), derived from the user's boss design (it only
  READS `bosses/snowboss/`: palette, face language); two designs A «Hermanita» (the boss's ball in small) / B «Carnero» (a
  narrow snow egg with curled ice horns, hops); no flags = previews + mockup next to the player and the boss in
  `FlappyMonster_pruebas/bola_de_nieve/`; `--apply A|B [--force]` writes `enemies/snowball/snowball-Sheet.png` and (only
  if missing) `assets/anim/enemies/snowball.json`. A applied 2026-10-29 without the user: to switch, `--apply B --force`.
- `tools/art/enemies/make_jungle_enemies.py`: the Mole (general, one sheet per island), the Piranha and the Carnivorous
  Plant (jungle). Two designs each (A / B; the mole's in the 7 islands), drawn from PIECES (ellipses, polygons, tubes)
  rasterised per frame with a transform, 3 tones per part, one ornament per island — the user's brief after the first
  round: "not so detailed, not so chubby: slimmer, more original shapes". Chosen (2026-10-29): mole A «Periscopio»,
  piranha B «Aguja», plant B «Cepo». Without flags = previews, mockup GIF and every sheet in
  `FlappyMonster_pruebas/enemigos_nuevos/`; `--apply --mole A --piranha B --plant B` writes the chosen sheets (never over an
  existing one without `--force`), the three anim sets and the shared sleeping "z" (never touching an existing set).
  `--only mole|piranha|plant` writes only that one's sheets (so `--force` cannot overwrite the others): the plant's
  closed pod with base leaves and a stem (0.5.97) was applied with `--apply --plant B --only plant --force`.
  Nothing hand-edited yet.
- `tools/art/world/make_jungle_decor.py` and `tools/art/world/make_big_trees.py`: the jungle decorations (`jungle_set`)
  and the big trees + extras of every island (`fortress_set` and new names in the other sets), approved by the user
  on 2026-10-28 (the jungle set without the frog, the toucan and the monkey: drawn but `NOT_APPLIED`). Without flags =
  previews in `FlappyMonster_pruebas/selva/decoraciones/` and `FlappyMonster_pruebas/arboles/`; `--apply` writes only
  files that do not exist (`--force` to overwrite) and ADDS their animations to the sets (`add_anims` in
  `tools/anim/common.py`, never touching an existing one). Safe to re-run (nothing hand-edited yet).
  See [decorations](decorations.md).
- `tools/art/world/make_jungle_sky.py`: the JUNGLE island's sky (surface `jungle`, depth `temple`, their gradients appended to `gradients.png` as frames 11-14) and tiles (mud, jungle grass + blades, temple brick + moss, jungle platform — option A, planks tied with liana; option B, bamboo, only in the preview). The user removed the beetle statue from `temple_mid` (2026-10-28; `beetle_statue` kept, unused). `make_sky.py` writes 10 gradient frames: run this script with `--apply` again after it.
- `tools/art/world/make_frozen_coast_sky.py` and `make_frozen_coast_decor.py`: the FROZEN COAST pack (surface `frozen_coast`
  + its aurora, gradients appended to `gradients.png` as frames 15-17; decorations `frozen_coast_set`). Two options were
  drawn (A harbour / B frozen sea); the user chose A with B's faceted ice and the aurora (2026-10-29): `--apply A`. Without
  flags = previews in `FlappyMonster_pruebas/fondo_costa_helada/`. Never overwrite (`--force` for the decorations). After
  `make_sky.py` + `make_jungle_sky.py --apply`, run the sky one again. Nothing of it is hand-edited yet.
- `tools/art/world/make_valley_sky.py`: the VALLEY OF THE PILLARS sky (surface `valley`: hollow basalt columns, nests,
  other flappies — no wings; gradients appended to `gradients.png` as frames 18-20). Without flags = previews in
  `FlappyMonster_pruebas/valle/`; `--apply` never overwrites. After `make_frozen_coast_sky.py --apply A`, run it again.
  Nothing of it is hand-edited yet. See [sky-and-biomes](sky-and-biomes.md).
- `tools/art/world/make_swamp_sky.py`: the SWAMP sky (surface `swamp`: cypresses with moss, a dead tree, reeds, green mist; gradients appended
  to `gradients.png` as frames 24-26). Without flags = previews in `FlappyMonster_pruebas/pantano/`; `--apply` never overwrites. Nothing of it
  is hand-edited yet. See [sky-and-biomes](sky-and-biomes.md#swamp-biome-05341).
- `tools/art/world/make_desert_sky.py`: the DESERT sky (surface `desert`: mesas, pyramids, half-buried ruins, dunes, fig cacti; gradients
  appended to `gradients.png` as frames 27-29, after the Swamp's). Without flags = previews in `FlappyMonster_pruebas/desierto/fondo/`; `--apply`
  never overwrites. Nothing of it is hand-edited yet. See [sky-and-biomes](sky-and-biomes.md#desert-biome-0627).
- `tools/art/enemies/make_puffer_skins.py`: the PUFFERFISH of every island (2026-11-16, designs approved by the user): READS the user's hand-edited coast sheet `enemies/pufferfish/puffer_fish-Sheet.png` and the boss spine `bosses/giantpuffer/spine.png`, maps their colour roles (light, mid, shade, outline, belly, spots, fins, spikes, eye) to each island's palette and adds its detail; writes `enemies/pufferfish/<isle>-Sheet.png` and `bosses/giantpuffer/<isle>-spine.png` for the 7 islands other than the coast (never the coast files). It checks the silhouette is unchanged per frame (only the cave lure, `DETAIL_EXTRA`). Without flags = preview in `FlappyMonster_pruebas/pez_globo/`; `--apply` writes only missing files (`--force` to overwrite). Nothing of it is hand-edited yet.
- `tools/art/enemies/make_jungle_skins.py`: the JUNGLE island (`jungla`, 0.5.83) variants of everything that changes by island — the tree-frog Gummy (`enemies/gummy_jungle/`), the Halloween-crab Crabby (`enemies/crabby_jungle/`), and `<jungla>-…` files for Hopper, Gust (+ the 7th row of `enemies/gust/wind-Sheet.png`), Box, Scale, Geyser, Blizzard wind, Seed and the food (`items/food_jungla.png`). It imports the island generators (`make_crab_species`, `make_hopper_sprites`, `make_gust_sprites`, `make_scale_box`, `make_seed_plants`, `make_wind_geyser`, `make_food_sprites`) and only adds the jungle palette. Proposal approved by the user (2026-10-28); without flags = previews in `FlappyMonster_pruebas/jungla/variantes/`; `--apply` writes only files that do not exist yet (`--force` to overwrite) and GROWS `wind-Sheet.png` keeping its first six rows untouched. Safe to re-run (nothing of it is hand-edited yet).
- `tools/art/bosses/make_groove_crab.py`: The Groove's OWN art (fiddler crab: body-Sheet 18x10 ×3 with the coast Crabby's legs read from `enemies/crabby/crab1-3.png`, bigclaw/claw sheets, trampoline cut from `mechanisms/trampoline/normal.png`, notes in 4 colours, sand wave reusing the Giant Hopper's wave shapes; 0.5.48: `ko-Sheet` knocked-out body, `glasses`, `deck-Sheet` DJ deck, `led-Sheet`, `arrow`; 0.5.149: `sing-Sheet` — the body singing, mouth open, for the rhythm duel's dance; 0.5.150: `firework-Sheet` — the background fireworks)
- `tools/art/bosses/make_sandblaster.py`: the Sand-Blaster (Desert boss, [sandblaster](../bosses/sandblaster.md), 0.6.28): `assets/images/bosses/sandblaster/` (`--apply`) machine-Sheet (50x40 ×2), fan-Sheet (22x30 ×5), copy-Sheet (50x40 ×3: the false ones and their outline), ball-Sheet, parts, pilot_flee-Sheet; preview in `FlappyMonster_pruebas/sopladunas/`.
- `tools/art/bosses/make_boss_marks.py`: what every boss shows about being hurt: `assets/images/bosses/common/` weak_arrow (13x12) and shield (11x13 ×2: whole, broken); and what opens it (0.6.39), use_mark-Sheet (13x13 ×2: wait, now).
- `tools/art/bosses/make_netcopter.py`: the Net-Copter (Flappy campaign, Valley boss; plan 5): `assets/images/bosses/netcopter/` machine-Sheet (44x54 ×3: sway frames) / machine_popped-Sheet (44x54 ×2: flap frames) (drawn at ×6; balloon with stitched patches of other fabrics), cannon-Sheet (18x12 ×2), claw-Sheet (54x14 ×3: closed, half open, open; round 2), pilot-Sheet (9x16 ×4: the Evil Monster = the player's monstrito1 body with Idle1's antennae and head; pedal1, pedal2, an old laugh frame that is no longer drawn but keeps the hurt index, hurt), pilot_laugh-Sheet (9x16 ×2) + joy_eyes (5x2) (the Mirror-style laugh), pilot_angry (11x16), cannon_arm-Sheet (3x12 ×3), propeller-Sheet (12x18 ×4), net-Sheet (24x24 ×5), mark-Sheet (12x12 ×2), puff-Sheet (8x8 ×6), spark-Sheet (7x7 ×3), pilot_flee-Sheet (36x30 ×2), net (16x16: only the editor's icon for `netshot`), bomb-Sheet (14x18 ×2), parts (14x14 ×4). Preview to `FlappyMonster_pruebas/redcoptero/`; `--apply` writes the assets (second pass after the user's 2026-11-08 verdict)
- `tools/art/bosses/make_netcopter.py --eyes` (0.6.43): only `netcopter/pilot_eyes-Sheet.png` (14x8 ×7, half density: dizzy ×4, blinded ×2, hurt), the Evil Monster's eyes in all his machines.
- `tools/art/bosses/make_netcopter.py --laugh` (0.6.50): only `netcopter/pilot_laugh-Sheet.png`: the Mirror's bodies with the Evil Monster's own domed heads (every machine of his uses it).
- `tools/art/bosses/make_swampsucker.py`: the Swamp-Sucker (Flappy campaign, Swamp boss; plan 6): `assets/images/bosses/swampsucker/` machine-Sheet (56x40 ×2), bag-Sheet (18x24 ×4), hose-Sheet, nozzle-Sheet (18x14 ×4), pilot_hold-Sheet, mudblob-Sheet, log-Sheet, air-Sheet, soot-Sheet, parts, pilot_flee-Sheet; imports `make_netcopter` for the pilot; preview with the Swamp sky → `FlappyMonster_pruebas/chupacienagas/vista_previa.png`. Not hand-edited.
- `tools/art/enemies/make_netlauncher.py`: the net-launcher (Flappy campaign, Valley; plan 5b task 2): `assets/images/enemies/netlauncher/netlauncher-Sheet.png` (14x14 ×3 at ×4: idle, aim glow, recoil) and, since Plan 5d, its MOUNT tile (`assets/images/world/tiles/mount.png` post, `mount_top.png` rusty plate; 16x16 ×4). Preview to `FlappyMonster_pruebas/valle/`; `--apply` writes the files that do not exist yet, `--force` overwrites. Nothing hand-edited yet.
- `tools/art/player/make_duel_poses.py`: the monster's RHYTHM-DUEL poses (0.5.150): `assets/images/player/duel/` idle1-2, left / down / up / right and `miss_*` (13x16, the monster's head and palette; misses in muted violet), used by `assets/anim/player.json` `duel_*`. New files only: it never touches `monstrito*.png`. Safe to re-run.; `--gif` = animated mockup in `FlappyMonster_pruebas/jefes/groove/maqueta.gif`. Approved by the user from that mockup (2026-10-26). Safe to re-run.
- `tools/art/bosses/make_mirror_phase2.py`: the Mirror's phase 2 (`assets/images/bosses/mirror/orbit_shard-Sheet.png`, 8 shards + their flash row; `p2_aura.png`; the hall of mirrors: `hall_panel-Sheet.png` dim / lit, `shard_glow.png` and `floor_light.png`, the real one's light). Safe to re-run (`--apply`).
- `tools/art/world/make_fore_fire.py`: the foreground fire decoration `fore_fire` (`assets/images/world/decorations/volcano/fore_fire-Sheet.png`, 6 frames 48x32; tiles side by side and loops). Safe to re-run.
- `tools/art/world/make_mirror_glass.py`: the mirror glass tile (`glass.png`, `glass_top.png`) and its drop-through platform (`glass_platform.png`). Safe to re-run (`--apply`).
- `tools/art/fx/make_mirror_mind.py`: the art of the Mirror's mind level (`assets/images/fx/mirror/`): `censor.png` (the 9-piece black box over faces, 6x6, dithered edge), `censor_sizes.png` (that box ready-made in every size from 2 to 15 squares: one draw each) and the static tears `tear_small|wide|tall-Sheet.png` (6 frames, fixed seed). Safe to re-run.

- Character restyles keep EVERY pixel of the user's original shape and only add the new style (dark navy outline, highlight top-left, soft shade bottom-right): `tools/art/enemies/make_crab_redesign.py --apply` (Crabbies, Mega Crabby body + claws, trampolines, and ALL spikes: one pixel-art steel spike scaled to each original canvas — crabby/Mega 38x38, tiles/falling 32x32, Nave Malvada 26x27 down, icon 8x8); `tools/art/ui/make_player_redesign.py --apply --mix` (the monster + Mirror pieces + life icon: almost-black body with a lighter volume edge on thick parts, shaded white face — the user's mix of A and D); `tools/art/ui/make_flappy_redesign.py --apply` (Flappy pipe + Background.png: same shapes, bevel/volume); `tools/art/enemies/make_gummy_redesign.py --apply` (Gummies, helmet, dead.png; the WINGS are a new design: curved leading edge + fan of 3 long feathers, 2 flap frames, still 9x13). Both read the originals kept outside the repo, so they can be re-run safely.

- Small enemy sprites drawn by hand as character maps: `tools/art/enemies/make_enemy_extras.py --apply` (preview in FlappyMonster_pruebas/extras/): CRUSHED Crabby `crabby/dead.png` and crushed Icy Crabby `crabby_ice/dead.png` (each Crabby skin loads its own `dead.png`; they used to share gummy/dead.png, fine while everything was white), the guard's parachute, the Icy Mega's icicle field (the Mega Crabby's CLAWS are NOT generated any more: after two proposals from this script — a raised hermit-crab pincer and a fat shore-crab one — the USER drew them: `bosses/megacrabby/ claw_left-Sheet.png`, 2 frames 10x7 like the Icy Mega's, no bristles; never overwrite it). Drawn at `CLAW_K` 0.7 (at the body scale, 1.0, the user found them enormous), `CLAW_X` 4.8, `CLAW_Y` −1.4, `CLAW_IN` 1.5) with the Mega's shared claw animation (`pose2d`); art only, not hitboxes.

- **HAND-EDITED by the user (3.66.1): the icy crab bodies** — `bosses/megacrabby_ice/crab1-3.png` and `crabby_ice/`
  crab1-3, hide-Sheet, meat, sink1-5 (same sizes). Do NOT re-run `tools/art/bosses/make_icecrab_sprites.py` / `tools/art/enemies/make_icecrabby_sprites.py`
  over them unless asked (port the edits into the generators first).
