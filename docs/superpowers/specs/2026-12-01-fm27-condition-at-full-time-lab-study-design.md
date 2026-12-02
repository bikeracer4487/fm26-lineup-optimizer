# Study design: how much condition a player loses in a match

Written 1 December 2026, for FM27 Match Lab (`~/Github/Fm-Match-Lab`). Nothing here is run. The lab's condition and sharpness findings name this as not answered: it "needs the host to report each player's condition at full time" (`docs/app-findings/2026-12-01-condition-sharpness.md`, "Not answered"). This design asks for that reading and says what the lineup app would take from it.

## 1. The question

The app plans five fixtures ahead. For every fixture after the first it has no imported condition, so it works one out: the player's condition now, less what the matches before cost him, plus what the days between give back. The cost of a match is

    condition lost = matchConditionCost × positionConditionLoad[position] × (1 − (Stamina − 10) × staminaCostPerPoint)

with every player assumed to play `assumedMinutes` (`FitnessProjection.afterMatch`).

**The question: how much condition does one player lose in a match, by his position, his Stamina, his minutes and the condition he started at?**

## 2. Why this is the gap

- **None of the three numbers has FM27 evidence.** `matchConditionCost` is 0.25 (carried over from FM26: 100% to about 75% over 90 minutes). `staminaCostPerPoint` is 0.015, this app's guess. `positionConditionLoad` is 0.2 for the goalkeeper, 0.8 for a centre back, 1.2 for full backs, wing backs and the defensive midfielder and 1.0 for everyone else, carried over from the old app's code.
- **What they feed is now measured to a tenth of an attribute point.** Study 31 gave the cost of starting at each condition (1.1 attribute points at 90%, 2.1 at 80%, 3.2 at 70%), and the app built it on 1 December 2026. For the second to fifth fixtures of a plan that cost is read at a condition these guesses produce.
- **How much an error matters.** Recovery closes most of a gap: on the app's present recovery curve, a player who ends a match ten points of condition lower than the app expects is about four points lower two days later and two points lower three days later. That is 0.2 to 0.5 attribute points at the next kick-off, at or over the app's tolerance of 0.3, and it can put him on the other side of the 85% line (`conditionFloor`). The carried-over position loads alone put a full back ten points below a centre back at the whistle. So the study changes the app only if the real figures are off by about seven points or more for some players, and mostly for fixtures two or three days apart. That is plausible and not known.
- **It decides rotation.** Who the planner rests on Saturday so that he is fit on Tuesday comes from this formula and the recovery that follows it.
- **Replays carry the answer already.** Every replay plays the whole match for 22 or more players. The reading needs no new kind of experiment, only for the host to report it.

## 3. What the study measures

For every player who takes the field, in every replay:

1. His condition at kick-off (after preparation), at half time if that is cheap, and at full time or when he leaves the pitch.
2. The minutes he played, and the minute he came on or went off.

From those:

3. **The loss over a full match for an outfield starter,** in points of condition, and whether it is the same number of points from any start (100, 90, 80, 70%) or a share.
4. **By position:** each of the thirteen outfield positions and the goalkeeper, against the average outfield starter. For a starter whose two positions differ, by both.
5. **By Stamina:** the loss for each point of Stamina, and whether it is a straight line from 5 to 20. Work Rate and Natural Fitness the same way, since they may stand in for Stamina (Study 28 found Natural Fitness does nothing in a match; this checks it for condition).
6. **By minutes:** whether the loss is in proportion to minutes played, and whether a substitute loses at the same rate as a starter.
7. **By tactic:** whether the user's tactic, Gegenpress and a low-tempo preset differ, as a check on how far one set of numbers can be carried.
8. **Sharpness and jadedness at full time,** if the same record holds them: whether the match itself raises one or the other, and by how much for the minutes played. The app's `sharpnessGainPerMinute` (0.001 a minute), `sharpnessGainTaper` and `jadednessPerMatch` (60) rest on forum figures.

Out of scope: recovery in the days after (outside a single match), and what a lower condition costs (Study 31).

## 4. Part 0: find the reading and check it

