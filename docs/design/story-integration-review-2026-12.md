# Story integration review (2026-12-18)

**Status:** review done; the user's decisions (2026-12-18) in sections 6 and 8; everything fixed and built (0.5.296,
0.5.297: the Star Island as world 8 and the epilogue with its film). Nothing open. The user asked for a thorough review of the written story, the story as
the game tells it (films, map scenes, collection cards, credits) and everything not yet connected (the Starway island,
the Mirror's mind levels, the Flappy prequel), so that the plot holds together now and later.

**Sources read:** [story](../story/story.md), [story-mode](../story/story-mode.md), [cinematics](../story/cinematics.md),
[world-map](../story/world-map.md), [credits](../story/credits.md), [flappy-prequel](flappy-prequel.md),
[mente-del-espejo](mente-del-espejo.md), [mente-del-espejo-jefe](mente-del-espejo-jefe.md),
[via-estelar-level](via-estelar-level.md), [estelar-levels-2](estelar-levels-2.md),
[future-secret-bosses](../bosses/future-secret-bosses.md), every boss page; and the data and code that really tell
it: `src/story/Worlds.lua`, `assets/story/shards.json`, `assets/story/collectibles.json`, `assets/story/films.json`,
`src/story/films/*.lua`, `src/states/story/StoryMapScenes.lua`, `tools/art/story/make_overworld.py` (→
`assets/story/overworld.json`), `assets/lang/translations.csv` (`story.*`), `src/flappy/Zones.lua`,
`src/flappy/Campaign.lua`, `src/states/story/TutorialOfferState.lua`, every level file outside `Worlds.LIST`.

## 1. The canon today, in order

| # | Part | Where it is told | In the real game? |
|---|---|---|---|
| 0 | **Prequel**: the monster's race (flappies, magic flap, no wings) in the Valley of the Pillars; the Evil Monster, born without the flap, hunts it across 6 zones; falls into the fortress island's quarry; the monster sees the volcano's glint | [flappy-prequel](flappy-prequel.md) | Zone 1 only (Valley + Net-Copter). `Campaign.READY = false`: Adventure is not locked behind it; zones 2-6 and its films are not built |
| 1 | **Intro film**: an ordinary day flapping between pipes → the glint → the mirror in the volcano → crash → the Reflection steals the flap, keeps the centre shard → shards scatter, one per island → the fury (each finder grows) → the monster lands in the Meadow on foot | `films.json` `intro`, `films/intro.lua` | Yes |
| 2 | **8 islands**, a boss with a shard at each: Gummy King, Giant Pufferfish, Giant Rhino Beetle, Evil Ship, Snowball Boss, Icy Mega Crabby, Giant Hopper; the volcano | `Worlds.LIST`, `shards.json` | Yes |
| 3 | **The chase** (`chase` film) → La Huida del Espejo → **the lair** (`lair` film) → Ruta del Espejo → the Mirror falls, the centre shard | films, levels | Yes |
| 4 | **Ending film**: the mirror restored, the Reflection pulled back in, the flap returns, the wave of light shrinks the bosses, the monster flies home | `ending` | Yes |
| 5 | **Credits**: island medley with live stages, a played final fight with the Mirror, which explodes and crashes into the screen | `credits` | Yes |
| 6 | **Secrets**: 5 splinter bosses behind secret exits (Mega Crabby, Mega Gloomy, Carnivorous Queen, Triple Strike Scorpion, Tifón), each wearing its splinter in a piece | `collectibles.json`, `Worlds.secrets` | Yes |
| 7 | **True ending**: with every splinter, the Groove's disco ball steals them (`groove` map scene), the Groove, the three crabs regrow (`regrow`), the Crab Mega Mashup, the ball breaks (`disco`) | `StoryMapScenes.lua` | Yes |
| 8 | **The Starway** (Vía Estelar, Púlsar, Escenario Estelar, Santuario del Compás + Metronome Golem) | its design pages | **No**: Free Play (debug menu only) and online races / KOTH. No lore |
| 9 | **The Mirror's mind** + **El Monstruo** (the fight in reverse; since 0.5.293 the protagonist of both is the Mirror) | its design pages | **No**: Free Play only, i.e. the debug menu. No place in the timeline |
| 10 | **Tutorial** | `tutorial.json`, `TutorialOfferState` | Offered BEFORE the intro film on the first save |

Free Play itself is in the DEBUG menu since 0.5.166 ([free-play](../gameplay/free-play.md)): everything described as
"Free Play only" is not reachable by a player today.

## 2. Inconsistencies found (with evidence)

Severity: **A** = the game shows something wrong to the player; **B** = the lore contradicts itself; **C** = stale docs.

### A1. The Coast and the Caves show the WRONG bosses on the map and in the films

`tools/art/story/make_overworld.py` `BOSS_ART` (→ `overworld.json` `worlds[].boss`):
- `costa` → `bosses/megacrabby/crab1.png`. The Coast's boss is the **Giant Pufferfish** (`cala_resaca`, shard 2) since
  the Mega Crabby became a secret boss.
- `cuevas` → `bosses/megagloomy/body-Sheet.png`. The Caves' boss is the **Giant Hopper** (`gruta_del_farol`, shard 6)
  since the Mega Gloomy became a secret boss.

Where the player sees it:
- the castles on the world map;
- the intro's `fury` (the "giant" that grows on each island, `films/common.lua` `C.targets` → `nodeBoss` / `boss`);
- the ending's `shrink`.

With the secret nodes found, the ending also shows the Mega Crabby and the Mega Gloomy TWICE: on the castle and on
their secret node (`StoryMapScenes.secretCrabs`).

**Fix:** `BOSS_ART.costa` = the Giant Pufferfish's body, `BOSS_ART.cuevas` = the Giant Hopper's; regenerate
`overworld.json` (`make_overworld.py` has its own fixed seeds; check it changes only those two entries).

### A2. The "normal enemy before the shard" is also the old boss's

`assets/story/shards.json`:
- shard 2 (`cala_resaca`) has `normal` = `enemies/crabby/crab1.png`: in the intro a small CRAB grows into the Coast's
  giant;
- shard 6 (`gruta_del_farol`) has `normal` = `enemies/gloomy/gloomy-Sheet.png`: a small GLOOMY.

The rule of the story is "every boss is the giant version of a normal enemy". It needs the Pufferfish
(`enemies/pufferfish`) and the Hopper (the cave moth-hopper, `enemies/hopper`, cave look) there.

**Fix:** two lines of data. The music of the films is unchanged (one bell per shard).

### A3. Three splinter bosses never shrink

The rule ([story](../story/story.md), secrets): "the wave shrinks every boss grown by mirror power — the secret crabs
too". `StoryMapScenes.CRAB_ART` has art for `megacrabby`, `megagloomy` and `megacrabby_ice` only, so `secretCrabs()`
skips the **Carnivorous Queen, the Triple Strike Scorpion and Tifón**. Found, they stay giant through the ending.

**Fix:** their `big` / `small` art in that table, which is generic otherwise:
- Queen → Carnivorous Plant;
- Scorpion → the one-tailed Scorpion;
- Tifón → Gust.

The name `secretCrabs` should become `secretBosses`.

### A4. The tutorial happens before the story starts

`TutorialOfferState`: the first new save offers the tutorial BEFORE the intro film. In the tutorial the monster walks,
double-jumps and ground-pounds. In the story it can still FLY at that point: it only loses the flap in the intro.

**Fix (recommended):** offer it after the intro, when the monster lands in the Meadow on foot (`onfoot`). It then reads
as "learning to move without the flap".

### A5. The credits contradict the ending

- The ending pulls the Reflection back into the mirror (`return`). The credits end with the Mirror exploding, flying at
  the camera and smashing the screen glass (`finale`).
- The credits medley and live stages cover 6 islands (Meadow, Coast, Fortress, Mountains, Caves, Volcano). There is no
  **Jungle** and no **Frozen Coast**.
- The `crab` stage shows the Mega Crabby, today a secret boss, as if it were the Coast's boss.

The finale is a joke and can stay as one. The two missing islands are a real gap: everyone who finishes the game played
them.

**Fix:** a decision (section 4, D6).

### B1. The Evil Monster's shard: two versions of the lore

- [story](../story/story.md) says "the Evil Ship's pilot found one like the rest". The films agree: in `fury` the Evil
  Ship grows, in `shrink` it shrinks (shard 3 has no `normal`: the ship itself is drawn small).
- [flappy-prequel](flappy-prequel.md) (approved 2026-11-04) says the Evil Monster does NOT grow from its shard: it
  uses it to POWER its ship and fortress, the one boss that breaks the giants-and-fury rule, and `fortaleza_malvada`
  is a rematch.

The prequel's "lore fix" was never applied.

**Fix:** a decision (D3).

### B2. The intro's first scene vs. the prequel's ending

- The intro opens on "an ordinary day" between Flappy pipes, then the glint, then a flight across the sea to the volcano.
- The prequel ends over the fortress island's quarry, where the monster first sees the glint.

Once the prequel exists, the intro's opening must start at the quarry (planned: prequel Plan 7). Until the prequel is
finished, the current opening is the right one. **Dependency, nothing to do now.**

### B3. The Metronome Golem breaks the bosses' rule

Every boss is a NORMAL enemy grown by a shard or a splinter (the Evil Monster aside, B1). The Golem is "a stone
metronome that floats" with no small version and no shard. If the Starway joins the story (D1) it needs one.

**Proposed:** the Starway's **metronome platform** (an object of the island) is its normal form: a splinter made it
grow, wake up and keep the island's beat.

### B4. The fight inside the Mirror's mind has no meaning in the timeline yet

- The user's decision on `mente-del-espejo-jefe` was "the mirror ends broken".
- The ending film shows the mirror WHOLE, with the Reflection sealed in it.
- The mind fight now has you, the Mirror, beating the monster. When it falls, the black boxes leave the faces
  (`level.mmUncovered`) and glass shards fly.

Placed after the ending as it is, it would undo the ending (the Reflection breaks out). It needs a meaning (D2).

### C. Stale docs (fixed with the rest)

- [story](../story/story.md) "The secrets": only the crown and the amulet are named. Today there are 5 splinters, the
  theft takes all of them (the code is generic) and the Mother Mole is still to come.
- [groovecrab](../bosses/groovecrab.md) line 6: the same ("the crown and the amulet").
- [story](../story/story.md) "Premise": the Evil Ship line (B1).
- The scene id `seven` in the ending ("all the shards") is from when there were 7. Cosmetic; ids are never renamed.

## 3. Proposal: one timeline where everything fits

```
PREQUEL (Flappy campaign)  Valley → … → the quarry: the Evil Monster falls, the monster sees the glint
INTRO                      the mirror, the crash, the Reflection steals the flap, the shards, the fury, on foot
                           → TUTORIAL (offered here: learning to move without the flap)
ISLANDS 1-8                bosses and shards; secret exits → splinter bosses (5, the Mother Mole will be the 6th)
CHASE · LAIR · MIRROR      the centre shard
ENDING                     mirror whole, Reflection sealed, flap back, the wave shrinks every grown boss
                           (all the splinter bosses found, too), credits
POST-GAME (the flap is back: the map lets you FLY)
  · THE STARWAY            an island above the clouds, reachable only flying. A splinter shot UP when the mirror
                           broke and woke the island's metronome: the Metronome Golem. Its splinter = one more
                           piece for the disco ball (rhythm: the Groove wants it most)
  · THE GROOVE → MASHUP    with every splinter (the Starway's included): the theft, the Groove, the regrow, the
                           Mashup, the true ending
EPILOGUE                   THE MIRROR'S MIND (D2): the Reflection, sealed in the glass, relives the journey wrong;
                           the real monster appears only as shadows it cannot reach; El Monstruo, the fight seen
                           from its side
```

Why this order:
- The Starway is all floating islands over a cloud sea. Putting it after the flap returns gives the saved idea
  "after the ending the player could FLY to secret places" ([story](../story/story.md), open ideas) its first real
  use. And it needs no new shard: the main story, the films and the mirror art stay at 8 shards.
- The Starway and the Groove are the two rhythm places of the game. A splinter that keeps a beat is the piece the
  disco ball wants.
- The mind levels are told from the Reflection's side and can only happen once it is back inside the glass: after the
  ending. As the last thing (after the true ending, or after the ending if the player skips the secrets: D2), it closes
  the user's own idea, "the Mirror always wanted to be the monster".

What it costs (none of it is built):
- **Starway:** a map node and a sky path that open after the Mirror (a flying hop, like the cannons).
- **Starway:** a 6th splinter in `collectibles.json` (the Golem drops it) and its worn piece (a tuning-fork pendant?).
- **Starway:** 2 more normal levels, if it must look like a full island (today: 2 levels + bonus + boss).
- **Groove gate:** it counts `kind = 'splinter'` by itself, so the Starway joins it with no code. The order on the
  map must be Mirror → Starway → Groove.
- **Mind levels:** a node (the mirror in the crater?) that opens when D2's condition is met. They are already chained
  (`nextLevel`).

## 4. Decisions for the user

| # | Question | Options (recommended first) |
|---|---|---|
| D1 | **Where does the Starway go?** | **a.** post-game sky island, reached flying once the flap is back; the Golem holds a splinter for the disco ball · b. a 9th main island before the volcano with a 9th shard (reached by a cannon to the sky; the mirror is re-cut into 9, every film gets one more boss) · c. leave it outside the story (online / a public Free Play) |
| D2 | **What is the Mirror's mind in the story, and what does winning El Monstruo mean?** | **a.** the epilogue after everything: winning in its mind, the boxes fall and it sees the faces as they are: it lets go and becomes only a reflection (the static clears; the glass stays whole: no contradiction with the ending) · b. the same epilogue, but the glass CRACKS at the end: a hook for a sequel (the user's earlier "the mirror ends broken") · c. a nightmare before the final fight, from the volcano |
| D3 | **The Evil Monster's shard** | **a.** the prequel's version: it does not grow; the shard powers its ship. In `fury` the ship lights up and roars instead of growing; in `shrink` it sputters and drops back to a plain junk ship · b. keep the current version (it grows like the rest) and drop that line from the prequel |
| D4 | **The tutorial** | **a.** offered after the intro, on landing in the Meadow · b. keep it before the intro (a "dream" of moving on foot) |
| D5 | **The Mother Mole** (6th splinter boss, planned) | still wanted? With D1a the Starway's splinter comes first; the Mole can wait |
| D6 | **The credits** | **a.** add the Jungle and the Frozen Coast to the medley and the live stages (the music and the scroll are recomputed from data); keep the comic finale · b. also change the finale so the Mirror ends inside its frame, as in the ending |

