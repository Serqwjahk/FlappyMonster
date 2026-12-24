# Online Flappy: a third mode, "The Crown"

**Status: PROPOSAL (2026-12-24), waiting for the user. Nothing is built.** Parent: [flappy-online](flappy-online.md). The user asked
for it on 2026-12-24: "añade el segundo modo que propones y piensa en otro mas".

## Why this one

The two modes that exist are flown side by side: in Clean Flight each player looks after their own points, and in Last One
Flying each one after their own hearts. In neither can a player DO anything to another. The Crown is the one where
players chase each other, and it gives the special attack a use between players.

## How it is played

- A crown floats ahead of everybody at the start. Whoever touches it first wears it.
- **Wearing it gives 10 points per second**, counted in the game's normal score.
- **It is stolen with the special attack:** a burst that touches the wearer passes the crown to whoever fired it. The wearer is not
  pushed or hurt, and cannot be robbed again for 1.5 s.
- **It is dropped** when the wearer is hit, gets trapped or falls. It floats where it was, moving with the camera, and the first
  to touch it takes it. Whoever dropped it has to wait 1 s.
- Nobody is eliminated: the 3 lives and the return in mid-air are the usual ones.
- **Most points at the goal wins**; those who arrive rank above those who do not. A tie goes to fewer hits, then shared.

| What | Points (to tune) |
|---|---|
| Wearing the crown | 10 per second (a stage lasts 69–133 s) |
| Wearing it when crossing the goal | 100 |
| Motes and charges | what they give today |
| Clean flight, cages | nothing: here the crown is what matters |

## What the player sees

- The crown on the wearer's head, for everybody, and an arrow at the edge of the screen when it is off view.
- The panel at the top: "{name} has the crown" or "The crown is loose!". The score at the left is the only one, as in
  Clean Flight.
- The results: points, and seconds each one wore it.

## Why it should be fair

- Charges are already each player's own copy, so everyone has the same chances to steal.
- A burst needs a charge, so the crown cannot change hands all the time. The 1.5 s of protection avoids ping-pong.
- The wearer is the target of everybody and has to fly the same gaps, so leading has a price.

## What has to be built

1. The mode file `crown`, on top of `FlightRules.lua`, for the 18 stages without a boss.
2. The crown as an entity: loose, worn, dropped. Its sprite and two sounds (taken, lost).
3. Bursts that touch a player: today they pass through everybody. The server decides the hit **where the shooter saw the
   wearer**, as hazards do since 0.6.53.
4. The crown on other players' heads (one more field in the snapshot, so a new protocol).
5. Tests: the rules without a server, and a real round with bots that fire at the wearer.

**Main risk:** with lag, a burst can look like a hit on one screen and a miss on the other. The server's word counts and the
crown only moves when it says so, so the thief would see it arrive a moment late.

## Alternatives considered

| Idea | Why not first |
|---|---|
| **Relay in teams** (two teams, one flies while the rest watch) | most of the time is spent watching |
| **Cage hunt** (most cages wins) | 3 cages per stage are too few for 8 players |
| **Bomb** (the same as the crown but losing points) | the best way to play would be to stay away from everybody |

## To decide (the user)

Build it, yes or no? If yes, the points above are the starting values.
