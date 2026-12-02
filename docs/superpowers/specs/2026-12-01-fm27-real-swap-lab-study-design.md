# Study design: two real players exchanging slots, with their own attributes

Written 1 December 2026, for FM27 Match Lab (`~/Github/Fm-Match-Lab`). Nothing here is run. It follows the lab's Study 35 and is to start after that study's Part D has finished and been written up, since its Part B below depends on what Part D shows.

## 1. The question

Study 35 found that a player's position ratings cost little: at most about 0.9 attribute points for the slot's own rating and about 0.3 for each group of ratings around it. If the lineup app takes that up, its factor for a player with no rating at all in a slot goes from ×0.10 to about ×0.91.

After that change, the only thing in the app that keeps a centre back out of the striker's slot is its rating of his attributes for the slot's role. That rating comes from forum tests of attribute weights, and nothing has compared it with the engine for a player moved to another position.

**The question: when two real starters exchange slots, each with his own attributes, what does it cost, and does the app's rating predict it?**

## 2. Why this is the gap

- **Study 35 levelled every attribute to 12.** That was right for its question: it measures the position rating alone. Its Part D exchanges two levelled players' ratings and feet, so it checks the rule for ratings and nothing about attributes.
- **The app decides "play this man there".** That is a rating and a set of attributes moving together. The two costs have never been measured in one replay.
- **The mistake would be large and visible.** With mild familiarity factors, a small error in how the app weighs attributes by position puts players in the wrong slots across the elevens, Depth, Scouting and the picker.
- **The lab can now make the move.** Part D found that exchanging lineup places does not move players on the pitch, and that exchanging what tells two players apart does. With levelled squads that was ratings and feet. With real squads it is everything about the player.

## 3. What the study measures

1. **The cost of each swap** in expected points a game, against the unchanged match on the same seeds, with the squads as saved.
2. **The same swap with ratings only:** the two players exchange their position ratings and feet and keep their own attributes. This is Part D's swap on real squads, and it separates the rating's share from the attributes' share.
3. **The same swap with attributes only:** the two exchange everything but their position ratings and feet. Each then plays his own slot with the other man's attributes and his own ratings.
4. **Whether 2 and 3 add up to 1.**
5. **What the lab's own figures predict** for each swap: Study 35's rule for the ratings, and Study 13b's attribute values by position for the attributes.
6. **What the app predicts.** The app works this out itself, from a file the lab writes (section 6).

Out of scope: the goalkeeper (no swap involves him), and players who are not starters.

## 4. Matches and swaps

Study 35 Part D's matches: 19 saved matches from the two saves, the squads **as saved, not levelled**. Every player of the team is put at 100% condition and sharpness and 0 jadedness, so that fitness does not move with the swap. The assistant manages.

Six swaps where the XI allows them, found as Part D's `find_pairs` finds its four:

| Swap | Why |
|---|---|
| a full back and the winger on his flank | Part D's; near |
| a centre back and a defensive or central midfielder | Part D's; near |
| a central midfielder and an attacking midfielder | Part D's; near |
| a winger and the striker | Part D's; near |
| a centre back and the striker | far: the case the app must never get wrong |
| a full back and a central midfielder | far, across lines and strips |

The two far swaps matter most. A near swap may cost less than a run of this size can see.

## 5. Design

### Part A: the swaps

For each match and each swap, three arms and the unchanged match, all on the same seeds:

- **Whole:** the two players exchange everything the host writes for a player that belongs to the man and not to the slot: every attribute, the position ratings, the feet, and the profile (personality and hidden attributes, traits, height and weight if they are written). Each man then plays the other's slot, with the slot's role and instructions as saved.
- **Ratings only:** position ratings and feet, as Part D.
- **Attributes only:** the rest.

**Size.** Part D took 125 seeds a match, about 2,400 pairs a swap, and detects about 0.04 expected points. Here the Whole arm of a far swap should cost well over that, and a near swap may not. 200 seeds a match gives about 3,800 pairs an arm and detects about 0.03. Six swaps, three arms and the unchanged match on 19 matches come to about 72,000 replays, nine hours on six workers. If that is too long, run the Whole arm of all six swaps and the other two arms of the two far swaps first (about 42,000), and add the rest if the far swaps show attributes and ratings not adding up.

**The value of an attribute point** in this run comes from Study 34, which uses the same matches unlevelled, or from Study 31 Part A (0.034 expected points for one point on every attribute of an outfield starter). Each cost divided by it is in attribute points, counted over the two players together.

