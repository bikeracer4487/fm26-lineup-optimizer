# FM27 outfield attributes from level 1 to 20, under four tactics

Date: 30 November 2026. The owner supplied a screenshot of harvestgreen22's FM-Arena thread, updated 29 November 2026, together with the workbook it shares, "New Player Attribute (20261129 ver10).xlsx". It is the seventh source for research documents. harvestgreen22's earlier preview-build data is what the app's outfield rating rests on (`fm27-attribute-weights-and-role-thresholds.md`, section D; `Resources/rating_profile_fm27.json`). This is the same tester's full test on four tactics: about 1.05 million matches, six levels per attribute.

## Answer in short

- **The order of attributes barely depends on the tactic.** Across four very different tactics the profiles of effect correlate at r = 0.963 to 0.975. [FM27-T]
- **Pace and Acceleration are far ahead.** Moving every outfield player from 1 to 20 is worth about +50 and +44 win-rate points. Next come Stamina (+31), Jumping Reach (+26), Anticipation (+20), Pressure (+20, hidden), Strength (+16), Concentration (+15), Balance (+13) and Work Rate (+11). [FM27-T]
- **Most technical and defensive attributes do almost nothing above 12.** Flair, Passing, Technique, Off The Ball, Tackling, Crossing, Marking, Heading and Teamwork are each under +5 points from 1 to 20 under every tactic. Held at 12 they are at their ceiling, but lowering them all to 4 costs about 7 points. [FM27-T]
- **The curves differ by attribute.**
  - Pace and Acceleration keep paying all the way to 20, at about 2 points per attribute point above 12.
  - Work Rate and Pressure pay almost entirely below 8 to 12, then flatten.
  - Jumping Reach pays most at the top.
  
  [FM27-T]
- **Pace and Acceleration work together**, with an effect 1.4 to 1.8 times the sum of each alone. Stamina adds on its own, with no interaction. Attributes with the same job (Marking, Tackling, Positioning) overlap: lowering all three costs less than the sum. [FM27-T]
- **Consistency and Important Matches are small here too:** +7.4 and +2.8 points from 1 to 20. This agrees with Right Mate's Part 4 (`fm27-learning-a-tactic-and-form-attributes.md`). [FM27-T]
- **For the app:** this is better data than the preview-build table the outfield rating uses: a released build, four tactics, six levels to 20, and many more matches. Rebuilding the weights and curves from it would:
  - lower Work Rate and Heading;
  - give a small weight to Composure, Decisions and the weaker foot;
  - extend the curves from 18 to 20.

  It is listed in `docs/notes/proposed-changes-from-research.md` for the owner to decide.

## How the source was read

- **The thread:** "(29/11/2026 updated preset Control Possession/Fluid Counter-attack) Attribute test", by harvestgreen22, in Guides, Researches and Hints, posted "Wednesday at 08:13" (25 November 2026), last edited 29 November 2026, four posts. It continues an earlier thread, "Completed in stages: FM27 new player attribute 1-4-8-12-16-20 test (updated 22-11-2026)", not seen. The owner supplied one screenshot (2876 × 11914 pixels), read by OCR with `tools/read_screenshot.swift`. Its tables are pictures of earlier versions of the workbook; one checked against ver10 (Table 3 of the Fluid Counter-attack test) matches.
- **The workbook:** ver10, read in full with openpyxl, from a copy kept apart from the repository. Its sheets:
  - four tests, each with win rate by level, the change between levels, the total change and the error;
  - a comparison of the four;
  - an early preview test;
  - Pace × Acceleration;
  - Stamina × Pace and Acceleration;
  - functional clusters;
  - a twelve-attribute combination;
  - a test against strong teams.

  The notes are in Chinese with English summaries. Figures are taken from the cells, not the summaries.
- **Not seen:** the tactic files, the earlier thread, and the build. The workbook names no build. Tactic names in it include "27.1" and "FM27.1.1", and one shared tactic was measured elsewhere on 27.1.0, so it is a 27.1 build.