- **Where it is.** The host reads condition from the player's record (profile field 15) before and after preparation. First find whether that record changes as the match is played. If it does not, the engine's condition during the match is somewhere else (the match shows it for every player on the pitch), and it has to be found. This is the lab's work and may be the larger part of the study.
- **The check against the game.** A saved match replayed on its own seed replays exactly. The owner plays or watches one match in FM27, notes from the game's screen the condition of five or six players at full time (two who played the whole match, one taken off, one who came on, the goalkeeper), and the replay of that saved match must give the same figures to the point. Without this check the reading is not to be used.
- **Also say** whether the figure at full time is what the game stores for the player afterwards, or whether the game adds something when the match ends (the app imports from FMRTE between matches, not at the whistle). If the owner's save can show it, the same players' condition in FMRTE straight after the match settles this.

If the reading cannot be found, say so in the findings file, and nothing below is run.

## 5. Part A: the main run

Study 31's random design on the two clubs' own squads, not levelled, with these draws for each starter in each replay, all independent:

| Factor | Levels and chances |
|---|---|
| Condition at kick-off | 100% (one half); 90, 80, 70% (one sixth each) |
| Stamina | as saved (one half); −5, +5 (one quarter each), held within 1 to 20 |
| Work Rate | as saved (one half); −5, +5 (one quarter each) |
| Natural Fitness | as saved (one half); −5, +5 (one quarter each) |

Sharpness as saved. Substitutes as saved, so that players who come on are read too. The assistant manages.

- **Tactics.** One run on each side's saved tactic, and one each on two presets that put players in the positions the saved tactics lack (wing backs, wide midfielders, a second striker), one of them high-pressing and one low-tempo. The XI is picked by position for a preset, as in the lab's tactic studies.
- **Analysis.** One regression of the condition lost on minutes played, the position, the three attributes, the condition at kick-off and the tactic, for starters who played the whole match; a second for everyone, with minutes. No expected points are needed: the outcome is read, not inferred.
- **Size.** Each replay gives eleven or more readings, and the reading has little noise beside a match result. 3,000 replays a tactic gives over 30,000 player readings and about 2,500 for each position a tactic uses. 9,000 replays in all, about an hour on six workers. If the pilot shows the loss varies little between seeds, a third of that is enough.
- **The pilot** checks that every replay gives a reading for every player who took the field, that no reading rises during play, and that the goalkeeper loses least.

## 6. What the app needs back

A findings file in the lab's `docs/app-findings/`, in its usual layout, with:

- **The loss over a full match for an outfield starter** of average Stamina, in points of condition with its spread over players and seeds, and the minutes it is for. This is `matchConditionCost`.
- **Whether the loss is points or a share** of the condition at kick-off. The app subtracts a fixed number of points today.
- **A figure for each position** against that average, with standard errors, and the positions that cannot be told apart grouped. This is `positionConditionLoad`.
- **The loss for each point of Stamina,** as a share of the average loss, and the range it was read over. This is `staminaCostPerPoint`. The same for Work Rate if it counts: the app has no such parameter and would gain one.
- **The loss by minutes,** for a starter taken off and a substitute brought on: the app assumes every starter plays `assumedMinutes` (90; Study 31 measured 93.8 with stoppage time for a fit starter) and does not model substitutes.
- **Whether tactics differ,** and by how much. The app has one set of numbers for every tactic.
- **Sharpness and jadedness at full time,** or that the engine does not change them and the game must do it afterwards.
- **What the check against the game showed** (section 4), figure for figure.

**The parameters this bears on:** `matchConditionCost`, `staminaCostPerPoint`, `positionConditionLoad`, `assumedMinutes`; and if point 8 has an answer, `sharpnessGainPerMinute`, `sharpnessGainTaper` and `jadednessPerMatch`.

**What would not change the app:** a difference under 3 points of condition between two positions or two tactics. Two days later that is about a point at the next kick-off.

## 7. Limits

- **The assistant manages,** so who is taken off and when is its choice. Minutes are a result here, not something set.
- **Written condition, Stamina, Work Rate and Natural Fitness** are not the player's own. A player written to 70% has not played the match that would put him there.
- **Two saves and three or four tactics.** Roles and instructions inside a position (a pressing forward against a target forward) are not separated unless the run happens to hold both.
- **Recovery is the other half.** The condition a player starts his next match at depends as much on `conditionRecoveryPerDay`, which no replay can measure.