**The pilot** checks, in the engine's input, that the written values are on the right two players; that every swapped replay differs from the unchanged one; and, as Part D did for its fix, that a move really happens: one check swap of the goalkeeper and the striker (Whole) must concede clearly more.

**Report,** for each swap and arm: expected points, expected-goal difference, goals for and against, possession, the two players' minutes, and the cost in attribute points; the sum of the two part arms against the Whole arm; the lab's prediction from Study 35's rule and Study 13b's values beside the measured cost.

### Part B: starters whose two positions differ (only if Part D calls for it)

Study 35 measured starters whose positions differ in and out of possession at 1 in both ratings: 1.64 attribute points (SE 0.40), against 0.9 from the rule and 0.80 for an ordinary starter at 1. The difference is not solid (t −2.2).

**Run this part only if Part D's centre back and midfielder swap, which moves a player into such a slot, costs more than the rule predicts by two standard errors or more.** Otherwise say in the findings file that it was not needed.

- **Matches.** Study 35 Part A's, levelled to 12, on the user's tactic and on one preset whose shape in and out of possession differs for four or more starters (Study 17 used Fluid Counter-Attack and Vertical Tiki-Taka), so that the result is not about two players in two roles.
- **Draws.** For each starter whose positions differ, the pair of ratings together: both 20, in possession 1 and out 20, in possession 20 and out 1, both 1 (one quarter each). For every other outfield starter, the slot's rating 20 or 1 (one half each). Attributes +3, unchanged or −3 as before.
- **Size.** Both at 1 is drawn a quarter of the time, against a sixteenth in Study 35. 15,000 replays brings its standard error to about 0.2 attribute points and the difference from an ordinary starter to about 0.25.
- **Report:** the four cells for a split starter, the ordinary starter at 1 beside them, the two tactics apart, and whether one phase at 1 costs half of both or all of it.

## 6. What the app needs back

**A findings file** in the lab's `docs/app-findings/`, in its usual layout, with:

- **Each swap's cost,** Whole, Ratings only and Attributes only, in expected points and in attribute points, with standard errors, and whether the parts add up.
- **Measured against predicted** from the lab's own figures, swap by swap, and whether Study 35's rule with Study 13b's values is within two standard errors.
- **A plain statement** of whether a real player moved far out of position costs what his attributes and ratings say, more, or less, and by how much.
- **Part B's result,** or that it was not needed.
- If Part B ran: the rule for a slot whose two positions differ, replacing the "0.5 × each phase" line of `2026-12-01-position-familiarity-all-ratings.md`.

**A data file for the app's own prediction,** written to the study's folder under the lab's git-ignored `runs/` and named in the findings file: `swaps.json`. No names of players or of the manager, as the lab's rules require: players are numbered within their match. For each match:

- the eleven slots, each with its position in possession and out, and the role in each phase as the lab's tactic catalogue names it;
- the eleven starters, each with every attribute by name (visible and hidden, on the game's 1 to 20 scale), his fourteen position ratings by position, both feet, his height, age and current ability if the save holds them, and the slot he plays;
- each swap: the two starters, and the measured cost of each arm with its standard error.

The app reads that file, rates each man in his own slot and in the other's with its standard rating profile, once with its present familiarity steps and once with Study 35's rule, and sets its predicted change beside the measured one. That comparison is the app's work and is written up in the app's notes, not in the lab.

**The parameters this bears on:** `familiaritySteps` and the rule that would replace them; the standard `RatingProfile`'s attribute weights by position and role (a failed check does not say which weight is wrong, only that the app must not lean on them for far moves); `depthCoverFamiliarity` and `depthSolidFamiliarity`; and the weights that blend the two phases if Part B runs.

**What would not change the app:** a swap whose measured cost and the app's prediction differ by under about 0.6 attribute points over the two players together (0.3 a player, the app's tolerance).

## 7. Limits

- **A swap moves two men at once.** It gives the sum of two costs, not each one. The Ratings only and Attributes only arms split it by kind, not by player.
- **Fitness is set to full** for the whole team, so the saved match's own tiredness is not in it.
- **Roles stay with the slot.** A centre back at striker plays the striker's saved role, which the app would also give him.
- **Six swaps on two saves.** A swap that is cheap here may not be cheap for another pair of players; the app's prediction is tested on these pairs only.
- **Tactical familiarity is as saved.** If a player's position ratings feed it over weeks, a single match does not show that.
