# FM27: how much Consistency and Important Matches count in a given match

Date: 30 November 2026. The owner supplied a screenshot of Part 3 of Right Mate's FM27 match-engine study, the fifth thread for research documents. It continues `fm27-match-packing-and-form-value.md` (Part 2), which found a hidden per-player form value drawn when a match is packed. Part 3 asks how much of that value comes from each of the two attributes behind it.

**Update, 30 November 2026 (Part 4):** `fm27-learning-a-tactic-and-form-attributes.md` raised and lowered both attributes by 4 for every matchday player, in league and cup, over 8,000 matches per version, and found no clear difference. Any effect on results is small.

## Answer in short

- **The split is not fixed.** For every player in every match the game works out a weight out of 20. At 20 the form value is built entirely from Important Matches; at 0, entirely from Consistency. A weight of 5 is three parts Consistency to one part Important Matches. [FM27-T]
- **The competition sets most of it.** The same two clubs, Walsall v Leicester, gave Leicester's starters 4 to 6 in the EFL Trophy and 10 to 15 as a League One match. Most pairings jumped to 10 or more once the league was used. Home or away moves it by about 1, and the date hardly at all. [FM27-T]
- **The opponent sets the rest.** The stronger the other side, the higher the weight. Atlético Madrid's starters at home got 16 against Real Madrid, 13 against Barcelona, 10 against Sevilla and Villarreal, 8 against Getafe and 7 against Levante and Elche. [FM27-T]
- **It also reads** how the two sides compare in strength, club reputation, rivalry, whether the match is a friendly, and in the league the table position and games played. When a side is the weaker one in a league match, it also reads its manager's hidden Ambition. [FM27-CODE, the post's wording]
- **It changes results.** One cup match given the players' league weights, and nothing else, moved Leicester's win rate from 85.1% to 78.8% over 2,000 matches each. That is −6.3 points, ±2.4: about the size of a whole new tactic. From a single packed match. [FM27-T]
- **What is still unknown is what matters most for the app.** Nobody has yet measured which way a higher Consistency or Important Matches moves a player's form value, or by how much. The authors call that the next test. [FM27-T, still open]
- **For the app:** the app already knows what sets the weight: each fixture's competition (league, cup or friendly) and the opponent's strength. Once the size is measured, a player's form attribute for a match could be read as a blend, roughly (weight × Important Matches + (20 − weight) × Consistency) / 20. That would make Important Matches count in big league matches and Consistency in cups and against weak sides. Nothing should change until the size is known.

## How the source was read

