# The story of Flappy Monster: "El Espejo Roto" (The Broken Mirror)

Approved by the user on 2026-10-03. This document is the reference for the story. How it is implemented:
[story-mode](story-mode.md) (worlds, saves, shards), [cinematics](cinematics.md) (the films).

**Hard rule: the monster has NO WINGS.** It flaps by a magic of its own. Never draw or mention wings.

## Premise

Before this story comes the prequel, the [Flappy campaign](../gameplay/flappy-campaign.md): the Evil Monster, born
without the flap, hunts the flappies of the Valley with machines, until the last one falls into the fortress island's
quarry with him inside. He survives.

The monster could **flap** (the Flappy mode). It has no wings: it flaps by a **magic** of its own. One day it flies to
an old mirror hidden in the volcano and crashes into it: the glass breaks into **shards** — one per boss plus the
centre one (eight since the jungle, 0.5.99; how many there are is data: `assets/story/shards.json`).

- Its **Reflection** steps out of the frame, steals the flap and stays in the volcano with the centre shard. The
  monster is left with what it can do physically and the little magic it has left: the **double jump**. That is why
  the adventure is on foot.
- The other shards fall across the islands, one per island boss. Whoever finds one **grows and becomes furious**: this is **LA FURIA
  DEL ESPEJO** ("The Fury of the Mirror"), and it is why every boss is the giant version of a normal enemy.
- **The one exception: the Evil Monster** (the Fortress; the villain of the Flappy prequel, born without the flap). It
  does not grow from its shard: it uses it to POWER its ship and its fortress (the user, 2026-12-18; decided in
  [flappy-prequel](../design/flappy-prequel.md)). In the films its ship LIGHTS UP instead of growing and, in the
  ending, SPUTTERS OUT instead of shrinking (`assets/story/shards.json` `powers`).

Each beaten boss drops its shard; with all of them the mirror is restored, the Reflection goes back inside, the fury
fades (the bosses shrink) and the monster **gets its flap back**.

The tutorial is offered right after the intro film, when the monster lands in the Meadow on foot: it learns to move
without the flap (before 2026-12-18 it came before the intro, while in the story it could still fly).

There is no dialogue or text anywhere: animation and music only.

## The shards

