# The Ice-Breaker (`icebreaker`)

The Tundra's boss, the fifth of the Flappy campaign (zone 5): a real icebreaker that sails on the frozen sea, with a SEARCHLIGHT and a cannon on its
mast and the Evil Monster at the helm. Names: «ROMPEHIELOS» in Spanish, «ICE-BREAKER» in English (`boss.icebreaker`). Flappy levels only
(`flappyOnly`, category `Flappy`). Design: [flappy-zone-5-tundra](../design/flappy-zone-5-tundra.md).

**In one line:** the zone taught you to stay out of the light; make IT look at itself: hide behind a crystal and its light comes back.

Try it: Free Play → FLAPPY tab → `tundra_rompehielos`, or `love . --editor tools/levelgen/arenas/IcebreakerArena.json`.

## Files

| File | What |
|---|---|
| `src/world/entities/types/bosses/icebreaker.lua` | the boss (tuning table `T` at the top: every number below); extends [EvilMachine](system.md#the-evil-monsters-machines) |
| `src/world/entities/types/mechanisms/lightcrystal.lua` | the hanging crystal: drinks the light (`feed`), flashes when full, stays dark until `relight`; stops ice shots |
| `src/world/entities/types/traps/snowlob.lua` | the mortar's snowball: the Pine-Chopper's `loglob` with another look (`look`, `MARK`) that freezes |
| `src/world/entities/types/traps/iceshot.lua`, `traps/glowbomb.lua` | the searchlight's shot and the Net-Copter's bomb, reused |
| `tools/art/bosses/make_icebreaker.py` | art (`--apply`; preview in `FlappyMonster_pruebas/rompehielos/`) |
| `tools/sounds/icebreaker.py` | its 5 sounds (`--apply` → `assets/sounds/bosses/icebreaker/`) |
| `tools/levelgen/arenas/IcebreakerArena.json` | test arena, by `make_icebreaker_arena.py`: 40x11, frozen sea, zone columns 17-36, two crystals |
| `assets/levels/tundra_rompehielos.json` | its stage, by `tools/levelgen/levels_flappy_tundra_boss.py` |

Art (×6, facing LEFT): `ship-Sheet` 60x52 ×2 (whole, phase 2), `lamp-Sheet`, `lamp_off`, `lamp_shut`, `lamp_burn` 25x25 ×7 (from −67.5° to +67.5°, − = up),
`parts` 16x16 ×4, `pilot_flee-Sheet` 36x26 ×2. Ship centre = the entity = (30, 26); lamp axis (24, 8), pilot (41, 6), waterline y 47. World (×4):
`icecrystal-Sheet` 24x32 ×3 (clear, full, dark), `icechain`, `snowlob-Sheet` 14x14 ×2.

## The fight

Hp 12 + 4 per extra player (`bossHp` scales it). Phase 2 at ≤ 50 %. States: `dormant → intro → ready → sail → stand → seek | mortar | ram_warn → ram → stand …`
(phase 2: `ram → ram_warn → ram`); a full crystal → `dazzled → recover → sail`; `→ dying_hold → fleeing → dead`. The light comes every other turn; ram and mortar take turns in between.

- **Stand** (1.7 / 1.1 s): in the sea, 200 px from one side. Before a light it lobs one GLOWING BOMB.
- **Light** (`seek`, 8 / 9.5 s): the beam follows the nearest player at 42 / 52° per second, from 72° up to 35° down. Lit for 0.6 s with nothing in between, it fires
  an ice shot at you every 1.3 / 1.1 s (−1).
- **The opening** (`dazzled`, 4.5 / 4 s): with a clear crystal BETWEEN you and the lamp (26 px of margin above and below it), the crystal drinks the light and there are
  no shots. It fills in 1 s (1.5 in phase 2), flashes back and leaves the machine blind, still and harmless. Only now can it be hurt: the burst deals its charge, a returned
  bomb 2, one hit per opening (0.9 s later it recovers). Otherwise it clangs. Without light a crystal empties slowly (0.35/s).
- **The light comes back, and you see it** (`reflection`, 0.9 s, 0.6.43): a beam from the crystal to his eyes. His face: `blind` (eyes ablaze) while it lasts, then `dizzy` (spirals) until he recovers. It is
  only drawing, worked out from the states and times that already travel; the opening counts from the first instant.
- **Two crystals:** the one that flashed is dark during the NEXT light, so you use the other; then it comes back. If a light runs out, both come back.
- **The mark** (`useMarks`, [system](system.md#what-opens-it-0639)): 150 px behind each clear crystal, on the lamp's line: blue = hide here, gold = this one is filling. Also in the intro.
- At 1 s of the opening it coughs a bomb at the player: with no charge left there is still a way.
- **Ram:** horn, 1.3 s with the dotted line at the top of its mast and the danger tinted under it, then it crosses at 390 px/s (−1). Above the line nothing touches you. In phase 2
  it comes back, announced again.
- **Mortar:** snowballs up out of the screen; each marks the sea for 0.8 s and falls. They FREEZE, they take no health. 3, one on the player; in phase 2, 5. Umbrella and burst stop them.
- **Shutter** (phase 2): the lamp opens for 1.7 s and closes for 0.6. Closed, it neither lights, shoots nor fills.
- **A `decoy`** left behind a crystal opens it alone: the light goes for the snowman. That is the use the power-up's design promised.
- **Contact:** hull, bridge and lamp −1 and a push; harmless while dazzled and recovering. Never stomped.
- **Intro** (5.8 s): it sails in, turns the light on, catches a crystal, the beam comes back and dazzles him: it coughs, shakes it off, and the Evil Monster shakes his fist. That is the lesson.
  **Defeat:** the lamp bursts and he FLEES rowing on an ice floe. No death sprite.

The arena needs `lightcrystal` entities inside the boss zone: without them it cannot be hurt.

## The stage

`tundra_rompehielos`, `bossPar` 100: 6 gaps every 8 columns with one spike, one frost jet and one searchlight, 3 charges, 1 food, 6 motes. Then the arena (one screen; short
pillars at its columns 7 and 14, each with a crystal on a chain) and the goal. Music: `flappy_tundra` "Que No Te Vean" on the way, `icebreaker_boss` "¡Avante Toda!" in the fight.

## SP / server / client

Shared simulation. Drawn from `state`, `deadTimer`, `x, y` and `netPackExtra` = { laughT, face, side, laneY, lamp angle, flee x, flee y }. The crystal sends its `fill`. Protocol 195.

## Tests

- `run.sh icebreaker_rules` (`CASE=name`): one case per rule above. `ocasion`: from three places, both sides and both crystals, someone who takes 0.6 s to react and flies at
  300 px/s always gets there, in the five difficulties, with 3.3 s or more of light left. Plus `etapa_jefe` (a simple pilot reaches the arena without dying; once beaten, the
  goal) and `pelea` (a pilot that only flaps beats it on the real arena; `TRACE=1`): 72 s, 6 lights, 6 openings, 1 hit taken. It says that it can be won, not that it is fun.
- `CASE=rayo`: beam from the crystal to his eyes on both sides, `blind` then `dizzy`, no empty eyes.
- `run.sh boss_intro LEVEL=tools/levelgen/arenas/IcebreakerArena.json SECS=40`.
- `run.sh boss_frames LEVEL=tools/levelgen/arenas/IcebreakerArena.json FX=1 ZONE=1 HOVER=1 STATES=intro,stand,seek,dazzled,recover,ram_warn,ram,mortar` (the player hides behind a
  crystal and bursts it; `NOBOMB=1`, no bursts); `RAGE=1` phase 2.

## Decisions

- The user's corrections to the earlier bosses were applied from the start: easy to open, it shows what to do, no exact timing, and it turns once per crossing.
- Nothing but the crystals opens it: the zone's idea cannot be skipped.
- Its cannon is under the lamp, not at the bow (the design's first idea): what sees you and what shoots you are the same thing.
- The snowballs freeze instead of hurting: the block falling into the sea is the zone's own danger.

## History

- 0.6.41: first version, built without stops at the user's request (2026-12-23: "procede con la tundra enteramente tu solo al final lo revisare todo en conjunto"). The user's verdict (2026-12-23): "Me gusta el boss, pero no entiendo muy bien qué se supone que son
  esos 2 trozos de hielo y por qué iluminarlos haría vulnerable al evil monster". The idea: crystals that store his own light and flash it back in his eyes. Explained in the chat; making the fight show it
  better was offered.
- 0.6.43: the user: "Sí, agrega el rayo al boss", and "no tiene ojos dizzy y muchas veces queda con la cara en blanco": the returning beam and the eyes above. Bulging eyes, bigger than the head, were tried and rejected ("no me termina
  de convencer que se vean tan saltones"): they stay inside the face.
- 2026-12-23, the user, after 0.6.43: "Todo ok".
