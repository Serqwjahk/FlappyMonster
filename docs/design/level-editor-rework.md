# Level editor rework

**Status: BUILT in 0.6.59 (2026-12-24); waiting for the user to try it.** How it works today: [editor](../levels/editor.md).

Audience (the user): "Solo para nosotros, como herramienta de desarrollo". So: Spanish only, mouse and keyboard, saves
in the repo, the level file format does not change.

## What the user asked, and what was done

| # | Complaint | Answer |
|---|---|---|
| 1 | Almost everything is an entity, yet vents, boss zones and the start are "special" | One palette by purpose; one registry of kinds (`EditorThings`). The JSON keeps its lists: only the editor unifies them |
| 2 | Mini blocks are a separate section | **M** on any plain block; the 12 plain blocks without a mini got one |
| 3 | Select / erase only work inside a section; nothing moves blocks | One selection and one eraser for everything; mixed selections move, copy and paste |
| 4 | Spikes in their own area | With the dangers in the palette; **X** turns them |
| 5 | Water apart, and water in the blocks: what is the difference? | None for the game (tile 9 = the waterlogged bit). One water brush |
| 6 | The generic entity settings on things that cannot use them | `EntityTypes.editorSchema` |
| 7 | Menu music | The `menus` track, quiet, with a button; in 0.6.60 its own calm track, `editor` (the user: "una música tranquila, simple y de acompañamiento"). Not judged by the user yet |
| 8 | Comfort | Hotbar, minimap, hint line, global search, double click, arrows, WASD, Home, resize from any side |
| 9 | Signs only accept a key | Write, edit or search the text in the editor; the key is made alone |
| 10 | Nobody remembers how fake blocks work | **T** on any block; pink stripes; every fake explains itself on hover and in its panel |
| 11 | Find and fix the rest | See the History of [editor](../levels/editor.md) |

## Decisions

- **Approaches:** (a) keep the layers and add a "move" tool, (b) general tools over a registry of kinds, (c) turn
  everything into entities in the file. (b): (a) leaves the complaint in place; (c) would rewrite every level, the
  server and the solver for no gain in the editor.
- **A cell is three things for the editor** (block, water, spikes) although the file stores one number: moving a sunk
  platform leaves the water where it was.
- **The eraser locks on the first kind** of each stroke: a general eraser without it would remove the enemies standing
  on the blocks.
- **No mini** for platforms, liquids or blocks that do something: their rules work on whole cells.

## Not done

- `scenes` and `event` (Mega Mashup) are still edited by hand in the JSON.
- The JSON still has separate lists (vents, zones, minis…).
