# FM27 Lineup Optimizer: the changes from the forum research

Date: 30 November 2026
Status: approved by the owner on 30 November 2026 ("Points, approved"), after a reviewer read it as a builder would and its points were folded in. Built on 30 November 2026 to the plan, whose closing sections list what changed during the build and what is left. The plan is `docs/superpowers/plans/2026-11-30-fm27-forum-research-changes.md`.

It takes up every proposal in `docs/notes/proposed-changes-from-research.md` (P1 to P10, Q1 and Q2) and one addition the owner made while going through them: a figure for what a signing or a renewal is worth to results. Where it differs from that list, this document wins.

## Intent

The owner supplied ten FM-Arena threads, each written up in `docs/Research/`. They give better FM27 evidence than the app rests on: the outfield rating uses preview-build data with FM26 position emphasis, a young player's reach runs to his full potential, and Player Removal's points for Consistency and Important Matches have no test behind them. The owner wants the app's advice to follow the new evidence.

Going through the list on 30 November 2026, the owner decided:

- **Q2:** every position stays on one rating scale ("We can go with 1").
- **A new figure:** the same table that raised Q2 says a striker's attribute points are worth two to three times a defender's. The owner read that as "I should be freer with my spending on offense than on defense" and asked for a way to see it. He chose a figure on each candidate for what he would add to results, on Scouting and on Contracts. It was sketched to him in goals a season; he then chose league points a season ("Points"), which lets the goalkeeper have a figure too.
- **The rating's method:** one method for all thirteen outfield positions (approach B below).

Everything else below is this design's call, marked as such and the owner's to change.

## Goals

1. The outfield rating rests on harvestgreen22's four-tactic test (levels 1 to 20), with Pressure and the weaker foot counted, and takes its position emphasis from Purity's FM27 table where that table has a player.
2. The owner sees who moves under the new rating before it becomes the standard.
3. Scouting and Contracts show what a player is worth to results, in league points a season, against a named player at the same slot.
4. A young player's reach stops at an estimate of his ceiling, below his potential, and a player whose growth has visibly stalled is said to have stalled.
5. Player Removal gives no points for Consistency or Important Matches.
6. Contracts, Offers, Training and Tactics each say the one thing the research found for them.
7. A fixture records home or away, and the game-plan advice reads it.

## Non-goals

- A rating whose scale differs by position (Q2, decided).
- Any change to the two-phase familiarity rule (Q1): there is no primary source, so depth, Training and Scouting keep counting a player as solid only at 15 or over in both phases.
- The goalkeeper's rating, the role score and the shares between position and role.
- A term for Pace and Acceleration working together, or for attributes that overlap.
- Ordering Scouting's candidates or Contracts' lists by the points figure. It is shown; it does not sort.
- Weighting the wage range or a worth by position.
- Everything under "Considered and not proposed" in the proposals list.

## Anti-goals

- An estimate read as a measurement. Every new number carries its label: FM27 measured, carried over, or this tool's estimate.
- A points figure where the test had no player. It says "not measured" there and gives no number.
- A rating change the owner did not see coming. The comparison comes before the switch.

## Approaches considered

For how the two attribute tests combine into the rating:

- **A. As P1 was written.** Purity's six positions take their weights from his table alone; the other seven take harvestgreen22's weights with FM26 emphasis. Two methods on one scale, so a left-back and a left wing-back would be rated differently in kind. Purity's levels seldom go under 8, so Work Rate and low Pressure, whose effect is nearly all below 8, would vanish at the six.
- **B. One method for all thirteen (chosen by the owner).** Every position starts from harvestgreen22's weights and curves. Position emphasis is a multiplier, as today: from Purity at his six positions, from the FM26 tables at the other seven.
- **C. Purity everywhere, the nearest tested position standing in.** All FM27 data, but seven positions would be guesses and the low end of every curve would be lost.

## Design

The work is six parts, built in this order. Each part ends with the tests clean and can ship alone.

### Part 1. The outfield rating (P1, P2)

**A new profile beside today's.** A third `RatingProfile`, "FM27 four-tactic tests", built from its own resource file as "FM27 engine tests" is. Today's profile is untouched until the owner says to switch.

**Base weights.** For each attribute harvestgreen22 tested, the weight is its mean change in win rate from level 1 to 20 over the four tests (`docs/Research/fm27-attribute-levels-four-tactics.md`, section 2). Weights are normalised at each position, as now, so the raw means serve.

