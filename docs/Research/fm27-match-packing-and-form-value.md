# FM27's hidden match-day form value, and how many simulated matches a test needs

Date: 30 November 2026. The owner supplied a screenshot of an FM-Arena thread, the fourth for research documents to refine the app. It is Part 2 of a match-engine study by Right Mate. Part 1 is not in the research and was not seen. This report covers Part 2.

**Update, 30 November 2026:** Part 3 is in `fm27-form-value-weight-by-match.md`. It finds that the split between Consistency and Important Matches is set match by match: Consistency dominates in cups and against weak sides, Important Matches in the league and against strong ones. It still does not measure how much either attribute is worth.

**Update, 30 November 2026 (Part 4):** `fm27-learning-a-tactic-and-form-attributes.md` raised and lowered both attributes by 4 for every matchday player, in league and cup, over 8,000 matches per version, and found no clear difference. Any effect on results is small.

## Answer in short

- **Before kick-off, each player draws a hidden form value for the match.** It is built from his Consistency and Important Matches, blended with a weight that depends on the match, plus random draws, and stored as a number from 1 to 57. It moves all his match attributes together: roughly ×0.92 to ×1.11 in the pair of packs studied. The higher the number, the worse he plays. [FM27-T]
- **That value explains most of why the same match can go differently.** The same fixture, prepared ("packed") again from one save, gave win rates differing by up to 4.6 points (standard deviation). Fixing every player's form value removed about 86% of that difference. [FM27-T]
- **A whole new tactic moved the win rate by −1.8 to +4.8 points on average,** about the same size as the luck of the packing. [FM27-T]
- **A simulated test needs about 1,000 matches** to pin one pack's win rate to ±2.4 points, and several packs, since 1,000 matches cannot remove the pack's own deviation. [FM27-T]
- **Build 27.1.1 plays exactly like 27.1.0.** [FM27-T]
- **For the app:** this is the first FM27 evidence of how Consistency and Important Matches work. They make a player's whole game better or worse on the day, with Important Matches weighted by the match. The app already pastes both, and uses them only for Player Removal's cautions. How much each is worth is promised for Part 3, so nothing should change yet.

## How the source was read