The source is the FM-Arena thread "FM27 Match Engine Study, Part 3: Why a cup tie isn't a league match", in Guides, Researches and Hints, by Ben Cheung, signed "Right Mate". It has three posts, shown as Friday 10:17, 10:30 and 11:36. Read on Monday 30 November 2026, that is Friday 27 November 2026. The owner supplied it as two screenshots (2876 × 9636 and 2876 × 9670 pixels; the full-size files were in the owner's Downloads). The second was taken to recover what the first missed. Its web address is not shown.

- **The text was read by OCR** with `tools/read_screenshot.swift`, and the charts were checked by eye against the images.
- **Between the two captures the whole thread is read.** In the first, a figure after the Walsall v Leicester result did not load, and post #2, by the forum's administrator Zippo, was folded behind "Click to expand…". The second has both, but the site's pinned menu bar covers part of "If you test tactics", which the first shows whole.
- Data, named in the post: GitHub `rightmateapp/FM-Lab-Studies`, folder `fm27-run-count`. Not read.

Labels:

- **[FM27-T]**: measured by the authors on build 27.1.0, from League One, League Two and La Liga fixtures in one save. Part 2 checked that 27.1.1 plays the same.
- **[FM27-CODE]**: inputs the post says the weight reads, without saying how each was found or how much each counts.
- **[OPINION]**: experience with no data.
- **[CHECK]**: arithmetic or reading done for this report.

The authors read the weights out of packed matches, for the starting elevens of many fixtures, and looked at what moved them.

## 1. The weight and what sets it [FM27-T]

**By competition** (weight for the starting eleven; 20 = all Important Matches, 0 = all Consistency):

| Who, where | Weight |
|---|---|
| Leicester starters, League One | 10 to 15 |
| Leicester starters, EFL Trophy | 4 to 6 |
| League One clubs, EFL Trophy | 4 to 5 |
| League Two clubs, EFL Trophy | 5 to 8 |

"Most pairings jumped to 10 or more once the league name was used. A few stayed at 6 to 8, and we haven't looked into those."

**By opponent** (median of the home side's starting eleven):

| Opponent | Atlético Madrid at home | Getafe at home |
|---|---|---|
| Real Madrid | 16 | 12 |
| Barcelona | 13 | 13 |
| Sevilla | 10 | |
| Villarreal | 10 | |
| Getafe | 8 | |
| Levante | 7 | 8 |
| Elche | 7 | 8 |

"So it follows the opponent and not the club. The stronger the other side, the more of the number comes from Important Matches."

**What else it reads** (the post's list): how the two sides compare in strength, club reputation, any rivalry between them, and whether the match is a friendly. In the league it adds table position and games played. In league matches, when a side is the weaker one, it reads one of its manager's hidden attributes, Ambition. In the authors' save the human manager has all seven hidden personality attributes at 10. How much each input counts is not given.

**Players in one team get different weights.** The post gives ranges and medians for an eleven, and lists "why players in the same team get different weights" as open.

## 2. Does the weight change results? [FM27-T]

One packed EFL Trophy match, Walsall v Leicester. The authors changed only the weights: every player got the weight he has in a league match, and the few who appear only in the cup squad got their club's median. Over 2,000 matches each, Leicester's win rate went from 85.1% to 78.8%, a drop of 6.3 points (±2.4), and goals per match fell from 2.60 to 2.24.

The authors do not yet know why the change went against Leicester. That needs a comparison of who is strong on which attribute in each eleven. One measurement, "not a rule". The post's chart shows the two win rates with 95% margins of about ±2.4 each: 85.1% with the cup weights as packed, 78.8% with the league weights swapped in.

A quicker first try changed only the competition's name, turning the cup match into a league match. The win rate fell from 85.1% to 65.1%. The authors do not put that on the weights, since the change also altered who was in the squads and left the cup rules in place.

## 3. Does the whole team rise and fall together? [FM27-T]

No sign of it. In the 30 Barcelona packs of Part 2, for the eleven starters in all of them, the authors compared how much the side's average form value moved from pack to pack with how much it would move if every player were drawn on his own. The ratio came out at 0.54 to 1.40 across the three fixtures. A team that rose and fell together would sit well above 1.

**A separate team-wide term.** It is built from the starters' morale and another per-player quantity that follows Leadership closely (correlation 0.79). It only ever takes points away, and only when it is low; a high value adds nothing. Its cost in win rate is not measured.

## 4. The reply about AI managers [OPINION]

Zippo, the forum's administrator (#2): "long time ago we noticed that those things have a quite significant impact on the result". His hint, quoting an earlier post of his own: AI managers set their tactical approach from the reputation of the competition and of their team within it. With a competition reputation of 10,000, a team of 6,000 sees itself as an underdog and plays cautiously "for every match"; a team near 10,000 sees itself as a top side and plays very attacking football. He closes: "Maybe I'm missing something but I didn't notice you guys have covered that important aspect of the game which has significant impact on the result."

The authors' answer (#3): their study is narrower, but the inputs overlap. The weight reads both clubs' reputations, how they compare in strength and the competition, and the weaker side's manager's Ambition in the league. So "the manager's view of 'are we the underdog here' doesn't just shape the tactics, it feeds into how his players are rated on the day". The AI's tactical approach itself is outside their method, which packs a match after the line-ups and tactics are set.

## 5. Still open (the authors' list)

- Why players in the same team get different weights.
- Whether the form value is drawn again during the match. Until that is known, "take off the player who drew low" is "a guess and not advice".
- How much the team-wide term matters.
- **What raising or lowering Consistency and Important Matches does to the number.** It needs the In-game Editor, and it is "the next thing we'll run".

## 6. What this means for the app

The app records each fixture's competition (league, cup, friendly) and, when the owner pastes the opponent's squad, the opponent's strength against his own (much stronger to much weaker). It reads Consistency and Important Matches for every player and uses them only in Player Removal's cautions. Each fixture also has an importance, set by the owner or suggested by `ImportanceAdvisor`, which uses competition, opponent and schedule.

1. **The weight's inputs are ones the app already holds.** Competition and opponent strength set most of the weight. Home or away and the date hardly matter. The suggested importance already rises with the opponent's strength and in the league. A future rule could map each fixture to a weight: low in cups and friendlies, about 10 to 15 in the league, highest against much stronger sides. It could then blend the two attributes as (w × Important Matches + (20 − w) × Consistency) / 20.
2. **Not yet.** Two things are missing:
   - Which way each attribute moves the form value. The obvious reading is that higher attributes draw better values, but neither Part 2 nor Part 3 shows it.
   - How large the effect is in a match, per attribute point.

   The one result, −6.3 points from changing the weights, went against the stronger side for reasons the authors have not worked out. A selection factor sized on it would be a guess. The authors' next test, raising and lowering the attributes in the editor, would size it.
3. **One thing to note for the cautions now.** Player Removal's caution on low Important Matches matters most for a player who starts big league matches against strong sides, and hardly at all for a cup or squad player. Its caution on low Consistency is the other way round. The cautions carry no points, so no outcome changes. Saying so in their wording would be a small change for the owner to decide.
4. **The team-wide term** follows morale and leadership and only takes points away when low. The app reads Leadership but not morale. Nothing to do without a size.

## Sources

1. FM-Arena, Guides, Researches and Hints: "FM27 Match Engine Study, Part 3: Why a cup tie isn't a league match", by Ben Cheung (signed Right Mate), Friday 27 November 2026 (shown as "Friday at 10:17"). Posts: #1 the study; #2 Zippo, administrator, Friday at 10:30; #3 Ben Cheung, Friday at 11:36. Read from two screenshots supplied by the owner on 30 November 2026, by OCR checked by eye; web address not shown.
2. `fm27-match-packing-and-form-value.md`, for Part 2.