Labels: **[FM27-T]** measured by harvestgreen22 in FM27 27.1.x; **[CHECK]** arithmetic for this report.

## 1. Method [FM27-T]

- **The player's club:** Hull City placed in the Premier League, every player's attributes set to 12 and height to 180 cm. Both feet are 20, except in test003, where both are 12.
- **Opponents:** the 19 other Premier League clubs with their real players, and with each manager's real home and away tactics, exported with lqf0624's FM Tactics Lab. So the player's side is weaker than most opponents.
- **Home matches only.**
- **One attribute at a time,** set for every outfield player at once to level 1, 4, 8, 12, 16 or 20, the rest held at 12. The goalkeeper was unchanged.
- **The measure** is the win rate. Each cell is about 1,140 matches (19 opponents × 60 seeds), and 1,710 to 2,280 in some tests. The 95% margin on a change from 1 to 20 is about ±3 to ±4 points.

**The four tests:**

| Test | Tactic | Baseline win rate (all 12) |
|---|---|---|
| test003 | STORMBRINGER 27 4-4-2 (edited; both feet 12) | 39.4% |
| test020 | ChatGPT 2-1-4-3 (edited "meta" tactic) | 49.9% |
| test023 | Preset Fluid Counter-attack 5-2-2-1 | 35.0% |
| test038 | Preset Control Possession 4-3-3 | 30.6% |

## 2. What each attribute is worth, 1 to 20 [FM27-T]

