# Phase 2 of the Mirror (and of El Monstruo) — design (2026-12-22)

**Status:** proposal, waiting for the user's approval. Then built and tried in the game; the user decides the details
(arena, restart, numbers) by playing it and asks for changes.

## Intent

The user (2026-12-22): "every good final boss of every good game has to have a phase 2". After "killing" the Mirror
for the first time you get a second of victory (the game even feeds you and gives extra lives "so you don't die"),
and out of nowhere — OH NO — the death and the victory were fake: the boss comes back, in a new place, with new
mechanics and new gameplay. **Whatever the Mirror gets, the fight with El Monstruo (`mirror_hero`) gets too.**

Success: the fake victory really fools the player for a moment, the twist lands, and phase 2 plays like a different
fight built on the same boss, not a harder copy of phase 1.

## The user's decisions

| Decision | The user's words / choice |
|---|---|
| The twist | A: "it takes your shards" — it snatches its own shard and the ones you carry |
| Size | It does NOT grow ("it is the physical manifestation of the mirror's power"); it CHANGES LOOK, like the Gloomy / Icy Mega Crabby under half health |
| The shards | They ORBIT it — "a very good idea" |
| Hurting it | The shards are attack AND defence. It fires them; they stay STUCK where they hit. Fired shards leave GAPS in the shield: you hit it through a gap. Once hit it RECALLS them (they fly back into orbit, harmless on the way) and the cycle repeats. Like the Sonic boss with the bubble shield. (Taking shards back with a ground pound: rejected) |
| Extra attack | B: the hall of mirrors (reflections, only one real) is one of its phase-2 attacks |
| Arena | The glass arena below, the floor breaks and you fall into it — "I like it" |
| Losing every life in phase 2 | The retry starts FROM PHASE 2 |
| Music | Like the current Mirror theme but much more epic and energetic, and above all the HERO part (the old "level" part, `T_F` in `tools/music/mirror_boss.py`) as the main motif |
| Final say | "To decide it well I would have to see it in the game (and change it if needed)" |

### After trying milestone 1 (the user, 2026-12-22)

| Verdict | Done |
|---|---|
| "Cambiar las plataformas de cristal por plataformas traspasables de cristal: el monstrito casi nunca llega" | New tile `glass_platform` (83); harness `plataformas` |
| "En su formato escudo los shards solo te hacen rebotar" (the arena is small: dodging was nearly impossible) | Orbiting / aiming shards only bounce; flying ones still hurt |
| Music: like the phase-1 theme but more epic, the HERO part even more epic, and played twice instead of once | `mirror_boss_2` recomposed (fresh agent) |
| "Al morir el boss se queda ahí en lugar de caer como antes": keep its normal death animation and sequence, then out of nowhere it comes back out of the floor; the rest as it is | `fake_down` / `fake_fall` = its usual death, `fake_gone`, `rise` (its intro jump) |
| The phase-2 track's intro starts when it comes out again, timed so the loop starts exactly with the "¡JEFE!" banner | `P2.INTRO` = the intro file's length; zone 2 waits for it (`holdsStart`); harness `sincro` |

### Round 2 (the user, 2026-12-22)

| Verdict | Done |
|---|---|
| 1, 4: zone 1's platforms do not disappear: you can stay up there, and respawn there | The break empties ALL of zone 1 (floor and platforms); harness `sin_plataformas` |
| 2: it should come back only after the player picks up ALL its rewards | `fake_gone` waits for `level.helpRainItems`; harness `recompensas` |
| 3: remove the shard over where it died | Removed |
| 5, 6: it sometimes attacks from way up (zone 1, out of sight); its shards stick at the basalt / glass line | Its platforms and glass are recomputed for zone 2 (`plataformas2`); a shard from outside sticks only after entering (`disparo_fuera`) |
| 7: "nunca vi el ataque de B" | The hall of mirrors (`docs/bosses/mirror.md`): 3 reflections with their own delays; only the real one's shards give light |
| 8: shards nearly impossible to dodge (too fast, no warning) | 0.9 s still, with a blinking warning line, then 560 px/s (was 900); harness `aviso` |
| After trying the hall: no shields on anyone during it ("marea muchísimo"), and the real one must not attack (the only one attacking gives it away) | Shields hidden and inert during the hall; no volleys / arena attacks; harness `sin_escudo`, `sin_ataques`. Without shields the tell is that the reflections are slightly see-through (`tenues`) |
| 9: lava behind and in front, fire in the foreground, heat haze | `fore_fire` in front along the floor, 4 lava falls behind (`--fuego`) |

