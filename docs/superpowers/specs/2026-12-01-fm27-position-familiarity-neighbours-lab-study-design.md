# Study design: what a player out of position really costs, counting the positions around his slot

Written 1 December 2026, for FM27 Match Lab (`~/Github/Fm-Match-Lab`). Nothing here is run. It follows the lab's Study 33 (one player's rating for the slot he plays) and Study 17b (every position rating capped), and asks for the measurement that lies between them. The lineup app is holding its familiarity numbers until this is in.

## 1. The question

The app rates a player at a slot and multiplies by a factor for his familiarity with that slot's position (`EngineParameters.familiaritySteps`: ×1.00 from 18, ×0.95 from 15, ×0.90 from 13, ×0.80 from 10, ×0.60 from 8, ×0.35 from 5, ×0.10 below). Those steps decide who the app treats as usable out of position: the elevens, Depth's cover, Training's retraining advice, Scouting's verdicts and the picker.

**The question: for one outfield starter, what does it cost to play him in a slot, given all fourteen of his position ratings, not only the one for the slot?**

## 2. Why this is the gap

- **Study 33 measured a floor.** It lowered only the rating for the slot played and found a small cost on a straight line: 0.07 attribute points for each rating point below 20, so 0.7 at 10 and 1.0 at 5. Through the app's ratings that is ×0.93 at 10 and ×0.89 at 5, against the app's ×0.80 and ×0.35.
- **Study 17b says the larger cost is elsewhere.** Capping every position rating of the ten outfield starters at 10 cost three times as much as capping only their own positions (−0.30 against −0.10 expected points a game). Its reading, marked as a hypothesis, is that the engine uses the rating for the zone a player is in as he moves.
- **A cap at 10 only lowers ratings that were above 10.** So Study 17b's extra cost came from taking away the other positions those players were good in, mostly the ones near their own. A real player out of position is the same case from the other side: low in the slot, and usually low around it too, because his high ratings are somewhere else on the pitch.
- **The app cannot use either number alone.** Taken as it stands, Study 33's line would have the app pick a fully fit player at 5 in a slot (×0.89) ahead of a natural at 85% condition (×0.82, Study 31). Study 17b's figure is for ten players at once, at one level, with no way to say which positions carry it.
- **The app has what it needs to apply a better rule.** FMRTE gives all fourteen ratings for every player, and the app keeps them. Today it reads only the two for the slot (in possession and out).

## 3. What the study measures

For one outfield starter, against the same player natural (20) everywhere:

1. The cost of his rating for the slot at 15, 10, 5 and 1, with everything else held. This repeats Study 33 and adds 1, which is what most players have in most positions.
2. The cost of his ratings for the positions **next to** his slot, all at 10 and all at 1.
3. The cost of his ratings for **every other** outfield position, all at 10 and all at 1.
4. Whether 1, 2 and 3 add up, or whether one makes another matter more (a low slot rating with high ratings around it, and the reverse).
5. Where a real player's saved ratings put him on that scale: what a typical natural in his own slot, with his own ratings elsewhere, costs against natural everywhere. This is the app's ×1.00, and it may not be free.
6. Which positions carry the cost in 2 and 3: the same line, the line ahead, the line behind, the other flank.
7. For a starter whose position differs in and out of possession, how the cost divides between the two ratings.
8. Whether a rule built from 1 to 7 predicts the cost of a real swap: two players exchanging slots, with their saved ratings.

Position groups are the lab's (full and wing back, centre back, defensive and central midfielder, attacking midfielder and winger, striker), reported only where a group differs from the pooled result at |t| ≥ 3.