- An attribute gets a weight when that mean is 2 points or more. This is this design's call: the margin on one test's change is ±3 to ±4 points, so about ±2 on the mean of four, and a smaller change is not told from none. Nineteen visible attributes clear it: Pace, Acceleration, Stamina, Jumping Reach, Anticipation, Strength, Concentration, Balance, Work Rate, Dribbling, Finishing, Determination, Long Shots, Agility, the weaker foot, Composure, Decisions, Vision and First Touch. Heading (1.6) and the eleven below it get none: tested, no measurable effect.
- **Pressure** is weighted the same way (20.1 points). It is hidden but pasted.
- **Consistency and Important Matches** get no weight, though their means (7.4 and 2.8) clear the line. The tests disagree on them (Purity found Consistency worth nothing, and ±4 for a whole squad made no clear difference over 8,000 matches), they act through a match-day value that changes from match to match, and the proposals list left them out of the rating. They stay cautions (Part 4).
- **The weaker foot** is the lower of Left Foot and Right Foot, rated as one attribute (5.3 points).
- **Natural Fitness** leaves the rating. This is this design's call: harvestgreen22 did not test it and Purity measured no effect in a match. Its effect over a season belongs to the fitness side, which is unchanged.

**Curves.** Five bands (1–4, 4–8, 8–12, 12–16, 16–20) for every weighted attribute, each band's slope the mean of the four tests. A band whose mean slope is negative counts as flat, as a zero slope does today. The curve runs from 0 at level 1 to 1 at level 20, so Pace 20 rates above Pace 18.

**Position emphasis.** The weight at a position is the base weight times a multiplier, then normalised to sum to 1.

- **At Purity's six positions** (striker, central attacking midfielder, both wing-backs, centre-back, defensive midfielder), for the seven attributes he found to differ by position at p < 0.001 (Acceleration, Pace, Jumping Reach, Stamina, Anticipation, Strength, Finishing), from his goals table (`docs/Research/fm27-attribute-value-by-position.md`, section 2):
  - The position's level is the sum of its seven values over the sum of the seven team values. It is how much the position's points are worth overall, which Q2 keeps out of the rating.
  - An attribute's expected value at the position is its team value times that level. Its multiplier departs from 1 only when its value at the position differs from the expected value by more than the table's 95% margin there (±0.09 striker, ±0.06 attacking midfielder, wing-back and defensive midfielder, ±0.05 centre-back). So a cell that is only noise changes nothing.
  - Where it does differ, the multiplier is the value over the expected value, a negative value counting as 0, capped at 2. It is applied in full, not halved as the FM26 emphasis is, since it is measured. The share is one number in the profile.
  - On the table's figures that gives: striker, Jumping Reach and Finishing up, Acceleration, Stamina and Strength down; attacking midfielder, Strength and Finishing up, Jumping Reach down; wing-back, Stamina up, Jumping Reach down; centre-back, Jumping Reach up, Pace and Strength down, Finishing none; defensive midfielder, Acceleration up and nothing else.
  - Every other attribute has a multiplier of 1 there.
- **At the other seven positions** (both full-backs, the three midfield positions, both wide attacking midfielders), the multiplier comes from the FM26 tables exactly as today (half share, cap 2), labelled carried over.

Each table in the profile carries its evidence label and source, as the present profile's do.

**A missing column** is an error naming the player and the column, as for any attribute. Pressure, Left Foot and Right Foot are in every captured layout.

**The comparison, then the switch.** `lineup-cli select --profile` learns the new profile's name, and `both` compares it with today's. Before the switch the builder shows the owner, on the captured squad: the two first elevens, the players whose rating moves most at their best slot, and who enters or leaves Player Removal's advice and Scouting's needs. On the owner's word, `RatingProfile.standard()` becomes the new profile. The old one stays for comparison until the clean-up.

**What moves.** Every outfield rating, so the elevens, depth, Player Removal, Scouting, Contracts' worth and the plan. Players with Pressure under 8 rate lower, and one-footed players a little lower. Many tests pin ratings on the captured squad; their expected values move with the switch and are regenerated, not hand-edited one by one.

### Part 2. What a player is worth to results (new)

**The figure.** For player A against player B at a slot: the sum, over the attributes Purity confirmed at that position, of A's level minus B's level, times the league points a season one level is worth there. Purity found the effects add up across players.