## 5. What can be fixed now, without any decision

1. A1: the Coast and Caves castle art (Pufferfish, Hopper) + regenerate `overworld.json`.
2. A2: `shards.json` `normal` for shards 2 and 6.
3. A3: the Queen, Scorpion and Tifón in the ending's shrink (`CRAB_ART` → `secretBosses`).
4. C: the stale lines in [story](../story/story.md) and [groovecrab](../bosses/groovecrab.md).

Then, per decision: D4 (small), D3 (the two film scenes + the story line), D6, D1 and D2 (each a small project of its own).

**Only a person can judge:** every film after these changes (nothing in the films is verified by watching), and the music
of any new film scene (verified by numbers only).

## 6. The user's decisions (2026-12-18)

| # | Decision |
|---|---|
| D1 | **The Starway is a 9th island, but with NO relation to the shards or splinters**: something different. It cannot be post-game, because by then the monster can fly and its levels are made for one that cannot. Its boss needs no normal version. |
| D2 | **a.** Winning El Monstruo, the Mirror lets go and stays inside a WHOLE mirror. |
| D3 | **a.** The Evil Monster's shard only powers the ship. |
| D4 | **a.** The tutorial is offered after the intro. |
| D5 | **No** Mother Mole (discarded). |
| D6 | **Yes**: the Jungle and the Frozen Coast in the credits, and the finale changed. |

