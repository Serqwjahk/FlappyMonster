# The Sand-Blaster (`sandblaster`)

The Desert's boss, the third of the Flappy campaign (zone 3, still in `Zones.PENDING`): a junk hovercraft with a huge FAN in front, a HOPPER full
of sand on top and a patched canvas skirt, driven by the Evil Monster. Names: «SOPLADUNAS» in Spanish, «SAND-BLASTER» in English
(`boss.sandblaster`). Flappy levels only (`flappyOnly`, category `Flappy`): the player flies
([player § Flight](../gameplay/player.md#flight-flappy-levels)). Binding design: [flappy-plan-7-sand-blaster](../design/flappy-plan-7-sand-blaster.md).

**In one line:** it blows a storm to hide, and when the sand settles there are several of it: find the real one while its fan cools.

Try it: Free Play → FLAPPY tab → `desierto_sopladunas`, or `love . --editor tools/levelgen/arenas/SandblasterArena.json`.

## Files

| File | What |
|---|---|
| `src/world/entities/types/bosses/sandblaster.lua` | the boss (tuning table `T` at the top: every number below) |
| `src/world/entities/base/EvilMachine.lua` | what the Evil Monster's three machines share (see [system](system.md#the-evil-monsters-machines)) |
| `src/world/entities/types/traps/sandshot.lua` | its sand ball (`sandshot`, a reserve minion; extends `swampspit`) |
| `src/world/entities/types/traps/glowbomb.lua` | the Net-Copter's bomb, reused; `fake = true` is a false one: it trembles, cannot be returned and dissolves harmlessly |
| `src/fx/Shimmer.lua` | the tell of everything false (it trembles in rows), shared with `traps/mirage.lua` |
| `src/world/entities/types/mechanisms/sandstorm.lua` | `Storm.look(x0, y0, x1, y1)`: only the look of a storm (veil, gusts, arrows), which the boss drives |
| `tools/art/bosses/make_sandblaster.py` | art (`--apply` → `assets/images/bosses/sandblaster/`, all ×6; preview in `FlappyMonster_pruebas/sopladunas/`) |
| `tools/sounds/sandblaster.py` | its 5 sounds (`--apply` → `assets/sounds/bosses/sandblaster/`) |
| `tools/levelgen/arenas/SandblasterArena.json` | test arena, by `make_sandblaster_arena.py`: 40x11, quicksand, zone columns 17-36 |
| `assets/levels/desierto_sopladunas.json` | its stage, by `tools/levelgen/levels_flappy_desierto_boss.py` |

Art (all ×6, facing LEFT; frame size, frames): `machine-Sheet` 50x40 ×2 (whole; phase 2, the hopper cracked), `fan-Sheet` 22x30 ×5 (4 turning,
5 red-hot), `copy-Sheet` 50x40 ×3 (false copy, false copy in phase 2, outline seen with the glasses), `ball-Sheet` 10x10 ×3, `parts` 16x16 ×4,
`pilot_flee-Sheet` 36x30 ×2. The pilot, his laugh and the sparks are the Net-Copter's. Machine centre = the entity = (25, 20); fan at (0, 5), pilot at (36, 4).

## The fight

Hp 12 + 4 per extra player (`bossHp` scales it). Phase 2 at ≤ 50 % (`hopperCrack`). States: `dormant → intro → ready → hover → blow_warn → blow →
hide → cool → hover …` (phase 2: `hover → pour → hover`); `→ dying_hold → fleeing → dead`.

- **Posts:** four (1 left low, 2 left high, 3 right low, 4 right high), in the centre of the left and right thirds. It always looks at the middle
  and sways. When it reappears, it and its copies avoid the posts within 3 tiles of a player.
- **Hover** (3.6 / 2 s): it lobs one GLOWING BOMB. Hitting it now only clangs.
- **Blow:** `blow_warn` 1.2 s (arrows, first sand), then `blow` 3 / 3.6 s: wind over the WHOLE arena, 220 px/s away from the fan (flying is 330; the anchor
  halves it), and a SAND BALL every 0.8 / 0.6 s (−1; the burst breaks it, a column stops it). The veil covers the view. In phase 2 the wind stops
  at 1.3 s, warns again, and from 2 s it PULLS (no balls while pulling).
- **Hide** (0.6 s) and **cool** (4.5 / 4 s once fully visible, fan red-hot): THE OPENING. It reappears at another post with 1 copy (2 in phase 2);
  the first storm leaves none. Only the real one, and only now, can be hurt: the burst deals its charge, a returned bomb 2, one hit per opening
  (after it, 0.9 s and it moves on).
- **False copies:** they tremble and have no shaded side. Touching one, or bursting it, dissolves it: no health lost, but the charge is spent (the burst goes on).
  At 1.1 s of cooling every machine lobs a bomb, and only the real one's is real: without charge there is still a way to hurt it, and one more clue.
- **Curtain** (`pour`, phase 2, once between storms): it crosses along the top pouring sand: it pushes DOWN, no damage. Each height shows what was
  dropped as long ago as the sand takes to fall, so the curtain slants, falls in and drains away.
- **Contact:** fan and cabin −1 and a push (the real one only, not while fading). Never stomped.
- **Intro** (4.2 s): a storm crosses the empty arena; when it settles the machine is there and the Evil Monster laughs. **Defeat:** explosions, the copies crumble, and he
  FLEES hanging from the fan as a propeller. No death sprite.

Glasses (`sight`): the copies become a dotted outline, a false bomb fades and the veil clears. Drawing only.
The `bossdrops` director gives charges and food as in every Flappy boss fight.

## The stage

`desierto_sopladunas`, `Zones.PENDING.boss`, `bossPar` 100: 7 gaps of 4 every 8 columns, with one of each thing the fight uses: a curtain, a plugged gap (with a
charge inside) and a tailwind; 3 charges, 1 food, 6 motes. Then the arena (one screen, one short hanging column) and the goal. Music: `netcopter_boss`
until `sandblaster_boss` exists.

## SP / server / client

Shared simulation. The wind is `pullAt` ([Pull](swampsucker.md#generic-pieces-it-added-golden-rule-2)), the curtain `pushAt`. The copies are part of the boss's
STATE, not entities, so nothing can target or count them by mistake. Drawn from `state`, `deadTimer`, `x, y` and `netPackExtra` = { laughT, post, facing, swayT,
pour from, pour to, flee x, flee y, number of copies, then post and fade of each }. The veil is computed by each client while drawing. Protocol 191.

## Tests

- `run.sh sandblaster_rules` (`CASE=name`): one case per rule above, plus `etapa_jefe` (a simple pilot reaches the arena on the real stage without dying; once
  beaten, it reaches the goal).
- `run.sh boss_intro LEVEL=assets/levels/desierto_sopladunas.json SECS=40`.
- `run.sh boss_frames LEVEL=assets/levels/desierto_sopladunas.json FX=1 ZONE=1 HOVER=1 STATES=intro,hover,blow_warn,blow,hide,cool` (bursts it in each opening); phase 2:
  `RAGE=1 NOBOMB=1 FROM=32 STATES=blow,hide,cool,pour`; `SIGHT=1` with the glasses; `STATES=dying_hold,fleeing`.

## Decisions

- Damage only in the opening and only to the real one: nothing bypasses the zone's lesson. Everything false is harmless.
- The wind is not stopped by the column (the balls are): the short one covers too little for a shelter to be read in the storm.
- Posts keep 3 tiles from a player, not the design's 4: in an arena 11 tiles high, 4 left too few posts free for two copies.

## History

- 0.6.28: first version. The captures showed what no rule did: the veil was never drawn (its bounds were passed in the wrong order; now checked by `suave`), and the
  first copies were so pale that they gave themselves away in a still image (toned down). The user played it (2026-12-23): "Todo ok".
- 0.6.30: the arrow of [can it be hurt now](system.md#can-it-be-hurt-now-what-the-player-is-shown-0630), also on the copies; the curtain pushes harder (it shares `Fall.PUSH`). Its own wind is unchanged.
- 0.6.30, a bug the user found: past the middle of the curtain crossing he flipped left/right every step (the "already turned?" test was always true). He now turns once; `cortina` counts the turns.