**The catalog is `assets/story/shards.json`** — the single list, in STORY order (the order they are won): the game
(`src/story/Shards.lua`: `LIST`, `ORDER`, `LEVEL`, `BOSSES`, `TOTAL`, `FINAL`), the films (how many bells, bosses that
grow and shrink, islands the wave crosses: [cinematics](cinematics.md)) and the film music read it. Each entry: `id`
(saved in the save files and the image name `shard_<id>.png`: **never renumbered**; a new one takes the next free
number), `level` (the boss level that drops it), `tint` (its island's colour in the glass), `normal` (what the boss
looks like BEFORE its shard in the intro: its normal enemy sprite), `final` (the Mirror's, the centre one).

Images: `assets/images/story/mirror/` (from `tools/art/story/make_mirror_shards.py`); they all share one 48x64 canvas:
drawn at the same point, they fit together and the mirror fills up. The outer pieces go clockwise around the centre
in story order.

| Order | Id | Boss | Level | Position in the mirror |
|---|---|---|---|---|
| 1 | 1 | Gummy King | `reino_gummy` | top-left |
| 2 | 2 | Giant Pufferfish (was Mega Crabby, now a secret boss; its map and film art followed only on 2026-12-18) | `cala_resaca` | top-right |
| 3 | 8 | Giant Rhino Beetle (the jungle, 0.5.99) | `templo_escarabajo` | right, upper |
| 4 | 3 | Evil Ship | `fortaleza_malvada` | right, lower |
| 5 | 4 | Snowball Boss (the Frozen Mountains, world 5) | `lago_helado` | bottom-right |
| 6 | 5 | Icy Mega Crabby (the Frozen Coast, world 6, 0.5.100) | `glaciar_cangrejo` | bottom-left |
| 7 | 6 | Giant Hopper (was Mega Gloomy Crabby, now a secret boss; its map and film art followed only on 2026-12-18) | `gruta_del_farol` | left |
| 8 | 7 | The Mirror | `ruta_del_espejo` | centre (where it crashed) |

- In the level: when the boss falls, its shard comes out of it and hovers; the player picks it up by touching it
  (after 5 s it goes to the player by itself; touching the finish first collects it). It is only SAVED when the level
  is finished (rule: nothing gained in a level is saved until the level ends). A boss already beaten whose shard is
  owned does not drop it again.
- **Two bosses per arena** (`bossExtra`; Xtra Extreme until 0.5.24, today no difficulty — kept for a future idea, the user): each drops HALF a shard (`3a` the original, `3b` the copy): twice as many halves. Today every difficulty uses the whole shard and the same films.
- The map shows the mirror with the shards owned and the count ("Fragmentos del espejo 4 / 8"; Xtra: n / 16).
- The Mirror boss's shard is the last: on pickup the player freezes, the screen fades to white and the ENDING starts,
  without touching the finish; then the usual results screen.

## The films, scene by scene

All are drawn BY THE GAME, live, with its sprites, backgrounds, sets and effects (nothing pre-rendered). Times come
from `assets/story/films.json` (the single source for picture and music).

Scenes that go ONE BY ONE through the bosses or the shards (`scatter`, `fury`, `pieces`, `shrink`) last longer with
more of them (`plus` in films.json); the times below are for today's 7 bosses + the Mirror (8 shards).

### Flappy campaign opening (when a Flappy save is created) — 41.1 s

| Scene | Time | What is seen | Music and sound |
|---|---|---|---|
| `valley` The Valley of the Pillars | 0.0–9.1 s | The flappies play at flying between the pillars; the monster comes through and does a loop. | "Aleteo", the flappies' tune; bells sing la llamada when it appears. |
| `envy` Born without the flap | 9.1–19.1 s | The Evil Monster watches them from a broken pillar. He tries to flap: a hop and a fall, twice. He gets angry… and sees a pile of junk. | Minor, sinking; la llamada breaks off after two notes, then three; two bells for the idea. |
| `build` The machine | 19.1–25.1 s | Hammer blows: gondola, cannon, propeller. The balloon inflates, he takes off and laughs. | A clang per blow, a note up per puff, his motif and his laugh. |
| `raid` The raid | 25.1–34.7 s | The Net-Copter falls on the Valley: three nets, three flappies caged. He sees the monster, aims… and misses. | "Aleteo" cut off; "Persecución"; a hit and a cage clang per net; la llamada at the dodge. |
| `hunt` The hunt | 34.7–41.1 s | The monster flees and he goes after it. → the zone map. | The two tunes, one chasing the other; it ends open and the map's music resolves it. |

### Flappy campaign ending (the first time the Armatoste is beaten) — 25.7 s

| Scene | Time | What is seen | Music and sound |
|---|---|---|---|
| `fall` Into the quarry | 0.0–5.7 s | The last machine falls into the quarry of the fortress island; smoke. | Debris, a low clank. |
| `free` Free | 5.7–15.7 s | Over the quarry: the caged flappies come free and celebrate around the monster, then go home; it waves goodbye and goes on its way. | "Aleteo", whole and happy. |
| `alive` Still alive | 15.7–25.7 s | The dark bottom of the quarry, the last machine in pieces. A claw comes out of the rubble and snaps shut; two small eyes light up; the light comes back and he is right there, behind those eyes. He laughs. → results → "Adventure mode unlocked!" → creating an Adventure save or back to the map (whoever already had Adventure open does not see that screen). | A sly, sinister close on the Evil Monster's motif. |

### Intro (when an Adventure save is created) — 60.5 s

| Scene | Time | What is seen | Music and sound |
|---|---|---|---|
| `glint` The glint | 0.0–7.3 s | The monster flies over the sea, free and in no hurry; something glints on the far volcano; then the world map: it flaps from the fortress island to the volcano. | The map tune; two bells (the glint); the bass darkens. |
| `mirror` The old mirror | 7.3–13.0 s | It comes down the crater chimney (set: a real level). A golden mirror; its reflection imitates it. | Music box: la llamada… and the mirror returns it UPSIDE DOWN. |
| `crash` CRACK! | 13.0–15.8 s | It flaps too close and crashes: flash, shake, the glass split in pieces. | Two heartbeats, a tremolo… and the hit (glass). |
| `reflex` The Reflection steps out | 15.8–20.8 s | The shards float around the empty frame; inside, its REFLECTION (inverted colours) appears and jumps out. | Low galloping drone; the mirror motif; when it lands, the head of the Mirror boss theme. |
| `steal` It steals the flap | 20.8–28.3 s | The Reflection rips the flap out (an orb of magic), rises flapping and laughs; it keeps the centre shard. The monster tries: a jump, a second jump… and falls. The Reflection throws everything out of the crater. | La llamada, torn away, deflates; the Reflection sings it in its own voice; the laugh; drum roll. |
| `scatter` A shard for each island | 28.3–34.0 s | On the map (all the islands): the bosses' shards (and the monster) cross the sky from the volcano and fall one by one. | One bell going DOWN per shard (the scale down to G#). |
| `salvage` The small ship | 34.0–46.5 s | The same bottom of the quarry, the same pieces. The Evil Monster tries to flap once more and falls; his shard drops nearby. He does not grow: with three hammer blows he makes a SMALL ship out of the junk of the big one, puts the shard inside, and it becomes the ship he fights in later (`miniboss1`). He takes off laughing. | La llamada fails him too; bells as the shard falls; his motif grows with each blow and bursts with the engine; the laugh. |
| `fury` The fury of the mirror | 46.5–54.5 s | One by one, close up: whoever finds a shard grows and becomes furious (before the shard each is its normal small enemy; the jungle's is a small Rhino Beetle; the Evil Monster's ship does not grow: it LIGHTS UP, the shard powers it). Then all the islands, reddened. | One hit going UP per boss; the dominant with a roll. |
| `onfoot` On foot | 54.5–60.5 s | The monster lands in the Meadow. It gets up, tries to flap (just a little hop)… and starts walking. → MAP. | Silence; la llamada does not come out; and then it does, determined: it leads into the map music. |

### Ending (on picking up the last shard) — 65.7 s

| Scene | Time | What is seen | Music and sound |
|---|---|---|---|
| `seven` All the shards | 0.0–5.7 s | In the crater, before the empty frame: the shards come out and circle it (Xtra Extreme: the halves). | La llamada on the music box; rising arpeggios. |
| `pieces` Piece by piece | 5.7–17.0 s | They fly to the frame and fit one by one, in the order they were won (the centre one last). | One note going UP the major scale per shard, the last on the top tonic (the same ones the clink effect sings). |
| `whole` The mirror, whole | 17.0–19.5 s | Flash: the cracks vanish; rays of light. | The full chord and la llamada, fast, up high. |
| `return` The Reflection returns | 19.5–24.5 s | The mirror pulls the Reflection in, kicking; out of the glass comes what it stole: the orb of the flap. | Its theme falls apart downward; the hit; two notes of la llamada. |
| `light` The light crosses the islands | 24.5–30.5 s | On the map: a wave of light leaves the volcano and reaches each island: the FURY OF THE MIRROR goes out. | The map theme, full; one bell per island. |
| `shrink` Small again | 30.5–38.5 s | One by one, close up: the bosses shrink (the Gummy, now without its crown; the Evil Ship SPUTTERS OUT, smoking, back to plain junk). | The theme goes on, playful; a "pop" per boss. |
| `flap` The flap | 38.5–45.7 s | The orb returns to the monster. It tries: one flap… two… and rises without stopping out of the chimney; its reflection, now only a reflection, imitates it. | Silence; with each flap, one more note of la llamada; and it rises. |
| `home` Flying home | 45.7–65.7 s | From the volcano over the sea; at the quarry the Evil Monster, without his machine, shakes his fist at it. Then back along the Flappy campaign's zones: Tundra, Taiga, Desert, Swamp and the Valley, where the flappies greet it; the logo. | The whole map tune, a small colour per zone; in the Valley it turns into "Aleteo"; with the logo, the final chord and la llamada on bells. |

### The chase (before "La Huida del Espejo", the first time) — 20.5 s

| Scene | Time | What is seen | Music and sound |
|---|---|---|---|
| `arrive` The slope | 0.0–7.5 s | After the eruption the monster climbs the volcano slope at dusk. It stops, crouches and TAKES OUT its shards (an arc over its head); they glow and tremble — the Mirror's is near. | La llamada, calm, with footsteps; the volcano rumbles; one rising bell per shard (they come out); the mirror motif. |
| `ambush` The ambush | 7.5–15.0 s | A distant laugh; it looks around. A floating mirror opens behind it and the REFLECTION dives down with the centre shard. It laughs, eyes the shards and crouches to pounce; the monster backs away. | Heartbeats and a tremolo; the hit and the head of the Mirror theme; the laugh hammered on the mirror motif; a roll. |
| `run` Run! | 15.0–20.5 s | A startled jump; it RUNS; the Reflection pounces and a double jump saves it by a hair; it jumps the lava ditch and runs out of frame, the Reflection after it. → the level. | At 174, the tempo of "¡Corre!": two-step drums, the chopped hook, the hit of the miss; then a C# pedal at half voice — what the level's intro starts with (it comes in with no gap). |

### The lair (before "Ruta del Espejo", the first time) — 19.6 s

| Scene | Time | What is seen | Music and sound |
|---|---|---|---|
| `escape` End of the run | 0.0–6.9 s | Still running: a jump and a double jump across the lava lake. The Reflection stops at the shore, laughs, jumps into a floating mirror — and the mirror flies away into the distance (its lair). The monster watches it go, out of breath. | The chase drums; two notes up with each jump; everything cuts at the shore; the laugh; rising runs as it flies off; two bells far away. |
| `night` Night falls | 6.9–14.0 s | Night. Alone, it takes out its shards: they tremble and line up POINTING the way it went. Far off, the Mirror's answers with a glint; the laugh echoes. | La llamada alone, sad; one rising bell per shard; the mirror motif; two high bells (the answer) and the motif deep down; a Phrygian cadence toward A. |
| `follow` Into the lair | 14.0–19.6 s | It nods and walks after its shards, toward the glint, into the dark. → the level. | At 172 in A, the tempo and key of "Lluvia de fuego" (the level's music): the galloping bass, la llamada in A minor, determined; then an A pedal with its B♭ at half voice, and the level's intro comes in. |

## The secrets: the splinters, the Groove and the true ending

The user's design and decisions of 2026-10-29 (analysis: [secrets-lore-analysis](../design/archive/secrets-lore-analysis.md)). How it is
built: [story-mode](story-mode.md#the-secrets-secret-exits-splinters-the-groove-and-the-mashup),
[world-map](world-map.md#the-secret-nodes).

- **The splinters.** When the mirror broke, tiny SPLINTERS flew off as well as the shards. The creatures that found
  one grew into the SECRET BOSSES, hidden in lairs reached through a SECRET EXIT in a level of their island. There are
  five (the catalog: `assets/story/collectibles.json`, kind `splinter`), and each WEARS its splinter in a piece:
  - the Mega Crabby (Arrecife Globo → its lair): a shell crown;
  - the Mega Gloomy (Templo del Eco → its grotto): an amulet;
  - the Carnivorous Queen (Templo de los Pesos → her garden): a dewdrop flower;
  - the Triple Strike Scorpion (Caldera Roja → its nest): an obsidian clasp;
  - Tifón (Taller de Trampas → the rooftops): a brass weather vane.

  Beaten, each drops its piece and flees, still big, like the main bosses. The player keeps the pieces. (The Mother
  Mole, once planned for the Meadow, was DISCARDED by the user on 2026-12-18.)
- **The rule that holds it together:** losing the piece never shrinks anyone; only the restored mirror's LIGHT does.
  In the ending the wave shrinks every boss grown by mirror power — the secret bosses too, if the player found them
  (at their red nodes, all at once, in the wide shot of `shrink`; the Queen, the Scorpion and Tifón only since
  2026-12-18: they had no art there and stayed giant). The GROOVE does not shrink: its disco ball, made of
  splinters, bounces the wave away (shown only when the player owns every splinter: then the Groove matters).
- **Two endings.** Without every splinter (kind `splinter`) the game ends at the Mirror, exactly as before, nothing
  extra. With all of them (when the Mirror falls, or later when the last one is won), back on the map the Groove's
  scene plays: its ball pulls the splinters out of every piece (the player keeps the empty settings: state
  `stolen`, the cards say so), the ball is whole, and on its island and in the Mashup — the ball's dance field — the
  monster's flap is jammed (it sputters; elsewhere the adventure is on foot anyway). The Groove's island opens: the
  Groove, then the CRAB MEGA MASHUP. After beating the Groove, its ball's beams make the three small crabs (Icy Mega
  Crabby, Mega Crabby, Mega Gloomy) grow again (that is why they are big in the Mashup; there they wear no crown or
  amulet: the ball holds the splinters). The TRUE ENDING, after the Mashup: the ball breaks, the splinters go back to
  their settings, everyone small and dancing, the flap free again, and the trophy: the Disco Ball.
- No text anywhere, as always: the map scenes `groove`, `regrow`, `disco` and the ending's additions are animation and
  sound only. Not watched by a person yet.

## The Star Island (world 8, 2026-12-18)

The user: the Starway joins the story as the 9th island, before the Volcano, "with no relation to the shards or
splinters: something different". After the Caves, the monster gets into the cannon to cross to the Volcano… and the
cannon FIRES TOO HIGH (on the map: the crossing with `high`, almost vertical, off the top of the screen, falling back
with a whistle). It lands on an island floating above the clouds, where the stars and the crystal keep a beat. Still on
foot (the flap is stolen), it has to find the way down. The boss, the Orrery (El Planetario; the Metronome Golem until 0.5.305), is NOT a grown enemy: it
is the island's guardian, the star clockwork of the Sanctuary of the Beat whose planets turn to the beat; it keeps the island in time. Beating it opens
the way down: the Star Island's cannon to the Volcano. No shard, no fury, nothing in the films: a detour with its own
music. Its levels: Las Nubes de Cristal (new, teaches the beat), Púlsar, El Observatorio (new), Vía Estelar; bonus El
Escenario Estelar; boss El Santuario del Compás.

## After the story: the Mirror's mind (the epilogue, connected 2026-12-18)

The Reflection, sealed back in the glass at the end, relives the journey remembered wrong (you play it:
[mente-del-espejo](../design/mente-del-espejo.md)); the real monster is only shadows it cannot reach. In the last fight
([mirror_hero](../bosses/mirror_hero.md)) it beats the monster in its own mind and LETS GO: the faces uncover, the static
clears, the colour comes back, and it stays inside a WHOLE mirror, only a reflection now. No contradiction with the
ending.

**On the map:** a secret node at the edge of the CRATER, on a short path from the Volcano's castle, that opens once the
Mirror is beaten (`Worlds` `secrets`, `after = { 'ruta_del_espejo' }`). It is one node of two levels (the mind, then El
Otro Lado: `nextLevel`). The first time, the film **"Al otro lado del cristal"** (`mind`, [cinematics](cinematics.md)):
the monster comes back to the whole mirror, its reflection starts lagging and becomes the Reflection, a reverse shot from
INSIDE the glass shows the monster's face censored by black boxes, the glass cracks to El Monstruo's music and the
camera dives through it into static, which is where the level begins.

## Open ideas (optional, from the user)

Evil Monster sprites standing outside its ship; the shard summoning the ship.

FUTURE (the user, 2026-10-29; not to build yet): after the ending, the player might FLY in replayed levels to reach
secret places.
