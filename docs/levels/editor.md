# The level editor

`love . --editor [assets/levels/x.json]`. A development tool, in Spanish. It uses the game's own catalogs and drawing,
so anything registered (tile, entity, decoration, prop) appears by itself — **new level objects are a schema, not
bespoke widgets**.

**Files** (`src/editor/`):

| File | What |
|---|---|
| `Editor.lua` | state, the list of tools, keys, model / undo, play-test, music, preferences, the loop and the LÖVE callbacks |
| `EditorThings.lua` | the registry of everything that can be on the map: how each kind is found, removed, drawn around, named |
| `EditorSelection.lua` | the one selection (`E.sel`) and what is done to it: move, delete, copy, cut, paste, duplicate, nudge |
| `EditorBrush.lua` | what the picked thing PUTS on a cell, the eraser, fill, eyedropper, the Mini and Falso modifiers |
| `EditorCanvas.lua` | what each tool does on press / drag / release, and drawing the map |
| `EditorPalette.lua` | top bar, tools, options of the picked thing, the palette, the hotbar |
| `EditorInspector.lua` | the right panel: fields generated from a prop schema, one inspector per kind, tabs Selección / Nivel / Avisos |
| `EditorDialogs.lua` | dialogs, boss zones, links and auto-scroll drawing |
| `EditorHud.lua` | the hint line and the minimap over the map |
| `EditorTexts.lua`, `LangSheet.lua` | the sign texts: the dialog, and reading / writing one row of the translation sheet |
| `EditorModel.lua` | level data, per-cell parts, fakes, links, resize, save, `validate()` |
| `ui.lua` | widgets |

**Harness:** `editor_open` (`EDIT=1`: the general tools and the text sheet; `LINKS=1`, `PLAY=<level>`, `PLANE=1`,
`SAFETY=1`), `level_check` (runs the validator on every level).

## One set of tools for everything (0.6.59)

Until 0.6.58 there were seven "layers" (Bloques, Agua, Pinchos, Entidades, Decoración, Especial, Mini bloques), each
with its own selection, eraser and palette. They followed how the JSON stores things, not what the person wants to do.
Now ([design](../design/level-editor-rework.md)):

- **Tools** (`TOOLS` in `Editor.lua`), valid for anything: **V** select, **B** brush, **R** rectangle, **L** line,
  **F** fill, **E** erase, **I** eyedropper, **K** connect.
