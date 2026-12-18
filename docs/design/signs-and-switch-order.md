# Switches used too early, and signs that show what they talk about (2026-12-18)

**Status: PROPOSAL, waiting for the user's choices** (the questions at the end). Asked by the user after playing 6-1
`fabrica_criogenica` (points 4 and 8 of their notes; the bugs of that round are in
[level-rework-2026-12](level-rework-2026-12.md) § 17).

## 1. The problem

A level needs the player to go back to a switch (the sluice of 2-1, the control room of 6-1, the wreck of 2-4...).
Players press every switch they find, by instinct, so they press it BEFORE they meet the thing it solves: when they
arrive, the way is already open, the sign that explained it makes no sense and they never learn what happened. The
answer so far (suspicious sand, the key, the key door, 2026-12-16) works, but the user does not want to repeat that
formula in every level: "other ways, similar in concept but original".

In 6-1 the control room is on the only way to the dock, so nearly every player presses it first.

## 2. Ways to get the same result (for any level)

Each one makes sure the player meets the PROBLEM before the SOLUTION, or understands the solution when they use it.

| # | Idea | How it works | Cost |
|---|---|---|---|
| A | **The problem is on the way, the solution behind it** (geography) | the route reaches the obstacle first; the switch is only reachable FROM there (a one-way drop, a climb that starts at the obstacle, a door that opens from its side). For 6-1: the inside route comes out at the DOCK at sea level, and the roof with the control room is only reached by the ledges up the outside wall, which start at the dock | level data only |
| B | **The switch shows what it does** | pressing an important switch moves the camera to what it changed for a moment (the dock gun firing, the gate opening) and back. Even pressed early, the player SEES the effect and knows where to go | the camera system of § 3 |
| C | **Early is harmless and visible** | the effect is temporary (the 6-1 ice lasts 18 s): pressed early it fades before the player arrives, so they must come back; with B they know why | already true in 6-1 |
| D | **A part that lives at the problem** | the machine is broken: its missing part (a fuse, a crank handle, a valve wheel) lies at the obstacle and must be carried to the switch. Same family as the key, but the object is part of the machine and is found where the machine is needed | a new carryable + a socket (generic: "Activator that needs an item") |
| E | **The switch needs the lesson** | the switch is reachable only with the mechanic that the obstacle teaches (cross frozen water to reach it, ride a penguin sled to it...) | level data only |
| F | **The switch is dead until the problem is seen** | an Activator with power only after the player passes a trigger zone ("the power comes back when you see the dock") | invisible logic: probably confusing, not recommended |

Recommendation: **A as the rule for level design** (no new code, nothing to learn), **B for every switch that changes
something out of sight**, D now and then for variety. C comes for free.

## 3. Interactive signs and short camera moves (the user's point 8)

The user's proposal, with what it needs:

- **Two kinds of sign.** NORMAL (as today: the text appears when you come near). IMPORTANT: walking past shows only an
  **interact prompt** (the button icon of the current device, pulsing, plus a "!" over the sign); pressing it starts
  a short scene.
- **The scene:** the game pauses (single player), the camera glides to one or more points the sign names, stays a
  moment on each, and comes back. The text is drawn as part of the HUD (a dialogue box at the bottom, the sign's
  style), so it stays readable wherever the camera is. A button skips it; the sign can be replayed.
- **What it shows is chosen per sign** (the user: do not do it blind): the sign's props get a list of camera points
  (picked in the editor like a conveyor's `corner`) and the time on each. Each sign that needs one is reviewed first:
  where it is, what it explains, what the player must see (and what NOT to give away: show the closed door, not where
  the bomb is).
- **The same camera move for B** (a switch showing its effect): an option per Activator link, "show when pressed".
- **Interact button:** UP, as in many platformers (it is already "grab"; the sign takes it only when nothing
  carryable is in reach). In the touch layout, the same button as grab.
- **Online:** the world cannot pause. Proposal: the scene is local (only that player's camera moves), the player is
  frozen and cannot be hurt while it plays, and others see a small "reading" icon over them.
- **Later:** the same system can drive NPCs (a character you talk to, who shows you something).

## 4. Questions for the user

1. For 6-1, which fix: **A** (the dock first, the roof only from the dock), **A + B**, or another?
2. Interactive signs: build them as in § 3? Online as proposed (local scene, player frozen and safe)?
3. Interact button UP, or a new button?
4. After that, a review of every existing sign (where, what it explains, whether its target is visible) before
   choosing which become important ones.
