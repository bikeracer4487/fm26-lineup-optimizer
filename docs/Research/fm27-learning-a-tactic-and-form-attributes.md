# FM27: what learning a tactic is worth, and a test of Consistency and Important Matches

Date: 30 November 2026. The owner supplied a screenshot of Part 4 of Right Mate's FM27 match-engine study, the sixth thread for research documents. Parts 2 and 3 are in `fm27-match-packing-and-form-value.md` and `fm27-form-value-weight-by-match.md`. Part 4 answers two questions:

- What is a tactic worth once the squad knows it, and what does switching cost?
- The test Part 3 promised: what raising or lowering Consistency and Important Matches does.

## Answer in short

- **Learning a tactic adds about 8 wins per 100 matches.** A brand-new 4-3-3 won 46.6 of every 100 matches. Fully learned, it won 54.5: +7.9 (±1.6), ahead against all six opponents (+5.6 to +10.5). That is about +0.23 points a match, roughly 9 points over 38 matches (multiplied up, not simulated). [FM27-T]
- **Switching to a tactic nobody knows costs about 10 wins per 100.** On day one the new 4-3-3 won 10.1 (±1.6) fewer than the tactic it replaced, about 0.28 points a match or 11 over 38. [FM27-T]
- **Once learned, the new tactic was close to the old one** (2.2 ±1.6 behind). Learning gets back about 8 of the 10 wins lost. Beyond that it depends on which tactic suits the squad. [FM27-T]
- **More familiarity did not always help.** The old 4-1-4-1 gained no clear win rate from 57 to 70 familiarity (+0.7 ±1.8), while the 4-3-3 gained 2.8 (±1.9) over a similar stretch. [FM27-T]
- **Raising or lowering Consistency and Important Matches by 4 made no clear difference.** Every Leicester matchday player was moved by 4. Over 8,000 matches per version, all four changes were within their margins (−0.1 to +1.1 wins per 100, ±1.1 to ±1.4). [FM27-T]
- **For the app:** Player Removal gives 15 to 25 points towards moving a player on for Consistency of 8 or under, or Important Matches under 8, and smaller amounts in the loan review. Those values are carried over from FM26. This FM27 test finds no clear effect from a change of 4 in either attribute. The owner may want to drop or shrink those points; section 5 sets out the case. Nothing in the app reads tactic familiarity, so the tactic results are advice for the game.

## How the source was read

