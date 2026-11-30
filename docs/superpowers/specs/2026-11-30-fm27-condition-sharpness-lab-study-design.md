# Study design: what one player's condition and sharpness are worth, measured with FM27 Match Lab

Written 30 November 2026. Nothing is run or built yet. The tool is FM27 Match Engine Laboratory (`~/Github/Fm-Match-Lab`, MIT licence, caiograco289), which loads FM27's own match engine from the owner's Steam install and replays saved matches outside the game.

## 1. The question

When the app picks a lineup it multiplies each player's slot rating by a factor for his condition and one for his match sharpness on the day (`EngineParameters.conditionCurve` and `sharpnessCurve`, design section 8.5). Those factors decide every close call the owner sees: whether a first choice at 83% starts ahead of a fully fit backup, which players the planner rotates, what the Rest advisor says, and who gets a sharpness fixture.

The question: **for one player, how many points a game does each level of condition and sharpness cost, and how does that compare with a point of his rating?**

## 2. Why this is the gap

- **They are the largest effects measured in FM27.** In the lab's Study 5, a whole squad at 50% sharpness lost 1.03 points a game and at 80% condition 0.80. No attribute change comes close.
- **The app's factors are derived, not measured.** Every test so far changed all eleven players at once. The design turned those team costs into a factor for one player by matching them against the familiarity factors (all starters capped at 15 cost 0.26 points a game against ×0.95), and the familiarity table is itself carried over from the FM26 Python code. The design calls the result provisional.
- **Below the anchors nothing is measured.** The curve's points at 60% condition (×0.58), 0% condition (×0.30) and 35% sharpness (×0.70) are this design's guesses.
- **The form is assumed.** A factor that multiplies the rating says a better player loses more from being tired. No test has checked that.

## 3. What the study measures

For each position group and for all outfield players pooled:

1. The cost, in expected points a game, of one starter at 90, 85, 80, 70 and 60% condition, against 100%.
2. The cost of one starter at 90, 75, 60, 50 and 35% sharpness, against 100%.
3. The value of one starter being a little better: every attribute +3 or −3. Through the app's ratings this gives points a game per rating point at that position, the exchange rate the factors need.
4. Whether the cost of low condition or sharpness grows with the player's quality (the interaction of 1 or 2 with 3). This tests the multiplying form.
5. Whether the costs add up: one player's cost times eleven against the whole squad's cost measured directly.

Position groups are the lab's: goalkeeper, full and wing back, centre back, defensive and central midfielder, attacking midfielder and winger, striker.

Out of scope: anything that happens between matches. A replay is one match, so recovery, the injury risk of playing tired, jadedness and Natural Fitness (which the lab found unused in a match) cannot be measured this way. The 85% condition floor is about injury risk, so this study does not settle it.

## 4. Matches

- **The owner's own saved matches**, Oxford City in his save, not the lab's synthetic squads. The lab found that results on generic test matches shrink and mislead (its Study 2), and that attribute values hold across leagues (Study 14b), so the owner's level is fine.
- **At least 10 matches, more if possible.** FM27 keeps only the last 10 saved matches; the lab copies each new one to its backup (`~/fm27-port-work/saved_matches`) when it starts, so starting the lab every few game days collects more.
- **Instant-result matches are preferred.** Matches the owner managed replay his recorded substitutions, so a tired player would stay on as long as in the real match. Every replay is run with in-match management set to the assistant, so substitutions respond to condition, as they would in a real match.
- **The owner's own tactic**, as saved in each match.

## 5. Design

### Part A: the per-player random study (the main result)

The lab's guidance is that for many small effects a random design (every factor varied in every match, one regression) is 5 to 15 times more efficient than changing one thing at a time. Study 13b used it for attribute values by position. This study uses the same method for condition and sharpness.

In each replay, each of the eleven starters independently gets:

