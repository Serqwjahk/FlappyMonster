# Design documents

Proposals, plans and the user's design decisions, kept so they are never lost outside the repo. **Any design written
for the user goes here from the first draft** (or next to its system, if it is that system's page); only previews
(images, audio) go to `FlappyMonster_pruebas/`.

When asked "what did we plan / save for later", read the **Open** table first, then [pendientes](../pendientes.md) and
[known-debt](../architecture/known-debt.md). When a proposal is built, move it to the archive with its status on top
and describe the real thing in the system's page.

## Open (not built)

| What | Page |
|---|---|
| **Startup with a real loading bar and a simpler logo (2026-12-22, for 0.6.0):** the starry sky, a still "mtvemo" fading in, a bar that really preloads (shaders, images through a shared cache, animations, fonts, sounds, level index, cached level thumbnails), then the simplified logo animates with the current melody. **The user chose logo B** (flat capitals, no coin) and the trampoline reveal: **built in 0.6.0** | [startup-loading-0.6](startup-loading-0.6.md) |
| **Widescreen gameplay and better touch controls (2026-12-22):** why levels have bands (`View.lockGameplay`, 1280×720 for everyone), widescreen with animated bands at narrow boss arenas, 16:9 kept in auto-scroll levels and films, online fairness to decide; run with the left thumb (push the pad further), bigger default controls; a 720p canvas on phones. **The user chose widescreen with online fixed at 16:9 and push-the-pad run: built 0.5.352** (not tried on a phone) | [widescreen-and-touch](widescreen-and-touch.md) |
| **Progression without "blocked: go and find what opens it" (2026-12-19):** audit (12 of 35 normal levels share the formula), 9 ideas (runaway goal, there and back, your echo, the enemy as the tool...), three approaches; **the user chose one structure per level, starting with there and back, runaway goal, enemy as the tool** (the pump and the balloon fish **built 0.5.336** in `arrecife_globo`; the toll **built 0.5.333** in `caldera_roja`, the user's design: a stone mouth that eats a helmet or a power-up; three crystals in any order **built 0.5.330-331** in `cavernas_cristal`, the door that counts; the way closes behind built 0.5.328 in `bajo_el_hielo` and **reverted** by the user after playing it, the freezing holes kept for later; one seed, three places **built 0.5.326** in `senda_del_dosel`; your echo **built 0.5.324** in `templo_del_eco`, the Echo Bell; the enemy as the tool **built 0.5.323** in `templo_de_los_pesos`; runaway goal **built 0.5.320** in `canon_trampolines`; there and back **built 0.5.318-319** in `bahia_de_las_mareas`, finished and passed by the user) | [progression-ideas](progression-ideas.md) |
| **Boss balance, round 2 (2026-12-19):** the second `--bosstest` session (Snowball → Net-Copter; it ran on 0.5.299 code): 9 bugs with their causes (the Mashup's crabs never start on Easy, the Snowball's stuck escape and unfreezable last phase, the Scorpion's floating cracks and death, the Hopper's stomp that hurts, the Monster's leap without `passAbove`, Gloomies hearing the fight, projectiles dying with their owner); numbers (Net-Copter, Groove, Scorpion, Monster); redesigns to choose (Giant Hopper, a new W8 boss for the Golem, the Scorpion's tails, Mirror / Monster free hits); the system: difficulty profiles per boss, squeezed solids, momentum kept, the test's order; the user chose all, recommended options: **A, B, C4 built 0.5.301**; **C1, D2-D4 built 0.5.302** (and the test runner that hid failures); **D1 built 0.5.303**; **C3 built 0.5.304**; **C2 built 0.5.305** (the Orrery): all built | [boss-balance-2026-12-r2](boss-balance-2026-12-r2.md) |
| **Boss balance, round 1 (2026-12-19):** the first `--bosstest` session (7 bosses × 5 difficulties): fixed at once (0.5.299) the Freezer crash, Easy in slow motion, the Beetle passing through the pans and never baiting, the Evil Ship's roof (spikes) and the new **void** object, lit bombs in the hands, wind shelter in every level; 8 rebalance proposals: **1-7 built 0.5.300** (one-hit dive only on Xtra, Pufferfish down, Queen and Mega Crabby up, Typhoon hail / crossing / void gap / health, Extreme ≠ Xtra health) and the pan pound that fell through; 8 (director lives) not wanted | [boss-balance-2026-12](boss-balance-2026-12.md) |
| **Story integration review (2026-12-18):** the whole story checked against what the game shows; 4 errors the player sees (the Coast and Caves castles show the old bosses, the films' "normal" sprites, three splinter bosses never shrink, the tutorial before the intro), lore conflicts (the Evil Monster's shard, the Golem, the mind fight's meaning), the credits; the user's 6 decisions applied (0.5.296: the art, the ship that lights up, the tutorial after the intro, the mind fight that lets go, the credits with 10 stages and a new finale, the Mother Mole discarded); then (0.5.297) **the Star Island as world 8** (the cannon that fires too high, 2 new levels, its map, music and label) and **the epilogue at the crater** with the film "Al otro lado del cristal" | [story-integration-review-2026-12](story-integration-review-2026-12.md) |
| **The last fight with the Mirror, inside its mind (2026-12-17):** four options for the user to pick (A "On the other side": the glass floor, it mirrors you upside down and you steer it into its dangers — recommended; B "Don't look at it"; C "Uncovered": remove the black boxes; D "The broken record": time loops with your ghosts); the user chose A, right after the level, mirror broken: **built 0.5.278** (`mirror_mind`, level `mente_espejo_jefe`); the user found it odd; first rework options (R1-R3) rejected as not built on the original fight; second round, the original fight inverted: the user chose I1 "You are the Mirror": **built 0.5.281** (`mirror_hero` + `PlayerMirror`; `mirror_mind` retired), not played | [mente-del-espejo-jefe](mente-del-espejo-jefe.md) |
| **"Dentro de la mente del espejo" (2026-12-17):** a special level inside the mirror, an amalgam of level pieces remembered wrong: greyscale with faint colour, distortion + chromatic aberration, static tears on three planes, black boxes over faces, echo + distortion on the sounds, enemies that act strangely (8 trait proposals); music 0.5.273; **built 0.5.274** (Free Play, single player; behaviours 1, 2, 4, 5, 6); 0.5.293: the Mirror is the protagonist, Reflection removed, new oddities (missing frames, walks backwards, wrong memory), the monster's shadows, more distortion and static, black-box amalgams | [mente-del-espejo](mente-del-espejo.md) |
| **Switches pressed too early, interactive signs with camera moves (2026-12-18):** ways to make the player meet the problem before the switch (A geography, B the switch shows its effect, D a part found at the problem...) and the user's important signs (interact prompt, short camera scene, HUD text); **the system BUILT 0.5.291**; the review of every sign and switch applied (0.5.292) | [signs-and-switch-order](signs-and-switch-order.md) |
| **The general level rework (2026-12-16):** the 9 levels of the batch-2 skeleton, the 5 KOTH bonuses of one template and the copy-pasted levels found and compared with the user's; a rebuild per level from its own idea, the new objects placed per island, a difficulty curve for the story; worlds 1, 2, 4, 5 built (not played); **world 6 sketch approved (2026-12-18); the Freezer freezes water and 6-1 built (not played), 6-B next** | [level-rework-2026-12](level-rework-2026-12.md) |
| **FNF mod of the Groove duel (2026-12-11):** a V-Slice pixel week: MD bass + drums remix, crab / monster voices split from the bass with duets, per-side chart, 1:1 sprites, stage and icons; mod-only (the game is not touched). Being built | [fnf-groove-mod](fnf-groove-mod.md) |
| **Six new objects (2026-12-07):** helmet, bubble columns, timer button, gravity zones, blast block, conveyors; one at a time in that order (helmet **built 0.5.249**, bubble columns **built 0.5.250**, timer button **built 0.5.251**, not played; gravity zones **built 0.5.252**, not played, [plan](new-objects-gravity-plan.md); blast block = **Thunder Crate** **built 0.5.253**, not played, conveyors **built 0.5.254**, not played, [plan](new-objects-conveyor-plan.md) — **the six are built**; [plan](new-objects-thunder-crate-plan.md); [helmet plan](new-objects-helmet-plan.md)) | [new-objects-2026-12](new-objects-2026-12.md) |
| **Secret moves (2026-11-24):** belly slide, wall bounce, hover (the user picked 3 of 10); being designed | [secret-moves](secret-moves.md) |
| **Starway, second wave (2026-11-15):** the faster level Pulsar (140 BPM), the bonus Star Stage, the boss level Sanctuary of the Beat (**built 0.5.230**, not played); ceiling / wall clap spikes and the orbiting stars (built); the double-jump rule for beep formations; **five boss ideas for the user to pick** (not built) | [estelar-levels-2](estelar-levels-2.md) |
| **The level Starway / Vía Estelar (2026-11-14):** 420 × 48, six zones and a 72-chamber maze with crystal doors, all to the music; Free Play (**built 0.5.225**, waiting for the user to play it) | [via-estelar-level](via-estelar-level.md) |
| **Starway rhythm objects (2026-11-14):** 10 objects, hazards and enemies that act on other parts of the beat (every beat, backbeat, kick, offbeats, 3-over-4, song sections) for the level Vía Estelar; the user picked metronome platform, clap spikes and on-beat star spring (**built 0.5.224**) | [starway-rhythm-objects](starway-rhythm-objects.md) |
| **Beep blocks (2026-11-14):** a new block pair that swaps every 4 s on a level beat clock (3 beeps + impact in the music); reuses the ON/OFF Block base, not its code (**blocks, clock, blink and sounds built 0.5.221**; music to choose, level Vía Estelar to build) | [beep-blocks](beep-blocks.md) |
| **Accessibility options (2026-11-13):** ASSIST tab — screen shake, flashes, sign text, colour-blind symbols on ON/OFF (**built 0.5.208**) | [accessibility](accessibility.md) |
| **Touch-control editor (2026-11-13):** drag each on-screen button, size per button, one opacity; saved per device (**built 0.5.207**) | [touch-editor](touch-editor.md) |
| **Damage sources (2026-11-13):** every hit carries what did it and which part ("Pufferfish spike" vs "Pufferfish projectile"), single player / server / client; the death message reads it instead of guessing (**built 0.5.205**) | [damage-sources](damage-sources.md) |
| **Level intro card (2026-11-12):** title card before the level over a live scene (the level's background, the real monster and the island's enemy), island-coloured bands, number plate; the server waits for everyone to load (**built 0.5.202-203, approved by the user 2026-11-13**) | [level-intro-card](level-intro-card.md) · [plan](level-intro-card-plan.md) |
| **UX round (2026-11-11):** items 1-6 built (0.5.200-201), HUD layout pass and death message built (0.5.204), damage sources built (0.5.205), touch-control editor built (0.5.207), accessibility built (0.5.208): the round is done | [ux-round-2026-11](ux-round-2026-11.md) |
| **The tutorial level (2026-11-10):** every mechanic, signs with prompts, teach the verb not the trick (being built) | [tutorial-level](tutorial-level.md) |
| **Game feel, structure and performance round (2026-11-10):** variable jump, coyote time, rumble, dust, camera lead, boss file split… (hit-stop waiting, off-screen arrow rejected) | [gamefeel-round-2026-11](gamefeel-round-2026-11.md) |
| **Flappy Plan 6, the Swamp-Sucker (2026-12-21):** the Swamp's boss — a vacuum on a raft that sucks you in, swallows gas bubbles and only takes damage when the gas inside is lit (it chokes); phase 2 blows mud and logs. Approved; built in 0.5.342, waiting for the user to play it | [flappy-plan-6-swamp-sucker](flappy-plan-6-swamp-sucker.md) |
| **Flappy zone 2, the Swamp (2026-12-21):** gas bubbles that lift you and explode, sticky mud, three stages and a vacuum-cleaner boss; mud and gas approved; the three stages played by the user, all OK (plus the Swamp sky and harder prize routes, 0.5.341); the boss played by the user, OK (0.5.342); the map approved (0.5.343); the food, a mushroom (0.5.344); next, music. (Zone 1 is finished: its stages were redesigned on 2026-11-11, "quite good", and its boss approved) | [flappy-zone-2-swamp](flappy-zone-2-swamp.md) |
| **Menu background:** when there are many Flappy levels, the menu bot should also play Flappy levels (the user, 2026-11-08) | [flappy-prequel](flappy-prequel.md) |
| **Flappy Plan 4b (2026-11-08):** power-ups, inventory per slot, the quick wheel, cages give power-ups | [flappy-plan-4b-powerups](flappy-plan-4b-powerups.md) |
| **Flappy Plan 4 (2026-11-08):** charge, special attack, caged flappies, cracked walls, zone food, Flappy HUD | [flappy-plan-4-attack-and-cages](flappy-plan-4-attack-and-cages.md) |
| **Flappy Plan 3, the campaign frame (2026-11-07):** step-by-step implementation plan (shared save core, Flappy slots, zone map, CONTINUE by mode); roadmap of all plans in the prequel page | [flappy-plan-3-campaign-frame](flappy-plan-3-campaign-frame.md) |
| **The Flappy prequel campaign (2026-11-04):** 6 zones, the Evil Monster's machines, special attack, caged flappies, Adventure locked behind it, debug menu; online rules | [flappy-prequel](flappy-prequel.md) |
| **Power-ups and the quick wheel (2026-11-07):** inventory per mode (6 max, 3 per type), shield, strength, extra heart, three magnets, small (Flappy) / big (Adventure), from cages and map shops; wheel for touch, pad and PC | [powerups](powerups.md) |
| **The working plan of 2026-11-02:** online bugs, carrying, ground pound, editor, options, tests | [backlog-2026-11](backlog-2026-11.md) |
| **Finishing the secret bosses (2026-11-03):** Queen, Scorpion and Tifón done; the Mother Mole DISCARDED (the user, 2026-12-18) | [secret-bosses-plan](secret-bosses-plan.md) |
| Tifón's looks and sounds (2026-11-04): look (Remolino shape, Nubarrón colours, ×6), sounds and music B; **built and in the story (0.5.159)** | [tifon](tifon.md) |
| 4 future secret bosses: Mother Mole, Carnivorous Queen, Supreme Gust, Triple Strike Scorpion (at least 3 needed) | [bosses/future-secret-bosses](../bosses/future-secret-bosses.md) |
| The Carnivorous Queen's looks (A chosen, built) | [carnivorous-queen](carnivorous-queen.md) |
| Groove Crab's rhythm duel, Friday Night Funkin' style: charts, balance, risks (built) | [groove-rhythm-duel](groove-rhythm-duel.md) |
| Bosses still waiting for the user's verdict, the Giant Hopper's own theme | [bosses/new-bosses-plan](../bosses/new-bosses-plan.md) |
| Level review: where to put Gusts, reworks, new levels | [levels/level-review-2026-10](../levels/level-review-2026-10.md) |
| Flying in replayed levels after the ending (future idea, not to build yet) | [story/story](../story/story.md) |

## Archive (built or decided; the system pages win where they differ)

| Document | What it holds | Status |
|---|---|---|
| [settings-menu-rework](settings-menu-rework.md) · [settings-menu-plan](settings-menu-plan.md) | the settings screen rebuilt: tabs, rows, switches, checkered background, the gear | built (0.5.197) |
| [entity-edge-shader](archive/entity-edge-shader.md) · [plan](archive/entity-edge-shader-plan.md) | per-pixel contrast edge for every character (shader) + simple silhouette mode, setting in ASSIST, cinematics and intro card; the user rejected the dark edge on snow | built (0.5.211) → [contrast-edge](../art/contrast-edge.md) |
| [secrets-design](archive/secrets-design.md) | cannons, splinters, secret exits, the Collection, the pieces each crab wears | built (0.5.111) |
| [secrets-lore-analysis](archive/secrets-lore-analysis.md) | endings, the flap problem, options weighed and the user's decisions | decided |
| [frozen-islands-design](archive/frozen-islands-design.md) | iceberg, cold water, tide, avalanche, cable car, levels, the user's verdict | built |
| [frozen-levels-brief](archive/frozen-levels-brief.md) | the shared brief given to level agents: reusable template | used |
| [frozen-coast-background](archive/frozen-coast-background.md) | background A against B and the final mix | applied |
| [frozen-tiles](archive/frozen-tiles.md) | continuous snow / ice, tiles 50-58, snow seam, where to place them by hand | applied; placements not tracked |
| [jungle-levels-design](archive/jungle-levels-design.md) | the jungle's four levels and bonus as proposed | built (0.5.99) |
| [giantpuffer-rework](archive/giantpuffer-rework.md) · [plan](archive/giantpuffer-rework-plan.md) | Giant Pufferfish rework B (one opening per low tide, spike ball, floor waves, rings with a gap, charge, whirlpool, 3 phases) + pufferfish island skins; the user's verdict "miserable, killed in 2 low tides" | built (0.5.236-238) → [giantpuffer](../bosses/giantpuffer.md) |
| [snowball-boss-plan](archive/snowball-boss-plan.md) | the Big Snowball's full original plan | built (3.20.0), with changes |

The archive is history: `project_check` does not check its paths, and it is not rewritten when files move.

## Left outside the repo on purpose

Notes that only explain the audio previews sitting next to them; the decisions are in
[music-history](../audio/music-history.md). All in `FlappyMonster_pruebas/` unless noted:

| Note | About |
|---|---|
| `musica_jefes_helados/LEEME.txt`, `crab_v4_capas/LEEME.txt` inside it | icy bosses on the GM cast, versions and numbers, one file per instrument |
| `musica_correcciones/LEEME.txt` | the snowfall on time and the echo, before / after |
| `musica_montanas/LEEME.txt`, `musica/jungla/LEEME.txt` | the Mountains and jungle sets, variants to pick from |
| `musica/crab_mashup/LEEME.txt`, `musica/final_fall/LEEME.txt` | the Mashup's section map, Final Fall's versions (archived track) |
| `musica/revision_3.99.1/`, `musica/revision_3.99.2/` (a `LEEME.txt` per track) | the music review of 2026-10-19 |
| `musica/pradera_1_capas/LEEME.txt` | `pradera_1` split into layers |
| `FlappyMonster_originals/herramientas_retiradas/LEEME.txt` | retired music generators and how to bring them back |
| `FlappyMonster_originals/MUDANZA_2026-10-07.txt` | old to new image folders |
| `FlappyMonster_originals/music/versiones/*/LEEME.txt` | how to recover an archived track version |

The originals of the copied documents stay in `FlappyMonster_pruebas/` next to their images; the copy in the repo is the
one to keep up to date.
