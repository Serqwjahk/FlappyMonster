# The Monster (the fight in reverse, inside the Mirror's mind) — `mirror_hero`

**What it is.** The original Mirror fight ([mirror](mirror.md)) seen from the other side. The design is in
[mente-del-espejo-jefe](../design/mente-del-espejo-jefe.md), «You are the Mirror». It is the user's idea
(2026-12-17): "to the Mirror, it is doing the right thing and YOU are the villain".
- **You are the Mirror:** you are drawn with inverted colours and you have its attacks.
- **The opponent is the monster:** in its own colours, copying you with a delay.
- **Where it is:** it comes right after the Mirror's mind level (`nextLevel`). The mirror ends broken. Free Play,
  single player only.

**Files:**
- **The opponent:** `src/world/entities/types/bosses/mirror_hero.lua`. It is the Mirror's class (`Entity.extend(Mirror)`)
  with the roles as data:
  - `plainColors`: no invert shader;
  - `mirrorFoe`: the target of the player's attacks;
  - not `stunnable`; `arenaAttacks` off;
  - its own `evadeChance`, `interact`, `pound`, `punish`, `toPlatforms` and `onDefeat`.
- **The player's attacks:** `src/player/PlayerMirror.lua`, a part of `PlayerAdventure`, switched on by the level key
  `mirrorPlayer` (editor: "Ataques del Espejo (jugador)").
- **The HUD:** `BossHud.drawMirror`, the hint and the charge meter.
- **The level:** `assets/levels/mente_espejo_jefe.json`, from `tools/levelgen/mente_espejo_jefe.py`. It refuses to
  overwrite without `--force`.
- **Sounds:** the Mirror's.
- **Music:** `mente_espejo_jefe` during the fight (`musicOverride`). The level has none.

**Harnesses:** `mirrorhero_rules`; `hud_layout`, cases `espejo_intro`, `espejo_sigue` and `espejo_pelea`
(captures `hud_espejo_pelea.png` and `_2`).

## The player (the Mirror)

- **Body:** the Mirror's (12 % faster, 8 % higher jumps, inverted colours). Walking, jumping and ground-pounding work
  as always.
- **SPECIAL** (X / K, R on a pad) → you shatter. While shattered, and in the mirror, you are invulnerable
  (`PlayerAdventure:mirrorSafe`).
  - After 0.3 s you appear in the floating mirror, 4.5 tiles above the opponent.
  - ← → move the mirror (420 px/s); the floor mark shows where you will land.
  - After 0.25 s, SPECIAL or ↓ dives. On its own, it dives at 1.2 s.
- **↑ held + SPECIAL** → you appear crouched on the arena platform nearest the opponent (at least 1.5 tiles from it).
  - ← → move the mark (up to 4 tiles from it).
  - JUMP or SPECIAL leaps: the Mirror's leap, landing on the mark, with the ground pound at the apex. On its own, it
    leaps at 1 s.
- **The dive is your ground pound.**
  - **Hit:** on the opponent it is a hit (1). You bounce and laugh with the Mirror's laugh.
  - **Miss:** you are dazed for 0.8 s (`DAZE_T`) and the opponent punishes.
  - **Platforms:** they stop the dive, as in the original. The opponent's starting spot is under one.
- **Recharge:** 2 s between attacks. In the opponent's phase 2 / 3 you chain 2 / 3 attacks before the recharge
  (`phase().chain` of the Mirror). The HUD shows one glass cell per attack left, filling while it recharges.

## The opponent (the monster)

- **The copy:** it copies the player's inputs 1.5 s late (×0.85 / ×0.7 by phase). Every 2-5 s it flips them. It
  takes random steps when you stand still.
- **Evading:** it jumps away from right below you 20 / 40 / 60 % of the time by phase.
- **Its copy can hurt you:** landing on your head takes 1; its copied ground pound takes 2.
- **It is hurt only by a ground pound (1).** A stomp bounces off without damage.
- **Punish:** after your miss it breaks the copy and does the Mirror's 'perch' (0.4 s tell), 'leap' and 'dive' on you.
  It does this from where it stands.
- **The broken glass:** in the last phase (life ≤ 1/3: `bossglass` with `first` / `every` 999, `phase2` 0.34) it rises.
  The opponent leaps to a platform (`leapToPlatform`, the Mirror's escape without the damage) and attacks from there.
  Touching the glass hurts it (1) and throws it up, as for the Mirror.
- **Life:** 6 (+3 per extra player).
- **Its look:** the player's sprites in their own colours, with a light outline always (`Silhouette`). The pale filter
  of the mind took away the contrast the adaptive edge measures, and the almost-black monster disappeared.
- **Death:** the Mirror's (falls, then the player's death). On defeat `level.mmUncovered` removes every black box
  over the faces: the mirror is broken.

## The arena

The original arena (the Mirror's zone in `ruta_del_espejo`, cols 89-112: its walls, raised floor and platforms)
flipped left to right. The level is 35 × 15 and the zone is cols 9-26, rows 4-13. You enter from the RIGHT, and the
goal is behind the left wall. The opponent starts where the Mirror did, mirrored.

## History

- **0.5.278-0.5.280: "The Reflection" (`mirror_mind`, retired 0.5.281).** It was a copy of the player upside down,
  under a glass floor, hurt by its own spikes, which you steered it onto. The user found it "odd, not very fun, not
  very hard, not intuitive". Its type, harness (`mirrormind_rules`) and translation were removed. Its art
  (`glass_crack`, `glass_mark`) is still produced by `tools/art/fx/make_mirror_mind.py`.
- **Fixed in the base while building it:**
  - `Entity:alwaysAwake` (`boss` is a table);
  - `sp_boss` places the player with `Level:findGround`;
  - an entity placed overlapping a block starts buried (`Sim.buryPlaced`).
- **The first rework options** (R1-R3) were rejected: they were not built on the original fight. «You are the Mirror»
  is the original inverted (design page).