| Factor | Levels and chances |
|---|---|
| Condition at kick-off | 100% (one half); 90, 85, 80, 70, 60% (one tenth each) |
| Match sharpness at kick-off (both of the lab's sharpness fields) | 100% (one half); 90, 75, 60, 50, 35% (one tenth each) |
| Every attribute | +3 (one quarter), unchanged (one half), −3 (one quarter), held within 1 to 20 |

The three are drawn independently. Substitutes start at 100% condition and sharpness and are unchanged. Each replay is one of the saved matches on its own seed.

**Analysis.** One regression of expected points (and, as checks, expected-goal difference and actual goals) on:

- for each position group, one term for each condition level and each sharpness level (dummy coding, so the curve's shape is not assumed);
- for each position group, the attribute shift;
- for the interaction (question 4), the attribute shift times the condition and sharpness terms, pooled over outfield groups;
- a constant for each saved match.

The pooled outfield curve is the primary result. Per-position curves are the secondary result and are reported only where they differ from the pooled curve at |t| ≥ 3.

Goals as well as expected points matter for the goalkeeper: the lab found shot-stopping changes goals, not expected goals (Studies 17b and 21).

**Also recorded for each changed player:** minutes played, to show whether the assistant takes a tired player off sooner, and how much of the cost that hides.

**Size.**

- A pilot of 2,000 replays first. It checks that the changes are applied (replays differ from the unchanged match) and measures the actual noise before the full run.
- If one player at 80% costs about a twelfth of the whole squad's 0.80 (about 0.07 points a game), a single level in a group with about two starters needs roughly 8,000 replays for a standard error of 0.02. The goalkeeper and a lone striker need about twice that. The pooled outfield curve needs far fewer.
- Planned: about 15,000 replays, adjusted after the pilot.

### Part B: whole-squad checks (additivity, and the club against the lab's club)

With the lab's `study.py`, on the same saved matches, 30 seeds each (300 paired replays a condition):

    start:condition=90  start:condition=80  start:sharpness=75  start:sharpness=50

Four conditions, 1,200 replays. They check:

- that eleven times one player's cost (Part A) matches the whole squad's (question 5);
- how close this club's costs are to Study 5's (a promoted Premier League side).

### Part C: the swap (the real decision, optional)

For three slots where the owner has a clear first choice and backup, compare the first choice at 85% and at 80% condition with his backup at 100%, by changing the starting eleven in the replay. About 1,200 replays per comparison detects a difference of about 0.05 points a game; six comparisons is 7,200 replays.

The check is whether the fitted curves predict the swap's result. If they do, the curves stand; if not, the form is wrong.

### Total

About 25,000 replays including the pilot and Part C (about 18,000 without it). The lab runs about 1,100 a worker an hour; on six workers that is about four hours. FM27 may stay open while it runs.

## 6. What has to be built or done first

1. **Set up the lab.** It is cloned but not set up: `.venv` and `scripts/setup.py`, with FM27 closed and Steam running. Setup refuses builds it has not mapped; its Study 30 ran on 27.1, but its README lists builds only up to the 27.0.1 hotfix, so the setup will say whether the installed build is supported.
2. **Collect the matches** (section 4).
3. **Write the per-player study script in the lab.**
   - `study.py` changes start state only for the whole squad (`start:FIELD=VALUE`). `random_study.py` does per-player random changes, but on the lab's synthetic squads, not saved matches.
   - The new script takes `random_study.py`'s structure onto saved matches. The server already accepts a per-player `native_profile` (condition, sharpness) on a saved match, and a starting eleven (`lineup`) for Part C.
   - It follows the lab's rules: results only in its git-ignored `runs/`, no names from the save in tracked files, commits local and never pushed. Whether to offer the script to the lab's author is the owner's call.
4. **Compute the ratings for the exchange rate.** For each starter in the saved matches: his app rating in his slot, and with every attribute +3 and −3. This uses the engine on an FMRTE capture of the same squad taken at the time. The join of names between the save and the capture stays in the scratchpad or the lab's `runs/`. Player data does not go in either repository.

## 7. How the results change the app

**The factors.** At a position with an average starter rating `R`, worth `v` points a game per rating point (from Part A's attribute shift and step 4), a measured cost `C` at a level gives the factor

    factor = 1 − C / (R × v)

That is the multiplier which makes the app value a player at that level the same as the engine does. It replaces the familiarity table as the yardstick. Each point of `conditionCurve` and `sharpnessCurve` gets a new value with the label FM27 measured and this study as its source. Levels the study did not test (below 60% condition) stay derived, labelled as now.

**Calls for the owner, with the comparison first** (the forum-research design's rule: no rating change the owner does not see coming):

- **Per-position curves.** If a position's curve differs clearly (|t| ≥ 3) from the pooled one, the curves become per position. That is a new parameter shape.
- **The form.** If the cost does not grow with the player's quality (question 4), a multiplying factor overcharges good players and undercharges weak ones. The fix is a subtracted cost in points rather than a multiplier, which changes how selection works.
- **The substitution effect.** If the assistant's earlier substitutions hide part of the cost, the curve can count the cost with them (what happens in the game) or without them. The first matches how the owner plays.

**Where results go.**

- A research document, `docs/Research/fm27-condition-and-sharpness-per-player.md`: method, tables, how sure, mechanism, with aggregate figures only.
- The lab's results stay in its `runs/` folder.
- Before the switch, a `--profile compare`-style comparison of the lineups on the captured squad, as was done for the four-tactic profile.

## 8. Limits

- **One club, one tactic, one squad's levels.** The curves are for this squad. The lab found attribute values hold across clubs and leagues, but condition has not been checked that way.
- **Kick-off values only.** The engine reads condition and sharpness at kick-off. How they change between matches stays the planner's estimate.
- **Experimental per-player start state.** The lab marks per-player start state experimental for its controlled matches. On saved matches the per-player values are merged into the saved ones. The pilot's first check is that a change to one player's condition changes the replay and no other player's values.
- **Two sharpness fields.** The lab sets two (`sharpness` and `sharpness_secondary`). FMRTE shows one. The study moves both together, as the lab's `start:sharpness` does.
- **Saved matches from an earlier game version** play on the installed engine but do not replay exactly. Comparisons are still fair, since every condition uses the same engine.