Win rate at each level, in points against level 12, averaged over the four tests [CHECK, from each test's Table 1]. Then the change from 1 to 20 in each test. Sorted by the mean.

| Attribute | L1 | L4 | L8 | L16 | L20 | Mean 1→20 | test003 | test020 | test023 | test038 |
|---|---|---|---|---|---|---|---|---|---|---|
| Pace | −33.0 | −25.3 | −13.0 | +8.7 | +16.8 | 49.8 | 48.2 | 64.7 | 41.3 | 45.1 |
| Acceleration | −28.1 | −20.8 | −10.5 | +8.8 | +16.3 | 44.4 | 47.2 | 48.4 | 40.8 | 41.2 |
| Stamina | −20.6 | −14.3 | −7.0 | +6.1 | +10.9 | 31.5 | 26.6 | 44.0 | 27.2 | 28.2 |
| Jumping Reach | −11.9 | −12.5 | −5.8 | +5.4 | +13.9 | 25.9 | 23.2 | 31.1 | 26.2 | 23.0 |
| Anticipation | −13.5 | −10.5 | −3.2 | +4.4 | +6.9 | 20.4 | 20.7 | 23.6 | 16.8 | 20.7 |
| Pressure (hidden) | −17.1 | −7.2 | −2.9 | +3.1 | +3.0 | 20.1 | 20.5 | 23.4 | 19.7 | 16.9 |
| Strength | −12.7 | −9.8 | −5.1 | +2.1 | +2.9 | 15.5 | 16.6 | 15.9 | 13.3 | 16.3 |
| Concentration | −10.2 | −7.6 | −3.6 | +3.9 | +5.1 | 15.3 | 15.4 | 17.8 | 12.8 | 15.2 |
| Balance | −8.7 | −6.5 | −2.1 | +2.0 | +4.2 | 13.0 | 10.6 | 15.6 | 9.9 | 15.8 |
| Work Rate | −11.9 | −4.1 | −2.3 | −0.7 | −0.7 | 11.3 | 10.5 | 11.8 | 9.4 | 13.5 |
| Dribbling | −6.1 | −4.2 | −3.2 | +2.2 | +3.1 | 9.2 | 12.2 | 9.8 | 3.6 | 11.2 |
| Finishing | −4.6 | −4.5 | −1.7 | +0.7 | +4.2 | 8.8 | 10.0 | 10.4 | 7.2 | 7.9 |
| Consistency (hidden) | −4.5 | −3.6 | −1.5 | +1.5 | +2.9 | 7.4 | 8.4 | 7.2 | 7.1 | 6.8 |
| Determination | −5.3 | −2.3 | −1.7 | +0.2 | +1.9 | 7.1 | 5.8 | 7.3 | 7.0 | 8.4 |
| Long Shots | −4.8 | −3.9 | −2.7 | +0.5 | +1.6 | 6.4 | 7.1 | 3.7 | 8.1 | 6.8 |
| Agility | −6.0 | −4.6 | −1.9 | +1.1 | +0.1 | 6.1 | 8.8 | 2.7 | 6.2 | 6.4 |
| Left Foot (the weaker foot, tested on the left) | −2.7 | −3.2 | −1.0 | +0.8 | +2.6 | 5.3 | 5.5 | 6.8 | 3.7 | 5.2 |
| Composure | −4.4 | −3.4 | −0.5 | +0.1 | +0.2 | 4.6 | 4.4 | 4.0 | 4.4 | 5.8 |
| Decisions | −2.4 | −1.8 | −0.2 | −0.0 | +1.9 | 4.3 | 4.4 | 7.5 | 5.8 | −0.5 |
| Vision | −3.2 | −1.4 | −2.0 | −0.2 | +0.5 | 3.7 | 7.3 | 3.3 | 2.2 | 2.2 |
| Important Matches (hidden) | −3.0 | −2.0 | −1.6 | +0.4 | −0.1 | 2.8 | 4.3 | 4.6 | 2.0 | 0.4 |
| First Touch | −0.9 | −0.2 | −2.0 | +1.5 | +1.2 | 2.2 | 0.4 | 4.0 | 3.0 | 1.2 |
| Technique | −1.1 | −0.8 | −0.0 | +0.9 | +0.6 | 1.7 | 2.0 | 0.2 | 0.3 | 4.4 |
| Heading | −1.2 | −2.9 | −1.0 | +0.6 | +0.4 | 1.6 | 1.8 | 0.7 | 0.8 | 3.2 |
| Bravery | −1.2 | −0.1 | −0.6 | +0.9 | +0.4 | 1.6 | 1.7 | 1.9 | 1.6 | 1.3 |
| Crossing | −1.2 | −0.6 | −0.9 | +0.0 | +0.1 | 1.3 | −0.5 | 1.3 | 3.6 | 0.8 |
| Passing | −0.9 | −1.6 | −0.6 | −0.2 | +0.3 | 1.3 | −1.2 | −0.6 | 2.5 | 4.4 |
| Marking | −1.1 | +0.1 | −0.6 | −1.3 | +0.1 | 1.2 | 4.1 | 0.9 | −1.4 | 1.1 |
| Positioning | −1.3 | −0.3 | −1.5 | −1.2 | −0.4 | 0.8 | 0.9 | 1.0 | 1.8 | −0.3 |
| Tackling | −0.3 | −1.3 | +0.2 | +0.2 | +0.5 | 0.7 | 1.3 | −0.9 | 1.8 | 0.8 |
| Aggression | −1.0 | +0.2 | −1.2 | −1.5 | −0.4 | 0.6 | 0.4 | −1.6 | 2.5 | 1.0 |
| Off The Ball | −0.2 | −0.7 | −0.6 | −0.7 | +0.1 | 0.3 | −2.7 | 3.2 | 0.4 | 0.2 |
| Teamwork | −0.5 | +0.6 | −0.5 | +0.5 | −0.3 | 0.1 | −0.4 | 2.8 | −0.6 | −1.1 |
| Flair | −0.2 | −0.6 | −0.4 | −0.7 | −0.7 | −0.5 | −2.8 | 0.5 | 0.5 | 0.0 |

**Not tested in these four:** Natural Fitness, Leadership, the set-piece attributes (Corners, Free Kick Taking, Penalty Taking, Long Throws) and the goalkeeping attributes. The early preview test also left out Consistency, Important Matches and Pressure.

**Where on the scale each pays** (points per attribute point, mean of four [CHECK]):

| Attribute | 1→4 | 4→8 | 8→12 | 12→16 | 16→20 |
|---|---|---|---|---|---|
| Pace | 2.55 | 3.07 | 3.26 | 2.18 | 2.03 |
| Acceleration | 2.43 | 2.56 | 2.63 | 2.19 | 1.89 |
| Stamina | 2.10 | 1.83 | 1.75 | 1.53 | 1.19 |
| Jumping Reach | −0.20 | 1.67 | 1.45 | 1.36 | 2.13 |
| Anticipation | 1.00 | 1.83 | 0.79 | 1.10 | 0.64 |
| Pressure | 3.30 | 1.09 | 0.72 | 0.78 | −0.03 |
| Strength | 0.96 | 1.19 | 1.26 | 0.53 | 0.18 |
| Concentration | 0.87 | 0.99 | 0.90 | 0.98 | 0.30 |
| Balance | 0.74 | 1.11 | 0.52 | 0.51 | 0.55 |
| Work Rate | 2.60 | 0.47 | 0.57 | −0.18 | 0.02 |

Single cells carry about ±1.5 points per step, so a single step's slope is rough. The shapes that hold across all four tests:

- Pace and Acceleration keep paying above 16.
- Work Rate and Pressure pay below 8 and hardly at all above 12.
- Strength flattens above 12.

## 3. Tactic and attribute interactions [FM27-T]

- **The tactic changes the size, not the order.** Effects are largest under the tactic with the highest baseline (test020, 49.9%) and smallest under the lowest (test038, 30.6%). The possession 4-3-3 values Dribbling (+11.2) far more than the 5-2-2-1 (+3.6). harvestgreen22 reports that under the ChatGPT tactic (test020), as under the Gegenpress 4-3-3 of his earlier thread, Pace and Stamina counted markedly more and Agility less, and that he does not know why. Asked (#2, DRAGN) whether physical attributes matter less under a low-intensity tactic, he answered (#3) that the Fluid Counter-attack 5-2-2-1 was next. That is test023 here, and its Pace and Stamina effects are among the smallest, though the tactic's intensity is not stated.
- **Pace × Acceleration** (on test020; 1,140 matches a cell):
  - From 12 to 14 in both, the gain was +10.3, against +1.8 for Pace alone and +3.9 for Acceleration alone.
  - From 12 to 16 in both, it was +20.3, against +9.9 and +4.5.
  
  That is 1.8 and 1.4 times the sum. For the same points, balance beats specialising: 14/14 (61.2%) beats 16/12 (60.8%), and 16/16 (71.2%) beats 20/12 (70.7%).
- **Stamina × Pace and Acceleration:** Stamina 14 adds +3.5 and Stamina 16 adds +7.9. The gain from Pace and Acceleration 12→16 is +20.3, +21.2 and +20.8 at Stamina 12, 14 and 16. So Stamina adds on its own and does not amplify them.
- **Clusters overlap** (on test023). Lowering three attributes with one job together costs less than the sum of lowering each: 10 of 12 conditions, mean +2.1 points. The strongest overlap is the defensive group (Marking, Tackling, Positioning, mean +3.9); the technical group (Crossing, Technique, Long Shots) is nearly additive.
- **Twelve "weak" attributes** (Flair, Passing, Off The Ball, Aggression, Teamwork, Tackling, Technique, Heading, Marking, Positioning, Crossing, Bravery), lowered together on test020:
  - From 12 to 1, the win rate fell from 51.0% to 37.6% (−13.3).
  - At 4 it was 43.7%; at 8 it was 44.3%.
  - Above 12 nothing more: 50.4% at 16 and 50.7% at 20.
  
  They cost when low and add nothing above 12.
- **Against strong sides** (test029: 31 of the strongest clubs in the five big leagues; player side at base 8, Pace and Acceleration 16; 19 tactics). Every tactic won 30% to 35%. On the best three tactics:
  - Pace 16 → 20 added +6.8 to +9.5 points.
  - Acceleration 16 → 20 with Stamina 12 → 16 added about +11 to +15 more.
  - Jumping Reach 12 → 16 added +6 to +10 more.

## 4. The early preview test, for comparison

Sheet "test17(early)": ZaZ's "Ace of Clubs" tactic against three preset AI tactics, home and away, levels 5/30/60/90 on the 100 scale (about 1, 6, 12, 18), 3,000 matches a cell. It is preview-build data, and was the source family of the app's present weights. Its order is similar: Acceleration 46.5, Pace 35.5, Jumping Reach 26.1, Work Rate 20.5, Anticipation 20.4, Concentration 17.1, Dribbling 11.9, Strength 11.8. Work Rate stood much higher there than in the four full tests (11.3).

## 5. What this means for the app

The "FM27 engine tests" rating profile (`Resources/rating_profile_fm27.json`) has outfield base weights and three-band curves (1–6, 6–12, 12–18). Both come from harvestgreen22's preview-build data via a third party's table. Against this data:

| | App weight now | Share of the four-test sum [CHECK] |
|---|---|---|
| Pace | 0.167 | 0.168 |
| Acceleration | 0.135 | 0.150 |
| Stamina | 0.122 | 0.106 |
| Jumping Reach | 0.094 | 0.087 |
| Anticipation | 0.069 | 0.069 |
| Strength | 0.066 | 0.052 |
| Work Rate | 0.062 | 0.038 |
| Concentration | 0.050 | 0.052 |
| Natural Fitness | 0.043 | not tested |
| Balance | 0.040 | 0.044 |
| Dribbling | 0.029 | 0.031 |
| Finishing | 0.028 | 0.030 |
| Long Shots | 0.028 | 0.022 |
| Determination | 0.025 | 0.024 |
| Agility | 0.024 | 0.021 |
| Heading | 0.019 | 0.005 |
| Composure, Decisions, Vision, weaker foot | 0 | 0.016, 0.015, 0.013, 0.018 |
| The other twelve visible attributes tested | 0 | 0.043 in all, none above 0.007 |

(The share column is each visible attribute's mean change from 1 to 20 over the sum of all 31 visible attributes tested (296 points; Flair's −0.5 counted as 0). Pressure, Consistency and Important Matches are left out, as the app leaves them out. Natural Fitness was not tested, so a rebuild would have to keep its present weight or drop it.)

The top of the table holds. The changes a rebuild would make:

- Work Rate down by a third.
- Heading to almost nothing.
- Small weights for Composure, Decisions, Vision and the weaker foot.
- Curves extended to 20 with six points instead of four, so a player with Pace 20 rates above one with 18. Today both are on the 12–18 band's slope, which stops at 18.

The interactions (Pace × Acceleration, the overlapping clusters) would not fit the app's additive rating without a new term. They are left out of the proposal.

Two hidden attributes need a decision:

- **Pressure** is pasted (FMRTE's `PersonalityAttributes.Pressure`). It is worth as much as Anticipation, mostly below 8. The app leaves it out.
- **Consistency and Important Matches** are small here, as in Part 4.

This is listed in `docs/notes/proposed-changes-from-research.md` (items on the rating and on Player Removal).

## Sources

1. FM-Arena, Guides, Researches and Hints: "(29/11/2026 updated preset Control Possession/Fluid Counter-attack) Attribute test", harvestgreen22, posted 25 November 2026, last edited 29 November 2026. Replies by DRAGN (#2), harvestgreen22 (#3) and Bohemka (#4, asking for the segment change by position, unanswered). Read from a screenshot supplied by the owner on 30 November 2026, by OCR; web address not shown.
2. harvestgreen22, "New Player Attribute (20261129 ver10).xlsx", shared in that thread on pixeldrain, supplied by the owner on 30 November 2026 and read in full.
3. `fm27-attribute-weights-and-role-thresholds.md` and `Resources/rating_profile_fm27.json`, for the app's present profile.