- **One palette** with everything, in tabs by what the thing is FOR (vents with the mechanisms, the boss zone with the
  bosses, spikes with the dangers, the player start with the goal), and one search over all of it (**/**).
- **Modifiers** of the picked block: **M** mini (a quarter of a cell), **T** fake. Blue / pink dots on a palette card =
  it has a mini / a fake version. **X** turns spikes and cycles variants.
- **Hotbar 1-9**: fills itself with what is USED; Ctrl + number pins. Remembered between sessions.
- **Selection**: click = one thing, drag from a gap = a box, Shift = add / remove, double click = all the equal blocks
  that touch, a second click on the same spot = what is underneath. Drag or arrows move it, Ctrl+C / X / V / D, Del,
  Ctrl+A. Everything can be mixed: blocks, water, spikes, minis, entities, vents, decorations, zones, the player start.
  What travels along: the links of an Activator, the look of a fake wall, `revealBlocks`, routes and points. Pasted
  connected objects get their own number and keep the links copied with them.
- **Eraser**: removes the topmost thing, whatever it is. A drag keeps the KIND of the first thing it removed, so
  erasing blocks never takes the enemies. The player start and boss zones are not erased by it.
- **«Actúa sobre»** (select and erase): switch blocks / objects / decoration off so they are not touched.
- **Water** is one brush: it fills an empty cell or submerges a block. In the file it can be tile 9 or the waterlogged
  bit; for the game they are the same (`Level:liquidOfCell`), so the editor no longer shows two.
- **Settings only where they do something**: `EntityTypes.editorSchema(t)` hides the common enemy props (respawn,
  ceiling fall, mirror…) from mechanisms, items, traps and directors. `editorCommon = { 'key', … }` in a type brings one
  back. Only display: the props are still read from the level.
- Several entities of the SAME type selected: one panel changes them all (not routes, points or numbers).
- **Music**: its own calm track, `editor` («Mesa de Trabajo», since 0.6.60; the menu track before), quietly, while editing (note button in the top bar, remembered). Silent while play-testing.

**Adding a KIND of thing** (not a type: types appear by themselves): an entry in `EditorThings.KINDS`, what it puts in
`Brush.put`, its card in `paletteItems`, its thumbnail in `Editor.drawPickThumb`, an inspector in `drawSelectionTab`.

Other keys: P plane (Delante / Fondo), WASD or arrows (nothing selected) move the view, Home the whole level, G grid,
H routes, N minimap, F1 all the shortcuts, F5 play-test (through `AdventureState`), Shift+F5 play-test from the tile
under the mouse (`playerStart` changes only in the test copy), Ctrl+O open, Ctrl+S save.

**Activators (K):** click the Activator, then what it moves: a door, a flood, a Freezer, or ON/OFF blocks (dragging).
Its panel lists what it moves; with ON/OFF blocks connected it also offers «Enseñar sus bloques al pulsarlo» (the level
key `revealBlocks`: the camera shows them when pressed — [showcase](../gameplay/showcase.md)). Connectable objects have
«Mostrar al activarse» (`reveal`) in their own panel.

**Sign texts:** a prop with `lang = true` (the sign's `text`) shows the text itself and three buttons: **Nuevo** (write it
in every language; the key `cartel.<level>_<n>` is chosen, added to the sheet and set on the sign), **Editar** (warns if
several levels use it) and **Elegir…** (search the existing ones). "Abrir la hoja" opens the CSV outside. See
[i18n](../architecture/i18n.md#writing-the-sheet-from-the-editor).

**Resize:** the Nivel tab can grow or crop from the left and from the top; everything moves with it. Levels with
`scenes` or `event` warn: the editor does not know the positions inside them.

**Safety (2026-11-02):** every 30 s with changes, a copy in the save folder (`editor_autosave.json` + `.path`), never over the
level; opening the editor after it closed without saving offers to recover it (`recover` dialog). Saving or discarding removes
it. Saving also runs `validate()`: it still saves, and says so and opens the Avisos tab if there are errors.
Harness: `editor_open SAFETY=1`.

## Details

The right panel has tabs
Selección / Nivel / Avisos. EVERYTHING editable is drawn by
`drawPropFields(schema, obj, …)` from a prop schema: entities, decorations,
boss zones (`zoneSchema`), vents (`VENT_SCHEMA`), auto-scroll
(`AUTOSCROLL_SCHEMA`); each `group` is a collapsible section (`ui.section`),
min/max may be functions(owner), optional `onChange`. New level objects =
a schema + an inspector function in `drawSelectionTab`, not bespoke widgets.
Catalog metadata that drives the editor (no editor code needed):

- entities: `category` (ordered by `EntityTypes.CATEGORIES`: Enemigos, Jefes,
  Trampas, Mecanismos, Objetos, Directores), `description` (palette tooltip +
  inspector), `hide = 'all'` (no common props), `variant = {group, label,
  groupLabel, prop}` (several defs shown as ONE palette card + selector; X
  cycles; inspector enum changes `e.type`) — used by the 4 trampolines.
  Prop groups: the type's own groups first, then `EntityTypes.COMMON_GROUPS`.

- tiles: `TileTypes.CATEGORIES` order. UI text is Spanish WITH accents.
`ui.lua` widgets: button (opts.hint = key), toggle, number, enum (segmented
when it fits), textField (placeholder), section, tabs, hint, caption, label
(fits/ellipsizes). F1 = shortcuts overlay. `E.instances` renders entities as
in-game. `Model:validate()` → warnings (Avisos tab, clickable). F5 playtests
via `AdventureState` with `editor_playtest.json` (SP keeps reserve entities in
`self.enemies`: it only drops non-alive ones without `summonOf`).
NOTHING IS LOST (0.5.109): the editor model keeps every top-level key it does not edit itself (`EditorModel.KNOWN` = the
ones it reads and writes) in `extra` and writes them back unchanged on save AND on play-test — before, it dropped the
Crab Mega Mashup's `scenes` and `event`: play-testing it from the editor, the Gloomy's arena never went dark (the user,
2026-10-29), and saving it would have erased them. Harness `editor_open` case `conserva` loads and re-encodes every
level of `assets/levels` and checks no key is lost.
Ctrl+O "Abrir nivel" — FILTERS (0.5.108, the user: "que solo salgan de una isla u otra, de un modo u otro, y los
de jefe"): three buttons under the search field, combinable with it — **Isla**, **Modo** (the online modes the
level supports, from `LevelCatalog.info`), **Solo jefes** (levels with a boss). Click = next value, Shift + click =
previous; the first of the cycle is "all". `E.levelMeta` (cached per file and modification time), `E.filterOptions`,
`E.filterLevels`; harness `editor_open` cases `filtros`, `isla`, `recuerda`.
ISLAND = the island the level BELONGS TO, not its background (0.5.113, the user: "no filtra por la isla a la que
pertenecen, sino por el fondo que usan"): `Worlds.worldOf(id)` — its story world (levels, boss, bonus AND secret lairs:
`guarida_cangrejo_rey` → Coast, `gruta_lugubre` → Caves, `isla_del_groove` / `mashup_cangrejos` → Final), else the data
table `Worlds.MEMBERS` (non-story levels; [story-mode](../story/story-mode.md)). Only when it is in neither, it is
GUESSED from the background (`frozen_coast` → `costa_helada`, else `Isles.BY_BACKGROUND` → world) and the list says
"(por el fondo: <world>)"; no table entry and no background (or `false` in the table) = **Otros**, the last option.
Frozen Coast levels are story levels, so they are under La Costa Helada whatever background they use.
REMEMBERED (0.5.113, the user: "los ajustes de filtrado no se guardan… es incómodo colocar el filtro a cada rato"): the
three filters and the search text come back when the dialog is reopened and in the next editor session —
`E.openPrefs` / `E.saveOpenPrefs`, written on every change to `editor_prefs.json` in the LÖVE save dir (never the repo;
key `open`, other keys kept; values that are no longer options are dropped on load). **Quitar filtros** (bottom left,
greyed when nothing is set) clears the three and the text in one click, for next time too.
Ctrl+O "Abrir nivel" = scrollable list (wheel / arrows + Enter) with file + level
name; hides `_*` files and `editor_playtest.json`. Test arenas live in
`tools/levelgen/arenas/` (not listed). A SEARCH field on top (0.5.77, the user could not find the boss level) has the
focus as soon as the dialog opens: typing filters by file and level name (Spanish and English), ignoring accents and
capitals (`TextUtil.matches`); arrows + Enter open the highlighted match. Harness `editor_open` (`buscar`).
Saving (0.5.10, review): "Guardar como" with the name of an EXISTING level warns (and says when it is a story level,
`Worlds.LIST`) and only overwrites on the second press — it used to overwrite silently. Every editor writes through
`ToolShell.writeSafe` (temp file + rename, write result checked: a full disk no longer leaves a truncated JSON while
saying "Guardado"). Closing the window with unsaved changes warns in edit AND playtest mode, and the "close again"
only counts for 5 s. Harness `editor_open` (`guardar`).

## Puzzle rooms (0.6.61)

Palette → Mecanismos → **Sala de puzle** (kind `room`, list `rooms`): drag to create it, a click = one screen (20×11). Blue
frame; the arrow is its ENTRY: with the room selected, drag it ("Entrada automática" puts it on the first firm cell from the
left). The corner resizes it. Moving, copying or growing the level takes the entry along; a copy gets its own number.
Boss zones and puzzle rooms are both AREAS: `Things.AREAS` in `EditorThings.lua` (size of a click, smallest size, colour,
texts); a new kind of area = one entry there + its `K.<kind>`, its list in the model and its inspector.
Warnings (`Model:validateRooms`): overlapping rooms, an entry where one cannot stand, a reset button or a Crusher outside
every room, a room without a button, a connection between two rooms, a boss or a flood inside, a trail Gummy outside every room
or in one without a burrow, a pair number ("Pareja", the Crusher's twins; 0.6.73) with one or more than two Crushers in its room. A twin needs no Activator, and neither does a Crusher in a room with magnets (0.6.74). A SOURCE (a type with `source`: the pressure plate, the burrow; 0.6.62) is connected, moved, copied
and deleted with its links like an Activator (`Model:sourceAt`, `validateSources`: one that moves nothing, two in one cell). What rooms are:
[puzzle-rooms](../gameplay/puzzle-rooms.md). Test: `editor_open ROOMS=1`.

## Background plane (0.5.87)

The level has a second plane of blocks and decorations behind everything ([art/background-plane](../art/background-plane.md)).
The editor edits ONE plane at a time, `E.plane` = `'front'` / `'bg'`:

- **Switch**: top bar "Delante | Fondo" (a single "Fondo" toggle when the window is narrower than 1180 px) and the key
  **P**. `Editor.setPlane` clears the selection; in Fondo only blocks and decorations can be put, selected or erased —
  the rest is greyed in the palette and says why. **Entities, water, spikes, mini blocks, vents and boss zones are not
  available on the plane** (they always belong to the front); clicking an entity in the
  Avisos tab or in a boss zone goes back to Delante. Conectar is refused there (no ON/OFF blocks).
- **Blocks**: every tile tool (pencil, rectangle, line, fill, eyedropper, eraser, right click) reads and writes
  `Model.bgTiles` through `Model:getBg` / `setBg` (fill passes the plane's grid to `Model:flood`). Blocks that
  `BackPlane.allows` refuses are greyed in the palette, cannot be picked, and painting one only warns (once per
  stroke). The plane has no water or spike bits.
- **Decorations**: placing one in Fondo sets `plane = 'bg'`; select / erase / "already one here" only see the
  decorations of the current plane (`Model:decoAt(c, r, sub, plane)`). Placing a type that always goes to the plane
  (a big tree) from Delante switches to Fondo and says so. The decoration inspector has **Plano: Delante / Fondo**
  (types with `plane = 'bg'` show "siempre en el fondo" instead).
- **Drawing**: the plane is drawn once, clipped to the level like the sky (`renderBackPlane`, then
  `Level:render(…, true)`). In Delante everything looks as in the game; in Fondo the front (blocks, liquids, vents,
  entities, decorations) is drawn into a canvas of the view and composited at 30 % opacity, with a "PLANO DE FONDO"
  badge in the corner; overlays (grid, zones, links, routes, selection) stay opaque. The status bar and the hovered
  cell show the plane's block.
- **Model**: `bgTiles` always exists in the editor (zeros); `toData` / `encode` write it only when it has a block,
  right after `tiles`, one row per line. It is in undo snapshots and `resize` keeps it the level's size. Play-test
  (F5) saves through `encode`, so the plane is in the game.


## History

- 2026-12-24 (0.6.59): the seven layers replaced by general tools, one palette and one selection, after the user's list
  of 11 complaints ([level-editor-rework](../design/level-editor-rework.md)). Bugs found on the way: undo did not bring
  back the look of fake walls nor `revealBlocks`; a click that changed nothing lost the redo history; resizing forgot
  the looks; clicks went through open dialogs; the hint of «A oscuras» was under «Eco».
- 2026-12-16 (0.5.267): BUG fixed — placing one spike put two, changed every spike in the level and made blocks painted
  afterwards come out wrong. Cause: `TileCodec.decode` returns a SHARED, read-only spike table per cell value (a cache
  added that day to speed up the physics), and `Model:setSpike` wrote into it. Rule: never modify what `decode`
  returns; copy it. Test: `run.sh mechanics` case `editor_pinchos`. Not Mac-specific.