**Built the same day (0.5.296):**
- A1: Pufferfish and Hopper castles.
- A2: their "normal" sprites.
- A3: the Queen, Scorpion and Tifón shrink.
- A4 / D4: the tutorial after the intro.
- D3: the ship lights up / sputters, `shards.json` `powers`.
- D2: `mmLetGo`, the colour comes back.
- D6: 10 credit stages, the medley with jungla_1 / montana_1 / nieve_1, and the finale into the mirror.
- C: the stale docs.

B3 no longer applies (D1: the Golem needs no normal form). A5's Mega Crabby strip stays: it is the credit of
its music's motif. The `bola` strip still shows the Icy Mega Crabby under the Snowball Boss's music (left as is).

## 7. Still to decide

### The Starway, 9th island without shards: a proposal

**Why the monster goes there (something different from the mirror):** the map already has CANNONS between islands
(the comic crossing). Proposal: one cannon fires too high. The monster sails up through the clouds and lands on the
Starway, an island floating in the night sky whose stars and crystal keep a beat. On foot again, it has to find the way
back down. The Metronome Golem is not a grown enemy but the island's GUARDIAN, the stone metronome of the Sanctuary of
the Beat. It keeps the island in time and blocks the way down. Beating it opens the way down (a falling star, a beam or
a cloud stair to the next island). No shard, no splinter, no fury: a detour with its own music.