- **League points, not goals.** Purity gives both for every confirmed effect, and his goalkeeper campaign is in points only. Points are what the owner is buying, and one unit lets a goalkeeper be set beside a striker.
- **Confirmed effects only**, from the real-points table: nine attributes for the striker, eight for the attacking midfielder, six for the wing-back, six for the centre-back, and Acceleration alone for the defensive midfielder. Each takes its points value, whether or not that value is itself confirmed in points (27 of the 30 are).
- **The goalkeeper** has a figure too, from the four attributes the goalkeeper campaign confirmed (Agility, Reflexes, Aerial Reach, Concentration), at the values already in the rating profile. His line says one goalkeeper was tested.
- **A slot has two positions**, in and out of possession. The figure is blended across them with the weight the rating uses. When either position is one the test had no player at, there is no figure.
- **Real levels, no curves, full fitness.** It assumes both players are familiar at the slot.
- The values live in the engine's parameters, labelled FM27 measured, with the source.

**On Scouting.** Each candidate's judgement at a slot, today, gains a line. He is compared with the same player the present line names:

    Worth about +1.8 league points a season over Fernando Forestieri (FM27 measured on one tactic).
    Worth about 0.6 league points a season less than Sam Reed (FM27 measured on one tactic).
    Not measured at left back: the FM27 test had no player there.

No line where there is nobody to compare him with. The later verdict, on his reach, gets none: his attributes then are not known.

**On Contracts.** Each player with a worth gains the same line, at his worth's slot, against the best other player of the whole squad there: the first choice if he is not it, otherwise the next best.

    Worth about +1.0 league points a season over Zac McEachran, the next best at striker (FM27 measured on one tactic).

So for a first choice it is what would be lost if he left. No line when nobody else can play there.

**The words** are the engine's (`AdvisorText`), shown as written. Neither list is reordered.

**What it does not cover.** Full-backs, the three midfield positions and wide attacking midfielders. In the sample 4-2-3-1 that is four of the eleven slots: both full-backs and both wide attackers. The defensive midfielders' figure rests on Acceleration alone.

### Part 3. Young players' growth (P5, then P3)

**P5. Ability at every import.** Each reading kept at an import also holds current and potential ability. Older readings without them read as not known. Readings are kept 120 days for the jadedness trend; a stall needs longer, so beyond 120 days one reading a calendar month is kept, the earliest, for 400 days. The trend reads the last 120 days as now.

**A stall.** A player of 24 or under has stalled when:

- his readings with ability go back six months or more,
- his ability today is no higher than it was then and his potential is the same, and
- his ability is within 2 points of 70%, 75%, 85% or 95% of his potential, or above one of them. The save data shows a player above his cap does not grow either. One under every cap who is not growing has some other reason, and is not called stalled.

Six months is this design's call; the save analysis used ten, and six gets an answer sooner. On Player Removal's Young players part he then has the line "His growth seems to have stopped at 85% of his potential.", or, between two caps, a line saying it seems to have stopped above the lower one. Labelled FM27 read from save files for the caps, this tool's estimate for the reading.

**P3. The ceiling.** `Reach.estimate` stops a young player's growth at a ceiling, not at his potential:

- **Stalled:** his ceiling is his ability today.
- **Otherwise:** the expected cap for his score, times his potential. Only the caps above his ability today are counted, their chances scaled up to sum to 1: he is still taken to be growing, so he is taken to be on a tier that lets him. So a player at 88% of his potential is given a ceiling between 95% and 100%, not his ability today.
  - The score is (Professionalism + Ambition + Determination) / 3 − 4, plus training facilities / 4, from 1 to 20. Morale, club value and relationships are not pasted and are held neutral.
  - The expected cap is read from the tier table in `docs/Research/fm27-progression-tier-ca-cap.md`, section 2, in a straight line between whole scores.
  - Training facilities, 1 to 20, are typed once in Settings. Until they are, 10 is used and the line says so.
- The line gives the range as well as the figure: the two likeliest of the caps counted and what each means in ability, then the ceiling used, as this tool's estimate. The score's terms are carried over from FM24 and say so.

**What moves.** Every young player's reach, so Player Removal's young players, the planner's development favour, Scouting's later verdicts and Contracts' worth on reach. A player of potential 91 would reach about 77 to 86, not 91.

### Part 4. Player Removal's points (P4)

