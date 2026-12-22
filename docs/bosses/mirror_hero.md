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
  overwrite without `--force`; then `tools/levelgen/monstruo_phase2_arena.py` adds phase 2's glass arena.
- **Sounds:** the Mirror's.
- **Music:** `mente_espejo_jefe` "El Monstruo" during the fight (`musicOverride`): since 0.5.286 the monster's
  theme as a boss, composed from la llamada (`tools/music/monstruo_boss.py`; 0.5.283-0.5.285 the epic version,
  `tema_him_epico.py`). The level has none.

**Harnesses:** `mirrorhero_rules`; `hud_layout`, cases `espejo_intro`, `espejo_sigue`, `espejo_sin_intro` and
`espejo_pelea` (captures `hud_espejo_pelea.png` and `_2`).

## Winning: the Mirror lets go (2026-12-18)

The user's decision ([story-integration-review-2026-12](../design/story-integration-review-2026-12.md) D2): when the
Monster falls, the Mirror LETS GO and stays inside a WHOLE mirror, only a reflection, so there is no contradiction
with the story's ending. `Hero:onDefeat` sets `level.mmUncovered` (the faces uncover) and `level.mmLetGo`: in
`MirrorMind.LETGO_T` (4 s) the static, the wave, the aberration and the screen events fade out and the COLOUR comes
back (`MirrorMind.apply`). Before: glass shards flew and the screen shook (the earlier decision, "the mirror ends
broken"). Test: `mirrorhero_rules muerte`. The calming has not been watched yet.

## Phase 2 (2026-12-22, milestone 4)

The Mirror's phase 2 ([mirror](mirror.md) § Phase 2; design [mirror-phase-2](../design/mirror-phase-2.md)), the same
code (`mirror_phase2.lua`: the Monster is the Mirror's class), switched on by the same props (`Mirror.P2_PROPS`:
`zone2` 2, `hp2` 12, `hp2PerPlayer` 2) and the same reward rain (`Mirror.p2Rain`). What is the Monster's own:
- **The fake victory is half of its real one:** its usual fall; when it is gone the mind STARTS to calm
  (`level.mmLetGo`, in silence: `Hero:holdMusic` → `BossZones.SILENCE`), the faces stay covered; when every reward
  is picked up it bursts back out of the floor and the calm is cut at once (`Hero:updatePhase2`).
- **The shield stops your dive:** in phase 2 `Hero:pound` reaches it only through a gap (`shieldCovers`); against
  the shield, or bounced off an orbiting shard, the dive is DEFLECTED (`pa.mmDeflect`): you bounce, it is not a miss
  — no daze and no punish (`PlayerMirror`). Its volleys, the hall of mirrors (copies of the monster, slightly see-
  through) and the rest are the Mirror's.
- **Music:** zone 2 plays `mente_espejo_jefe_2` «Esquirlas» (`Hero:musicOverride` steps aside in phase 2), an epic
  «El Monstruo» led by the Mirror's motif (the user chose the proposal, 2026-12-22). Its intro starts when it rises;
  zone 2's "¡JEFE!" waits for `Hero:p2Intro()` = 315000 / 44100 s (its .ogg's samples; the Mirror's is `P2.INTRO`),
  so the loop starts with the banner (harness `sincro2` reads the real .ogg).
- **The arena:** `tools/levelgen/monstruo_phase2_arena.py` (run once, after `mente_espejo_jefe.py`; regenerating the
  level with `--force` loses it): 13 rows below, zone 2 = cols 9-26, rows 16-26, glass floor 26-28, drop-through
  glass platforms on row 23 (cols 12-15, 20-23), a glass wall on the background plane. Dressed in the MIND's style
  (the user, 2026-12-22, instead of the Mirror's fire and lava): static tears in front along the floor and behind,
  away from the hall's mirrors. The EXIT (the user, 2026-12-22: in Free Play they were stuck down there after
  winning — the story ends the level with its defeat, Free Play at the finish flag, left of zone 1, cols 2-3, rows
  10-13; `monstruo_phase2_arena.py --salida`, run once): a corridor left of zone 2 (rows 24-25, cols 6-8) shut by a
  zone-2 boss wall during the fight, then a shaft (cols 2-5, rows 15-25) with drop-through ledges every 2 rows,
  alternating sides, and a drop-through lid on row 14 right under the flag (harness `salida2` climbs it with the
  normal body and touches the flag).
- **Real defeat** in phase 2: it lets go, as always. **Retry** from phase 2 starts in the glass arena.
- Harness `mirrorhero_rules` (`arena2`, `falsa2`, `escudo2`, `hueco2`, `muerte2`, `reintento2`, `salida2`, `sincro2`). Not watched
  or listened to: the calm that stops, the arena, the hall with copies of the monster, the music.

## The intro and the look (0.5.282)

- **No intro** (since 0.5.295; the user, 2026-12-18: "remove the cinematic intro from the fight"): no Mirror's-mind
  intro, no title card (it shows the normal monster crossing), only the start countdown. `MirrorIntro.new` returns nil
  in a level with a `mirrorFoe`. History: 0.5.282-0.5.294 it had a rehearsal, where the Mirror, alone, practised being the
  monster (it looked around, walked, jumped, ground-pounded, laughed; `MirrorIntro.PRACTICE`); removed.
- **No recorded ghost**: in any `mirror` level (this and the mind level) the Free Play race ghost is neither recorded
  nor drawn (the user: "it does not look right").
- **The look:** you are the Mirror from the first frame (`mirrorSkin`, set when the state creates the player). Before
  this the normal monster turned into the Mirror out of nowhere when play started. You stay inverted when you die too.
- **The controls bar:** always at the bottom while fighting, with the button icons (`RichText`: the glyphs of
  `assets/images/ui/glyphs/`). It shows what you can do now: shatter / from a platform; in the mirror, move and dive;
  perched, aim and leap. The charge meter sits above it.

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
  - **Hit:** on the opponent it is a hit (2). You bounce and laugh with the Mirror's laugh.
  - **Miss:** you are dazed for 0.8 s (`DAZE_T`) and the opponent punishes.
  - **Platforms:** they stop the dive, as in the original. The opponent's starting spot is under one.
- **Recharge:** 2 s between attacks. In the opponent's phase 2 / 3 you chain 2 / 3 attacks before the recharge
  (`phase().chain` of the Mirror). The HUD shows one glass cell per attack left, filling while it recharges.

## The opponent (the monster)

- **The copy:** it copies the player's inputs 1.5 s late (×0.85 / ×0.7 by phase). Every 2-5 s it flips them. It
  takes random steps when you stand still.
- **Evading:** it jumps away from right below you 20 / 40 / 60 % of the time by phase.
- **Hunting from the platforms** (the Mirror's `platformHunt`, on here; 0.5.282, the user: "more aggressive, and stand
  on the platforms more": copying, it was almost always on the ground).
  - Every `huntEvery` 2 s of copying (×0.8 / ×0.6 by phase) it stops copying and leaps to a platform.
  - It waits there 1 s facing you, then leaps on you with the ground pound.
  - It repeats this 1 / 2 / 3 times by phase, going back to a platform each time.
  - Measured with the player standing still: 38 % of the time on platforms, 3 leaps in 12 s.
- **Its copy can hurt you:** landing on your head takes 1; its copied ground pound takes 2.
- **Damage, as in the original fight** (0.5.287, the user): a stomp takes 1, a ground pound 2 (your dive is one), with
  no KO. Until then only the ground pound hurt it (1) and a stomp bounced off.
- **Punish:** after your miss it breaks the copy and does the Mirror's 'perch' (0.4 s tell), 'leap' and 'dive' on you.
  It does this from where it stands.
- **The broken glass:** first at 8 s of fight, then every 16 s, and when each phase starts (`phase1` 0.67, `phase2`
  0.34). Until 0.5.281 it came only in the last phase, when it was almost dead (the user).
  The opponent leaps to a platform (`leapToPlatform`, the Mirror's escape without the damage) and attacks from there.
  Touching the glass hurts it (1) and throws it up, as for the Mirror.
- **Life:** 18 (+2 per extra player), the original Mirror's in `ruta_del_espejo` (0.5.287, the user: "it has
  almost no life"), scaled by the difficulty (`bossHp`): easy 14, normal 16, original 18, extreme 21. It was 6, then 8.
- **Its look:** the player's sprites in their own colours, with a light outline always (`Silhouette`). The pale filter
  of the mind took away the contrast the adaptive edge measures, and the almost-black monster disappeared.
- **Death:** the Mirror's (falls, then the player's death). On defeat `level.mmUncovered` removes every black box
  over the faces: the mirror is broken.

## The arena

The original arena (the Mirror's zone in `ruta_del_espejo`, cols 89-112: its walls, raised floor and platforms)
flipped left to right. The level is 35 × 15 and the zone is cols 9-26, rows 4-13. You enter from the RIGHT, and the
goal is behind the left wall. The opponent starts where the Mirror did, mirrored.

## History

- **2026-12-19: 0.5.301's changes to the Monster were REVERTED in 0.5.307** (3 s invulnerability, not hittable while perched, never perching where it landed, hunting every 1.5 s, the two-leap punish, the difficulty profile): the user found the fight unfair and pointless with them. What stays: your ↑+SPECIAL leap passes through platforms like the Mirror's (`passAbove`, harness `atraviesa`).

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