## Goals · non-goals · anti-goals

- **Goals:** the fake victory + twist; a phase 2 with its own arena, look, music and core mechanic (the shard shield);
  the same for El Monstruo; single player AND online for the Mirror (El Monstruo is single player only, as today);
  retry from phase 2.
- **Non-goals:** changing phase 1; changing the ending, the credits fight (`CreditsFight`) or the chase level.
- **Anti-goals:** the Mirror growing giant; taking shards back with a ground pound; a phase 2 that is phase 1 with
  bigger numbers; anything gained in the fake victory being saved before the level ends (rule 7); the real story
  shards changing (the 7 it "takes" are only a show).

## Approaches considered

1. **Same level, a second arena right below, the floor breaks and you fall (CHOSEN, my call; the user liked the
   arena).** Seamless, no loading, the fall itself is the transition. Costs: both levels grow downward (rows added
   under the current ones, nothing else touched), a second boss zone, the camera hand-off (`cameraZone` already keeps
   the camera for players who fell through a broken floor).
2. Second arena elsewhere in the same level, teleport with a white flash. No level growth, but the "floor breaks" beat
   is lost and a teleport reads as a cut.
3. A separate level (`nextLevel`). A loading screen in the middle of the twist kills the surprise, and online would
   need a level change mid-fight. Rejected.

For the boss itself: **the same `mirror` entity goes on into phase 2** (my call) — one entity, one HP bar swap, the
copy body and the net code stay; `mirror_hero` extends `Mirror`, so it inherits it. The phase-2 code goes in a new
part file of `mirror.lua` (the parts pattern of `docs/architecture/project-structure.md`; `mirror.lua` is 1166 lines).
A new entity spawned at the twist was considered and dropped: two entities to keep in step and a second net type.

## The sequence (the Mirror)

1. **Phase 1 as today.** When its HP reaches 0 it does NOT die: state `fake_down` — its usual defeat (blasts,
   `dying_fall` onto the floor, dead eyes), the bar empties, the music stops and the boss-defeat jingle starts. The
   zone does NOT clear (walls stay, no shard drops).
2. **The fake victory (~4 s):** food and extra lives rain into the arena (apples, `extralife`; picked up as usual,
   so saved only when the level ends, rule 7). A **show shard** (drawn like its story shard, not a `Shards` drop)
   rises from the body and floats, glowing.
3. **The twist:** the jingle breaks (a glass crack + its laugh), the Mirror stands up, the show shard flies into it,
   and 7 shards fly out of each player into it (drawn only; the save is untouched). The 8 settle into an orbit; its
   look changes (below).
4. **The floor breaks:** it ground-pounds; the arena floor shatters (tile 'set' events + glass fx) and everyone falls
   into the glass arena below. Zone 1 ends without a "cleared" banner; zone 2 starts its fight as soon as the players
   land (its own walls, its own music `mirror_boss_2`), with a new bar.
5. **Phase 2** (below) until its phase-2 HP is gone.
6. **The real defeat:** the usual death; the orbit bursts — 7 shards fly back to the players (drawn), its real story
   shard drops; picking it up starts the ending exactly as today.

## Phase 2: the shard shield

- **The look:** same size. Glowing cracks over its body in the shards' colours, a brighter light outline, a faint
  glow; the 8 shards orbit it. Made like the Mega Crabbies' rage look (real sprite files from a generator; never
  only drawn in code).
- **The shield:** the 8 shards orbit at ~1.6× its half-size, turning. **Touching an orbiting shard = 1 HP + push.**
  A stomp / ground pound / side contact reaches the BODY only through a gap: no orbiting shard within a small angle
  of the line from its centre to the player. With every shard in orbit the shield is closed: it cannot be hit.
- **Firing:** it fires 1-3 shards at a time at a player (each flashes before it leaves = the telegraph). A flying
  shard hurts (1 HP). It **sticks where it hits** (a tile, an arena wall, the floor) and stays there; each one fired
  is a gap in the orbit. Stuck shards are harmless (my call: so the arena does not fill with hazards; easy to change).
- **The hit:** through a gap — stomp 1 / ground pound 2 as with every boss, then it **recalls**: every stuck shard
  flies back into orbit (harmless on the way), short invulnerability, and the next cycle is faster (orbit speed,
  firing rate). If nobody hits it for ~6 s after its last volley it recalls on its own, so it never stays open.
- **Its other attacks:** it keeps copying you (shorter delay) and the portal dive; the platform leaps stay if the
  glass arena has platforms.
