# Power-ups, the inventory and the quick wheel

**What:** consumable POWER-UPS kept in an inventory per save slot and spent in any stage through the QUICK WHEEL (the
game freezes while it is open). Built in Plan 4b ([flappy-plan-4b-powerups](../design/flappy-plan-4b-powerups.md),
0.5.172) for the Flappy campaign; the design and the user's rules are in [powerups](../design/powerups.md). The Flappy
zone SHOPS came with Plan 5b; Adventure's inventory and shops and the `big` power-up come later.

**Files**

| File | Role |
|---|---|
| `src/world/powerups/Powerups.lua` + one file per power-up | the catalog as data: `LIST` (the wheel's order and the icon frame), `get`, `forMode` |
| `src/player/PlayerPowerups.lua` | the EFFECTS in the player base: `usePowerup`, `canUse`, `hasEffect`, `damageMult`, `breakShield`, `tickEffects` (timers, size, ghost's end, magnets), `ghostPasses` |
| `src/states/adventure/WheelState.lua` | the quick wheel (state `powerup_wheel`, pushed over the level) |
| `src/flappy/FlappyRun.lua` | the inventory: `addPowerup`, `spendPowerup`, `inventoryCount`, `powerupInventory` (what the level gets), `cageGift`, `buy` (the shop, with the `wallet`) |
| `src/flappy/Shops.lua`, `src/states/flappy/FlappyShopState.lua` | what each zone's shop sells and its screen ([flappy-campaign](flappy-campaign.md)) |
| `src/ui/FlappyHud.lua` | the BAG (touch: opens the wheel) and the active effects |
| `tools/art/ui/make_powerups.py` | icons (12×12, ×4), the bag, the shield bubble |

**Data:** a power-up = `{ id, modes, duration }` (ids are stored in saves: never rename). The slot keeps
`inventory = { [id] = count }` (Flappy save version 3; [save-data](../architecture/save-data.md)). Capacity: 6 in total, 3
per type (`FlappyRun.MAX_TOTAL`, `MAX_TYPE`).

| Id | Effect (`PlayerPowerups.lua`) |
|---|---|
| `shield` | absorbs the next hit of any kind (`hurt`, `takeDamage`, `die` without `force`: spikes, lava, drowning), then breaks with an invulnerability; forced deaths (left behind by the camera, the time limit) are not stopped. Drawn as a bubble (`fx/shield.png`, ×4) |
| `heart` | +1 max HP (and +1 HP) for the rest of the stage; they stack |
| `strength` | 12 s: `damageMult()` = 2 — the burst's damage to bosses ×2, at most HALF of the boss's full HP per burst (`Boss:specialDamage`, 0.6.23); the charge a cage or wall needs does not change |
| `magnet_points` / `magnet_items` / `magnet_all` | 20 s: pickups within 4 tiles fly to the player (points = only `score`: the campaign's [magic motes](flappy-campaign.md#magic-motes-0623); items = `lives`, `heal`, `charge`); no single magnet under `magnet_all` |
| `small` | 15 s: half hitbox (`sizeK` 0.5); the sprite is drawn at ×4 (the items' density) instead of ×3 |
| `sight` | 20 s: mirages become an outline and storms or sandfalls stop hiding things (`src/fx/Sight.lua`). Drawing only: the simulation never changes. In a cage of `desierto_1`; the Desert's shop special (400, 0.6.29) |
| `anchor` | 15 s: wind (what declares `windShelter`) does not move you, for or against (`Push.anchored`); a boss's suction or blowing is halved in `PlayerFlight`. Falling sand and gas bubbles are not wind. In a cage of `desierto_2`; in the Desert's shop (450, 0.6.29) |
| `umbrella` | 15 s: what falls from ABOVE slides off (`umbrellaSheds`): branch snow, logs, mud blobs, and falling sand does not push (`fallsFromAbove`, `Push.covered`). A bomb bounces off and closes it. Not trunks, saws or side shots. In a cage of `taiga_2`; the Taiga's shop special (500, 0.6.36) |
| `soap` | 20 s: what grabs you lets go at the first flap (`lathered`): mud, quicksand, deep snow, resin, the snow on top of you, a mud blob's weight. Not gas bubbles. In a cage of `taiga_1`; in the Taiga's shop (350, 0.6.36) |
| `decoy` | 8 s or one hit: a snowman that looks like you stays where you use it (`src/world/systems/Decoy.lua`); what aims (`Entity:nearestPlayer`, searchlights, bosses) goes for it. In a cage of `tundra_2`; the Tundra's shop special (600, 0.6.41) |
| `full_charge` | fills the special at once (to 3 in a boss fight). That bottled charge is drawn bluish in the HUD: cages and cracked walls count only what you picked up, so it is no shortcut. In a cage of `tundra_3`; in the Tundra's shop (550, 0.6.41) |
| `racket` | 12 s: any machine shot (cannonballs, ice shots, mud, logs, nets…) hit while you RISE flies back to whoever fired it (`src/world/systems/Racket.lua`); falling onto one still hurts. It sinks a gunboat, breaks a searchlight and takes 1 from a boss when that boss can be hurt. In a cage of `oceano_3`; the Ocean's shop special (650, 0.6.44) |
| `float` | 20 s: touching the bottom (mud, quicksand, deep snow, both seas) bounces you up instead of catching you (`FlightMud.catch`). Not the empty edge of the Valley or the quarry. In a cage of `oceano_1`; in the Ocean's shop (450, 0.6.44) |
| `fire_resist` | 20 s: lava and fire do no damage. Adventure only, picked up in levels (below) |
| `ghost` | 12 s: Flappy-only hurting tiles (pillars) do not touch it; ending inside one gives 1 s of invulnerability instead of a hit; machines, shots and bosses still hurt |

**Getting and spending:** a CAGE with a `gift` (a prop, `none` by default; since 0.6.19 only one cage per stage has one, the one that needs the
most charge) gives it when the stage is FINISHED, once per slot (rule 7); with a
full inventory it is lost with a line on the results screen (the design proposed offering a swap: simplified, for the
user to revisit). A zone's SHOP sells them for wallet points (`FlappyRun.buy`: refused with `'poor'` / `'full'` /
`'type_full'` without spending; a purchase writes the save at once). SPENDING writes the save at once, whatever happens next (the user). `AdventureState` gets
`args.powerups` (`{ items(), spend(id) }`) from the map.

**The wheel:** hold `Q` / `Tab` / pad `L`, point with the mouse, arrows / WASD or a stick, release to use; release with
nothing chosen, `Esc` or the pause to cancel; keys `1`–`6` use the type at that position directly; touch: the bag button
(right of the hearts) → tap a cell (or hold and slide). Greyed cells (`not pa:canUse`) are never spent. Settings: "wheel:
hold / press" (`Settings.wheelToggle`). Not openable while dying, after the finish, in the start countdown or a scene.

**SP / server / client:** the inventory is single player only for now (`fire_resist`, found in levels, also works online); every effect is plain player state so
it can go online later (the shield and size would travel in the own state; `Protocol.VERSION` + 1 then).

**Fire resistance (0.5.317, the user) — the first one for ADVENTURE, also online.** Adventure has no inventory yet, so it is
an object placed in the level (editor: Objetos → "Power-up", `items/powerup.lua`, prop `power`). Since 0.5.333 (the user) it is a
HAND ITEM like the helmet: UP picks it up, holding crouch uses it, and it comes back only when its effect ends or it is destroyed
([hand items](carry-and-push.md#hand-items-one-at-a-time-2026-12-21-the-user)). Any catalog entry with `pickup = true` can be placed; only this one travels online (own state
index 51; `PF_FIREPROOF` = the ember halo others see), so another one needs its own field and a protocol bump first.
What counts as fire: `DamageSource.isFire(src)` = lava (tile `danger`) or any damage with `part = 'fire'` (mortar fireballs,
the Planetarium's ember planets). Every way of hurting asks `pa:fireProof(src)`. **Not** fire (Claude's call, for the user to
judge): explosions, and the bodies of the magma Gummy and the lava Crabby. Lost on death. HUD: its icon and seconds
(`FlappyHud.drawEffects`, name `effects` in `HudRects`); the halo blinks in the last 3 s. First level: `caldera_roja` (0.5.333).

**How to add a power-up:** a file in `src/world/powerups/` + its name in `Powerups.lua`'s list, an icon in
`make_powerups.py` (same order), lang keys `powerup.<id>` / `.desc`, and its effect in `PlayerPowerups.lua`
(`usePowerup` / `tickEffects`); a test in `flappy_flight powerups`.

**Tests:** `flappy_campaign` (`inventario`, `regalos`, `tienda`), `menu_flow` (`tienda`), `flappy_flight` (`powerups`), `powerup_wheel`.

**Decisions:** the user's rules (2026-11-07) are in [powerups](../design/powerups.md). Final review of Plan 4b (fixed in 0.5.173): tapping the
bag and lifting the same finger no longer closes the wheel; a mouse click on a cell uses it (`game.lua` sends clicks as
`touchpressed('mouse')`); the "press" option really opens a press-to-choose wheel; releasing with the stick / arrows back
in the centre CANCELS (the design); the bag sits right of 7 hearts. **Open for the user:** keys 1–6 use the n-th type
HELD, so the meaning of a key shifts when a type runs out (the design wants stable keys but also a wheel of only the
types held). Plan 4b rulings: the small sprite at
×4 (density rule of 2026-11-08); a full inventory loses a cage's gift with a notice.

## History

- 0.6.23, the user approved both: the points magnet had NOTHING to attract in the campaign (no stage had a points pickup) → the magic motes; and strength + a full charge took 10 of a boss's 12 HP (it killed it outright on Easy) → the cap.
- 0.6.19, the user: "rescued flappies give far too many items, I think 1 always gives 1 (...) make them not always give presents, it would be too broken". One gift per stage: `heart`, `ghost`, `strength` in the Valley, `small`, `heart`, `magnet_all` in the Swamp (before, every cage: 3 per stage). Fixed, not random, so replaying cannot fish for a better one. Harness `flappy_campaign` `regalos`.

- 0.5.196, the user: "once you are in the wheel and move to see your items I have no idea how to leave, and I almost always end up spending one by accident". Now a line at the bottom always says how to use and how to leave without spending (`wheel.foot*`); moving back to the centre deselects, the mouse too (before, the last item the mouse touched stayed chosen); and releasing only uses an item pointed at for at least `PICK_HOLD` 0.3 s, so passing over one spends nothing. Harness `powerup_wheel` `de_paso`, `centro_raton`.
