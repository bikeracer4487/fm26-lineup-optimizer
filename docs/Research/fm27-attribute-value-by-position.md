# FM27 attribute value by position: Purity's outfield campaign

Date: 30 November 2026. The owner supplied a screenshot of Purity's FM-Arena thread, the tenth source for research documents. Its goalkeeper campaign is already the basis of the app's goalkeeper rating (`fm27-goalkeeper-attributes.md`, read from the web on 28 November). This report covers the part not used yet: what +1 level of each attribute is worth in one outfield player, by position. That is the evidence the app lacks for position emphasis (proposal P1).

## Answer in short

- **Position matters for some attributes, a lot.** 13 of 50 attributes differ between positions at p < 0.05, against about 2.5 expected by chance. The clearest (p < 0.001) are Pace, Jumping Reach, Acceleration, Anticipation, Stamina, Finishing and Strength. [FM27-T]
- **The striker is worth the most per attribute point.** For a striker, +1 Pace is worth +0.90 goals a season, about twice a winger's or wing-back's. Jumping Reach is worth +0.73 for a striker, +0.35 for a centre-back and +0.05 for an attacking midfielder. Finishing counts for the striker and, less, the attacking midfielder. [FM27-T]
- **Pace or Acceleration first, by position.**
  - Striker, attacking midfielder and wing-back: Pace leads.
  - Centre-back: Acceleration and Jumping Reach come before Pace.
  - Defensive midfielder: only Acceleration stands out.
  
  [FM27-T]
- **Most technical attributes show nothing at any position:** Passing, Technique, Tackling, Marking, Positioning, Crossing, Vision, Decisions, Composure and First Touch. Dribbling is the exception, confirmed for the attacking midfielder. [FM27-T]
- **The Playbook's per-position figures are this thread's.** The AI summary (`fm27-playbook-ai-summary.md`) credited them to caiograco's study 13b. Every figure it gives matches Purity's goals table here. Its "Brentford 3-4-2-1, 200k matches" is Purity's setup. Both documents are corrected.
- **For the app:**
  - Position emphasis now comes from the FM26 tables. This table could replace them for the five positions it covers.
  - The app normalises each position's weights to sum to 1, so a rating cannot show that a striker's attributes are worth more in absolute terms than a defensive midfielder's.
  
  Both are added to P1 in `docs/notes/proposed-changes-from-research.md`.

## How the source was read

