# Evil Ship (Nave Malvada) — `miniboss1`

The Fortress boss: a ship piloted by the Evil Monster that patrols waypoints and slams down with spikes.
**File:** `src/world/entities/types/bosses/miniboss1.lua`. **Art:** `assets/images/bosses/miniboss1/`.
**Level:** `fortaleza_malvada` (with a boss-controlled flood); test arena `tools/levelgen/arenas/MiniBossArena.json`.
**Music:** `evil_monster_boss` in the story since 0.6.19 (the user: remix the Evil Monster's fight theme with references to `tuffi`); the original `evil_ship_boss` stays in the catalog and is `BossZones.DEFAULT_MUSIC`. **Harnesses:** `boss_sim`, `boss_intro`, `online_boss LEVEL=tools/tests/online_boss/fortaleza_flood.json`.

## Behaviour

- **MiniBoss1** (`types/bosses/miniboss1.lua`, "Nave Malvada"): ship + Evil Monster as
  two independent visuals (ship flips every 1 s; monster cycles Idle/Idle1/
  Idle2, hurt face on hit). States dormant (hidden, not solid) → intro (drops
  in from above the zone view, `miniAppear`) → patrol (waypoints: `points`
  prop, flown in straight 2D lines — they set the height too, minus `lift`)
  → prep (spikes out) → slam (falls until any tile, never below the
  zone floor line `zone.y1`) → stuck (only vulnerable here + first 0.6 s of
  rise) → rise (back to the height it dived from). Breaks `breakTiles` blocks per slam (default 1). Death:
  dying_hold → dying_eject (monster thrown out in an arc, dead anim + X eyes)
  → dying_boom (ship big explosion + screen shake) → dead. Pixel scale 5;
  flies `lift` px (default 32) above its placement cell; 1 full-size spike per
  broken block + 1. The hurt face has no eyes: X eyes are drawn on it (hit +
  death hold) and on the thrown dead sprites, at positions measured per sprite.
- **Roof spikes** (0.5.299, the user: you could climb on the ship and bounce there): after the intro the ship shows
  spikes on its dome (`roof`, 0..1, the same `spike.png` pointing up, 3 of them) and retracts them only while it can
  be stomped (`stuck` and the first `RISE_VULN` s of `rise`). Touching them is a hazard (`roofHazard`: spikes damage by
  difficulty — Easy/Normal 1, Hard/Extreme 2, Xtra death); `roof` travels as field 7 of `netPackExtra` (protocol 149).
  While it is open (`isVulnerable`) the roof is not a hazard even if the spikes are still going in (0.5.302: stomping it
  stuck hit the spikes instead of the ship; `miniboss1_rules ventana`, hidden by the test runner until then).
- **The pit under the floor** of `fortaleza_malvada` is a **void** (cols 94-111, rows 14-15; [traps-and-mechanisms](../entities/traps-and-mechanisms.md#void-vacío-05299)):
  falling through a block the ship broke is death on every difficulty (before, the spikes there only hurt below Xtra
  and the player could climb back; the boss test logged 459 blocked hits standing in them).
- **The dive is a hazard** (0.5.300, [boss-balance-2026-12](../design/boss-balance-2026-12.md) § 4.1: it caused every death from Hard up): −1 Easy/Normal, −2 Hard/Extreme, death on Xtra, like spikes (before: death on every difficulty).