The points for Consistency under 8, Consistency of 8 and Important Matches under 8 go, in Player Removal and in the loan review. Both attributes stay as cautions at no points, on Player Removal as on Scouting, with wording that says when each matters: Important Matches in big league matches against strong sides, Consistency in cups and against weak sides. Labelled FM27 measured: both effects are real and small.

Who is advised to leave changes: a player loses up to 45 points of pressure to go.

### Part 5. Four passages of text (P6 to P9)

Each is an engine sentence, shown by the app where the screen's other notes are.

- **Contracts (P6).** For a player of 24 or under in his last year: a new contract rolls his growth tier again on the day it starts. Three wordings: a chance of a higher ceiling when he has stalled (Part 3); a risk when his ability has grown over his readings; neither claim when there is no reading to tell. Each adds that the best time is when his morale is high, and as captain or vice-captain if his Leadership is 9 or more. Carried over from FM24.
- **Offers (P7).** In a development loan's terms: "Offer him to clubs directly rather than loan-listing him in the game: being listed can only lower his growth tier." Carried over from FM24.
- **Training (P8).** A short passage: keep Chance Creation and Pressing Intensity at 51 or more for every regular starter, then Out-of-Possession Shape; the other five matter little. Then, marked as second-hand: at least 8 tactical sessions a month for seniors and none for under-18s, run training yourself, and rest the day after a match. It says the app cannot read these values.
- **Tactics (P9).** One sentence: a tactic the squad has not learned wins about 10 fewer matches in 100 at first, and learning it wins back about 8. FM27 measured, one club.

### Part 6. The fixture's venue (P10)

A fixture gains a venue: home, away or not set. Older files read as not set. The fixture editor gains one three-way control.

The game-plan advice for an away match reads the opponent one step stronger than the fixture says, and says so in a sentence that names the crowd and labels the step this tool's estimate. Advice reached by the step is never labelled measured. An opponent already much stronger stays so, with the sentence. A fixture with no strength set stays as it is. Suggested importance is unchanged: the venue changes how hard a match is, not what it is worth.

This has the weakest evidence of the ten: one thread gives about 0.2 xG a game at a full 60,000 ground, another finds the venue moves the form weight by about 1 in 20, and stadium size is not pasted.

## Constraints

- The engine's rules: no silent defaults; every tunable number in `EngineParameters` or a `RatingProfile` with its evidence label and source; every rule tested where it changes an outcome and where it does not; fixed-order sums; `EngineParameters` under 1 KB.
- The app's rules: the engine decides and writes every sentence; no lazy stacks; the pictures of each changed screen are looked at; the scroll check passes after a change to a screen that scrolls.
- `docs/notes/engine.md`, `app.md` and `history.md` are brought up to date with each part, and `CLAUDE.md`'s test counts and pointers.
- The research documents are the source of every figure. Where OCR supplied a figure, the document has already checked it against the image.

## Calls this design makes

The owner's to change:

1. An attribute needs a mean change of 2 points or more for a weight (Part 1).
2. Natural Fitness leaves the rating (Part 1).
3. Purity's emphasis is applied in full, over the seven attributes he found to differ by position, and only where a value differs from the position's level by more than its margin; FM26's stays halved (Part 1).
4. The old FM27 profile stays for comparison until the clean-up (Part 1).
5. The figure is in league points a season, not the goals a season first sketched, and the goalkeeper has one (Part 2).
6. It counts confirmed effects only, blends a slot's two positions as the rating does, and sorts nothing (Part 2).
7. On Contracts the figure is against the best other player at the slot (Part 2).
8. Readings older than 120 days are thinned to one a month and kept 400 days (Part 3).
9. A stall is six months without growth within 2 points of a cap or above one (Part 3).
10. A stalled player's ceiling is his ability today; another's counts only the caps above his ability; training facilities not yet typed count as 10 (Part 3).
11. Consistency and Important Matches stay out of the rating (Part 1).
12. An away match reads the opponent one step stronger in the game-plan advice only (Part 6).

## Left to the builder

- The new profile's id, its resource file's layout, and how the weaker foot is carried through the rating code.
- The exact words of every new sentence, within what each must say above.
- Where on each screen a new line or passage sits, in keeping with the screen's present notes, and the look of the venue control.
- How the comparison is printed for the owner.
- How readings are thinned, and the names of the new parameters.