The source is the FM-Arena thread "FM27 Match Engine Study, Part 2: Do your best, leave the rest to fate", in Guides, Researches and Hints, by Ben Cheung, signed "Right Mate". The post is dated "Wednesday at 12:44". Read on Monday 30 November 2026, that is Wednesday 25 November 2026. It has one post and no replies. The owner supplied it as one screenshot (2876 × 13562 pixels; the full-size file was in the owner's Downloads). Its web address is not shown.

- **The text was read by OCR** with `tools/read_screenshot.swift`, and every table was checked by eye against the image and the post's own charts.
- **The site's pinned menu bar covers the first row of the first table** (100 matches). The chart below it gives that row as ±7.7, and it agrees with the binomial margin, ±7.8 [CHECK].
- The pack-by-pack data are published by the author in the GitHub repository `rightmateapp/FM-Lab-Studies` (`fm27-run-count`). They were not read for this report.

Labels:

- **[FM27-T]**: measured by the author, running FM27 on builds 27.1.0 and 27.1.1 from saves stopped just before kick-off.
- **[THEIRS]**: the author's own view, which the post marks as not measured.
- **[CHECK]**: arithmetic done for this report on the post's own figures.

## 1. How the tests were run

Just before kick-off, FM "packs" the match: the squads, tactics and conditions are fixed into one packed match, and the engine plays from that. The author stopped one save just before kick-off and packed the match again and again, saving and loading each time. The save never moves, so training, morale, injuries and news are the same in every pack. Whatever differs between two packs comes from the packing.

## 2. How many matches a test needs [FM27-T]

The 95% margin for one pack's win rate, at a win rate of about 80% (wider nearer 50%):

| Matches played | Margin (win %) |
|---|---|
| 100 | ±7.7 |
| 200 | ±5.5 |
| 500 | ±3.5 |
| 1,000 | ±2.4 |

These are the binomial margins for a win rate of 80% [CHECK]. More matches narrow the margin, but cannot remove a pack's own deviation from the true figure, so a test must use several packs.

## 3. The same match, packed again [FM27-T]

Nine home fixtures (three each for Leicester City, KuPS and Barcelona), each packed 10 times and played 200 times a pack: 18,000 matches. Between the lowest and highest pack the win rate differed by up to 16.5 points, but each 200-match pack carries about ±5.5 of sampling error. With that removed, the difference between packs (standard deviation, win % points):

| Fixture | Difference between packs |
|---|---|
| Barcelona v Atlético Madrid | 4.6 |
| Leicester v Walsall | 3.3 |
| Barcelona v Real Madrid | 3.1 |
| Five others (Leicester v Middlesbrough and Coventry; KuPS v Gnistan, SJK and AC Oulu) | 2.0 to 3.2 |
| Barcelona v Sevilla | 0.0 |

The cleanest evidence comes from packs played 2,000 times. Two packs of Leicester v Walsall gave 72.5% and 79.5%; three more, played 1,000, 1,500 and 2,000 times, gave 80.8%, 85.7% and 74.2%. "Those gaps are real."

## 4. Where the difference comes from: one value per player [FM27-T]

The seed behind a pack is a timestamp: the milliseconds since the machine started, recorded when the match is packed (checked on 270 packs). It has nothing to do with the clubs, players or tactics. Before kick-off the game uses it to make a long series of draws. To find which draws matter, the author took the 72.5% pack of Leicester v Walsall and copied in, piece by piece, what differed in the 79.5% pack (2,000 matches each):

| Copied from the 79.5% pack into the 72.5% pack | Win % |
|---|---|
| Nothing | 72.5 |
| Everything that differs between players | 77.8 |
| One per-player value only | 79.7 |
| A second per-player value | 73.7 |
| A third per-player value | 72.5 |
| The whole timestamp (every draw) | 79.5 |

**What the value is.** For each player, the game takes his Consistency and Important Matches attributes, "blends them with a weight that depends on the match", adds a few random draws, and stores a number between 1 and 57. That number feeds "one common adjustment to all of the player's match attributes, so his shooting, passing, tackling and the rest rise or fall together", by roughly ×0.92 to ×1.11 in this pair of packs. "The higher the number, the weaker he plays."

In the 72.5% pack the Leicester starters averaged 35.3 and the Walsall starters 21.4. In the 79.5% pack, 24.9 and 28.4. Leicester won more often when its own players drew lower and Walsall's higher.

**The check.** The author took the 10 Barcelona v Atlético Madrid packs, wrote the first pack's values into every player in all ten before kick-off, and played 200 matches each:

| | Win % by pack | Mean | SD |
|---|---|---|---|
| As packed | 63.5, 71.0, 68.5, 63.5, 74.0, 76.0, 59.5, 59.5, 66.0, 68.5 | 67.0 | 4.6 |
| Values fixed | 63.5, 74.0, 64.0, 66.5, 66.5, 67.0, 65.5, 63.0, 71.0, 71.5 | 67.2 | 1.7 |

The SDs are with sampling error removed. The raw spreads of the ten figures are 5.7 and 3.7, and taking out 3.3 of binomial noise at 67% over 200 matches gives 4.6 and 1.7 [CHECK]. "About 86% of the variance between packs disappears" (1 − 1.7² / 4.6² = 0.86 [CHECK]). What is left is within what ten packs can resolve, and may come from per-player values not yet tested.

**What is not said:** how Consistency and Important Matches are each weighted; which way each moves the number (presumably higher attributes give lower, better numbers, but the post does not say); how the match's weight is set (importance, competition, opponent); and the full ×-range across all values. The author says Part 3 will show "how much each of the two attributes counts" with the competition and the opponent, and what raising or lowering them does.

## 5. Changing the tactic [FM27-T]

Three Barcelona tactics already in the save, each played on the same 30 packs (10 against each of Sevilla, Real Madrid and Atlético Madrid), 2,000 matches per tactic per opponent. Win %, and the difference from the 4-2-3-1 averaged pack by pack with its 95% margin:

| Opponent | 4-2-3-1 double DM | 4-3-3 DM wide | 4-1-4-1 right WB forward | 4-3-3 minus 4-2-3-1 | 4-1-4-1 minus 4-2-3-1 |
|---|---|---|---|---|---|
| Sevilla | 82.8 | 85.6 | 85.2 | +2.8 ±2.3 | +2.5 ±2.4 |
| Real Madrid | 47.5 | 52.2 | 45.7 | +4.8 ±3.6 | −1.8 ±2.9 |
| Atlético Madrid | 67.0 | 65.8 | 69.8 | −1.2 ±3.4 | +2.9 ±3.5 |

Single packs are noisier. Against Real Madrid, 4-3-3 minus 4-2-3-1 came out at +0.0, +1.5, +4.0, +4.0, +14.0, +11.0, +6.5, −2.5, +1.5 and +7.5 on the ten packs, 200 matches each; their mean is the +4.8 above [CHECK]. "Compare them on the same set of packs." On the same pack, the tactic does change the match: only 8 to 10% of matches finished with the same score after the change.

## 6. What the author measured, and what they only think

- **Measured:** everything above. The largest change tried, a whole new tactic, moved the win rate by up to about 5 points on average, everything else equal.
- **Not measured** [THEIRS]: a single team instruction worth roughly 1 to 3 points, and several good changes together perhaps 5 to 8. Changes made during a match were not tested. Most of the tactic test was played by the stronger side, so the author cannot say how much more a tactic gives the weaker one. They believe "the underdog gains the most from every one".
- **Limitations, in the author's words:** nine fixtures, three saves, one game version (27.1.0, with one check on 27.1.1). The component tests come from one or two fixtures, and the tactic test covers one club and three tactics. "These are measurements, not laws."

## 7. What this means for the app

1. **Consistency and Important Matches now have a mechanism in FM27.** Each match, they feed a value that scales a player's whole game, with Important Matches presumably weighted by the match. The app's rating leaves both out (`fm27-attribute-weights-and-role-thresholds.md`, section D, dropped them as hidden). Player Removal uses them only as cautions (`removalRules`, carried over from FM26). The goalkeeper research left Important Matches out because two campaigns disagreed. This study does not size either attribute's effect. When Part 3 does, the natural place is selection: a factor by match importance, beside condition, sharpness and jadedness, rather than the rating. **Nothing to change until then.**
2. **The luck of the day is large next to the app's fine distinctions.** One pack can move a side's win rate by about 3 to 5 points, as much as a whole tactic. The app's lineup choices between near-equal players are worth far less than that on any one day. That is a reason to keep those choices explainable and stable rather than finely tuned. It is no reason to change a rule.
3. **Reading other studies.** Any study the owner sends that compares settings on a few hundred matches from one pack is within this noise. A difference of a few points from 200 matches on one pack says nothing. This is a test for later research documents, not for the app.

## 8. Evidence gaps

- Part 1 of the study, not seen.
- Part 3 (now `fm27-form-value-weight-by-match.md`) gives the split between the two attributes by match, but not the size of either.
- The two other per-player values, one of which moved the Leicester win rate by about 1 point.

## Sources

1. FM-Arena, Guides, Researches and Hints: "FM27 Match Engine Study, Part 2: Do your best, leave the rest to fate", by Ben Cheung (signed Right Mate), Wednesday 25 November 2026 (shown as "Wednesday at 12:44"). One post, no replies. Read from a screenshot supplied by the owner on 30 November 2026, by OCR checked by eye; web address not shown.
2. Pack-by-pack data, named in the post: GitHub `rightmateapp/FM-Lab-Studies`, folder `fm27-run-count`. Not read.