The source is the FM-Arena thread "Attribute importance by position in FM27: a test on my own tactic", in Guides, Researches and Hints, started by Purity on 13 November 2026. The owner supplied one screenshot (2876 × 20778 pixels; the full-size file was in the owner's Downloads). It was read by OCR with `tools/read_screenshot.swift`, and every table was checked by eye against the image.

- **Covered:** posts #1 to #9 (13 and 14 November 2026).
- **Not seen:**
  - At about 16,390 pixels the capture starts the thread again from the top and repeats #1 to part of #2.
  - Anything after #9, including the thread's second page, which `fm27-goalkeeper-attributes.md` read on the web.
  - No line was hidden by the menu bar in the unique part, and no image failed to load.
- **The goalkeeper campaign (#8)** is not analysed again here. Its table matches what `fm27-goalkeeper-attributes.md` records from the web.

Labels:

- **[FM27-T]**: measured by Purity on the FM27 build of 12 November 2026 (27.0.x).
- **[OPINION]**: no data.
- **[CHECK]**: arithmetic or a comparison made for this report.

## 1. Method [FM27-T]

- Purity's own harness replays FM27's real match engine outside the game.
- **Club and season:** Brentford (mid-table), a saved 38-match Premier League season with real opponents.
- **Tactic:** a 3-4-2-1 of 3 ball-playing centre-backs, 2 wing-backs, 2 box-to-box midfielders in the DM slots, 2 attacking midfielders and 1 complete forward (the roles are given in #4). The goalkeeper and opponents never change, and the assistant makes the substitutions.
- **Variation:** in every simulation each of the 50 attributes of each outfield player is set to its real level plus a random shift of −5 to +5 (clamped 1 to 20). That is 10 players × 50 attributes at once.
- **Sample:** 50,000 configurations × 4 seeds = 200,000 simulated matches.
- **Analysis:** goal difference is regressed on the summed level changes per position group, with fixture fixed effects and errors clustered by configuration. Each coefficient is the value of +1 level of one attribute in one player of that position, in goal difference a season. "Team" is one coefficient for all 10 outfield players together.
- **Confirmation:** * means |z| > 2 with the same sign in both random halves. Anything else is "not shown".
- **Checks:**
  - Fabricated data with a known effect was recovered (5.2% false alarms for 5% expected).
  - On 1,800 new configurations the weights predict points on about the right scale (slope 0.8 to 0.9).
  - Effects add up across players (no diminishing returns).
  - Jumping Reach is convex: worth more at high levels.
- **Limits** (#1): one club, one tactic, mostly levels 8 to 18, single matches only (no Natural Fitness or injury effects over a season). The striker's estimates are the noisiest (one player). The goalkeeper is not covered by this campaign.

## 2. Goal difference a season for +1 level in one player [FM27-T]

Purity: "×0.7 is roughly real points". † = differs by position (p < 0.001). 95% margin about ±0.09 for the striker, ±0.06 for the attacking midfielder, wing-back and defensive midfielder, and ±0.05 for the centre-back. All 50 attributes, in the thread's order (by team effect).

| Attribute | Team | ST | AM | WB | CB | DM |
|---|---|---|---|---|---|---|
| Acceleration † | +0.34* | +0.70* | +0.30* | +0.33* | +0.34* | +0.23* |
| Pace † | +0.34* | +0.90* | +0.39* | +0.40* | +0.23* | +0.11 |
| Jumping Reach † | +0.22* | +0.73* | +0.05 | +0.10* | +0.35* | +0.09 |
| Stamina † | +0.19* | +0.34* | +0.20* | +0.28* | +0.14* | +0.09 |
| Anticipation † | +0.15* | +0.37* | +0.15* | +0.15* | +0.14* | +0.02 |
| Strength † | +0.14* | +0.21 | +0.26* | +0.15* | +0.07 | +0.08 |
| Dribbling | +0.10* | +0.13 | +0.14* | +0.15 | +0.04 | +0.08 |
| Concentration | +0.09* | +0.26* | +0.08 | +0.05 | +0.10 | +0.06 |
| Balance | +0.09* | +0.24* | +0.12* | +0.09 | +0.08 | +0.02 |
| Finishing † | +0.07* | +0.27* | +0.14* | +0.06 | 0 | +0.04 |
| Pressure | +0.06* | +0.13* | +0.01 | +0.05 | +0.08 | +0.07 |
| Important Matches | +0.06* | +0.15 | +0.05 | +0.06 | +0.04 | +0.07 |
| Determination | +0.06* | +0.09 | +0.07 | +0.01 | +0.07* | +0.05 |
| Vision | +0.04 | +0.02 | +0.02 | +0.04 | +0.06 | +0.02 |
| Dirtiness | −0.04 | −0.03 | −0.05 | −0.04 | −0.05 | 0 |
| First Touch | +0.03 | +0.10 | −0.01 | +0.04 | +0.01 | +0.08 |
| Work Rate | +0.03 | +0.01 | +0.02 | −0.01 | +0.06 | +0.05 |
| Composure | +0.03 | +0.01 | +0.06 | +0.04 | −0.01 | +0.07 |
| Professionalism | +0.03 | +0.01 | +0.05 | +0.01 | +0.06 | +0.01 |
| Heading | +0.03 | +0.15 | +0.07 | −0.04 | +0.03 | +0.01 |
| Long Shots | +0.03 | −0.03 | +0.09 | +0.05 | 0 | 0 |
| Technique | +0.02 | +0.07 | +0.01 | +0.02 | +0.01 | +0.03 |
| Free Kicks | +0.02 | +0.01 | +0.03 | +0.01 | +0.03 | +0.03 |
| Decisions | +0.02 | +0.08 | +0.02 | +0.04 | 0 | +0.01 |
| Penalty Taking | −0.02 | −0.02 | −0.03 | −0.01 | −0.02 | +0.01 |
| Adaptability | +0.02 | 0 | +0.04 | −0.02 | +0.04 | −0.01 |
| Positioning | −0.02 | −0.06 | +0.01 | −0.04 | −0.01 | −0.02 |
| Bravery | +0.01 | −0.01 | +0.05 | −0.02 | +0.01 | +0.03 |
| Loyalty | −0.01 | 0 | −0.03 | 0 | −0.04 | +0.03 |
| Aggression | −0.01 | +0.02 | −0.01 | 0 | −0.04 | −0.01 |
| Injury Proneness | +0.01 | +0.03 | 0 | −0.06 | +0.04 | +0.05 |
| Off The Ball | −0.01 | −0.01 | −0.03 | +0.02 | −0.02 | −0.01 |
| Marking | −0.01 | +0.07 | −0.01 | −0.03 | −0.04 | +0.02 |
| Versatility | −0.01 | +0.03 | 0 | −0.07 | 0 | +0.01 |
| Temperament | −0.01 | −0.05 | +0.06 | 0 | −0.04 | −0.01 |
| Flair | −0.01 | −0.01 | +0.02 | +0.01 | 0 | −0.06 |
| Ambition | +0.01 | +0.03 | −0.01 | −0.03 | +0.01 | +0.03 |
| Long Throws | −0.01 | −0.01 | −0.02 | +0.06 | −0.02 | 0 |
| Crossing | +0.01 | −0.01 | 0 | +0.05 | −0.03 | 0 |
| Tackling | 0 | −0.08 | +0.05 | −0.02 | +0.02 | −0.05 |
| Natural Fitness | 0 | +0.01 | +0.01 | +0.01 | −0.02 | −0.01 |
| Passing | 0 | −0.01 | −0.03 | +0.01 | 0 | −0.01 |
| Agility | 0 | −0.09 | +0.02 | −0.03 | 0 | +0.05 |
| Teamwork | 0 | 0 | +0.01 | −0.03 | −0.01 | +0.02 |
| Corners | 0 | −0.05 | +0.02 | +0.01 | −0.03 | 0 |
| Consistency | 0 | +0.07 | −0.02 | 0 | +0.01 | −0.01 |
| Sportsmanship | 0 | +0.04 | +0.03 | −0.02 | −0.02 | 0 |
| Leadership | 0 | −0.01 | −0.01 | +0.01 | 0 | 0 |

No weaker-foot attribute is in the table.

**Real points** (#7), for the 14 attributes listed. 95% margin (median): team ±0.02, striker ±0.07, attacking midfielder ±0.05, wing-back ±0.05, centre-back ±0.04, defensive midfielder ±0.05.

| Attribute | Team | ST | AM | WB | CB | DM |
|---|---|---|---|---|---|---|
| Acceleration | +0.24* | +0.48* | +0.21* | +0.24* | +0.24* | +0.17* |
| Pace | +0.24* | +0.60* | +0.29* | +0.29* | +0.15* | +0.08 |
| Jumping Reach | +0.15* | +0.49* | +0.04 | +0.09* | +0.25* | +0.05 |
| Stamina | +0.13* | +0.25* | +0.13* | +0.19* | +0.10* | +0.06 |
| Anticipation | +0.10* | +0.24* | +0.12* | +0.12* | +0.09* | +0.01 |
| Strength | +0.09* | +0.14 | +0.18* | +0.11* | +0.04 | +0.04 |
| Dribbling | +0.06* | +0.10 | +0.09* | +0.08 | +0.02 | +0.05 |
| Concentration | +0.06* | +0.18* | +0.07 | +0.03 | +0.07 | +0.02 |
| Balance | +0.07* | +0.17* | +0.08* | +0.07 | +0.06 | +0.01 |
| Finishing | +0.05* | +0.22* | +0.08* | +0.05 | +0.01 | +0.02 |
| Pressure | +0.04* | +0.10* | −0.01 | +0.04 | +0.07 | +0.03 |
| Important Matches | +0.04* | +0.09 | +0.04 | +0.02 | +0.02 | +0.06 |
| Determination | +0.04* | +0.06 | +0.05 | +0.01 | +0.04* | +0.05 |
| Dirtiness | −0.02 | −0.01 | −0.04 | −0.01 | −0.04 | −0.00 |

**Goals and expected points** (#1). Expected points (from xG) are far more precise but blind to finishing. Of the 30 confirmed effects, 27 are also significant in real points and in expected points, with the same sign. The other 3:

- Finishing for the striker and attacking midfielder: pure conversion. Striker goals +0.27 against 0.00 in expected points.
- Determination for the centre-back: same sign everywhere, just under the line in points (z 1.9).

For the striker, Heading (+0.15 against −0.03 in expected points) and Strength (+0.21 against +0.06) also act through conversion. About 25 effects show in expected points but not in goals (for example Concentration for wing-backs). The expected-points table (#7, 17 attributes) is in the thread and is not reproduced here.

## 3. Replies

- **#2 caiograco:** worth redoing with other setups, "but the differences are pretty clear".
- **#3 squirrel_plays:** surprised by the low Stamina weight for defensive midfielders and by centre-back Jumping Reach below the striker's. Asks whether defensive midfielders are the least important outfield position. [OPINION]
- **#4 Purity:** that matches their feel ("my DMs don't do much during matches, they mainly bring balance"). Gives the roles, plans other tactics, and is surprised Long Shots gives defensive midfielders nothing. [OPINION]
- **#5 Falbravv** asked whether "goals" meant goal difference. **#6 squirrel_plays** read it as goal difference. **#7 Purity** confirmed it ("this is goal difference") and added the points and expected-points tables.
- **#8 Purity:** the goalkeeper campaign (see `fm27-goalkeeper-attributes.md`).
- **#9 Kamas** (14 November): the table rescaled per position for Genie Scout, each position's largest value set to 100. For example: striker Pace 100, Jumping Reach 81, Acceleration 78, Anticipation 41; defensive midfielder Acceleration 100, Pace 48. That rescaling is exactly how a per-position weight table would be built from these figures [CHECK: 0.73 / 0.90 = 81, 0.11 / 0.23 = 48]. Kamas's lists include unconfirmed values.

## 4. Against the other FM27 work [CHECK]

- **harvestgreen22's four-tactic test** (`fm27-attribute-levels-four-tactics.md`) moves every outfield player at once. Its order (Pace, Acceleration, Stamina, Jumping Reach, Anticipation, then Pressure, Strength, Concentration, Balance) agrees with Purity's team column. Purity's Work Rate is +0.03 against harvestgreen22's 11 points from 1 to 20. Most of harvestgreen22's Work Rate effect lies below level 8, which Purity's shifts around real levels seldom reach.
- **Natural Fitness** is 0 here, but this is single matches, which cannot show it (Purity's own limit). Neither test settles it.
- **Consistency and Important Matches:** Consistency 0 for the team; Important Matches +0.06* goals (+0.04* points) a level, per player. Four levels below 8 would cost about 0.16 points a season [CHECK]. This agrees with Right Mate's Part 4 (`fm27-learning-a-tactic-and-form-attributes.md`): real, and small.
- **Pressure** +0.06* for the team and +0.13* for the striker, the only positions confirmed. It agrees with harvestgreen22 and with the nerves term in `fm27-match-engine-internals.md`.
- **The match-engine reading** (`fm27-match-engine-internals.md`) explains the striker's large values: Pace, Acceleration and Jumping Reach act through the real value in the chase and the aerial contest, which the striker faces most.

## 5. The Playbook's figures are Purity's

`fm27-playbook-ai-summary.md`, section 1, gives per-position values "Brentford 3-4-2-1 replay study, 200k matches", credited to caiograco's study 13b (post 523). Every figure in it equals Purity's goals table above, including:

- Striker Pace +0.90, Jumping Reach +0.73, Acceleration +0.70, Anticipation +0.37, Stamina +0.34, Finishing +0.27.
- Defensive midfielder Acceleration +0.23, Pace +0.11.
- Wing-back Crossing +0.05.

Its "CA traps" list is Purity's "show nothing" attributes. The setup (Brentford, 3-4-2-1, 200,000 matches) is Purity's. The credit is most likely a muddle with caiograco's thread, where the Playbook also cites "the combined chart with Purity's results (post 613)". This report treats them as Purity's figures, first-hand from this thread. The Playbook document and the proposals list are corrected.

## 6. What this means for the app

How position emphasis works today (`RatingProfile.fm27EngineTests`, `Rating/RatingProfile.swift`):

- Each outfield position takes the FM27 base weight of each attribute, multiplied by (1 − 0.5) + 0.5 × min(r, 2). Here r is the attribute's FM26 weight at that position over its mean FM26 weight across the thirteen outfield positions (`rating_tables.json`).
- The result is normalised to sum to 1 at each position.
- So the multiplier lies between 0.5 and 1.5, its source is the FM26 tables (carried over), and every position's weights total the same.

What this thread changes:

1. **Position emphasis could come from FM27 data** for the five positions tested: striker, attacking midfielder (central), wing-back, centre-back and defensive midfielder. For example, use each position's goals column for confirmed effects, or with a floor for unconfirmed ones, normalised to sum to 1 as the goalkeeper's weights are. The FM26 tables would stay only for positions this tactic has no player in: full-backs, wide and central midfielders, wide attacking midfielders. Proposal P1 is extended with this.
2. **The curves** would still come from harvestgreen22's whole-team levels. Purity's figures are slopes around real levels (mostly 8 to 18) and say only that Jumping Reach is convex.
3. **Absolute value by position.** The app normalises each position's weights to 1. A striker rated 120 and a defensive midfielder rated 120 look equally good, though by this table a striker's attribute points are worth two to three times a defensive midfielder's. Where the app compares a player's ratings across slots, it assumes the scales are alike: his best slot in Player Removal and Contracts' worth, a candidate's headline slot in Scouting, depth shares. This is recorded as an open point in P1, not a proposal, since it would change what a rating means.
4. **P2 (Pressure):** confirmed small and positive here. **P4 (Consistency and Important Matches):** confirms both are small, which supports dropping or shrinking the removal points.

## 7. Evidence gaps

- Positions the tactic lacks: full-back in a back four, central midfielder, wide midfielder, winger. The "AM" here is central.
- One tactic and one club. Purity plans other tactics (#4).
- Single matches: no season-long effect of Natural Fitness or injuries.
- The thread after #9 (page 2) was not in this capture.

## Sources

1. FM-Arena, Guides, Researches and Hints: "Attribute importance by position in FM27: a test on my own tactic", Purity, started 13 November 2026 (https://fm-arena.com/threads/attribute-importance-by-position-in-fm27-a-test-on-my-own-tactic.125/, as recorded in `fm27-goalkeeper-attributes.md`). Posts #1 to #7 on 13 November and #8 and #9 on 14 November. Authors: #1, #4, #7, #8 Purity; #2 caiograco; #3, #6 squirrel_plays; #5 Falbravv; #9 Kamas. Read from a screenshot supplied by the owner on 30 November 2026, by OCR checked by eye.
2. `fm27-goalkeeper-attributes.md` (the goalkeeper campaign, #8), `fm27-attribute-levels-four-tactics.md`, `fm27-match-engine-internals.md`, `fm27-learning-a-tactic-and-form-attributes.md` and `fm27-playbook-ai-summary.md`, for comparison.
3. `LineupEngine/Sources/LineupEngine/Rating/RatingProfile.swift` and `Resources/rating_profile_fm27.json`, for the app's present position emphasis.