The source is the FM-Arena thread "FM27 Match Engine Study, Part 4: Should You Train a New Tactic?", in Guides, Researches and Hints, by Ben Cheung, signed "Right Mate". It is dated "Today at 10:24", which on the day it was read is Monday 30 November 2026. It has one post and no replies. The owner supplied it as one screenshot (2876 × 13422 pixels; the full-size file was in the owner's Downloads). Its web address is not shown.

- **The text was read by OCR** with `tools/read_screenshot.swift`. Tables 1, 2 and 3 and Figure 2 were checked by eye against the image. Every difference in Table 2 equals the difference between the rows of Table 1 it compares [CHECK].
- **The site's pinned menu bar covers the space between the two rows of Table 3.** Both rows are visible, and the caption says "No clear difference in any of the four", so no row is hidden.

Labels:

- **[FM27-T]**: measured by the authors on build 27.1.1.
- **[CHECK]**: arithmetic done for this report.

## 1. The tactic experiment [FM27-T]

- **Setup:** FM27 27.1.1, managing Barcelona against six La Liga opponents: Real Madrid, Atlético Madrid and Levante at home; Celta, Real Hispalis (Betis) and Sevilla away.
- **Sample:** 10 packs per opponent × 5 versions × 100 matches per pack: 30,000 planned, 29,797 completed.
- **Old tactic:** an asymmetric 4-1-4-1, used early in the season. **New tactic:** a 4-3-3 Balanced, recently switched to.
- **Controls:** the same starting eleven every time against a given opponent. Within each tactic, the only thing changed was familiarity with the six team-instruction areas (defensive line, pressing, pressing traps, passing and tempo, play out of defence, final third). Role familiarity stayed as it was.
- **Versions:** brand new (the squad has barely played it and never trained it); current save (as well as the squad knew it at that point in their save); learned ("as well drilled as any AI team we've seen").
- **Familiarity** is an average across the eleven starters on a 0–100 scale. "It isn't the familiarity bar you see in the game." The opponents sit at about 67 to 75. A pack is one match set up just before kick-off (Part 2).

**Table 1.** About 6,000 matches per row, all six opponents together; ± is the 95% margin:

| Version | Familiarity | Wins per 100 | Points per match | Goals for – against | xG for – against |
|---|---|---|---|---|---|
| 4-3-3, brand new | 42 | 46.6 ±1.7 | 1.64 | 1.61 – 1.19 | 1.58 – 1.31 |
| 4-3-3, current save | 58 | 51.7 ±1.7 | 1.79 | 1.78 – 1.14 | 1.65 – 1.23 |
| 4-3-3, learned | 75 | 54.5 ±1.6 | 1.87 | 1.84 – 1.07 | 1.74 – 1.19 |
| 4-1-4-1, current save | 57 | 56.7 ±1.4 | 1.92 | 2.02 – 1.16 | 1.89 – 1.25 |
| 4-1-4-1, learned | 70 | 57.4 ±1.8 | 1.95 | 2.05 – 1.11 | 1.94 – 1.20 |

**Brand new against learned 4-3-3, by opponent** (Figure 2; about 1,000 matches per dot, margins ±2 to ±6 wins per opponent):

| Opponent | Brand new | Learned | Gain |
|---|---|---|---|
| Levante, home | 64 | 70 | +6 |
| Atlético Madrid, home | 60 | 68 | +8 |
| Real Madrid, home | 40 | 49 | +9 |
| Sevilla, away | 42 | 52 | +10 |
| Celta Vigo, away | 48 | 54 | +6 |
| Real Hispalis, away | 26 | 34 | +8 |

**Table 2.** Every comparison, on the same packed matches:

| Comparison | Extra wins per 100 | Opponents, same direction | Packs ahead, of 60 |
|---|---|---|---|
| 4-3-3: learned against brand new | +7.9 ±1.6 | 6 of 6 | 52 |
| 4-3-3: current save against brand new | +5.1 ±1.9 | 6 of 6 | 44 |
| 4-3-3: learned against current save | +2.8 ±1.9 | 6 of 6 | 39 |
| 4-1-4-1 current save against 4-3-3 brand new | +10.1 ±1.6 | 6 of 6 | 53 |
| 4-1-4-1 current save against 4-3-3 current save | +5.0 ±2.1 | 5 of 6 | 44 |
| 4-1-4-1 current save against 4-3-3 learned | +2.2 ±1.6 | 4 of 6 | 37 |
| 4-1-4-1: learned against current save | +0.7 ±1.8 | no clear effect | 32 |
| 4-1-4-1 learned against 4-3-3 learned | +2.9 ±2.1 | 4 of 6 | 38 |

**The authors' readings:**

- Learning adds about 8 wins per 100, held against all six opponents.
- Switching to a tactic nobody knows costs about 10 per 100, "and the squad hadn't fully learned that one either".
- The learned 4-3-3 stayed about 2 behind the old tactic overall. That was +4.6 (±1.9) in the three home matches and −0.3 (±2.8) in the three away, though home and away cannot be separated from the opponents here.
- The old tactic gained no clear win rate from more familiarity, though its net xG rose by 0.10 (±0.04) a match. "It isn't the same for every tactic."

Points: 1.87 − 1.64 = 0.23 a match, × 38 ≈ 8.7; 1.92 − 1.64 = 0.28, × 38 ≈ 10.6 [CHECK].

**How it fits the other FM27 work.** caiograco's study (`fm27-tactical-areas-in-the-match-engine.md`) measured the eight tactical areas one at a time. The top two (Chance Creation and Pressing Intensity) were worth up to about 6 to 7 points a season each between very low and very high, and the rest little. Part 4 moves all six instruction areas at once, from brand new to learned, and finds about 9 points a season. The two are of the same order. They measure different things, so they are not compared beyond that.

## 2. The test of Consistency and Important Matches [FM27-T]

Leicester v Luton Town across four fixtures: League One home and away, EFL Trophy home and away, one pack each. 2,000 matches per version per fixture, 8,000 per version. Every Leicester matchday player's attribute went up or down by 4 (kept between 1 and 20), with 95% fitness and the same morale on both sides.

**Table 3.** Change in wins per 100; ± is the 95% margin:

| Attribute | Raised by 4 | Lowered by 4 |
|---|---|---|
| Consistency | +1.0 ±1.4 | +0.1 ±1.4 |
| Important Matches | +1.1 ±1.1 | −0.1 ±1.2 |

"No clear difference in any of the four."

**How to read it [CHECK]:**

- The fixtures covered both kinds of match Part 3 found weigh the two attributes differently: league, where Important Matches weighs more, and cup, where Consistency weighs more.
- Raising by 4 leans positive in both, and lowering by 4 shows nothing.
- The margins allow an effect of up to about 2.4 wins per 100 for a rise of 4 in every matchday player at once. They do not allow a large one.
- Part 2 found that each player's match-day form value changes his whole game by roughly ×0.92 to ×1.11. A change of 4 in the attributes behind it barely shows in results, so most of that form value must come from the random draws, not the attributes.
- This is one club against one opponent, so a smaller effect in other situations is not ruled out.

## 3. The authors' limits

"One club, six opponents, two tactics. Your own gap will differ." They did not test how many weeks it takes to learn a tactic, or which training sessions help, and they left role familiarity alone.

## 4. What this means for the game, not the app

- A new tactic costs about 10 wins per 100 on the day of the switch, and learning it wins back about 8. A switch pays only if the new tactic suits the squad better once learned.
- Changing tactic mid-season costs most in the weeks before the squad learns it. The study does not say how many weeks that is.
- The app reads no tactic familiarity, and its saved tactics hold only formation and roles. Nothing in the planner or advice should change. The Tactics screen could carry the sentence "a tactic the squad has not learned costs about 10 wins in 100 at first (FM27 test, one club)" if the owner wants it.

## 5. What this means for the app: Consistency and Important Matches

Player Removal scores every player of the club's own, and the scores decide who is advised to leave. Its rules (`removalRules`, labelled carried over from FM26, the old Python's values) include:

