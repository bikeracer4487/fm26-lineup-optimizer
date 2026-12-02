# Study design: any squad member in any slot, at random

Written 2 December 2026, for FM27 Match Lab (`~/Github/Fm-Match-Lab`). Nothing here is run. It follows the lab's Study 37 and reuses its matches and its way of moving a player.

## 1. The question

The lineup app's whole job is to say which squad member should play each slot. It answers with a rating of his attributes for the slot, times a factor for his position rating. Each part has evidence of its own, and the two together have been checked against the engine only on Study 37's six swaps.

**The question: over the ways of filling the ten outfield slots from the match-day squad, which lineups win, and what predicts it?**

## 2. Why this is the gap

- **Study 37 found the attributes moved with a player cost about nothing** (centre back and striker: 0.19 attribute points for the two, SE 0.34; full back and central midfielder: −0.46). That is two pairs. If it holds for every pair, most of what the app's rating says about who suits which slot is noise, and what matters is how good the eleven are, wherever they stand.
- **30% of every outfield rating is a role score the engine has never been asked about.** The standard profile gives 0.70 to a position score from forum attribute tests and 0.30 to a score on the role's key attributes (both shares derived; the role score was chosen because it matches the game's role stars, not results).
- **Seven outfield positions take their emphasis from FM26.** How a weight differs by position is measured for six positions (a forum campaign on another tactic) and carried over from FM26 for the rest, the full backs and wide attacking midfielders of the owner's tactic among them.
- **The scale of the familiarity rule is not pinned down.** Real swaps cost 0.2 to 0.56 of Study 35's rule, from six swaps here and four there. The owner has still to decide that change, and the answer sets its size.
- **A random design can settle all of these in one run.** Study 37 spent 42,000 replays on six swaps. With every slot drawn in every replay, the same number measures every pair of positions and gives a slope with a standard error of a few hundredths.
- **The result can be used again.** With the file of section 6, the app can score any rating it might adopt against these replays with no further run.

## 3. What the study measures

1. **What a slot filled by another squad member's attributes costs or gains,** for every pair of the donor's natural position group and the slot's group.
2. **The same for his position ratings and feet alone,** and for both together.
3. **Whether the parts add up,** over all pairs and not only Study 37's two.
4. **The size of Study 35's rule on real squads:** one slope, with its standard error.
5. **What predicts the result:** Study 13b's values, plain current ability, and a fit of its own by slot group and attribute.
6. **What the app's rating predicts.** The app works this out itself from the file of section 6.

Out of scope: the goalkeeper's slot (it is never changed; the goalkeepers are never donors).

## 4. Matches

Study 37's: the 19 saved matches from the two saves, the squads **as saved, not levelled**, every player of the team at 100% condition and sharpness and 0 jadedness, the assistant managing, the saved tactic with its roles and instructions.

## 5. Design

**One configuration a replay, each on its own seed,** with a constant for each match in every fit, as in Studies 13b, 31 and 35 Part A.

**The draw, for each of the ten outfield slots, independently:**

- two thirds of the time the slot is unchanged;
- one third of the time a **donor** is drawn evenly from the team's other outfield players in the match-day squad (the nine other outfield starters and every outfield substitute), and one of three things, evenly:
  - **Attributes:** the slot's man takes the donor's attributes and profile (everything Study 37's Attributes only arm exchanges);
  - **Ratings:** he takes the donor's fourteen position ratings and both feet (Study 37's Ratings only);
  - **Whole:** both, from the same donor.

**The donor's values are copied, not exchanged.** The donor keeps his own, in his own slot or on the bench. Every configuration then has the same substitutes, and a slot's cost is the slot's alone. Two slots may draw the same donor. Team and club cohesion stay with the slot, as in Study 37.

**Size: 40,000 configurations,** about six hours on six workers. Each changes about three slots, so each of the three kinds is drawn about 44,000 times, and each pair of donor group and slot group several hundred to several thousand times. If the machine is needed sooner, 25,000 is enough for sections 3.3 to 3.6 and thins the table of 3.1.

**The pilot,** 300 configurations: the engine's input has the written values on the right slots; every changed configuration differs from the unchanged match on the same seed; a configuration with nothing changed gives the unchanged match's result on its seed. If copying is a new way of writing for the host, Study 37's check swap (the striker's values in goal must concede clearly more) is run again.