- **Hall of mirrors** (an attack every so often): mirrors on the arena walls light up and 3 reflections step out, each
  copying you with a different delay, each with its own orbit. Only the real one's shards **give light** (glow +
  their light on the floor); the fakes' do not. Hitting a fake bursts it into glass (1 HP to whoever hit it). The
  fakes go when the real one is hit or after ~8 s.
- **HP:** its own phase-2 bar (prop `hp2`, per difficulty and per player like `hp`). Numbers are tuned in the game.

## The glass arena

Below the current arena, the same width. A new **glass** tile (solid, translucent look; a tile file + its sprite,
rule 3 / 4), a few glass platforms, mirror panels on the side walls (where the reflections come out), and the same
night sky. Boss walls on its sides. The level gets the rows it needs added at the bottom; nothing above changes.

## Retry from phase 2

Like the Mega Mashup's `eventCheckpoint`: once phase 2 starts the level remembers it; a retry after losing every life
(and the pause's retry) starts the level IN the glass arena, the Mirror already in phase 2 (a short laugh, no fake
victory). Single player only: online keeps its usual respawns.

## Online (the Mirror)

All of it runs in single player and on the server; the client draws from snapshots: the phase-2 flag and sub-state,
the orbit angle and an 8-bit mask of which shards are in orbit, the flying / stuck / returning shards (as entities or
packed fields, the builder's call), the reflections, the fake-victory timer for the jingle and the show. Food and
lives in the fake victory are real pickups for everyone. Incompatible change → `Protocol.VERSION` + 1 and
`version.txt`.

## El Monstruo (`mirror_hero`, the same in reverse)

- You are still the Mirror with its attacks (the dive from the floating mirror, the leap). The MONSTER takes the shard
  shield (in the story it is the one who gathers the shards).
- **Fake victory:** it falls, the "let go" calm starts (colour coming back) … and stops: the monster stands up, 8
  shards come out of the mind's glass into its orbit, its look changes the same way, it ground-pounds and the floor
  breaks into a glass arena below (the mind's greyscale and static).
- **Phase 2:** the same shield rule — your dive reaches it only through a gap; it fires shards at you; a hit makes it
  recall. Its hall of mirrors = copies of the monster. **Real defeat →** the "let go" ending as today.
- **Retry from phase 2**, as above.
- **Music (my proposal, the user to confirm):** an epic version of "El Monstruo" (`monstruo_boss.py`) whose main motif
  is the Mirror's motif — your side in that fight, as the hero part is in the Mirror's.

## Music

- `mirror_boss_2`: composed by a fresh agent (the user's standing rule) from the brief above; `tools/music/levels.py`
  after; verified by numbers only — the user must be told it was not listened to.
- The Monster's phase-2 track, the same way, once the user confirms its motif.

## Order of work (so the user sees it in the game soon)

1. The Mirror in single player: fake victory, twist, floor break, glass arena, shard shield, the look (first art),
   retry from phase 2. **→ the user plays it.**
2. Changes from the user's play; the hall of mirrors. **(built: round 2 above; → the user plays it again.)**
3. Online (server + client, protocol), harnesses (`boss_sim`, `online_boss`). **(built: 0.6.11, protocol 186.)**
4. El Monstruo. **(built, single player: see `docs/bosses/mirror_hero.md` § Phase 2. The user, 2026-12-22: its music
   as proposed below; its arena dressed in the mind's static instead of fire and lava.) Released 0.6.12, protocol 187. The user, after trying it: stuck in the glass arena in Free Play → an exit shaft up to the finish flag, 0.6.13.**
5. Music (in parallel from step 1). **(done: «Añicos» `mirror_boss_2`, «Esquirlas» `mente_espejo_jefe_2`; not listened to.)**
6. Docs (`docs/bosses/mirror.md`, `mirror_hero.md`, history), release. **(done: 0.6.10-0.6.12.)**

## Left to the builder

Exact angles, speeds and timings; the gap test's geometry; how flying shards travel in snapshots; the arena layout
(height, platforms, mirror panels); the crack sprite; the jingle and sounds (generated files); the harness cases.

## Testing

`run.sh all` after the gameplay change; new cases in `boss_sim LEVEL=ruta_del_espejo` (fake down, twist, fall into zone
2, gap hit, recall, real defeat drops the shard), `mirrorhero_rules` (the same), `online_boss` espejo; `project_check`
and `docs_reference` (new tile, levels changed). What only a person can judge: the feel of the twist, the fairness of
the shield, the look, the music.