| Rule | Points towards moving him on | In the loan review |
|---|---|---|
| Consistency under 8 | 25 | 20 |
| Consistency of 8 | 15 | |
| Important Matches under 8 | 20 | 15 |

That is a sizeable share of a score where a place in the first eleven is worth −40 and an ending contract 15 to 25. Scouting and the candidates show the same rules as cautions, with no points.

**The evidence now:**

- **For an effect:** Part 2 found the two attributes feed a per-match form value that scales a player's whole game. Part 3 found the split between them follows the competition and the opponent.
- **Against a size:** Part 4 moved both by 4, for every matchday player, in league and cup, over 8,000 matches per version, and found nothing clear.
- **Elsewhere:** harvestgreen22's squad-wide FM27 test gave 1→18 in Important Matches 8.8 and in Consistency 7.6 win-rate points, against 59.4 for Pace (`fm27-attribute-weights-and-role-thresholds.md`). Small, and found only over the whole range from 1 to 18.

So the FM27 evidence supports at most a small effect, and the 15 to 25 points come from FM26 with no stated test. The owner's options:

- **(a) Drop the points** for both, keeping them as cautions with no points, as Scouting shows them.
- **(b) Shrink them** to something the size of the other minor factors, such as old age's 5, and label them as this tool's estimate on the FM27 evidence.
- **(c) Keep them**, labelled as carried over, and wait for more tests.

(a) follows the evidence most closely. Any of them changes who is advised to leave on the owner's squad, so it would need its own small design and a look at the changed advice. **This report changes nothing by itself.**

## Sources

1. FM-Arena, Guides, Researches and Hints: "FM27 Match Engine Study, Part 4: Should You Train a New Tactic?", by Ben Cheung (signed Right Mate), Monday 30 November 2026 (shown as "Today at 10:24"). One post, no replies. Read from a screenshot supplied by the owner on 30 November 2026, by OCR checked by eye; web address not shown.
2. `fm27-match-packing-and-form-value.md` (Part 2) and `fm27-form-value-weight-by-match.md` (Part 3).
3. `fm27-tactical-areas-in-the-match-engine.md` and `fm27-attribute-weights-and-role-thresholds.md`, for comparison.
4. `LineupEngine/Sources/LineupEngine/Parameters/EngineParameters.swift`, `removalRules`, for the app's present points.
