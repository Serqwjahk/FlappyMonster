# The Flappy campaign (zones, saves, map)

**What:** the main menu's FLAPPY → CAMPAÑA is the prequel campaign of [flappy-prequel](../design/flappy-prequel.md):
3 save slots of its own (Easy / Normal / Hard), a map of ZONES, and STAGES that are Flappy levels (`"flappy": true`, the
player flies: [player](player.md#flight-flappy-levels)) played on Adventure's engine with lives, Game Over and the
results screen. Built in Plan 3 ([flappy-plan-3-campaign-frame](../design/flappy-plan-3-campaign-frame.md), 0.5.167).
Today: the six zones, each with three stages, a boss stage and a drawn map with the merchant's shop ([§ The zone map](#the-zone-map-plan-5b)),
and its two films since 0.6.48: the opening when a save is created, and the ending the first time the last boss is beaten,
which leads to the "Adventure unlocked" screen ([§ The end of the campaign](#the-end-of-the-campaign-0683), [cinematics](../story/cinematics.md)). Roadmap: [flappy-prequel § Plans](../design/flappy-prequel.md#plans).

**Files**

| File | Role |
|---|---|
| `src/flappy/Zones.lua` | the campaign as DATA: zones in order, each with its stages, its boss stage (`boss`) and its map (`map`) |
| `src/flappy/FlappySave.lua` | slots `flappy1..3.sav` (separate from Adventure's `story<n>.sav`), `DIFFICULTIES` |
| `src/flappy/FlappyRun.lua` | the open slot: RunCore + `complete` (score, the WALLET; the last stage of the last zone → `Campaign.finished`), `buy` (the shop) and `gameOver` (back to the start of the zone) |
| `src/flappy/Shops.lua` | the zone SHOPS as data: `LIST[zoneId] = { { id, price }, ... }`, `forZone(z)` |
| `src/states/flappy/FlappyShopState.lua` | a zone's shop, a scene INSIDE the merchant's stall ([§ The shop](#the-shop-0619); `flappy_shop { zone = z }`, back to `flappy_map { shop = true }`) |
| `tools/art/ui/make_flappy_shop.py` | its art, `assets/images/flappy/shop/` |
| `src/story/RunCore.lua` | progress rules SHARED with the story (`Run.lua`): open / save / state / frontier / setLives / score / restartWorld |
| `src/core/SaveFile.lua` | save files as Lua tables with a `.bak` copy (shared with `Save.lua`) |
| `src/story/Campaigns.lua` | per-campaign descriptors (`story`, `flappy`) read by the slot screen and CONTINUE |
| `src/states/flappy/FlappyCampaignState.lua` | FLAPPY: CAMPAÑA (→ slots); INFINITO (the old endless mode) only if `Campaign.READY` were false |
| `src/states/story/StorySlotState.lua` | the cartridge slot screen, for either campaign (`story_slots { campaign = 'flappy' }`) |
| `src/states/flappy/FlappyMapState.lua` | the zone map (`flappy_map`): the zone drawn, nests, boss icon, the shop node |
| `tools/art/ui/make_flappy_map.py` | the map art `assets/images/flappy/map/valle_*.png` (preview / `--apply [--force]`) |
| `src/flappy/Campaign.lua` | `READY`, the Adventure lock, `finished()` |
| `src/world/entities/types/items/flapcharge.lua`, `items/cage.lua`, `mechanisms/crackwall.lua` | the Flappy-only entities (category Flappy) |
| `src/ui/FlappyHud.lua` | hearts + charge meter |
| `tools/levelgen/levels_flappy_valle.py`, `flappy_lib.py` | the three Valley stages `valle_pilares_1/2/3` (writes only those files) |
| `tools/levelgen/levels_flappy_valle_boss.py` | the Valley's boss stage `valle_redcoptero` (writes only that file) |

**Data:** a zone = one entry in `Zones.LIST` (`id`, `stages`, `boss`, `food`, `map`) + a lang key `flappy.zone.<id>`. Stage ids are level
file names and are stored in saves: never rename them. A slot: `{ version, difficulty, world, node, lives, done, best,
playTime, points, gameOvers, rescued, inventory, wallet }` (version 4; [save-data](../architecture/save-data.md)).

**Wallet and shops (Plan 5b):** `wallet` is a points purse separate from the `points` record. `FlappyRun.complete` adds
the finished stage's points (`summary.points`, with the difficulty's `scoreMult`) plus the grade reward's points to it;
leaving halfway and Game Over never touch it (rule 7); buying lowers only the wallet, never `points` or `best`. Each
zone's shop (`Shops.LIST`, keyed by zone id; stock and prices in [§ The shop](#the-shop-0619), Claude's call, not judged by the user) is the
`flappy_shop` screen: the items on the merchant's counter, each with its tag (name, price, owned of 3), unaffordable ones greyed; ENTER / a tap on the
selected card asks BUY / CANCEL; `FlappyRun.buy(id, price)` → `'ok'` (spends and saves at once) | `'poor'` | `'full'` |
`'type_full'` (nothing spent, a notice). Refusals are noticed before the confirmation. The map's merchant nest opens it
and BACK returns to the map with the shop selected.

## Grades (0.6.19)

A Flappy stage scrolls by itself, so the story's weights (time against a par by width, kills, stars) gave their points
away: almost every run was an S. `Score.flight(st)` has its own, used by `FlappyRun.rate`:

| Stage | Points | Boss stage | Points |
|---|---|---|---|
| Hits taken | 35, −1/7 each | Hits taken | 40, −1/8 each |
| Lives lost | 20, −1/2 each | Lives lost | 25, −1/3 each |
| Caged flappies freed | 25, in proportion | Time | 35 against `bossPar`, 0 at double |
| Items picked up | 20, full at 75 % of them | | |

`Zones.LIST[z].bossPar` = 75 s in the Valley, 90 s in the Swamp (Claude's call). Same letters as the story (S ≥ 95). So a perfect stage is 100, one hit
95 (S), one cage left behind 92 (A), a sloppy run C or D. The results screen shows those rows (`FlappyRun.resultRows`:
hits, lives, cages, items; the boss: hits, lives, time).

**Old grades:** a `best` entry carries the version of the rules it was graded with (`rv`, `FlappyRun.RATE_V` = 2). Finishing
a stage again replaces a grade of older rules even if the new one is lower; the grade reward already given is not given
twice. `RunCore` only knows the optional hook `R.rate(id, result)`: the story does not use it.

## The shop (0.6.19)

A scene, not a menu: the player is inside the merchant's stall, the SAME one in every zone, with its own music
(`flappy_shop`, "Trato Hecho"). Through the round window the zone's map background is seen (`<art>_bg.png`), so a new zone needs no
shop art (`map.window = { x, y }` picks another 50x50 piece of it: the Desert's centre was only sky). The room is 288 art px wide at ×6, centred: 960 px of width show its 160 middle ones; wider than 1728 it repeats.

- **The merchant talks** in a bubble that comes out of his mouth (it hugs its text, sits right by his head at a fixed height and grows upwards;
  `_bubble().tip`), letter by letter, with his voice (`merchantTalk`). He greets, says what the chosen item does (`powerup.<id>.desc`) with a quip (`shop.pitch.<id>.*`), comments on purchases and refusals, and
  tells things when talked to or after 14 s without input. Each deck of lines is shuffled and never repeats until it is used up.
- **He knows how far you are** (0.6.22, the user). Each thing below is greeted ONCE, in this order of priority (`_greeting`):

  | Greeting | When | Remembered in the slot |
  |---|---|---|
  | `shop.hello.first` | the first visit of the slot | `shopMet` |
  | `shop.hello.fall.*` | after a Game Over | `shopFalls` = Game Overs seen |
  | `shop.hello.back.*` | back in a zone already left behind (again each time a further zone is reached) | `shopFar[zone]` |
  | `shop.hello.won.<zone>` | the zone's boss has just been beaten (he is happy) | `shopWon[zone]` |
  | `shop.hello.eve.*` | only the boss is left | `shopSeen[zone]` |
  | `shop.hello.moved.*` | the last shop visited was another zone's | `shopLast` |
  | `shop.hello.new.*` | the stock has rotated | `shopSeen[zone]` |

  Then the first chat of every visit, and one in three of those asked for, is about the state of the game (`contextLines`): the boss still to beat
  (`shop.talk.<zone>.boss.*`) or beaten (`.done.*`), news from the OTHER zones whose boss is beaten (`shop.news.<zone>.*`) and, in a zone left
  behind, `shop.talk.back.*`. "Left behind" = a stage of a later zone has been finished. Lines that assume the boss is still there go in `.boss.`, never in the zone's plain deck.
- **How is he in every shop with no staff?** A running joke with contradictory answers (the greetings above, `shop.talk.13-22`); the scene plays
  along: it IS the same shop, only the view through the window changes.
- **His story** (`shop.story.1-10`, one chapter every three chats asked for, in order, progress in the slot: `shopStory`): the worst flyer of
  the Valley became a merchant; his only customer was the neighbour who could not flap and bought an umbrella, screws, half a balloon… the
  Evil Monster. OFFICIAL lore since 2026-12-23 (the user: "la historia es oficial"); it fits [flappy-prequel](../design/flappy-prequel.md) (born without the flap, machines of junk).
- **To add a line:** a row `shop.talk.<n>` (or `shop.talk.<zone id>.<n>`, or any of the decks above) in the
  translations and its count in `LINES` (`FlappyShopState.lua`). A new zone needs its own 10 or so, plus `boss`, `done`, `news` and its `shop.hello.won.<zone id>`. `menu_flow` checks that every line fits between the sign and the items
  at 960 px, in every language.
- **Stock** (`src/flappy/Shops.lua`, 0.6.21): each shop has its SPECIAL — always there, sold nowhere else, with the ONLY HERE badge — and two
  items that ROTATE out of its `pool`: every stage FINISHED takes one away and brings another (`shopTurn` in the slot; leaving and coming back
  changes nothing). `flappy_campaign CASE=tienda` checks the rules; two shops may not share a special. Prices approved by the user (2026-12-23).
  Zones 3–6: [concepts](../design/flappy-powerups-zones-3-6.md).

| Zone | Special | Rotating (2 of) |
|---|---|---|
| Valley | shield 300 | heart 400, points magnet 150 (250 until 0.6.24, the user), item magnet 300 |
| Swamp | strength 450 | small 350, ghost 500, super magnet 500 |
| Desert | glasses 400 | anchor 450, item magnet 300, heart 400 |
| Taiga | umbrella 500 | soap 350, small 350, heart 400 |
| Tundra | decoy 600 | full charge 550, anchor 450, ghost 500 |
| Ocean | racket 650 | float 450, full charge 550, heart 400 |

- **Getting in and out:** the pixel iris closes on the merchant's nest and opens on him, and the other way round
  ([menus](../architecture/menus.md)), with the music fading out and the next one fading in.
- **Input:** ← → (or ↑ ↓) along the counter, the merchant to the left of the first item (`sel = 0`); ENTER buys, or talks to him (halfway
  through a sentence it completes it). Touch: an item selects it, again buys; the merchant talks.
- Art: `room`, `counter`, `merchant-Sheet` (30x30 ×6: idle, blink, talk, show, happy, sad), `sack`, `bubble`, `bubble_tail`, `tag`, `stand` (each item's
  cushion), `halo` (the light behind it). The items are the wheel's icons at ×12, the grain of the merchant's body, resting on their cushion.
  The room is kept PLAIN on purpose (few big boards, dull colours, nothing behind the items): what must catch the eye is him, his bubble and the goods.
- Sounds: `shopBell` on entering, `merchantTalk` (`tools/sounds/ui.py`).
- **The bubble's tail** (history): 0.6.19 short, 8x7, with the bubble far from him ("un poco más separado de lo normal", the user) → 0.6.21 long, 26x15, reaching his
  mouth: it did not fit, nor did the user's own retouch of it → 0.6.22 the ORIGINAL again (the user: "creo que estaba mejor la versión original"), and it is the bubble that moved next to his head.
  The user's retouch is kept in `~/FlappyMonster_originals/flappy/shop/`. Do not lengthen the tail again: move the bubble.

## Magic motes (0.6.23)

Points pickups (`types/items/mote.lua`, 25 each, small golden sparks): the income for the shop and what the points magnet attracts. The user approved them for
every stage. Each stage has two ARCS (10–12 motes), each boss stage one of 6 before the arena, laid by `flappy_lib.mote_arc` (`Course:motes(gapA, gapB, peak)`) between two
consecutive pillars: from the centre of one gap up to the ceiling or down to the bottom edge and back to the next gap, so taking them is a DETOUR (flying straight gets half at most).
- They do NOT count for the grade (`graded = false`; the grade's "items" are still charges and food).
- They always go LAST in the level's `entities`: saves keep each cage's index in that list.
- A new stage needs its arcs: no launcher, vent or vine between the two pillars, and a soft enough curve. Tests: `flappy_campaign CASE=motas` (count, free cells, order, grade),
  `flappy_flight CASE=motas` (a pilot that goes for them gets at least 80 % without a hit on the arc).
- Not judged by the user yet: where the arcs are, and the points they add.

## The zone map (Plan 5b)

`flappy_map` draws the zone instead of the menu background. It plays `Zones.LIST[z].map.music`, a track id of
`assets/music/index.json` (the Valley: `map_flappy` "Cielo abierto", [music-history](../audio/music-history.md);
without it, `menus`). Art (`tools/art/ui/make_flappy_map.py`, ×4 like the sky and the story map; prefix
`Zones.LIST[z].map.art`, files `assets/images/flappy/map/<art>_*.png`):
- `_bg` (320x180 = 1280x720): the `valley` sky's day gradient, sun, clouds and its three layers (reused from
  `make_valley_sky.py`). Tiled across the width, centred (the layers wrap at 320 art px), so any logical width works.
- `_pillar` (18x160): a basalt pillar in front, darker and outlined; the game draws from the node's point down to the
  grass (`WINDOW_H - 30×4`) and adds its last 10 rows (the base in the grass).
- `_nest-Sheet` (24x22 ×3): a stage = a NEST on its pillar: open (red pennant, egg), done (gold pennant and egg, the
  grade above), locked (grey twigs + the shared `PixelIcons` `lock`). The stage number is written on the pillar.
- `_boss-Sheet` (24x26 ×3): the boss = its MACHINE's icon hovering over its pillar (the Net-Copter: patched balloon,
  ropes, gondola, propeller, in `make_netcopter.py`'s colours): open (bobs), beaten (popped balloon, still), locked (grey).
- `_shop-Sheet` (30x24 ×2): the SHOP = the MERCHANT's nest: a flappy of the same race (round head, antennae, white
  face, NO wings) in a red cap and an apron, with a coin sack; frame 2 (waving) shows now and then.
- `_sign` (34x49, `make_flappy_map.py`, new file only): the SHOP SIGN over the merchant: a post with an arm (still), a plank hanging
  from two ropes that sways one art pixel (timer) with the translated word `shop.sign` (TIENDA / SHOP) in the pixel font, and a blinking gold spark. A map with a `shop` MUST have its `<art>_sign.png` (a zone without it fails to draw its shop node;
  `project_check` does not catch it).

Positions are DATA: `map.at[stageId] = { x, y }` (normalised: x over the map width = the screen, at most 1280, centred;
y over the height) is the point at the top of that node's pillar; `map.shop` is the merchant's. A node without a
position is spread across the width. Dotted ARCS (the story map's `path.png` dot) join each stage to the next (lit when
the next is open) and the shop to the nearest stage. The cursor is the shared menu cursor (`MenuKit.marker`; every
node box is `MenuKit.occupy`'d so it never covers one). The card shows the stage (name, best / new / locked, cages) or,
on the shop, its name, line and the wallet. Lives top right with the player icon.

**The shop node is not a stage:** it is not in `Zones.nodes`, so progress, the frontier, CONTINUE and the campaign's end
never see it; it is always open. **Input:** ← → move through ALL spots in left-to-right order (the shop included);
ENTER / flap plays the stage or opens the shop (`flappy_shop { zone }`); BACK → slots. Touch: tap a spot to select it,
tap the selected one to play / enter. The state keeps `sel` (stage index) and `onShop`.

**To add a zone's map:** give the zone `map = { art, music, at, shop }` and make its art (add the zone's drawing to
`make_flappy_map.py`; the files with that prefix: `_bg`, `_pillar`, `_nest-Sheet`, `_boss-Sheet`, `_shop-Sheet`, plus `_sign` when the map has a `shop`). `flappy_campaign CASE=zonas` checks the art exists and every
node (and the shop, if the zone sells something) has a position on screen that does not overlap another.
Not judged by the user yet: the look of the map, the merchant and the machine icon (art applied provisionally).

**The Swamp's map (0.5.343):** `Zones.LIST[2].map` (art `pantano`, music `map_flappy_pantano`, 0.6.17), by
`tools/art/ui/make_flappy_map_swamp.py` (imports `make_flappy_map.py` for the nest, the merchant and the sign): the `swamp`
sky's day with its three layers and a MUD strip from the ground row down; the pillar is a cut mossy TRUNK whose roots
sink into the mud; nests and the merchant's nest with moss; the boss icon is the Swamp-Sucker small (raft, tank, bag,
hose and brass nozzle; beaten: torn bag, nozzle down in the mud). In the campaign since 0.6.18.

**The Desert's map (0.6.29; in the campaign since 0.6.31):** art `desierto`, by `tools/art/ui/make_flappy_map_desert.py`: the `desert` sky's day with
quicksand in front; the pillar is a ruined, fluted COLUMN in the stone of the level's own columns, with sand piled against it; sand in the
nests; the boss icon is the Sand-Blaster small (beaten: hopper cracked, fan on the ground). Music: the Valley's (`map_flappy`) until it has
its own. `flappy_campaign` checks the pending zone's map and shop, and asks for its own music only when it moves to `LIST`; `menu_flow` puts it in the
campaign for a moment and captures `menu_flappy_map_desierto*.png` and `menu_flappy_shop_desierto.png`. The merchant has 28 lines of its own there.

**The Taiga's map (0.6.36; in the campaign since 0.6.38):** art `taiga`, by `tools/art/ui/make_flappy_map_taiga.py`: the `taiga` sky's day with deep snow in front; the pillar is a
felled PINE in the bark of the level's own trunks (rings and snow on the cut, snowy branch stubs, roots); snow and icicles on the nests; the sawmill through the shop's window. The
boss icon is the Pine-Chopper small (beaten: no stilts, saw on the ground, boiler full of snow). It walks, so it STANDS on its trunk (`map.bossStands`) instead of
bobbing like the flying machines; the beaten machines of every zone now rest on their pillar too (they hung 1 art px above it). The merchant has 28 lines of
its own there. Music: `map_flappy_taiga` (0.6.37).

**The Tundra's map (0.6.41):** art `tundra`, by `tools/art/ui/make_flappy_map_tundra.py`: the night with its aurora and the frozen sea in front, with floes; the pillar is ICE; snow and icicles on the
nests; the watchtower through the shop's window. The boss icon is the Ice-Breaker small, aground on its pillar (`bossStands`; beaten: lamp broken on the bow, hull caught in the ice). The merchant has 28
lines of its own there. Music: `map_flappy_tundra` "Noche de Aurora".

**The Ocean's map (0.6.44):** art `oceano`, by `tools/art/ui/make_flappy_map_ocean.py`: the archipelago seen from the sea, with the volcano and the fortress island; the pillar is sea rock with barnacles and
seaweed; the island through the shop's window. The boss icon is the Contraption small, flying over its pillar (beaten: the wreck resting on it). The merchant has its own lines there, about the end of the trip.
Music: `map_flappy_oceano` "Mar en Calma". It is the last map: there is no sign to the right.

**From zone to zone (0.6.18):** a zone opens when the boss of the previous one is beaten (`RunCore.worldOpen`). The first time,
the results screen returns to the NEW zone's map ("NEW ZONE!"); beating the boss again stays where it was. ← → past the first or last
spot goes to the neighbouring zone (forward to its stage 1, back to its boss; a TRIP through a bank of clouds that the monster crosses flapping, `Transition` style `travel`, while the music fades from one zone's to the other's), and a sign at each side of the card names it (tap it on a touch
screen; grey with a lock while closed, and trying it gives a notice). The zone you are in is saved. RETRY from the
results plays the stage just finished (`clearedWorld`), even if the map had moved on. A save that had already finished the Valley finds
the Swamp open. Harness `menu_flow` (`zonas_mapa`).

**Playing a stage:** the map calls `AdventureState` with the same contract as the story map: `lives`, `onLeave` (lives
LOST are saved however the stage ends), `onGameOver` (`FlappyRun.gameOver()`: the zone starts again, lives back to the
start, records kept), `onFinish` (`FlappyRun.complete`: score, record and the GRADE REWARD the first time — S +1 life, A +500 points, as in the
story — → `story_results` with `returnTo = 'flappy_map'`; its RETRY comes back with `replay` + `cleared` and the map
plays that stage again), and `taken` (extra lives already picked up there only give points). Nothing gained
in a stage is saved before it is finished (golden rule 7).

**CONTINUE** (main menu): the most recently written save of ANY campaign (`TitleState` `lastSave`), Flappy or Adventure;
while Adventure is locked, its saves do not count.

## Charge, special attack, cages, walls, food, HUD (Plan 4, 0.5.169)

- **Charge:** `flapcharge` items (Flappy-only, `pickup = { charge = 1 }`) add 1 to `pa.charge`, up to
  `PlayerAdventure.CHARGE_MAX` = 5, applied in the shared pickup path (`Interactions.run` → `pa:addCharge`). Dying keeps
  it; each stage starts at 0.
- **Special attack** (action `special`: X / K, pad R shoulder, touch: the extra button above the jump button): with
  charge, a BURST leaves the monster's front (towards `facing`: the last direction it was steered, right at the start)
  with `power` = the whole charge (spent), at 900 px/s for up to 8 tiles. A solid tile stops it (pillars do not);
  each entity it overlaps gets `onSpecialHit(power, pa, dir)` once — the base: enemies
  (not bosses) die flung, `Boss` takes `power` damage; returning true absorbs the burst ([player](player.md#flight-flappy-levels)).
- **Caged flappies** (`cage`, Flappy-only, prop `minCharge` 1–5, shown as lit LAMPS on its base): a burst with enough power frees
  it (`rescuedNow`), less is absorbed. `AdventureState` returns `result.rescued` (placement indices) only when the stage
  is FINISHED; `FlappyRun.complete` stores `rescued[stage]`; replays pass `rescued` and those cages are empty. The map
  card shows "Flappies freed n/m". What freeing ALL of them gives is still PENDING (the user); each one will give a
  power-up: its `gift`, given when the stage is finished ([powerups](powerups.md), Plan 4b, 0.5.172). Since 0.6.19 only
  ONE cage per stage has a gift — the one that needs the most charge —; the rest are `none` (the default).
- **The cage's look and prompt (0.5.196):** art from `tools/art/items/make_cage.py` in `assets/images/items/cage/`:
  `cage-Sheet.png` (23x24 ×4 = 92x96 px: closed with the padlock on the door's latch · open, the door swung out),
  `flappies-Sheet.png` (one row per VARIANT, 9x16 frames: arms down · arms up — the monster's own body, box head with
  antennae; 8 variants: colours plus horns / bulb / bunny ears / tuft / curl / three antennae, eyes and blush; never
  wings) and `lamp.png` (2x2, one per `minCharge`). The flappy is drawn INSIDE (behind the bars), waves
  its arms while the player is near and flies off flapping its arms when freed. **Which flappy:** `Cage.variantIn` —
  with the level (`levelRef`, `wantsLevel`) its ORDER among the level's cages, shifted by a number made from where all
  the cages are, so a stage never repeats one (up to 8 cages) and stages start at different ones; without the level,
  `Cage.variantAt(col, row)`; prop `look` 1..8 fixes it in the editor (0 = automatic). Nothing travels: every side
  has the level, so it is online-safe with no protocol change. The art cell is anchored on the placement cell at the
  cage's column 11 / row 9 (so a row-1 cage keeps its dome on screen) and the HITBOX follows the drawn cage
  (`sizePx` 68x84, outer 0.9 × 0.95, centre 8 px below the cell): it contains the old 46x51 box, so every burst that
  freed a cage before still does. **Prompt:** with the cage closed and THIS client's player within 7 tiles in front
  (1.5 behind, 4.5 up / down) a bubble says `flappy.cage_hint` ("Free it with the special attack {special}!") or, with
  less charge than it needs, `flappy.cage_need` ({n}); drawn in `Cage:renderOverlay` with the shared
  `src/ui/HintBubble.lua` (the help sign's bubble, moved out of `hint.lua`: button ICONS from `InputGlyphs` —
  `key_x`, `pad_r` added —, the touch name `keys.touch_special` and `TouchControls.highlight('special')` on phones;
  above the target, below it when there is no room). Draw-only, per client. Capture:
  `run.sh level_shots SCALE=1 CROP=36,1,52,11 VIEWER=38,3,1 DEVICE=gamepad -- assets/levels/valle_pilares_1.json`.
- **Cracked walls** (`crackwall`, props `minCharge`, `rows`; in Adventure with `breakBy = ram`: [traps-and-mechanisms](../entities/traps-and-mechanisms.md#cracked-wall-in-adventure-crackwall-breakby--ram-05323)): solid like the door until a burst with enough
  power breaks it. They hide shortcuts / prizes: the main route never needs them (the zero-charge bot clears every
  Valley stage — `flappy_flight etapa`). The camera's left edge never pushes the player through an intact wall (0.5.170, final review of
  Plan 4): against a wall it is the usual AutoScroll rule. In the Valley stages a wall shuts the entrance of a `tunnel`: a
  shortcut or a gallery with a cage (`flappy_lib`, below). Since the burst spends ALL the charge and a wall absorbs it,
  the charge for a cage behind a wall must be inside, after the wall (`flappy_flight cargas`).
- **Food:** a Flappy level's `apple` with skin `auto` takes its zone's `food` (`Zones.LIST`, via `level.id`, the level's
  file name set by `Level.new`; `Zones.zoneOf` also finds the zone in progress, `Zones.PENDING`); the Valley's is a peach
  (`food_valle.png`), the Swamp's a mushroom (`food_pantano.png`, 0.5.344), the Desert's a cactus fig (`food_desierto.png`, 0.6.31), the Taiga's pine nuts (`food_taiga.png`, 0.6.37), the Tundra's a frozen fish (`food_tundra.png`, 0.6.41), the Ocean's a coconut (`food_oceano.png`, 0.6.44). Every zone has its OWN food and its own stage, map and boss music, the pending one too (`flappy_campaign` `comida`, `musica`). A new food image also needs its frame and
  anim in `assets/anim/items.json` (`food_<id>`), or `Apple.loadAssets` fails.
- **HUD:** `src/ui/FlappyHud.lua` — hearts (always visible) and the charge meter under score / time; lives stay top
  right.
- Stage objects come from `tools/levelgen/flappy_lib.py`: `at_gaps` (charges / food at the centre of chosen pillar
  gaps), `cubby` (a cracked wall at rows 1-2 with one thing shut in behind it; no longer used in the Valley: a
  single-cell pocket leaves no place for the charge its cage needs), `tunnel(c0, c1, gaps, min_charge, floor=3)` (rows 1
  to floor - 1 behind a cracked wall as tall, over a floor of solid blocks; the pillars inside lose those rows —
  `build(..., air=)` —; the gaps below start at floor + 2 or lower; the Valley uses `floor=5`, the only height that
  can be flown), `corridor`, `ledge` ([§ The Valley's stages](#the-valleys-stages-plan-5b)), `launcher(col, row)` (a net-launcher and its `mount`
  from row + 1 to the bottom edge: `write(..., mounts=)`). `write(..., background=)` sets the level's sky biome. NO
  FLOOR (Plan 5d): every pillar column runs from row 1 to the last row except its gap, so the bottom pillars reach the
  bottom edge; `flappy_campaign zonas` checks there is no grass / dirt, no pillar floats and every launcher has its
  mount.
  `flappy_campaign zonas` checks every wall SHUTS something: the cell behind its top row cannot be reached from in
  front of it without breaking it (a search through non-solid cells, pillars passable, up to two columns behind).

## Exit gates (0.6.45)

`exitgate` ("Reja de salida", Flappy only, `types/mechanisms/exitgate.lua`): bars that close the FAR END of every optional route with a cage.
- **Why** (the user, 2026-12-23): "si vas por el camino de abajo (mas facil y donde no esta el flappy) y llegas rapido al otro lado, puedes, desde atras y al lado de la jaula dispararla y abrirla sin pasar por todo su
  camino desafiante. Propongo ponerle una pared de salida que se abre sola cuando pasar por toda la zona".
- **Rule:** shut, it is solid and stops bursts. It opens by itself, for good, when a player is INSIDE the route: to its left, within `reach` (5) tiles, at the height of its `rows` (4). From outside it never opens, and a bubble
  says why (`flappy.gate_hint`). The lock turns from red to green. It slides up, or down in a lower gallery.
- **Online (0.6.53)** it is one-way for EACH player: opened by one, it stays shut for whoever has not been inside, and stops that player's bursts. Otherwise the second player reached the cage from behind.
- **Where:** `Course.gates(width)` of `tools/levelgen/flappy_lib.py` puts them by itself, on the last column of the route's stone: 26 in 15 stages (not in `valle_pilares_1` and `_3`, `pantano_1`: their cages have no such route).
  They go after the cages in `entities` (saves keep the cages' index).
- **Tests:** `flappy_flight CASE=reja` (the rule), `flappy_net CASE=reglas` (two players), `flappy_campaign CASE=rejas` (every cage: no way to it from behind).

## The Valley's stages (Plan 5b)

Redesigned 2026-11-11 (see Decisions). Generator `tools/levelgen/levels_flappy_valle.py` (ids kept: `valle_pilares_1/2` since Plan 3, `valle_pilares_3` since
5b; run the script itself, it writes only those three files), all with `"background": "valley"`
([sky-and-biomes](../art/sky-and-biomes.md)), no floor. Each stage is a `Course`: a column cursor and named SECTIONS
that never repeat, each stage with its own idea and a difficulty curve (gap size, pillar spacing, scroll speed,
corridors, net-launchers). Times = the window crossing the stage.

| Stage | Width · speed · time | Idea and sections | Content |
|---|---|---|---|
| `valle_pilares_1` "The pillars" | 260 cols · 200 px/s · ~80 s | welcome, gaps 4 → 3: A five wide pillars every 8 · B a staircase every 6 (up to the top, down to the bottom, up) · C the first CORRIDOR (12 pillar columns in a row, gap 4, waving) · D the NEST: a cage hung ON a pillar at row 2 over a low gap (the burst passes pillars: fire from the top of the previous gap, then dive) · E gaps of 3 every 7, jumps of 2-3 rows · F the DIVE: a cage at row 10 between two low gaps, next to the bottom edge (charge 2) · G a zigzag every 5 | 9 charges, 3 food, 3 cages (`shield` row 3 charge 1 — the old one, same entity index 8 —, `small` charge 1, `heart` charge 2), no walls |
| `valle_pilares_2` "Cracks and ledges" | 338 cols · 210 px/s · ~97 s | gaps of 3: A warm-up every 7 · B CRACKS: the open cage (row 2, charge 2) and the GALLERY: a 4-row tunnel (`tunnel(..., floor=5)`) behind a wall (charge 2) with, INSIDE, first a charge and then the cage (charge 1), so the charge for the cage can only be taken after the wall · C the canyon (20-column corridor of 3, slopes of 1 row per 2-3 columns) · D DOUBLE pillars (two, 3 columns apart, second gap 1 row off) · E the LEDGE (`flappy_lib.ledge`): a stone floor at row 5 splits the screen; below the safe gaps, above 4 free rows with alternating stubs (0.5.341), 2 charges and a cage · F rhythm every 5 (jumps of 3-4 rows) · G a tight descent (a pillar every 4) · H a second 21-column canyon · I big jumps every 6 | 14 charges, 3 food, 3 cages (`heart` and `magnet_points` — the old ones, indices 11 and 10 —, `ghost` on the ledge, charge 2), 1 wall |
| `valle_pilares_3` "The Evil Monster's machine" | 354 cols · 225 px/s · ~95 s | gaps of 3 and NEEDLES of 2 (single columns only), 11 `netlauncher`: A warm-up every 6 · B one launcher under a high route · C the TUNNEL shortcut (4 rows, floor at row 5, wall charge 2; the pillar before it is high so the entry is reachable) over TWO launchers (row 10) · D needles · E the BATTERY: three launchers in a row under the route (with charge, drop to row 9 and burst one), and a cage hung on the last pillar at row 10, next to the third launcher's mount (fly down between them) · F the Evil Monster's LEDGE: two launchers (row 10) under a stone floor at row 5 (nets stop on it) — below the nets, above no nets but one-row stalactites alternating with stubs on the stone (0.5.341) · G a guarded corridor (slow slopes) with a launcher at its exit · H the old high cage (row 1, charge 3, `strength`, index 15) · I the snake: corridor of 4 with 1-row-per-column slopes · K a needle staircase every 5 with a cage hung at row 3 over the lowest needle (row 8) · J the final: needles with launchers between | 16 charges, 4 food, 3 cages (`strength`, `shield`, `magnet_all` charge 2), 1 wall |

Rules kept by the generator: the main route never needs a wall, a charge or a ledge's upper route (the zero-charge
pilot of `flappy_flight etapa` finishes all three); a net-launcher stands 3+ columns from the pillars beside it; corridor
steps are at most 1 row per column (`flappy_lib.corridor` asserts it); a gap of 2 is never a corridor (a flap rises
75 px, a gap of 2 leaves 83 px for the 45-px hitbox: one column is a timing test, several would be near impossible);
every UPPER route (ledge, tunnel, gallery) has its stone at row 5 or lower: 4 free rows, because touching the stone
costs 1 HP (landing on anything solid in flight) and the monster needs room — its outer box spans 27 px above its centre
and 48 below, its inner box (pillars) 14 above, and one flap rises FLY_FLAP² / (2·FLY_GRAVITY) = 450² / 2700 = 75 px —:
the centre has 181 px over the stone (130 under one-row stalactites); with the stone at row 4 and stalactites it had 66 px
(less than one flap: impossible), the old tunnel at row 3 had 53 (`flappy_flight etapa_arriba` flies every upper route
and fails below one flap + 30 px); every cage and wall can be opened with the charges taken since the previous one,
assuming the player fired at everything before (`flappy_flight cargas`: the burst spends ALL the charge and a wall or a
cage stops it even when it is short); the cages of the old layout keep their ENTITY INDEX and gift (`rescued` in saves stores the index: `Course.cage(...,
legacy=)`). New `flappy_lib` helpers: `corridor(c0, tops, h)`, `ledge(c0, c1, gaps, row)` (a gap with top 2 under a
ledge = a one-row stalactite). Cages can hang on a pillar cell (they are ghosts and the burst passes pillars); a hole in a
pillar would leave a floating chunk (`zonas` forbids it).

**Prize routes are never easier than the main route** (the user, 2026-12-21: "in Swamp 2 the way to free the caged flappy is much easier than going
below"; the upper gallery was an empty 4-row tunnel). Since 0.5.341 every optional route (ledge, tunnel, gallery, upper or lower) that holds a cage,
a charge or food has at least as many obstacles as the main route over the same columns, and at least one. Upper routes get **`flappy_lib.slalom`**:
one-row pillar STUBS every 4 columns, alternating on the stone (row 4) and from the ceiling (row 1). With a low stub the monster's centre has 27-157 px,
with a high one 78-208: the shared 79 px is barely one flap (75), so you weave up and down at each stub; put prizes at rows 2-3 (always free). The
Swamp's lower gallery (stone at row 7, mud floor) gets two spark lamps and two short vines hung from the stone instead. `flappy_campaign premios`
counts both bands of every stone run (pillar cells + lamps, vines, vents, net-launchers, bubbles) and fails when the prize band has fewer;
`flappy_flight etapa_arriba` still flies every upper route (per-column room: the pilot hugs a low stub, then the stone). Valley 1 was unchanged.

The net-launcher and the flyer: it fires every 3.5 s once a player is within 20 tiles (first shot after 1.5 s), so at
225 px/s the second shot comes when the player is ~2.5 tiles before it. Waiting at the window's left edge is not
always enough (the edge carries the player into the column while the net still rises); the pilot of `etapa` does
what a player would: dash past during the 0.6 s glow when it is close, hang back when it is further, wait while a net
rises ahead. Pilot results (no healing, 3 HP): main route 3 → 3, 3 → 3, 3 → 2 HP; upper routes (`etapa_arriba`, walls removed) stage 2
3 → 3, stage 3 3 → 2 HP, never touching the stone.

## Evil Monster machines (Plan 5b)

- **`netlauncher`** (`types/traps/netlauncher.lua`, Flappy-only, `pace = 'trapPace'`): a ground turret. Every `T.EVERY`
  (3.5 s) it glows `T.AIM_T` (0.6 s, `clawServo`) and fires one net straight up at 520 px/s (`netFire`; the net is a `netshot`, whose pace is `bossPace`, so its speed is scaled: Easy x0.7, Normal x0.85, Hard x1; the launcher's own clock follows `trapPace`: Easy x0.8, Normal x1, Hard x1.1). The net is the
  Net-Copter's `netshot` (`launch(ty, drift, boundPx, dir, up)`: `up` = vertical flight): 1 HP + `ctrlLock` 0.4 s, snags
  on solids / pillars, leaves through the top. Its 2 nets are reserve minions (`def.summons`, `Entity:freeMinion`, as
  the boss's). It never fires while no player is within `T.RANGE` (20 tiles); a player arriving always has at least `T.FIRST` (1.5 s) before the first shot. An upward net only probes solids inside the level, so it leaves through the top cleanly. The special burst destroys it: the generic
  `diesToSpecial` flag in the type definition (`Entity:onSpecialHit` -> `dieBurst`). Art: `netlauncher-Sheet.png`
  (`tools/art/enemies/make_netlauncher.py`). Test: `flappy_flight` case `lanzarredes`.

## Boss stages (Plan 5)

A zone's `boss` is a Flappy level like the others, built with `flappy_lib.boss_arena(col, boss, ...)` passed to
`write(..., arena=)`: pillars first, then a one-screen BOSS ZONE (full height, its music) with the boss in its right
third and a couple of short pillars inside (`stubs`), then a few columns to the finish. The auto-scroll's `endCol` is
the zone's last column, so the window stops exactly over the zone (`AutoScroll` 'stop', no walls) and the zone takes
the camera; once the boss is beaten the zone opens and the player flies on to the finish (`onFinish` as in any stage).
Inside the fight the boss director (`bossdrops`) hands out charges / food. Dying in the fight respawns IN THE AIR in
the third of the zone farther from the boss — from where it IS and from the side it holds; if both are close, an edge or the centre (`BossZones.flightX`, 0.6.23: with the
Swamp-Sucker choking halfway across you could respawn on top of it) — (`BossZones.respawnPoint` → `Level:flightSpot`, the same rule as the auto-scroll's Flappy respawn):
falling out of the bottom edge would cost 1 HP. `valle_redcoptero`: pillars at columns 18-60 (3 charges, 1 food), zone
66-85 with the `netcopter` at (81, 5) and music `netcopter_boss`, finish at column 93, the Valley sky (`background: valley`).
No floor, like every Flappy stage since Plan 5d (before: grass on the last row, `floor=H`, after the user's "too high"
of 2026-11-08). 11 rows is the most the fixed 720-px camera shows whole.

**Return to sender** (Plan 5): a trait `reflectable` on an entity (+ optional `canReflect()`) makes a player who FLIES
and is RISING (`pa.vy < 0`) when touching it get the interaction `'reflect'` (`Interactions.check`) instead of being
hurt; the entity's `onReflect` sends it back. The `glowbomb` (the Net-Copter's bomb, `owner` = the boss) flies back to
its owner and does 2 damage; hit any other way it explodes (-1 within a tile). Details: [netcopter](../bosses/netcopter.md).

**Online** each player takes a copy of the help ([netcode](../architecture/netcode.md#bosses-0655)).

**Flappy boss drops** (`bossdrops`, every difficulty, `level.flappy`): there is no floor, so the help does not fall: it
APPEARS where it will float (`Entity:appearAt`) in a free air tile of the zone, 4+ tiles from the boss and 2-6 from the
player who needs it. Food: the usual "when it is needed" rules (own pace `FLAPPY_FOOD`; with the last life and while
suffering, food, since there are no lives to give). Flap charge (`flapcharge`): controlled, at most ONE at a time, one
every `FLAPPY_CHARGE` s to the player with least charge, and at once after `PITY_T` s if everyone in the zone has 0.
No extra lives. What it gives is saved only when the stage is finished (rule 7).

**SP / server / client:** the 18 stages can also be flown online by up to 8 players, in the mode
[Clean Flight](game-modes.md#clean-flight-flappy-rooms) (0.6.54; how it travels: [netcode](../architecture/netcode.md#flappy-levels)). The bosses, not yet
([flappy-online](../design/flappy-online.md), step 4).

**How to extend**
- A stage: a Flappy level file (editor: Nivel → "Nivel Flappy (se vuela)", plus the auto-scroll) and its id in
  `Zones.LIST`; `run.sh flappy_campaign CASE=zonas` checks it (a boss stage needs a boss zone with a boss inside, no cage).
- A boss stage: a generator like `levels_flappy_valle_boss.py` (`flappy_lib.boss_arena`) and the id as the zone's `boss`.
- A zone: an entry in `Zones.LIST` (with its `map`: [§ The zone map](#the-zone-map-plan-5b)) + `flappy.zone.<id>` in
  `assets/lang/translations.csv`.
- The Adventure lock is on since 0.6.49 and opens with the LAST stage of the LAST zone: a zone added after the Ocean moves it there ([menus](../architecture/menus.md#adventure-lock)).

**Tests:** `flappy_campaign` (`archivo`, `progreso`, `zonas`, `partida`, `premio`, `jaulas`, `monedero`, `tienda`, `migrar`), `flappy_flight` (`carga`,
`ataque`, `jaula`, `lanzarredes`, `lanzarredes_techo`, `muro`, `etapa` on every Valley stage, `etapa_arriba`, `cargas`), `netcopter_rules` (`etapa_jefe`: the boss stage is passable
— arena reached, camera stopped, zone fighting, walls down after the win, finish touched; `muerte_en_pelea`: respawn in
the air inside the zone with full HP), `touch_layout` (`especial`), `menu_flow` (`flappy_slots`, `mapa`, `tienda`,
`continuar_flappy`, `candado`).

**Decisions**
- 2026-11-11 (0.5.196), the user asked for a BIGGER cage, a DIFFERENT flappy in each that looks like the game's
  flappies, and a prompt saying what to do. Built as above; the variant comes from the level (order among its cages),
  not from a stored or sent value, so saves and the protocol do not change; a pure position hash was tried first and
  repeated flappies inside a stage. The hitbox grew only to contain the drawn cage (the old box stays inside it). The
  looks of the 8 flappies, the size and the bubble's wording are for the user to judge.
- 2026-11-11, the user after playing the redesign: "bastante bien" (quite good), with two problems. (1) The LEDGES: the
  stone hurts and cannot be stood on, so the route over it was "literally impossible" → every upper route (both ledges,
  the stage-3 tunnel and the new gallery) has its stone at row 5 (4 free rows: 181 px for the monster's centre, 130 under
  stalactites, against a 75-px flap; it was 66 and 53), stage 2's upper route lost its stalactites, the pillar before
  each walled entry is high enough to reach it, and `etapa_arriba` flies them. (2) Stage 2's cracked wall: after breaking
  it there was no charge left for the cage behind it (the charge sat in front of the wall, so it was spent on the wall)
  → the cubby became a GALLERY with the cage's charge inside, after the wall, and `cargas` checks every cage and wall
  of the three stages (all freeable: the numbers are in its message).
- 2026-11-11, the user: the Flappy stages of the first zone are "quite short, repetitive and very easy"; keep the
  special attack, the cages, the power-ups and the wheel, and the boss stage as they are. → The three Valley stages
  redesigned ([§ The Valley's stages](#the-valleys-stages-plan-5b)): ~2-2.5x longer (130 / 139 /
  139 cols, ~38-41 s → 260 / 331 / 350 cols, ~80 / 95 / 95 s), sections instead of one pillar pattern, speed 200 /
  210 / 225, gaps 4-3 / 3 / 3-2, corridors, ledges with a risky upper route, cages that need aiming or a dive, launchers
  alone, in a battery, under a ledge and between needles. Tried and dropped while building: corridors of 3 with long
  1-row-per-column slopes (the pilot could not follow them; kept short, in a corridor of 4, in stage 3 only), doubles one
  column apart (a 2-row passage for 3 columns), holes in pillars for cages (floating chunks). Feel and difficulty NOT
  judged yet: only the pilot proves them passable.
- 2026-11-08, the user after playing 0.5.179 (Plan 5d, [flappy-plan-5d-valley-fixes](../design/flappy-plan-5d-valley-fixes.md)),
  six points + one: (1) the merchant's place does not stand out -> the TIENDA / SHOP sign over its nest; (2) the stage
  ground was still the meadow's and (3) better no ground at all: pillars rise from the bottom edge as they hang from the
  top -> `Level.openBottom`, the bottom-edge rule (1 HP + bounce), tile `mount` under the net-launchers, the glowbomb
  bursting at the zone's bottom; (4) the boss intro must not drop and bounce the monster -> auto-hover while frozen;
  (5) music for the map -> `map_flappy` "Cielo abierto" (A installed, B a preview; the user chooses, NOT listened to by
  the author); (6) the Flappy menus should have the old endless-mode blocks background; extra: the boss stage also gets
  the Valley background (and the sky lost its grass band: a violet haze). CORRECTION by the user: the checkered
  background belongs in the DEBUG menu only; the Flappy menus keep the bot scene (and the idea "the bot should play
  Flappy levels when there are many" is saved in [flappy-prequel](../design/flappy-prequel.md#later-menu-background)).
  Plan 5d decisions: no floor row in any Flappy level; one generic bottom-edge rule; mounts are solid tiles; the
  bomb bursts at the zone bottom; the hover is generic in the flight code; the sign's text is translated and drawn with
  the game's font. All art and the music are provisional until the user judges them.
- 2026-12-22 (0.6.21), the user on the shop scene: (1) "a LOT more funny, interesting messages, and of the merchant's own story, and per zone too", like
  how he manages to be in every shop at once without employees -> about 110 lines more, the running joke, his story in chapters; (2) the bubble "should look
  like it really comes out of him" -> next to his mouth, sized to its text; (3) lower the shop's detail "A BIT, it is very good but maybe too good, and
  distracts the eye from where it should be" -> the plain room; (4) the items on the counter must be seen better (text and sign were fine) -> twice the size,
  cushion and light; (5) "do the items rotate and differ per shop? they should, so each shop has its special value" -> they differed but did not
  rotate: special + rotating pool; (6) no audio or visual transition between zones or into the shop -> the iris and the trip through the clouds.
- 2026-12-22 (0.6.19), the user after playing both zones: (1) rewards "incredibly unbalanced": stages last a bit over a minute and
  the target was over three, "the same with points and enemies, so you almost always get a pure S" -> grades of their own;
  (2) "rescued flappies give far too many items (...) it would be too broken" -> one gift per stage; (4) at the end of a stage it let you
  go back, "it must NOT happen, and the same for every auto-scroll level" -> [autoscroll](autoscroll.md); (5) entering the shop
  switched to the menu's music and background -> the shop scene, their proposal ("inside the seller's establishment, the stall, the flappy
  seller and his items, even with generic shop music for every zone, and that he can comment or tell you things");
  (6) "the current boss music should be the FINAL theme (...) the zone bosses must each have a different theme with references to
  tuffi" -> `netcopter_boss`, `swampsucker_boss`. Weights, `bossPar`, which cage keeps its gift and the merchant's lines are Claude's calls,
  not judged yet.
- 2026-11-08, the user: approved the Plan 5b proposal (Valley look, 3 stages, map, shop + wallet) unchanged.
- Plan 5b: the grade-reward points also enter the wallet; replaying a finished stage adds its points again (farming
  is allowed, prices are high) - FLAGGED for the user to confirm. All 5b art (sky, map, merchant, net-launcher) is
  provisional until the user plays it.
- 2026-11-08, the user: the first boss is the Net-Copter as proposed; `tuffi` music for all Flappy bosses for now (until 0.6.19: now each has its own and `tuffi` waits for the final one)
  (details in [netcopter](../bosses/netcopter.md#history)).
- 2026-11-07, the user: FLAPPY first in the main menu, CONTINUE = the last mode played, Free Play only in the debug menu.
- Plan 5b: inserting `valle_pilares_3` before the boss means an old slot with stages 1-2 done must clear stage 3 before the boss; no data is lost and a beaten boss stays done.
- Final review of Plan 3 (fixed in 0.5.168): the grade reward was shown but not given; RETRY did nothing; `taken`
  was not passed (extra lives could be farmed once stages have them).
- 2026-11-08, the user, after Plan 4 (0.5.170): "por lo demás, diría que está bien" — the charge, attack, cages,
  walls, food and HUD stand as built.
- Plan 3 rulings: finishing the placeholder zone does not unlock Adventure (`Campaign.finished` only counts with
  `READY`); the slot screen is shared with the story through descriptors instead of a copy.

## The Swamp: mud and gas (0.5.338)

Test stage `_flappy_pantano.json` and [three stages](#the-swamps-stages-05339) ([flappy-zone-2-swamp](../design/flappy-zone-2-swamp.md)). Flappy only, single player: no protocol change.

- **Mud** (level key `"mud": true`; `src/world/systems/FlightMud.lua`, called from `PlayerFlight.lua`; editor: Nivel → "Lodo en el fondo"):
  replaces the bottom-edge rule. Falling in costs no health: it traps (`pa.inMud`), you stop advancing while the window goes on, and
  sink at `SINK` px/s down to `DEPTH`. Each flap pulls you up `PULL` px (about 4 flaps) and you leave with a hop. SINKING ALL THE WAY (0.6.30; about
  1.4 s without a flap, the same from any height: `ENTRY_MAX`), or the window's left edge arriving first, costs 1 HP and spits you out through the normal
  `hurt` (never a chain; while invulnerable you wait at the bottom, unhurt). `pa.mudK` (0-1) is how deep: from `WARN` the monster shakes and blinks red and
  `waterWarning` sounds. Damage source `sink` (`death.sink`). Drawn in front of the player.
- **Gas** (`types/traps/gasbubble.lua`): `gasvent` (props `every`, `first`; `pace = trapPace`) releases bubbles from its reserve of 4 while a player is
  within 20 tiles. `gasbubble`: rises at 110 px/s; touching it wraps you (`pa.gasBubble`) and lifts you at 190 px/s, no steering, with the
  window. You have to MASH `T.HOLD` (8) presses to pop it (`mashPresses`, `pa.gasMash`: any button and direction, the prompt of the ice and the
  Plant; until 0.5.338 one flap was enough and the user found it "almost ignorable"), and the last one is a flap. It also pops at the top, against a solid or a pillar, and when you are hurt. It takes
  you out of the mud.
- **Fire:** the burst or any `Explosions.blast` makes a bubble explode (1.8 tiles): 1 HP to whoever is near, the one inside included (also with their
  own burst), and it lights the bubbles around after 0.12 s (a chain you can see).
- **Rotten trunk:** `crackwall` with `breakBy = blast` (hook `onBlastOpen` in `Explosions`): only an explosion opens it; the burst stops at it.
- Reserve entities also get their `update` in the real game (`Sim.stepEntities`): a pooled type must return at once when it is not `alive`. The
  reserve bubbles were catching the player while invisible; the `flappy_flight` harness did not update them and hid it (now it does).
- Art `tools/art/world/make_flappy_swamp.py`, sounds `tools/sounds/swamp.py` (not listened to). Tests: `flappy_flight` `lodo`, `burbuja`, `explosion`,
  `etapa`; `menu_flow` `pantano`.

## The Swamp's stages (0.5.339)

Generator `tools/levelgen/levels_flappy_pantano.py` (the `Course` builder now lives in `flappy_lib.py`, shared with the Valley's). The same rules as the
Valley's, plus one: at least 5 columns from a vent to the next trunk (mashing out takes about 1 s, some 3 columns). In the campaign since 0.6.18: the
tests check them (`flappy_flight etapa`, `etapa_arriba`, `cargas`; `flappy_campaign zonas`, `premios`) but the campaign does not show them yet.
Background: `swamp` since 0.5.341 ([sky-and-biomes](../art/sky-and-biomes.md#swamp-biome-05341)). Prize routes: slalom stubs in the upper galleries and
on the ledge, lamps and vines in the lower gallery (see the rule in [The Valley's stages](#the-valleys-stages-plan-5b)).

| Stage | Width · speed · time | Sections |
|---|---|---|
| `pantano_1` "The mud" | 271 cols · 200 px/s · ~80 s | A gaps that go down to the mud · B leaning trunks · C the hollow trunk (its floor is the mud) · D first bubbles, prizes at the top · E a cage at row 10 · F a field of bubbles · G a long diagonal · H a cage hung on a trunk · I zigzag. 3 cages |
| `pantano_2` "The gas" | 276 cols · 210 px/s · ~78 s | A warm-up · B upper gallery behind a rotten trunk · C lifts: from a gap at the mud to one at the top · D LOWER gallery (stone at row 7) behind another rotten trunk · E thick field, three vents in a row (chain) · F canyon · G doubles · H final. 3 cages |
| `pantano_3` "The vines" | 257 cols · 220 px/s · ~69 s | A vines alone · B in pairs · C spark lamps over vents · D leaning trunk with a vine at its exit · E ledge: prizes above, short vines below · F battery of three vines · G a lamp whose sparks open the gallery by themselves · H final. 3 cages |

- **`vine`** (`types/traps/vine.lua`; props `rows`, `swing`, `period`, `phase`): a log on a pendulum. The log costs 1 HP, the vine nothing. The burst cuts it
  anywhere along the vine (`burstBounds`: what the burst can hit when it is more than the body) and the log sinks.
- **`sparklamp`** (`types/traps/sparklamp.lua`; props `every`, `first`): hangs from a chain; blinks 0.7 s, sparks 0.5 s: 1 HP within 0.9 tiles, and it lights any
  gas bubble within 1.7. The burst destroys it.
- **Trunks:** the `pillar` tile draws a trunk in a level with mud.
- The pilot of `flappy_flight` looks 1.4 s ahead for vines, lamps and gas and mashes 7-8 presses per second. It ends the three stages with 2, 2 and 3 HP, no healing.
  `TRACE=1` prints every hit. Difficulty and fun: only a person can judge them.

### The Swamp's boss stage (0.5.342)

`pantano_chupacienagas` (zone 2's `boss`; generator `tools/levelgen/levels_flappy_pantano_boss.py`): a run-up of 7 trunk gaps with 3 charges, an
apple and 2 vents, then the `swampsucker` arena (music `swampsucker_boss`) with 2 more vents feeding it gas. `flappy_campaign zonas` checks it as a boss node of the
pending zone (zone, boss inside, no cage needed). The fight: [swampsucker](../bosses/swampsucker.md).

## The Desert: storm, sandfalls and mirages (0.6.24)

Zone 3. Its test stage, `_flappy_desierto.json` ([flappy-zone-3-desert](../design/flappy-zone-3-desert.md)), had a button in the debug menu until 0.6.31; now only
`menu_flow` opens it, with practice power-ups (`args.powerups`). Flappy only; `Protocol.VERSION` 190 for the new types.

- **Quicksand** (level key `"mud": "sand"`; editor: Nivel → "Lodo en el fondo" → "…de arenas movedizas"): the mud's rule with its own image, splash
  and sounds (`FlightMud.LOOKS`). The pillars of these levels are drawn as ruined columns (`tiles/types/pillar.lua`).
- **Air in flight:** `PlayerFlight` now adds `Push.player`, the same air pushes as Adventure. No earlier Flappy stage has anything that blows.
- **Sandstorm** (`mechanisms/sandstorm.lua`, extends the Blizzard): an area; stays calm until a player is inside, then warns 1.2 s and blows 2 s, with 2 s of
  calm; only to the right by default. It blows `FORCE` 1.4 × the Blizzard (0.6.30): 462 px/s sideways at power 1, more than flying against it (330). Covers the view with a veil (`renderVeil`) whose strength, `amount`, rises with the warning and
  settles after the gust, and fades out over `EDGE` (6 tiles) at both sides (`edgeK`) (0.6.25; only the look, the push is unchanged).
- **Sandfall** (`traps/sandfall.lua`): a curtain of `cols` × `rows` cells: `rest` → `warn` (a trickle, 0.7 s) → `pour`, which pushes down (`pushAt`, 900, 500 until 0.6.30: a little over twice
  the gravity; six flaps per second still hold you up inside). The sand falls in from the top and its end falls too (`span()`, 1100 px/s); it pushes only where there is sand (0.6.25). Not wind: no shelter, and the anchor does not stop it.
- **Mirage** (`traps/mirage.lua`): `look` = `pillar` (a false piece of column, `rows` cells) or `charge`. Harmless, gives nothing, and dissolves when touched; the
  burst goes through. The tell: it trembles and has no shaded side; a false charge does not spin. It also covers the mouths of the real pieces it
  touches, so a plugged gap looks like a whole column (those mouths stay still: they are real).
- **Glasses / anchor:** [powerups](powerups.md). What hides or deceives asks `src/fx/Sight.lua`, only while drawing.
- Art `tools/art/world/make_flappy_desert.py`, sounds `tools/sounds/desert.py` (not listened to). Tests: `flappy_flight` `movedizas`, `tormenta`,
  `cortina`, `suave`, `espejismo`, `etapa`; `menu_flow` `desierto` (captures `menu_desert_*.png`).
- Lesson: the `flappy_flight` harness did not collect what blows (`Push.collect`, as `Sim.bodies` does), so its pilot crossed the storm without wind and passed.

## The Desert's stages (0.6.26)

Generator `tools/levelgen/levels_flappy_desierto.py`; in the campaign since 0.6.31. Its own `desert` sky since 0.6.27, food (a cactus fig) and music (`flappy_desierto`) since 0.6.31. The
Swamp's rules, plus these, checked by `flappy_campaign CASE=desierto`: no mirage covers a real cell, and the only gift is in the cage that needs the most charge.

| Stage | Width · speed · time | Sections |
|---|---|---|
| `desierto_1` "Ruined columns" | 350 cols · 205 px/s · ~103 s | A a first curtain in the open · B halls: corridors with a curtain inside · C slides: it helps you dive and makes you wait to climb · D ledge · E a cage at row 10 · F colonnade, a column every 5 · G a waterfall 8 columns wide · H treasure tunnel (wall 2, cage 3: glasses) · I zigzag. 4 cages |
| `desierto_2` "Mirages" | 323 cols · 210 px/s · ~92 s | A a false column alone, then a plugged gap · B four "walls" · C forest: one real column in four · D false charges in bad places · E half-false gaps · F secret ledge behind a false column, real and false stubs · G plugged canyon · H a curtain before a "wall" · I the cage of 3 (anchor) · J final. 3 cages |
| `desierto_3` "The storm" | 372 cols · 215 px/s · ~105 s | A tailwind in the open · B headwind · C upwards over low gaps · D ledge in the wind · E downwards, with a curtain · F windy canyon · G tunnel without wind (wall 2, cage 3: shield) · H gusts to either side or down, announced each time. 4 cages |

- **What trembles is not there; what does not tremble is.** A plug used to make the mouths of the real pieces tremble too, so you could clip real stone that
  looked false (found while building these; fixed in 0.6.26: those cells are drawn as still, plain stone).
- The pilot of `flappy_flight` finishes the three with 3 HP and reaches almost every mote. It does not see mirages, so it says nothing about
  how confusing stage 2 is: only a person can judge that.

### The Desert's boss stage (0.6.28)

`desierto_sopladunas` (the zone's `boss`; generator `tools/levelgen/levels_flappy_desierto_boss.py`): 7 gaps with a curtain, a plugged gap and a
tailwind, 3 charges, one food and 6 motes, then the `sandblaster` arena (music `sandblaster_boss` since 0.6.31). The fight:
[sandblaster](../bosses/sandblaster.md).

- 2026-12-23 (0.6.30), the user: curtains and storms must push harder "para que representen realmente una amenaza", and mud and quicksand must hurt "si te
  hundes lo suficiente, de esta forma no será solo un retraso". Both done as above. The pilot still ends every Swamp and Desert stage; the feel is for a person to judge.
- 2026-12-23 (0.6.31), the user: "Todo ok, mete el Desierto en la campaña" (after 0.6.30's indicator, sand and mud). Zone 3 joins `Zones.LIST` with its food and music.
- 2026-12-23 (0.6.38), the user: "Me gusta la versión chip, mete la Taiga en la campaña". Zone 4 joins `Zones.LIST`; its button leaves the debug menu.

## The Taiga: branches, resin and the sawmill (0.6.32)

Zone 4. Its test stage, `_flappy_taiga.json` ([flappy-zone-4-taiga](../design/flappy-zone-4-taiga.md)), had a button in the debug menu until 0.6.38; now only
`menu_flow` opens it, with practice power-ups. Flappy only; `Protocol.VERSION` 193 for the new types.

- **Deep snow** (level key `"mud": "snow"`; editor: Nivel → "Lodo en el fondo" → "…de nieve honda"): the mud's rule with its own image, splash and sounds
  (`FlightMud.LOOKS`; `FlightMud.kind` reads the key for `Level` and the editor). The pillars are pines; the mouth that hangs has its own image.
- **What drops things** (`base/Dropper.lua`): `ready` → `warn` (it shakes) → `fall` → `hit` → `empty` → `ready`. The load falls inside the entity, from its clock.
  The burst breaks it in the air, a trunk stops it, the umbrella sheds it. It can also land on a BODY that asks for it: an entity with `onDropped(dropper, box)` → true (0.6.35, the Pine-Chopper).
  - **Snowy branch** (`traps/snowbranch.lua`, 2 cells, `side` = where its trunk is): drops when a player comes within 2.3 cells; 0.5 s warning. No health: the
    snow stays on you (`pa.snowLoad`, 4 flaps to shake off), gravity × 1.5 and flaps × 0.5 (`PlayerFlight`). Flying past at full speed avoids it.
  - **Log chute** (`traps/logchute.lua`, 2 cells, top row): its own rhythm (`rest`, `first`), 0.8 s warning; the log takes 1.
- **Saw** (`traps/sawblade.lua`): a disc on a rail (`axis`, `tiles`, `speed`), slowing down at both ends; takes 1. Nothing stops it.
- **Resin** (`traps/resin.lua`, `rows` cells on the face of a trunk): sticks you (`pa.resin`); mash 5 presses to get free (the bubble's rule and prompt). You slide
  down slowly and drop off at the end; if the left edge of the screen arrives first, it takes 1. **Drip** (`side` = `up` / `down`, 0.6.33): `rows` cells
  that hang from the upper mouth of a gap or grow from the lower one and narrow it. On a lower one you do not slide: there is a trunk below.
- **Umbrella / soap:** [powerups](powerups.md).
- Art `tools/art/world/make_flappy_taiga.py`, sounds `tools/sounds/taiga.py` (not listened to). Tests: `flappy_flight` `nieve`, `resina`, `serreria`, `paraguas`,
  `jabon`, `nieve_honda`, `hundirse`, `etapa` (its pilot reads the clocks of saws and logs); `menu_flow` `taiga` (captures `menu_taiga_*.png`).

## The Taiga's stages (0.6.33)

Generator `tools/levelgen/levels_flappy_taiga.py`; in the campaign since 0.6.38. Its own `taiga` sky since 0.6.34,
food (pine nuts) and music (`flappy_taiga`) since 0.6.37. The rules of the other zones, plus these, checked by `flappy_campaign CASE=taiga`: branches and resin touch their trunk, chutes
hang from the ceiling or the stone, the rails of the saws are free, and the only gift is in the cage that needs the most charge.

| Stage | Width · speed · time | Sections |
|---|---|---|
| `taiga_1` "Snowy branches" | 351 cols · 205 px/s · ~103 s | A one branch alone · B avenue: branches on both sides · C steps with the branch at the mouth · D ledge · E skimming the deep snow · F hanging forest · G colonnade, a trunk every 6 · H treasure tunnel (wall 2, cage 3: soap) · I zigzag. 4 cages |
| `taiga_2` "Resin" | 333 cols · 210 px/s · ~95 s | A a patch, then one drip alone · B staircase · C slits: drips above, below or both · D pine corridors that drip inside · E sticky ledge · F snow right before resin · G smeared hanging trunks · H the cage of 3 (umbrella), skimming the snow · I zigzag. 3 cages |
| `taiga_3` "The sawmill" | 352 cols · 215 px/s · ~99 s | A a chute and a saw, each alone · B three chutes in a chain · C saws out of step · D ledge · E saws lying down · F the store: a corridor with clearings · G treasure tunnel (wall 2, cage 3: strength) · H everything together. 3 cages |

- The pilot of `flappy_flight` finishes them with 3, 3 and 2 HP and reaches 12, 11 and 12 of the 12 motes. It reads the clocks of saws and logs and sees the drips
  (`BLIND=1`: it does not, and dies in `taiga_2`), so it says nothing about how hard they are to read: only a person can judge that.

### The Taiga's boss stage (0.6.35)

`taiga_talapinos` (the zone's `boss`; generator `tools/levelgen/levels_flappy_taiga_boss.py`): 6 gaps with two branches, a drip, a chute and a saw, 3 charges, one food and
6 motes, then the `pinechopper` arena, with two hanging pines and their branches (music `pinechopper_boss` since 0.6.37). The fight: [pinechopper](../bosses/pinechopper.md).

## The Tundra: ice, blizzard and searchlights (0.6.41)

Zone 5 ([design](../design/flappy-zone-5-tundra.md)). Its test stage, `_flappy_tundra.json`, is opened by `menu_flow` only. Flappy only; `Protocol.VERSION` 195 for the new types.

- **Frozen sea** (level key `"mud": "ice"`): the bottom edge again, with ANOTHER rule: it does not trap you, it freezes you.
- **Ice block** (`src/world/systems/FlightIce.lua`, `pa.iceBlock`): no control; you fall and float in the sea while the window goes on. Mash 6 presses to break it (1 with soap). At 2.4 s, or if the left
  edge or something harmful reaches you, it breaks by itself and takes 1. For 1 s after, nothing freezes you again.
- **What comes out of a pillar** (`base/Spurt.lua`): own clock, `rest` → `warn` (0.7 s: it peeks out and creaks) → `out` → back. Its tip or nozzle always shows, held by a still ICE CRUST
  (`drawBase`: `icesocket.png`, `frostvent.png`) that hugs the pillar in all four directions. The user (2026-12-23, 0.6.41): "se ven flotando o desconectados del pilar": the ice body, its snowy mouth
  and its icicles have transparent corners. `flappy_flight CASE=costra` checks there is no gap.
  - **Ice spike** (`traps/icespike.lua`): takes 1. The burst breaks it for 4 s.
  - **Frost jet** (`traps/frostjet.lua`): freezes. The burst does nothing to it.
- **Blind blizzard** (`mechanisms/whiteout.lua`, an area; extends the sandstorm): only a circle around you stays clear (~3.3 tiles), and it pushes gently. Between gusts you can just make out what is ahead,
  and it fades in and out at its sides. **Hail** (`hail` = seconds between stones, 0 = none): ice shots that fall slantwise with the wind during the gust, −1, drawn over the snow so you see them coming; a
  pillar, stone or the umbrella stops them, the burst breaks them. Both from the user's review (0.6.42: "debería cegarte más y quizá poner más objetos que te dañen"; before, 4.7 tiles and no hail).
  The glasses clear the view, the anchor stops the push.
- **Searchlight** (`traps/searchlight.lua`): hangs or stands, sweeps at a fixed rhythm. 0.3 s in its light and it locks on: it follows you and fires ice shots (`traps/iceshot.lua`, −1). The light goes
  through ice pillars, the shots do not. The burst breaks it; a decoy distracts it.
- **Decoy / full charge:** [powerups](powerups.md).
- Art `tools/art/world/make_flappy_tundra.py`, sounds `tools/sounds/tundra.py` (not listened to). Tests: `flappy_flight` `hielo`, `pinchos`, `costra`, `ventisca`, `granizo`, `foco`, `senuelo`, `carga_plena`,
  `tundra_apoyada`, `etapa` (its pilot reads the clocks and the lights); `menu_flow` `tundra` (captures `menu_tundra_*.png`).

### The Tundra's stages

Generator `tools/levelgen/levels_flappy_tundra.py`. The rules of the other zones, plus these, checked by `flappy_campaign CASE=tundra`: spikes and jets touch their pillar, searchlights hang from the
ceiling or stand on stone, and the only gift is in the cage that needs the most charge. They carry `time: night` and `light: none` ([sky](../art/sky-and-biomes.md#tundra-biome-0641)).

| Stage | Width · speed · pilot's time | Sections |
|---|---|---|
| `tundra_1` ice spikes | 392 cols · 225 px/s · ~109 s | A one spike alone · B jaws: spikes above and below at once · C spears out of the pillar's face · D ledge · E frost jets · F a corridor that bites · G colonnade, spike and jet in turn · H treasure tunnel (wall 2, cage 3: anchor) · I zigzag. 3 cages |
| `tundra_2` the blizzard | 438 cols · 212 px/s · ~128 s | A clear sky, then a short gust · B blind stairs marked by a trail of charges · C head wind and tail wind · D ledge · E a bending corridor · F wind that lifts and wind that drops · G spears in the fog · H the cage of 3 (decoy) · I the sky opens. 3 cages |
| `tundra_3` the searchlights | 380 cols · 230 px/s · ~100 s | A one light alone · B two that cross · C watched colonnade · D ledge · E light and ice · F the store: a light in each clearing · G treasure tunnel (wall 2, cage 3: full charge) · H everything together. 3 cages |

- **Harder in 0.6.42** (the user, on 0.6.41: "le falta más dificultad, ya está bastante avanzado y la dificultad no parece estar escalando tanto"): faster, some 3-row mouths (stages 1 and 2), something to
  dodge at almost every pillar, hail in the blizzards (none over the ledge). `flappy_campaign CASE=escala` compares each stage with the Taiga's (speed, hazards per 100 columns, narrow mouths). Next
  zones must climb from here. The user then played it (2026-12-23): "Todo ok".
- The pilot of `flappy_flight` finishes them with 1, 2 and 1 HP of 3 (it looks 2.6 s ahead where something comes out of the pillars) and reaches 12 of the 12 motes in each. It knows the clocks and sees through the snow, so it says nothing about how hard they are to
  read: only a person can judge that.

### The Tundra's boss stage

`tundra_rompehielos` (generator `tools/levelgen/levels_flappy_tundra_boss.py`): 6 gaps with one spike, one jet and one searchlight, 3 charges, one food and 6 motes, then the `icebreaker` arena, with two
crystals on their chains. The fight: [icebreaker](../bosses/icebreaker.md).

## The Ocean: tides, waterspouts and the fleet (0.6.44)

Zone 6, the last one ([design](../design/flappy-zone-6-ocean.md)). Its test stage, `_flappy_oceano.json`, is opened by `menu_flow` only. Flappy only; `Protocol.VERSION` 196 for the new types.

- **Sea** (level key `"mud": "sea"`): the bottom edge. It holds you like the mud and pulls you down faster (30 px/s), and its surface MOVES: `FlightMud.surfaceY(level, x)` adds what every entity with `seaLift(x)` lifts.
  A wave also catches whoever it covers. Where an entity with `drySea(x)` says so, there is no sea.
- **Swell** (`mechanisms/swell.lua`, an area; `rows`, `period`): `tide` lifts all of it at once (down, up, stays, down); `roll` sends hills of water to the left, one every 11 tiles. A dotted line of foam shows how high
  it reaches and lights up 0.8 s before. It flattens at its sides: never a step.
- **Leaping fish** (`traps/leapfish.lua`, on `base/Spurt.lua`): bubbles for 0.7 s, then it jumps `len` tiles high and lands `span` further. −1. The burst knocks it out.
- **Waterspout** (`traps/waterspout.lua`, on `base/Spurt.lua`): the water swirls for 1 s, then a column wanders `range` tiles for 2.6 s. It pulls you in from 4.5 tiles (the anchor halves it); touching it is −1 and throws
  you up. With a short `len` you can fly over it. The burst cuts it for 3.5 s.
- **Spray** (`whiteout` with `look = "spray"`): the blizzard's rule with salt water; its hail is PLANKS that come with the wind.
- **Gunboat** (`traps/gunboat.lua`): floats and rides the swell. It sees 9 tiles ahead and 2 behind; its gun glows for 0.7 s, then fires cannonballs (`traps/cannonball.lua`, −1): `aim` one at you, `fan` three with room
  between them, `lob` one in an arc. Pillars stop them, the burst breaks them and sinks the boat.
- **Racket / float:** [powerups](powerups.md).
- Art `tools/art/world/make_flappy_ocean.py`, sounds `tools/sounds/oceano.py` (not listened to). Tests: `flappy_flight` `mar`, `pez`, `tromba`, `barco`, `espuma`, `raqueta`, `flotador`, `etapa`; `menu_flow` `oceano`
  (captures `menu_ocean_*.png`).

### The Ocean's stages

Generator `tools/levelgen/levels_flappy_oceano.py`. The rules of the other zones, plus these, checked by `flappy_campaign CASE=oceano`: fish and waterspouts come out of the water and never cross stone, boats sit on it, and
the only gift is in the cage that needs the most charge. The sky: [ocean](../art/sky-and-biomes.md#ocean-biome-0644).

| Stage | Width · speed · time | Sections |
|---|---|---|
| `oceano_1` the tide | 408 cols · 235 px/s · ~111 s | A one fish, a short tide · B four low gaps that drown and dry · C a shoal · D ledge with saws, over a rising sea · E rolling hills · F a cave that floods · G colonnade over the tide · H treasure tunnel (wall 2, cage 3: float) · I zigzag |
| `oceano_2` the waterspouts | 481 cols · 222 px/s · ~139 s | A one alone, then one that comes at you · B short ones, over them · C blind spray with planks · D pairs that close and open · E ledge in the spray · F tail wind and tide · G the one that chases · H the cage of 3 (heart), blind · I the sky opens |
| `oceano_3` the fleet | 469 cols · 240 px/s · ~125 s | A one boat alone · B fans · C mortars riding the swell · D ledge with a searchlight, boats under it · E the harbour: something different in each gap · F battle fog · G treasure tunnel (wall 2, cage 3: racket) · H the last tide · I everything together |

- **Harder than the Tundra by numbers** (`flappy_campaign CASE=escala`): 14.8, 13.2 and 16.4 hazards per 100 columns on the MAIN route against 14, 12 and 13; faster; and 3-row mouths in all three.
- **Cage routes eased in 0.6.45** (the user: "increiblemente dificil de pasar sin perder vidas, balacealo un poco"): the slalom bends every 6 columns, not 4; fewer saws, slower and on shorter rails; no spray, hail or second
  searchlight on them. They are still harder than the main route. `escala` no longer counts them, so that easing them cannot hide an easy main route.
- The pilot of `flappy_flight` finishes the three without spending charges and with 1 HP of 3 left. It knows every clock, so it says nothing about how hard they are to read: only a person can judge that.
  `oceano_2` is the longest stage of the campaign.

### The Ocean's boss stage

`oceano_armatoste` (generator `tools/levelgen/levels_flappy_oceano_boss.py`): 6 gaps with a tide, two fish, a gunboat and a waterspout, 3 charges, one food and 6 motes, then the arena over the quarry. The fight:
[armatoste](../bosses/armatoste.md). Beating it calls `Campaign.finished()`, which unlocks Adventure for good (the lock is on since 0.6.49).

## The end of the campaign (0.6.83)

First release of [the finale rework](../design/flappy-final-boss-rework.md). The first time the last stage is beaten:

1. The Evil Monster falls into the quarry and the stage ends there, without flying to the goal ([armatoste](../bosses/armatoste.md)). `FlappyMapState:_play` passes `bossFilm`: white flash, no victory dance.
2. The film `flappy_ending`, then the results. RETRY there goes back to the map and the boss (`retryTo`, `retryMap`), and the announcement waits.
3. **"Adventure mode unlocked!"** (`src/states/flappy/AdventureUnlockedState.lua`, state `adventure_unlocked`): a gift falls, shakes and bursts; behind it, the real world map under a padlock that breaks; the title and
   two buttons: START THE ADVENTURE (the story slots) and LATER (`args.back`: the Flappy map). One press skips the animation; the buttons take 0.6 s to come in and ignore presses until then, so mashing does not choose by accident; the next one chooses.

- **Announced once**, when Adventure really opens: `Campaign.finished()` sets `adventureNews` and `adventureNew` in `story.sav`. If the game is closed before the screen is seen, the main menu shows it the next time it opens.
- **NEW badge** on ADVENTURE in the main menu (`Campaign.isNew()`, `MenuList` item field `badge`) until the player enters it.
- Whoever already had Adventure open gets neither the screen nor the badge: after the results, to creating an Adventure save if there is none, or to the map. Repeating the stage: the usual victory, no film.
- To see it again: debug menu → FILM TEST, right after the Flappy ending. It changes nothing in the save.
- Art: `tools/art/ui/make_adventure_unlocked.py` → `assets/images/ui/unlock/`. Texts `unlock.*`, `menu.new`. Client only.
- Tests: `flappy_finale` (captures in `FlappyMonster_pruebas/final_flappy/`), `menu_flow` `zonas_mapa`.
- The user's words (2026-12-30): "deberia aparecer un anuncio o regalo o aviso o animacion siguiente avisando que el modo aventura ha sido desbloqueado". The screen's look, timing and sounds: waiting for the user's verdict.