Out of scope: the goalkeeper (Studies 17b and 21 cover him: his rating is shot-stopping), attributes that suit a slot less (the app's rating covers those), and how quickly a position is learned (between matches).

## 4. Matches

As Study 33: the user's saved matches and the second save's, every player of both sides levelled to 12 on attributes, so that only position ratings differ between players. Instant-result matches where possible, the assistant managing. The user's own tactic as saved, which matters for point 7: it needs starters whose two positions differ.

## 5. Design

### Part A: slot, around and far (the main result)

Study 33's random design, with two more draws for each outfield starter in each replay. All three are drawn independently:

| Factor | Levels and chances |
|---|---|
| Rating for the slot he plays (in and out of possession, as `--positions` does now) | 20 (one half); 15, 10, 5, 1 (one eighth each) |
| Ratings for the positions next to his slot, all set together | as saved (two fifths); 20, 10, 1 (one fifth each) |
| Ratings for every other outfield position, all set together | as saved (two fifths); 20, 10, 1 (one fifth each) |
| Every attribute | +3 (one quarter), unchanged (one half), −3 (one quarter), as now |

Condition and sharpness stay at 100%: they have been measured twice. The attribute shift stays, because it gives the value of one attribute point in this run, which turns each cost into attribute points (E). The goalkeeper stays natural, and no outfield player's goalkeeper rating is changed.

**"Next to" is this table, proposed here.** It is the grid of lines (defence; wing back and defensive midfield; midfield; attacking midfield; striker) and strips (left, centre, right): the same strip one line away, or the same line one strip away. If the lab knows the engine's zones better, use those and say so.

| Slot | Next to |
|---|---|
| DL | DC, WBL |
| DC | DL, DR, DM |
| DR | DC, WBR |
| WBL | DL, DM, ML |
| WBR | DR, DM, MR |
| DM | DC, WBL, WBR, MC |
| ML | WBL, MC, AML |
| MC | DM, ML, MR, AMC |
| MR | WBR, MC, AMR |
| AML | ML, AMC |
| AMC | MC, AML, AMR, ST |
| AMR | MR, AMC |
| ST | AMC |

For a starter whose two positions differ, "next to" is the positions next to either, without the two themselves.

**Analysis.** One regression of expected points (with expected-goal difference, possession and pass completion as checks, since Study 17b's cost showed there) on, pooled over outfield starters:

- a term for each slot level, each "next to" level and each "other" level, against 20 (dummy coding, so no shape is assumed);
- for the replays left as saved, the player's own saved ratings summarised the same way (the mean of his "next to" ratings and of his "other" ratings), so that point 5 can be read off;
- the interactions of the slot level with the "next to" level (point 4), pooled to low (10 and below) against high;
- the attribute shift, and a constant for each saved match.

**Size.** Study 33 had 10,000 replays and a standard error of 0.006 expected points for one level. Each level here is drawn more often (one eighth and one fifth, against one twelfth), so 15,000 replays, including a pilot of 2,000, gives about 0.004 to 0.005. If the other positions together carry what Study 17b suggests (about 0.02 a player at 10), that is four standard errors at 10 and more at 1.

**The pilot** checks what Study 33's did: every replay played, every changed replay differs from the unchanged one, and the written ratings are in the engine's input for the right player and positions.

### Part B: which positions (after Part A, if "next to" or "other" costs anything at |t| ≥ 3)

The slot's rating held at 20. Each of a starter's other twelve outfield ratings drawn on its own in each replay: 20 or 1, one half each. One regression, with each rating's effect pooled by how its position stands to the slot:

- the same line, one strip away;
- the line ahead, the same strip;
- the line behind, the same strip;
- a diagonal step;
- two or more steps away on the same flank or in the centre;
- the other flank.

Six terms, about 10,000 replays. It tests the hypothesis in Study 17b directly, and tells the app which of a player's ratings to read for a slot. If a relation outside Part A's table matters, the table in the findings file should say so.

### Part C: in possession and out (shares Part A's run)

For starters whose two positions differ, Part A draws the two ratings separately instead of together: 20 (one half); 10, 1 (one quarter each), independently for each. The regression gives each its own terms. Study 17 found nothing measurable here for three or four players at 10 in paired matches; the random design and the level of 1 give it a fairer chance. The app rates both phases and needs to know whether both count (its open question Q1: one forum account says only the in-possession position does).

If the user's tactic has fewer than two such starters, run this part as its own 10,000 replays on a preset whose shapes differ (Study 17 used Fluid Counter-Attack and Vertical Tiki-Taka).

### Part D: the swap (the check)

The decision the app makes is not "lower a rating" but "play this man there". On the same levelled matches, exchange two starters' slots, each keeping his saved ratings, and compare with the unchanged match:

- a full back and the winger on his flank;
- a centre back and a defensive or central midfielder;
- a central midfielder and an attacking midfielder;
- a winger and the striker.

About 2,000 paired replays a swap, which detects about 0.04 expected points a game; 8,000 in all. The test is whether the rule from Parts A to C, applied to both players' saved ratings, predicts each swap's cost. If it does, the app can use the rule. If it does not, the findings file should say by how much and in which direction.

### Total

About 33,000 replays (15,000, 10,000 and 8,000), four hours on six workers at Study 33's rate. Part A alone answers most of it in under two hours.

## 6. What has to be built first

`port/validation/study31_player_condition.py` writes a starter's slot ratings through `slots` (the rating ids of his two positions) when `--positions` is given. This study needs:

1. A `--around` option beside `--positions`: the two further draws of Part A, the table of section 5 as rating ids (`neutral_study.RATING`), the level of 1 added to the slot's levels, and the separate draw of Part C for starters whose two ids differ.
2. The report's regression terms for them, and the summary of saved ratings for point 5.
3. Part B as a second mode of the same script (each other rating drawn on its own).
4. Part D with the server's `lineup`, as the first study's Part C was planned.

The lab's rules hold: results only in its git-ignored `runs/`, no names from a save in tracked files.

## 7. What the app needs back

A findings file in the lab's `docs/app-findings/`, in its usual layout, which replaces `2026-12-01-position-familiarity.md` (mark that one superseded). The app will read:

- **E for each level** of the slot's rating, of the ratings next to it and of the others, each against 20, with standard errors; and whether they add up.
- **A rule the app can apply to a player's fourteen ratings and a slot**, written out: which ratings count, with what weight, and the cost at each level. A table of positions if Part B changes the one above.
- **What a typical natural costs** against natural everywhere (point 5), so the app knows what its ×1.00 stands for, and whether a specialist (20 in his slot, 1 elsewhere) should rate below a versatile player in the same slot.
- **In possession against out** (point 7): each rating's share, or that they cannot be told apart.
- **The swap check** (Part D): predicted against measured for each swap.
- **Levels not tested**, named.

**The app's exchange rate, for the "Suggested" column.** The earlier findings worked their suggested factors out for a rating on 0 to 100 with a straight line per attribute. The app's standard rating is not on that scale, so on 1 December 2026 the figure was worked out from the app's own rating profile on the captured squad: one point lower on every attribute takes an outfield starter's rating to ×0.898, two to ×0.791, three to ×0.679, four to ×0.569 and five to ×0.462, with little difference between the ten starters (×0.88 to ×0.91 at one point). So for this squad

    factor = 1 − 0.105 × E      (within 0.01 up to four points; read the figures above for an exact value)

and that is the conversion to use in a findings file until the app says otherwise. The app will work the figure out itself from the squad it is given.

**The parameters this bears on:** `familiaritySteps`; `outOfPositionBelow` (10), the warning line; `depthCoverFamiliarity` and `depthSolidFamiliarity`, the levels in both phases at which Depth, Training and Scouting count a player as cover and as solid cover; and the weights that blend the two phases (`defensivePhaseWeightIP`, `otherPhaseWeightIP`). If the result is a rule over several ratings, the app gains a parameter of a new shape, and the findings file's rule is what it will be built from.

**What would not change the app:** a difference under about 0.3 attribute points (×0.03) between two levels or two rules. The app does not need levels separated more finely than that.

## 8. Limits

- **Levelled attributes.** Every player is at 12, so a position rating's cost is measured apart from attributes. Whether it costs more for a better player was checked in Study 33 (no) and is not checked again here.
- **One player at a time.** Study 33 found the slot's cost adds up over players. The same is assumed for the other ratings; the swap in Part D, with two players moved at once, is the only check.
- **Set together.** Part A sets a group of ratings to one level. Real players' ratings are mixed. Part B and the saved-ratings term are what connect the two.
- **The assistant manages.** If it reads position ratings when it substitutes or moves players, part of the cost is its decisions, as in the game. Record substitutions and minutes for the changed players, as Study 31 did.
- **Tactical familiarity** is as saved. A player's position rating may also feed the build-up of tactical familiarity over weeks, which a single match cannot show.
- **Two saves, lower leagues and one Championship club.** The lab found attribute values hold across leagues; position ratings have not been checked that way.
