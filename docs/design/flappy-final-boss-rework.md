# The Flappy finale, reworked: the Contraption, the duel, the ending

**Status: APPROVED by the user on 2026-12-30 ("Aprobado, empieza con el final y el aviso"). Built: release 1 of 3 ([plan 1](flappy-final-boss-plan-1.md), 0.6.83) and release 2, the machine ([plan 2](flappy-final-boss-plan-2.md), 0.6.84), and release 3, the duel ([plan 3](flappy-final-boss-plan-3.md), 0.6.85). All built.** What exists today: [armatoste](../bosses/armatoste.md),
[flappy-campaign](../gameplay/flappy-campaign.md#the-oceans-boss-stage), [cinematics](../story/cinematics.md).

## What the user asked for (2026-12-30)

1. The machine redesigned: more hostile, more moving parts and weapons. Its attacks and movement depend on how the battle is going: the hits it took,
   how damaged it is and how many parts have blown up.
2. From half life on, a completely different way to attack it: no more bombs.
3. More mobile: "muchas veces se queda muy quieto y sus ataques no son tan ahogantes como deberian".
4. The duel (the Evil Monster with his umbrella): "bastante bien", but even more mobile and hostile; its attacks may be a bit easy; at times it should
   look like a bullet hell.
5. New attacks and effects in both.
6. Beaten in the campaign, the ending film starts when he falls into the void, not at the goal.
7. After the film and everything else, something announces that Adventure mode is unlocked.

**Goal:** the campaign's last fight feels like its climax: always in motion, visibly falling apart, never twice the same machine.

**It fails if**
- a hit could not be seen coming, or there was no way out of it (harder must come from pressure, not from surprises);
- losing its weapons makes it easier as the fight goes on;
- the player does not understand, without a text, that the bombs are over and the weapons are now the target;
- it drops frames on the Switch or a phone, or online players see different bullets.

**Not here:** the other five bosses, new music (`tuffi` and `evil_duel_boss` stay), the scenes of the film, the online ending.

## Why it feels still today

- It rests at one edge, swaying 46 px, and crosses only in the charge (1 attack in 4).
- It goes back to resting 1.2–1.7 s after nearly every attack, and attacks come one at a time (only the logs overlap).
- The hull has 3 drawings. No weapon breaks or stops working.

## Approaches for the second half

| | Trade-off |
|---|---|
| **A. Blow its weapons off (CHOSEN by the user)** | the damage is the fight: what you break is gone. The attacks that are left must get harsher to make up for the lost ones |
| B. Make it hurt itself: the saw stuck in the wall, its logs in the rotor | surprising, but harder to read and with more waiting |
| C. Break the armour, then hit the core up close | tense, but contact hurts: it could feel unfair |

Everything below, except the choice of A and the seven requests, is **Claude's proposal**. Numbers are starting values for Normal.

## Part 1: the machine

### Its new look

Still the junk of his five machines, now built to scare: a prow like a **jaw** with saw teeth that opens before it fires, two **headlights** as angry eyes,
exhaust pipes that spit fire, chains and patched armour plates. About the same size as today (384 × 336 px), so there is still room to fly around it.
Every weapon is a separate piece that moves on its own:

| Weapon | How it moves | Its attack |
|---|---|---|
| Cannon | a turret that turns to aim at you | volley, flak |
| Net launcher | rises out of the deck | nets |
| Saw | on a folding arm | charge, saw on a chain |
| Nozzle | a hose that snakes towards you | suck |
| Searchlight | hangs from a neck and swings | light |
| Rotor and engine | the last thing left; not a weapon to blow off | gale, logs, its last stand |

Each weapon is drawn **whole, hot, cracked and blown off** (a burnt stump that smokes and sparks). The hull has 4 states of damage: whole, dented, open, skeleton.
**The user sees and approves a preview of this art before any of it goes into the game.**

**Preview made and APPROVED on 2026-12-30 ("Aprobado, empieza con la pelea")** (`tools/art/bosses/make_armatoste_machine.py` → `FlappyMonster_pruebas/armatoste/nuevo/`: `vista_previa.png`, `en_pelea.png`, `movimiento.gif`). Decided while drawing it:

- The nozzle comes out of the open jaw like a **tongue**; the searchlight hangs from under the plate that falls at 75 %.
- In the second half a **grille** covers the engine until the last stand, and the searchlight is cold white: only what can be hit glows orange-red (besides the exhaust fire).
- The body stays about as big as today; with the tongue, the arm and the exhaust fire out, it takes up to about 520 × 410 px.

### First half (life 100–50 %): the bombs, as today but on the move

- **The way to hurt it does not change:** give it back its bomb, it stalls, burst.
- **It never parks.** It travels between points of its half of the arena and fires while it moves. It changes side about every second attack, over or under the player,
  with its lane drawn first.
- **Rests of 0.6–0.9 s**, and from 75 % on some attacks come in pairs (nets while the logs fall).
- At 75 % an armour plate falls off, and nozzle and searchlight appear under it.
- **New: flak.** Shells stop at a marked spot and burst into 6 pieces.
- **New: saw on a chain.** The saw shoots out along a drawn line and comes back.

### The turn (50 %)

He throws a bomb and it goes off in his hands: the bomb rack blows up and the engine catches fire. He gets furious; the jaw opens, and all the weapons come out glowing at once.
About 2.5 s, nobody can be hurt. It says "no more bombs" and "hit what glows" without a word.

### Second half (50–0 %): the weapons

- **After firing, a weapon overheats:** it glows for 2.2 s, with the gold mark every boss uses. Only then can it be hurt, and the machine does NOT stop meanwhile.
- **Your burst on a glowing weapon** cracks it (charge 1) or blows it off (charge 2 or more, or already cracked). Outside that time it clangs.
- **Each weapon is an equal share of the second half of the bar**, and the last share is the engine. A burst breaks one weapon at most.
- **A weapon blown off is gone:** its attack leaves the deck. It leaves a charge behind, so the player is never left without a burst.
- **The racket** keeps its reward: a returned ball cracks the cannon at any time (or the next weapon left).
- **More weapons lost, more fury:**

| Weapons lost | What changes |
|---|---|
| 0–1 | rests of 0.6 s; logs or gale over another attack |
| 2–3 | faster; pairs always; tilts and trails smoke; **fire vents:** the pipes throw columns of fire up and down, with a flicker first |
| 4 | **scrap raid:** it crosses along the top dropping pieces of itself on marked columns, always with a gap |
| 5: the last stand | only the engine, rotor and pilot. It ricochets around the arena, each line drawn first, throwing spirals of junk. After every 3 ricochets it hangs, glowing: the last burst |

Pairs are chosen from a written list of pairs that can always be dodged, never at random.

## Part 2: the duel

- **What stays:** how he comes back, the umbrella that stops everything, and the rally as the ONLY opening.
- **He never waits at an edge.** He flies between points all over the arena, and shoots or dashes from wherever he is. The rest between attacks drops from 0.9 / 0.6 s to 0.5 / 0.3 s.
- **What he has today, harder:** the thrust in chains of 2 (3 below half); the thrown umbrella leaves bullets along its way; the scrap comes with something else on top.
- **New attacks:**

| Attack | Rule |
|---|---|
| Spiral | he spins the umbrella over his head: arms of bullets that turn slowly; you go round with them |
| Curtain | he goes up and shakes rain out of the umbrella: rows of bullets with a gap that moves sideways |
| Cross | he dashes over you and leaves a line of bullets that opens to both sides a moment later |
| **The storm** (the bullet hell) | at 50 % and 25 % of his life, and once per round below half: he goes to the centre, the sky darkens, and for 7 s rings and spirals mix. Then, out of breath, he always serves the bomb |

- **Rules of the storm:** many bullets, but slow, big, all one colour, brighter than anything else on screen; there is always a path at least 1.5 times the player's body wide;
  nothing else attacks meanwhile. Before it starts, a gust pushes everybody out of the centre; bullets are born only at him, faint and harmless for their first 2 tiles. So the pattern never depends on where
  the players are, online included.
- **Kinder bullets:** those of the storm, the spiral, the curtain and the cross hit only the player's small inner box (new). His other shots keep today's outer box: that class is shared with other bosses.
- **The power-ups against those bullets:** racket and shield protect you (the bullet breaks on you), but nothing goes back to him; the burst passes through them and the decoy does not attract them.
  His single shots (pinwheel, the thrown umbrella's) can still be returned with the racket for 1, as today: the rally is the only opening for the burst.
- **Difficulty:** Easy has fewer arms and wider gaps; Hard and above, more arms. The path always exists in the five difficulties (the campaign has three; Free Play and online, five).

## No hit skips a part

A full burst can take 5 of the machine's 14 or of the duel's 9. So the damage of one hit stops at the marks where the fight changes: the machine's 50 %, and the duel's 50 % and 25 %. A strong player gets
there sooner, but everybody sees the turn and both storms.

## Effects

Sparks and fire on whatever is cracked, heat glow, shell flashes, pieces that fall into the quarry, a short freeze and shake when a weapon goes, trails behind his dashes, the sky of the storm. New sounds for:
weapon hot, weapon blown off, flak, chain, fire vent, storm start. No sound or look carries information alone: every warning has both.

## Length

About 2 min for the machine and 1 min 45 s for the duel in Normal, near today's 200–265 s: harder, not longer. `bossPar` is set again from the test pilot's times.
Dying brings you back in the air as today; the machine keeps its damage.

## The ending

- **In the campaign** the stage ends when he drops into the quarry: the thud, a white flash and, straight away, the film, whose first scene already is that fall. No "LEVEL CLEAR", no flight to the goal.
- From the last hit on, nothing can hurt the player.
- The film plays the FIRST time only, as today. On a replay: thud, victory pose, results.
- **Free Play and the boss tests:** he falls and the stage ends, no film. **Online** keeps the goal: arriving there gives out the places.
- What is drawn from the machine elsewhere follows the new design: the film's falling pieces, the bottom of the quarry (seen again in Adventure's intro), the map's boss icon and the achievement's icon.

## "Adventure unlocked"

After the film and the results, a screen of its own:

```
              ✦        ✦                         1. a gift box drops, bounces, shakes
        ¡MODO AVENTURA DESBLOQUEADO!             2. it bursts: confetti, fanfare
                 ┌────────┐                      3. a padlock breaks, and out comes the
                 │ island │                         world map of the six islands
                 └────────┘                      4. the line, then the two buttons
        El Monstruo Malvado sigue ahí abajo…
        [ EMPEZAR LA AVENTURA ]   [ LUEGO ]
```

- **Start** goes to create an Adventure save (today's next step). **Later** goes back to the Flappy map.
- It appears once, only when Adventure really opens. If the game is closed before it is seen, it appears the next time the main menu opens.
- The Adventure button in the main menu says **NEW** until it is entered for the first time.
- The debug menu's film test gets it too: whoever already has Adventure open (the user) would never see it otherwise.

## How to deliver it

Three releases, each playable by itself:

1. **The ending and the announcement** (small; does not depend on the fight).
2. **The machine:** art preview → the user's ok → the fight.
3. **The duel.**

## For whoever builds it

- Shared simulation, golden rule 1: SP, server and client. New packed fields → `Protocol.VERSION` + 1. `AdventureState` already ends a level by its boss (`endOnBoss`); the zone clears when he
  starts to fall, so it must wait for the thud.
- **Hundreds of bullets must not be hundreds of entities in the snapshot:** a pattern that server and client work out from a few numbers (which pattern, when it started, seed, origin).
- `armatoste.lua` is already 778 lines: the second half goes in a part of its own, like the duel.
- Online, a weapon's strength grows with the number of players; today's rule for the duel's target stays.
- **Tests:** `armatoste_rules` gets a case per new rule; for the storm, a check on several seeds and the five difficulties that a path always exists; its pilot must still win `pelea`; plus `boss_frames`
  for the looks, a perf scene for the storm, `online_boss` with 2 and 8 clients, and `story_film`.
- **Left to the builder:** exact numbers, the points of the routes, the list of pairs, the order of the decks, file names.
- **Only the user can judge:** the art, how hard it is, whether the turn is understood, the sounds.