**Fits,** all on expected points a game, with expected-goal difference and goals for and against beside them:

- **The lab's prediction.** Two terms summed over the changed slots: Study 35's rule on the ratings the slot now holds against those it held, and Study 13b's values on the attributes it now holds against those it held. A slope for each, and a term for the slots that got both (that term is zero if the parts add up).
- **Current ability.** The donor's less the slot's own man's, summed over the slots that took attributes: does that one number predict as well as the attribute values do?
- **Its own fit.** One level of each attribute, for each slot group (full back, centre back, the defensive and central midfielders, the attacking midfielders and wingers, striker), from the differences between donor and own man. Real players' attributes move together, so many terms will be weak: report those with |t| of 3 or more, and the whole fit's agreement with Study 13b.
- **The feet.** Among the slots on a flank that took ratings and feet: the stronger foot on the flank's side against the other, and the weaker foot's level.

**The table the owner reads.** Rows are the donor's natural group (the position he is rated 18 or more in; say how a man with several is counted), columns the slot's group, one table each for Attributes, Ratings and Whole. Each cell is the cost in expected points a game and in attribute points for one player (÷ 0.0338, Study 34's value on these matches), with its standard error and the minutes the slot's man played.

## 6. What the app needs back

**A findings file** in the lab's `docs/app-findings/`, in its usual layout, with:

- **The three tables** of section 5.
- **The slopes:** Study 35's rule, Study 13b's values, the term for both together, and current ability, each with its standard error.
- **A plain statement** of how much it matters which outfield player stands where, apart from how good the eleven are; and of what a natural in each group costs in each other group, in all.
- **The suggested size of the familiarity rule,** replacing "half of Study 35's rule, not pinned down" in `2026-12-02-real-swap.md` if this run pins it.
- **Where the lab's own fit and Study 13b disagree** by more than two standard errors.

**Two data files for the app's own scoring,** in the study's folder under the lab's git-ignored `runs/`, named in the findings file. No names of players or of the manager: players are numbered within their match, as in Study 37's `swaps.json`, and the layouts follow it.

- **`squads.json`.** For each match: the eleven slots (position in and out of possession, and the role in each phase, as `swaps.json` gives them) and every outfield player of the match-day squad and the goalkeeper who starts: his number, whether he starts and in which slot, every attribute by name on the game's 1 to 20 scale, his fourteen position ratings, both feet, height, age, current ability, and the natural group the tables count him in.
- **`configs.jsonl`.** One line a configuration: the match, the seed, for each of the ten outfield slots whose attributes it holds and whose ratings and feet it holds (player numbers), and the outcome: expected points, expected goals for and against, goals for and against, and the minutes each slot's man played.

The app reads the two files, rates each configuration's eleven with its standard profile, and fits the same line the lab fits. It then does the same for other ratings it might use: the position score alone, the role score alone, other shares of the two, and the familiarity steps it has now against the lab's rule. That is the app's work and is written up in the app's notes.

**The parameters this bears on:** the standard `RatingProfile`'s `positionShare` and `roleShare` (0.70 and 0.30, derived), its emphasis tables (FM26's, carried over, for seven positions) and `weakerFootWeights`; `familiaritySteps` and the rule that would replace them; `depthCoverFamiliarity` and `depthSolidFamiliarity`.

**What would not change the app:** a cell or a slope that differs from what the app predicts by under about 0.3 attribute points a player.

## 7. Limits

- **A copied donor is not a real selection.** The same man can be on the pitch twice, and the bench is as saved. A real change also moves the starter to the bench, where the assistant may bring him on.
- **The assistant manages** and takes off a player out of position early (Study 37). The minutes are reported so that this can be seen.
- **Two saves in the lower leagues and the Championship.** The donors are these squads' players, so the attributes vary over what such squads hold.
- **Roles stay with the slot,** as the app would also leave them. The role score is tested only on the roles the saved tactics use.
- **Fitness is full and tactical familiarity as saved.**
- **A third of the slots change at once.** The fits take costs as adding up, which Studies 35 and 37 found; the term of section 5 checks it again for a slot's own parts, not between slots.