**Where:**
- **Proposal: between the Caves and the Volcano** (it becomes world 8, the Volcano world 9). It is the last breath
  before the end, the night sky before the eruption, and the hardest rhythm levels fit there.
- **Alternative: between the Frozen Coast and the Caves.**

Either way it is an INSERTION: saves count worlds by position. The Jungle (0.5.99) was inserted the same way, and
`story-mode` keeps the rule used then. The `open` flags carry it.

**What it needs:**
- `Worlds.LIST`: one entry with `via_estelar`, `pulsar`, bonus `escenario_estelar`, boss `santuario_del_compas`.
- Its map island in the sky, and the cannon that overshoots (`make_overworld.py`).
- The intro card already exists (`Worlds.INTRO.estelar`); a `map_estelar` track would be new music.
- Any film or map scene for the overshoot (no text, as always).
- The films need nothing: the Starway has no shard, so `fury` / `shrink` / the wave skip it.
- **Two levels only** today (the others have 3-4). Either it stays a short island, or one or two more are made.

**Questions:**
1. The cannon overshoot as the reason, or another idea?
2. Before the Volcano, or between the Frozen Coast and the Caves?
3. Two levels, or one or two more?

### Where the Mirror's mind opens on the map

Proposal: a secret node at the crater, from the Volcano's castle, that opens after the ending (`Worlds.secrets`
entry with `after = { 'ruta_del_espejo' }`, its path in the map generator). It is played as one node: the mind level
chains into El Monstruo (`nextLevel`). Alternative: after the true ending (the Mashup).

## 8. The user's answers to section 7 (2026-12-18) and what was built (0.5.297)

The user: **yes to the cannon, before the Volcano, make 2 more levels**, and **yes to the crater node**. The film had
to be "clearly a really tuff cinematic, even better than the earlier ones, with shots from different perspectives".

Built:
- **The Star Island**, world 8 of `Worlds.LIST`:
  - its levels: Las Nubes de Cristal (new), Púlsar, El Observatorio (new), Vía Estelar; boss El Santuario del Compás;
    bonus El Escenario Estelar;
  - old saves: `Save.VERSION` 5;
  - on the map: a sky island over clouds in the south-west, the Caves crossing that fires too high (`high`), its map
    music `map_estelar`, its cartridge label;
  - [story](../story/story.md#the-star-island-world-8-2026-12-18), [estelar-levels-2](estelar-levels-2.md).
- **The epilogue:**
  - the crater node (a secret of the Volcano, after the Mirror);
  - its two levels chained inside the story (`nextLevel` keeps the story context);
  - the film "Al otro lado del cristal" ([cinematics](../story/cinematics.md)).

Only a person can judge: the feel of the two new levels, the film, the new map music and the film's music (never
listened to).
