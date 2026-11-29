# FM27 and FM26 goalkeepers: which attributes stop goals, and what current ability is spent on

Date: 28 November 2026. Asked by the owner, after the app rated a goalkeeper of current ability 94 above one of 114, to find out which attributes matter for a goalkeeper, on what evidence, and what a goalkeeper's current ability buys.

This report supersedes the goalkeeper passages of `fm27-attribute-weights-and-role-thresholds.md` (the per-position paragraph of its section 1, "Goalkeepers" in its section D and recommendation 9). That document says there is no FM27 goalkeeper data. That was true until 13 November 2026, when the first FM27 goalkeeper test was posted.

## Answer in short

- **Two attributes decide it.** In FM27, each point of a goalkeeper's Agility is worth about 0.50 league points a season and each point of Reflexes about 0.45. Three test campaigns by two independent testers agree, to within about 20%. [FM27-T]
- **Aerial Reach is third, at about 40% of Reflexes** (0.19 points a season a point). Concentration is fourth and small (0.13), and one of the two testers finds nothing for it. [FM27-T]
- **Almost everything else shows nothing measurable.** One on Ones, Positioning, Communication, Kicking, Throwing, Punching, Eccentricity, Decisions, Composure, Bravery, Passing and First Touch have no measurable effect on results in any FM27 test. Handling matters when it is very low and hardly at all above 8. Acceleration, Command of Area and Anticipation lean slightly positive and are not confirmed. Rushing Out leans slightly negative and is not confirmed. [FM27-T]
- **FM26 has no goalkeeper test.** The author of the one large FM26 attribute test says he did not test goalkeepers. FM26 is covered by FM27 after it and FM24 before it. [extract only]
- **FM24 agrees on the top two.** A results test puts Reflexes and Agility far ahead; a regression on match ratings puts Agility, Reflexes and Aerial Reach on top. [CARRY-FM24]
- **Current ability is mostly spent elsewhere.** Decisions is the dearest attribute for a goalkeeper (about 1.9 CA a point), and Handling, Bravery, Command of Area, Communication, Kicking, Positioning and One on Ones are all costed. Together those eight take about 42% of the bill and show little or nothing in the tests. The four attributes with a confirmed effect take about 26%. Twenty CA is about one point on every attribute that counts. The match engine does not read the CA number. [FM27-FIT, EDITOR-FM21, FM27-T]
- **The app's table agrees at the top and gives weight the tests do not support below it.** For a Ball-Playing Goalkeeper about 42% of the app's rating rests on attributes with no measured effect. A candidate table built only from the FM27 measurements is given below for the owner to accept or not.
- **The case that prompted this.** On the confirmed effects the two goalkeepers are level: B is ahead by 0.18 points a season, with an interval of about ±0.27. Counting the unconfirmed leans, B is ahead by about 1 point a season, nearly all of it from his Acceleration. No reading of the FM27 evidence puts A ahead.

## Evidence labels, and how each source was read

Labels on findings:

- **[FM27-T]**: tested in FM27, with the build, method and sample given beside the finding.
- **[FM27-RE]**: read from FM27's engine code by tracing. Not a results test.
- **[FM27-FIT]**: a statistical fit to FM27's own players. Not the game's table.
- **[EDITOR-FM21]**: the game's pre-game editor table for FM2021, as published by a third party.
- **[CARRY-FM24]**, **[CARRY-FM26]**: evidence from an earlier version, carried over.
- **[SI]**: an official Sports Interactive or SEGA page.
- **[REPRO]**: wording a fan site presents as the game's, with no origin stated.
- **[OPINION]**: opinion or speculation with no test.

How the pages were read, on 28 November 2026:

- **Read directly** means the page opened and was read through an automated page reader, not by eye. The reader answers through a summarising model, so a quotation is as the reader returned it.
- **Extract only** means the page could not be opened and the text is what a search engine quoted or summarised from it. Numbers in extracts were returned the same by several searches; the wording around them is not verified.
- FM-Arena moved to new forum software. Every old address (`fm-arena.com/thread/<number>-…` and `fm-arena.com/find-comment/<number>/`) now returns 404. So **every FM24 and FM26 thread on FM-Arena is extract only**. The FM27 threads are on the new software and were read directly.
- Sports Interactive's forum refuses automated reads (403). **Nothing on it was read directly.** No Sports Interactive staff statement on goalkeepers was found.
- The FM26 and FM27 manuals and the in-game tooltips were not reached.

The source list at the end says, for each source, which of these applies.

## The FM27 tests: Agility and Reflexes are worth about half a point a season each

### Who tested, and how

**Purity, campaign B** [FM27-T] [2]. Read directly. Posted 14 November 2026. Build: the thread says "FM27 build of 12 Nov 2026". His own replay harness runs FM27's match engine. One real Premier League club in a 3-4-2-1 plays its real 38 league fixtures; the ten outfield players never change; tactical effectiveness is forced to 100. Each of the goalkeeper's 48 visible attributes is set to its real level plus a random shift of −5 to +5, with larger shifts in a third of configurations. 200,000 simulated matches (50,000 configurations × 4 seeds). The analysis is a regression of goal difference with fixture fixed effects and errors clustered by configuration. "Confirmed" means |z| > 2 with the same sign in both random halves of the data. This is the only goalkeeper campaign with intervals.

**Purity, campaign A** [FM27-T] [1][5]. Read directly, and checked against a third party's CSV copy, which matches. Posted 13 November 2026. 72,000 simulated matches over 38 fixtures, the same idea, measured in real league points a season. No intervals. Purity calls it an old campaign. The build is not stated.

**caiograco, Fm-Match-Lab** [FM27-T] [1][6][7]. Read directly. His tool runs FM27's engine outside the game, on builds 27.0.0 and then 27.0.1 [4]. Three rounds:

- Round 1 (13 November 2026, "study 21"): one attribute at a time at +5, paired runs on the same seeds, an invented mid-table squad, measured in expected points. Result: "no single goalkeeper attribute +5 has a clear effect alone". He doubted it himself. Sample not given.
- Round 2 (14 November 2026, "study 13b"): 50,000 neutral-ground matches with random configurations and a regression for every attribute in every position. Agility and Reflexes dominate. He says the earlier test "was just too small to see it".
- Round 3 (15 November 2026): 50,000 matches with starters' attributes moved randomly ±5, Gegenpress, shown as change in win rate for +6 levels (12 to 18), each cell about ±0.2%. Goalkeeper Agility 2.8% (confirmed in both halves), Reflexes 2.2% (confirmed), Acceleration 0.9%, Aerial Reach 0.9%.

The two testers differ in tool, squad, tactic, venue and measure. Their results correlate 0.80 across 240 attribute-by-position cells [1].

**Why the first round saw nothing.** Round 1 measured expected points. caiograco: "The keeper saves more shots without changing the xG he faces, so xPts can't see it at all." [1] Any goalkeeper result measured in xG or expected points cannot see shot-stopping. That includes Fm-Match-Lab's first squad-wide tables, which the earlier document cites.

### Every attribute's effect, per point

All figures are for +1 on one goalkeeper attribute over a 38-match season. "B" is campaign B: league points, with its 95% interval, and whether it was confirmed in both halves. "A" is campaign A: league points a point averaged over 8 to 20, with the 1-to-20 total in brackets; it has no intervals. "13b" is caiograco's round 2: league points and goals against.

| Attribute | B: points a season (±95%) | B: confirmed | A: points a point, 8 to 20 (total 1 to 20) | 13b: points; goals against | Reading |
|---|---|---|---|---|---|
| Agility | +0.50 (±0.05) | yes | 0.57 (12.85) | +0.58; −0.93 | Measured, the largest. Three tests agree. |
| Reflexes | +0.45 (±0.06) | yes | 0.46 (12.58) | +0.50; −0.76 | Measured, large. Three tests agree. |
| Aerial Reach | +0.19 (±0.05) | yes | 0.15 (3.12) | +0.16; −0.23 | Measured, moderate. |
| Concentration | +0.13 (±0.05) | yes | 0.11 (2.13) | about zero; −0.08 | Small. The testers disagree. |
| Important Matches (hidden) | +0.09 (±0.05) | yes, but not significant in any level band | 0 (total within ±0.05) | not listed | The two campaigns disagree. Small at most. |
| Acceleration | +0.07 (±0.05) | no | 0.03 (0.51) | +0.16; −0.15 (t −3.8) | Small positive in two of three. Not confirmed. |
| Command of Area | +0.07 (±0.05) | no | 0.06 (1.10) | not listed | Small positive lean. Not confirmed. |
| Handling | +0.07 (±0.05) | no | 0.02 (1.85, of which 1.56 from 1 to 8) | +0.05; −0.11 (t −2.7) | Matters when very low. Little above 8. Not confirmed. |
| Anticipation | +0.06 (±0.05) | no | 0.03 (0.52) | not listed | Small positive lean. Not confirmed. |
| Work Rate | +0.04 (±0.05) | no | 0.01 (0.28) | not listed | Nothing measurable. |
| Adaptability (hidden) | +0.05 (±0.06) | no | 0 (within ±0.05) | not listed | Nothing measurable. |
| Flair | −0.06 (±0.08) | no | 0 (within ±0.05) | not listed | Nothing measurable. |
| Rushing Out (tendency) | −0.04 (±0.05) | no | −0.07 (−1.28) | not listed | Slight negative lean in both campaigns. Not confirmed. |
| Positioning | no figure; "not distinguishable from zero" | no | 0.02 (0.33) | about zero; −0.02 | Tested, nothing measurable. |
| One on Ones | no figure; "not distinguishable from zero" | no | 0.01 (0.10) | about zero; 0.00 | Tested, nothing measurable. Three tests agree. |
| Decisions | no figure | no | 0.03 (0.52) | not listed | Nothing measurable. |
| Pace | no figure | no | 0.04 (0.66) | not among the effects | Nothing measurable. |
| Eccentricity (tendency) | no figure | no | 0.02 (0.38) | not listed | Nothing measurable. |
| Balance; Strength; Stamina | no figure | no | 0.03 (0.52); 0.01 (0.14); −0.03 (−0.48) | not listed | Nothing measurable. |
| Consistency; Dirtiness (hidden) | no figure | no | 0.03 (0.61); 0.03 (0.47) | not listed | Nothing measurable. |
| Injury Proneness (hidden) | no figure | no | −0.10 (−1.51) | not listed | Small negative in season points. Campaign A only. |
| Determination | no figure | no | 0 (within ±0.05) | goals against −0.13 (t −3.2) | The testers disagree. |
| Kicking, Throwing, Communication, Punching (tendency) | no figure | no | 0 (each within ±0.05) | not listed | Tested, nothing measurable. |
| Composure, Bravery, Jumping Reach, First Touch, Passing, Technique, Vision, Leadership, Teamwork, Aggression, Off the Ball, Natural Fitness, and the other hidden attributes (Pressure among them) | no figure | no | 0 (each within ±0.05) | not listed | Tested, nothing measurable. |

Sources: campaign B [2]; campaign A [1][5]; study 13b [1][6].

How to read the table:

- **Campaign A's small rows are best read as zero.** It has no intervals, and its minor rows repeat one value across three level bands (Concentration 0.45, 0.45, 0.45; Command of Area 0.23, 0.23, 0.23), which looks like a straight-line fit and not a measurement of each band. This is the research notes' reading, not Purity's statement.
- **Campaign B gives no figure for most attributes.** It shows 13 rows and says the other visible attributes are not confirmed. Kicking, Communication, Eccentricity, Punching, Throwing, Decisions, Composure, Bravery, Jumping Reach, Strength, Pace, First Touch and Passing have a figure or a no-effect listing in campaign A only.
- **"Nothing measurable" means** no effect on results for one first-choice goalkeeper over a league season within about ±0.05 points a point. It does not show these attributes do nothing in one kind of situation (penalties, crosses, one-on-ones). No test separates situations.

**By level** [FM27-T] [2]. Campaign B, points a season a point: Agility 1 to 8 +0.69 (±0.63), 8 to 12 +0.36 (±0.32), 12 to 16 +0.63 (±0.20), 16 to 20 +0.36 (±0.19). Reflexes 1 to 8 not significant, 8 to 12 +0.53 (±0.38), 12 to 16 +0.34 (±0.21), 16 to 20 +0.49 (±0.16). Aerial Reach is significant alone only from 12 to 16, +0.26 (±0.20). Concentration only from 8 to 12, +0.20 (±0.19). The bands' intervals overlap, so from 8 to 20 a straight line fits Agility and Reflexes. Below 8 the sampling is thin, because the campaign shifts attributes around one real goalkeeper's levels. Campaign A's gains from 1 to 8 are larger (Agility 5.96 points, about 0.85 a point; Reflexes 7.06, about 1.0 a point), and are the less well supported for that reason.

**Converted to a scale of 100** [1][2]. Two forum members turned the results into weights for a scouting tool. These are conversions, not measurements. From campaign B: Agility 100, Reflexes 90, Aerial Reach 38, Concentration 26. caiograco's "pooled results": Agility 100, Reflexes 91, Aerial Reach 30, Acceleration 21, Concentration 18, Important Matches 11, Anticipation 10.

### Where the testers disagree

- **Concentration.** Confirmed and positive in campaign B (+0.13) and positive in campaign A (0.11 a point). About zero in caiograco's study 13b. In his first round it was one of two leaders, not clear.
- **Important Matches.** Confirmed in campaign B (+0.09, z +3.4), yet not significant in any level band. No effect in campaign A. Purity's own two campaigns disagree.
- **Handling.** Campaign A puts 1.56 of its 1.85 points between 1 and 8, and 0.02 a point above 8. Campaign B, which samples mostly above 8, cannot confirm it. Study 13b gives −0.11 goals against a point (t −2.7).
- **Acceleration.** Not confirmed in campaign B (z +3.1, but it fails the two-halves check). Tiny in campaign A. Clear in study 13b: +0.16 points and −0.15 goals against a point (t −3.8), which caiograco reads as "a keeper who comes off his line sooner" [6].
- **Kicking.** The earlier document's "slightly negative" rests on one sentence in the first Fm-Match-Lab post [4]: "The one odd result was Goalkeeper Kicking, which actually made things slightly worse." No size or sample was published. That test changed the whole squad by +5, replayed ten real matches of one newly promoted Premier League club, and had a stated floor of about 0.1 points a game. The later goalkeeper tests put Kicking at no measurable effect, not negative. A weight of 0 is supported. A negative weight is not.
- **Determination.** No effect in campaign A. −0.13 goals against a point in study 13b (t −3.2).
- **A third claim with no numbers.** Another FM-Arena member says he tested goalkeeper attributes with up to 50,000 samples each and that some raise goals scored. He names no attribute and gives no size [1].

### What the engine's code does with them

[FM27-RE] [3]. Read directly. caiograco had an agent trace FM27's match engine while it played saved matches. He labels the goalkeeper part "our best reading", and gives no formula.

- Reflexes set how fast the goalkeeper covers the distance to the ball. "A good roll shortens his reaction further as long as his Concentration die isn't zero." Agility can cap that reaction time.
- Aerial Reach does for a goalkeeper what Jumping Reach does for an outfield player.
- Handling feeds a random check on how much of the shot's pace the goalkeeper takes off.
- One on Ones and Command of Area act when the engine decides whether he comes off his line.
- Kicking and Strength, equally, set the range of his long passes and clearances, scaled by the foot used.
- "All of this happens at the save, not before, so it changes goals and not xG."

This fits the tests. The two attributes that set reaction time have the large effects. Concentration is a gate on a Reflexes bonus, which fits a small effect one tester sees and the other does not. One on Ones and Command of Area are read by the engine and move results by nothing measurable: "the engine reads it" and "it changes results" are different things.

### The patch caveat

Every per-attribute goalkeeper test above ran on 27.0.x. Update 27.1.0 (changelist published 17 November 2026) has three goalkeeper lines [SI] [12]: "Improved goalkeeper reactions in possession, leading to a reduced number of own goals from back passes"; "Fixed rare occasions of goalkeeper rushing out of goal and missing the ball"; "Fixed an issue causing goalkeepers to punch the ball when up for attacking set pieces". None is about saves or attributes.

The rushing-out fix is the one line that could move a per-attribute result: Rushing Out's slight negative lean, and perhaps Command of Area and One on Ones. Those were measured before the patch and not since. On the 27.1 engine caiograco re-ran only the position-rating test, and repeats: "Keepers are the same: their attributes act only at the save, so they change goals conceded and not xG faced." [1] A secondary summary says 27.1.0 "hasn't been tested in depth yet" [11]. caiograco's study of the update says "Every change in 27.1 is behind a version switch ... so earlier results stay valid" [10]; that study is about play in general, and no goalkeeper attribute is re-measured in what was read of it. Press coverage of the patch adds nothing on goalkeepers [13]. So the Agility and Reflexes results are expected to hold on 27.1. That is an expectation, not a measurement.

## FM26 has no goalkeeper test, by the tester's own statement

**No test** [CARRY-FM26, extract only] [15][16]. The one large FM26 attribute test is harvestgreen22's, posted 31 October 2025, before FM26's full release. Its Chinese mirror, as a search extract quotes it, says FM26's goalkeeper attributes were not tested either, because the work would be as large as testing the outfield players. The mirror page was fetched but came back mis-encoded; only the author, date and a few numbers were legible.

**A tool author says the same** [extract only] [17]. A calculator built on FM-Arena's research says its goalkeeper weights still come from FM24 "until FM26-specific goalkeeper testing is available".

**The "FM26" figures in circulation are FM24's** [extract only] [26]. The 20-to-1 results (Reflexes 12.8%, Agility 8.0% and the rest) and the height result sit in a thread whose title begins "(FM24)". The same text is repeated at comment addresses that give no version, which is how it came to look like FM26.

**Opinion** [OPINION, extract only] [16][18]. The FM26 test's author considers Agility the goalkeeper's most important attribute, untested. Replies rank Agility, then Reflexes and Aerial Reach, then One on Ones and Handling. One poster argues Aerial Reach is the most important of the three and Reflexes the least. Two small observations with no sample: cutting Reflexes from 14 to 10 dropped goalkeepers' sides several league places; and, as quoted, "aer 14 > 13 results in 4th/5th > 9th-11th". Jumping Reach is said to do nothing for a goalkeeper. The thread these come from mixes FM24 and FM26, and the extracts do not say which version each remark is about.

**A possible FM26 regression, not read** [extract only] [19][20]. Comments from 2026 describe a test that pins current ability at 150 and say of goalkeepers that Reflexes and Agility "separate cleanly; below that it is noise". No table, sample or build was in the extracts. A thread titled "Goalkeepers: Attributes and Rating" exists and could not be opened. These are the first things to read if the old threads become reachable.

**Official** [SI] [22]. FM26's tactics article names two new in-possession roles, No-Nonsense Goalkeeper and Ball-Playing Goalkeeper, and says goalkeepers "feel more dependable than ever thanks to significant upgrades to their save logic" (the reader shortened the quotation; no detail follows). The match-day article describes new goalkeeper animations. Nothing says what changed in the save logic.

**Patches** [SI as relayed by news sites, extract only] [21]. 26.0.x fixed a rare case of goalkeepers teleporting. 26.1.0 (December 2025) improved the attribute distribution of newly generated goalkeepers. 26.1.3 improved goalkeepers' decisions on short distribution and clearances. Nothing found changes how saves are made. No patch-note page was read in full.

**What to use for FM26.** Nothing in FM26 contradicts FM27 or FM24 on the top two. With no measurement of its own, FM26 takes FM27's findings, labelled carried over.

## The FM24 evidence: one study of match ratings and one of results

### The regression on match ratings

[CARRY-FM24] [23][24][25]. Orion's all-positions table was read directly, on a Chinese repost dated 6 February 2025. His original posts on FM-Arena and Sports Interactive's forum are extract only.

| Order | As posted | Coefficient |
|---|---|---|
| 1 | Agi (Agility) | 0.014640 |
| 2 | Ref (Reflexes) | 0.012837 |
| 3 | Aer (Aerial Reach) | 0.011812 |
| 4 | Thr (Throwing) | 0.007465 |
| 5 | Com | 0.007436 |
| 6 | Han (Handling) | 0.006255 |
| 7 | Dec (Decisions) | 0.005089 |
| 8 | TRO (Rushing Out, tendency) | −0.003310 |

What it is, and its limits:

- **It models average match rating, not results.** The author's own caveat [extract only]: the model "will look for attributes that increase rating, but not team performance per se". Ratings also depend on "the quality of the team and the tactic been used".
- **It keeps only eight attributes a position.** An attribute's absence means "not in the top eight", not "measured at zero". One on Ones, Positioning, Command of Area, Kicking, Acceleration, Pace, Anticipation and Concentration are absent.
- **Sample of the earlier goalkeeper-only thread** [extract only] [25]: 72 leagues from 27 countries, about 12,000 observations over 10 seasons, each attribute entered as the player's value minus his league's average. Its polynomial model gives Agility 0.014660, Reflexes 0.013406, Aerial Reach 0.012125, Com 0.007931, Decisions 0.007866, Throwing 0.007858.
- **"Com" is not settled.** In the same post every outfield table writes Composure as "Cmp"; "Com" appears only in the goalkeeper table (read directly) [23]. The reposter was unsure whether it meant Communication or Command of Area and leaned to Communication. Against that, later FM-Arena posts restate the order with "Composure" in fifth place (extract only) [26]. By the game's own export abbreviations it is most likely Communication. The earlier document in this repository wrote it as Command of Area, which is the least likely of the three. Opening the original post by hand would settle it.
- **"TRO" is the Rushing Out tendency**, not Throwing; the author said so [extract only] [24]. A negative coefficient in a rating model shows that goalkeepers with a high tendency were rated lower, not that rushing out loses matches.

### The 20-to-1 results test

[CARRY-FM24, extract only] [26]. The thread is titled "(FM24) I re-tested the goalkeeper's attributes (using newer test league)". Every goalkeeper attribute is set to 20, then one at a time is cut to 1, and the change in win rate is recorded. About 2,000 to 7,000 matches a condition, against 15 AI coaches with the game's own tactical tendencies.

| Attribute cut from 20 to 1 | Fall in win rate |
|---|---|
| Reflexes | 12.8% |
| Agility | 8.0% |
| Acceleration | 4.7% |
| Pressure (hidden) | 4.1% |
| Pace | 3.5% |
| Aerial Reach | 3.4% |

Also from that thread: One on Ones, "generally no significant impact"; Jumping Reach, "a small effect"; height, adding 10, 20 and 30 cm to a goalkeeper of 180 cm changed the win rate by under 1%. The figures for the other attributes were not retrieved: the thread and its data file could not be opened.

The design measures the cost of being hopeless at one thing while perfect at everything else. It says which attributes can hurt. It does not say what one point is worth between 10 and 15.

### Other FM24 material

- **An earlier, smaller test** [extract only] [27]: a four-team league, each attribute raised by 10, measured in goals conceded. Its six most effective: Agility, Pace, Vision, Aerial Reach, Reflexes, Technique. Low sample.
- **FM-Arena's official FM24 attribute test** [extract only, low confidence] [28]. It opens by saying it covers outfield players only. A search summary nonetheless reports goalkeeper figures from somewhere in the thread: Reflexes from 8 to 20 adds about 8 points and cuts 10 goals over a season, while Agility, Handling and Anticipation each show about +0.1 points and −0.25 goals. A separate tool that says it uses FM-Arena's FM24 testing gives Agility 6 points and −8 goals for 20 against 8 [29]. The two do not agree on Agility, and the search summary itself calls the method unclear.
- **Opinion on FM-Arena** [OPINION] [30]. "Reflexes and agility are 95% of it for goalkeepers" (extract only). Asked which attribute to train on an FM24 goalkeeper, a member answers "Reflexes, train GK - shot stopping" (read directly). No test is cited for either.

### What carries over, and what moved

- **Stable:** Agility and Reflexes lead in both main FM24 studies and in every FM27 test. One on Ones has no support in either version.
- **The order of the top two moved.** FM24 results put Reflexes well ahead (12.8% against 8.0%). FM27 puts Agility level or slightly ahead. Treat the two as near equal.
- **Aerial Reach is close to the leaders on ratings and well behind on results.** 0.0118 against 0.0128 on FM24 ratings; 3.4% against 12.8% on FM24 results; about 40% of Reflexes in FM27.
- **Throwing and "Com" rank fourth and fifth on ratings only.** No results test, in FM24 or FM27, finds anything for Throwing or Communication. The rating formula may reward distribution that does not stop goals.
- **Acceleration and Pace** were second-tier on FM24 results, each above Aerial Reach. In FM27 Acceleration is small and unconfirmed, and Pace shows nothing.
- **Pressure** was 4.1% on FM24 results. In FM27 campaign A it is within ±0.05, and caiograco says "Keepers don't choke when saving, because saves aren't kicks" [1].

## How much the goalkeeper matters overall

**FM27** [FM27-T] [1][7]:

- **+5 on every goalkeeping attribute** raises the save rate from 75% to 80%, about +0.26 points a game (27.0.x; sample not stated). That is about 9.9 points a season on caiograco's figure. Purity's campaign A puts the same change at about +7.
- **A goalkeeper with a position rating of 10** in goal: the save rate falls to 60%. On 27.0.1 with the assistant managing, 0.7 more goals and −0.53 points a game. Re-measured on the 27.1 engine with the line-up locked (20,000 random configurations): 0.42 more goals and −0.27 points a game, which caiograco calls "the cleaner number". "For the keeper it's different, the cost keeps growing down to 5." Over 38 matches, 0.42 goals a game is about 16 goals (this report's arithmetic).
- **Against the rest of the side:** "Agility and Reflexes are the biggest single-player effects in the whole table (2–3% win rate for +6)". "+5 in both Agility and Reflexes is worth about 8.5 fewer goals and 5 points per season."
- **A yardstick** (this report's arithmetic from the testers' figures): +5 Pace on all ten outfield players is "around 13 points a season" [4], about 1.3 a player. +5 Agility on one goalkeeper is 2.5 to 2.9 points; +5 Reflexes 2.3 to 2.5.

**FM24** [CARRY-FM24, extract only] [26]: "the goalkeeper is the least important person among the 11 players"; his effect on the win rate "is roughly only one quarter or one fifth of that of any one player on the field".

**FM26:** no figure exists.

The FM24 and FM27 statements do not measure the same thing, and they point in different directions. FM27's is the better documented. On it, a goalkeeper's Agility and Reflexes are, per player, the most valuable attributes in the game, and the goalkeeper as a whole is worth about 7 to 10 points a season for five points on everything.

Nobody has run the plain test: swap a strong real goalkeeper for a weak real one in the same side.

## What a goalkeeper's current ability is spent on

### Two tables of what each attribute costs

**Table A, the FM2021 editor's weights** [EDITOR-FM21] [31]. From a chart in a guide to current ability, read directly as an image; the guide's text was read partly as extracts. The guide says the pre-game editor has shown each attribute's weight for every position since FM2021, and that "The CA is essentially the weighted sum of their attributes". The goalkeeper's column totals 117 with the weaker foot.

**Table B, a fit to FM27's players** [FM27-FIT] [32]. Read directly. An open-source editor's model, fitted to "FM27 Game Pass 0.9.2562.0, 50313 players". On the half of the players it was not fitted on, it is within 2 of the game's CA for 76 to 77% and within 4 for 97%. Its weights are CA points for each attribute point on the 1 to 20 scale, from a base of −111.87. "A point higher up the scale counts for more: from 14 on, each point counts about 16% more than one below 12." It reports no accuracy for goalkeepers alone. It is a fit, not the game's table.

The two agree: the fit's weights are close to 0.165 × the chart's weights. No FM26 table was found. Readers of the guide report the weights unchanged through FM24 apart from a small, unquantified change to the goalkeeper's Passing and First Touch in FM23 [OPINION]; the FM27 fit puts both where the FM2021 chart has them. A third table labelled FM27 [33] gives no origin and matches FM2021 exactly, so it cannot be told from a copy.

**What 20 CA is.** From Table B, +1 on every counted attribute and the weaker foot costs a goalkeeper about 19.1 CA below 12, and about 22 where the points lie at 14 or above. So 20 CA is about one point on everything that counts.

**Where the bill goes** (shares of the 19.1, Table B; Table A gives nearly the same shares: 45, 38, 25, 6 and 3 of 117):

| Group | CA for +1 on each | Share |
|---|---|---|
| The eight costed goalkeeping attributes | 7.45 | 38.9% |
| Ten mental attributes | 6.22 | 32.5% |
| Seven physical attributes | 4.22 | 22.0% |
| First Touch, Passing, Technique | 0.78 | 4.1% |
| Weaker foot | 0.47 | 2.5% |

So about 61% of a goalkeeper's CA is spent outside the goalkeeping attributes.

### What costs nothing

[EDITOR-FM21, FM27-FIT] [31][32]. For a goalkeeper: Eccentricity, the Punching and Rushing Out tendencies, Corners, Free Kick Taking, Penalty Taking, Long Throws, Aggression, Determination, Flair, Natural Fitness, the hidden attributes, Off the Ball and the outfield technical attributes he does not show (Crossing, Dribbling, Finishing, Long Shots, Marking, Tackling). The fit's authors found that when a player's attributes are worth more than his CA, the game takes a step from every counted attribute within a month, and "the attributes that count for no role stayed as they were".

Not free, though often assumed so: Bravery (6 in Table A), Strength (4), Leadership, Teamwork, Composure and Balance (2 each), and Technique, Vision, Work Rate, Jumping Reach, Stamina and First Touch (1 each). Table A also gives Heading 1; the FM27 fit has no weight for it.

Free does not mean idle. Rushing Out costs nothing and leans slightly negative in the tests.

### The weaker foot

[EDITOR-FM21, FM27-FIT] [31][32]. The weaker foot is costed like an attribute on the 1 to 20 scale; the stronger foot costs nothing. The goalkeeper pays the least of any position: weight 3.0 in the FM2021 chart against 7.5 for a striker, and about 0.47 CA a point in the FM27 fit against 1.40 for a striker. For a goalkeeper, a weaker foot of 15 in place of 5 is about 4.8 CA, and 20 in place of 1 about 9.4 (the notes' calculation from the fit). A forum user's estimate of about 1.47 CA a point for a striker [OPINION, extract only] [34] agrees with the fit's 1.40, which supports reading the fit's numbers as CA points.

Nobody has tested a goalkeeper's weaker foot on results, in any version. The code reading says only that his kick range is "scaled by the foot used" [3].

### Acceleration and Pace

[EDITOR-FM21, FM27-FIT] [31][32]. Both cost a goalkeeper CA. Acceleration is in his second tier: 6 in Table A, about 1.04 CA a point in the fit. Pace is 3 and about 0.45. Five points of both is about 7.4 CA. A winger pays about 2.37 and 2.34 a point.

What they buy: Acceleration is the small, unconfirmed effect in the table above. Pace shows nothing in FM27.

### The engine does not read the CA number

[FM27-T] [8][9]. Read directly. caiograco, 12 November 2026, 5,760 matches on 27.0.x: "with every attribute fixed, setting the whole squad's Current Ability anywhere from 40 to 200 changes nothing measurable". "CA is still read during the match. Changing it changes how individual matches unfold, but not their average outcome." Height and reputation show nothing either; weight is "exactly zero".

Limits: the whole squad was changed at once, the goalkeeper as one of eleven. No test changes the goalkeeper's CA alone. A summary article records dissent, from people who argue from FM24 data that CA affects technical and mental attributes, and calls it unresolved [11]. Nothing from Sports Interactive on this was found.

### Cost beside effect

The last column divides campaign B's points a season a point by the fit's CA a point. It is this report's arithmetic and is as uncertain as both inputs. It is left blank where campaign B has no figure. "A" marks a figure from campaign A, which has no interval.

| Attribute | Table A weight (FM2021) | CA a point (FM27 fit) | FM27 effect, points a season a point | Points a season for each CA point | Reading |
|---|---|---|---|---|---|
| Decisions | 10 | 1.88 | A: 0.03, read as zero | | The dearest attribute. Nothing measurable. |
| Reflexes | 8 | 1.50 | +0.45 (±0.06), confirmed | 0.30 | Dear, and worth it. |
| Agility | 8 | 1.46 | +0.50 (±0.05), confirmed | 0.34 | Dear, and the best return. |
| Handling | 8 | 1.43 | +0.07 (±0.05), not confirmed; A: 0.02 above 8 | 0.05 | As dear as Reflexes. Little above 8. |
| Acceleration | 6 | 1.04 | +0.07 (±0.05), not confirmed; 13b: +0.16 | 0.07 | Mid-priced. Small at best. |
| Aerial Reach | 6 | 1.01 | +0.19 (±0.05), confirmed | 0.19 | Mid-priced, and worth something. |
| Bravery | 6 | 0.99 | A: 0 | | Costs as much as Aerial Reach. Nothing measurable. |
| Command of Area | 6 | 0.96 | +0.07 (±0.05), not confirmed | 0.07 | Mid-priced. Small at best. |
| Concentration | 6 | 0.95 | +0.13 (±0.05), confirmed; zero in 13b | 0.14 | Mid-priced. Small, disputed. |
| Communication | 5 | 0.78 | A: 0 | | Costs CA. Nothing measurable. |
| Kicking | 5 | 0.77 | A: 0 | | Costs CA. Nothing measurable. |
| Positioning | 5 | 0.76 | A: 0.02; zero in all three | | Costs CA. Nothing measurable. |
| Strength | 4 | 0.66 | A: 0.01 | | Costs CA. Nothing measurable. |
| One on Ones | 4 | 0.57 | A: 0.01; zero in all three | | Costs CA. Nothing measurable. |
| Passing | 3 | 0.47 | A: 0 | | Nothing measurable. |
| Weaker foot | 3 | 0.47 | not tested | | Unknown. |
| Pace | 3 | 0.45 | A: 0.04, read as zero | | Nothing measurable. |
| Anticipation | 3 | 0.45 | +0.06 (±0.05), not confirmed | 0.13 | Cheap, if the lean is real. |
| Throwing | 3 | 0.43 | A: 0 | | Nothing measurable. |
| Composure | 2 | 0.34 | A: 0 | | Nothing measurable. |
| Balance, Leadership, Teamwork | 2 each | 0.29, 0.28, 0.25 | A: 0.03, 0, 0 | | Nothing measurable. |
| First Touch, Stamina, Vision, Work Rate, Jumping Reach, Technique | 1 each | 0.14 to 0.18 | nothing measurable (Work Rate +0.04 ±0.05, not confirmed) | | Cheap, and nothing measurable. |
| Eccentricity, Punching | 0 | 0 | A: 0.02, 0 | | Free. Nothing measurable. |
| Rushing Out | 0 | 0 | −0.04 (±0.05), not confirmed | | Free. Leans slightly negative. |
| Important Matches (hidden) | 0 | 0 | +0.09 (±0.05), confirmed in B, zero in A | | Free. Small at most. |

What the table shows:

- **The four attributes with a confirmed effect** (Agility, Reflexes, Aerial Reach, Concentration) cost 4.91 of the 19.14 CA for a point on everything: **25.7%**.
- **Eight attributes that are expensive and do little** (Decisions, Handling above 8, Bravery, Command of Area, Communication, Kicking, Positioning, One on Ones) cost 8.14: **42.5%**. In Table A they are 49 of 117, 41.9%.
- **Cheap for what they do:** nothing is cheap in absolute terms, but Agility and Reflexes return the most for each CA point by a wide margin. Aerial Reach and Concentration return about half as much. Anticipation would be good value if its lean is real. Important Matches is free.
- **Hence two goalkeepers 20 CA apart can be equal in goal.** The gap can sit wholly in Decisions, Bravery, Communication, Kicking, Positioning, Strength, speed and the weaker foot. The engine does not read the CA number and reads those attributes weakly or not at all.

## What the game itself says

**The roles and their attribute lists** [SI: FM27 in-game role data, as already recorded in this repository] [35]. FM27 has three in-possession goalkeeper roles (Goalkeeper, Ball-Playing Goalkeeper, No-Nonsense Goalkeeper) and three out-of-possession ones (Goalkeeper, Sweeper Keeper, Line-Holding Goalkeeper).

- Four of the six have the same eight key attributes: Aerial Reach, Command of Area, Communication, Handling, Reflexes, Concentration, Positioning, Agility. The Ball-Playing Goalkeeper has those eight and Kicking.
- The Sweeper Keeper's key list is Aerial Reach, Command of Area, Communication, Handling, One on Ones, Reflexes, Rushing Out (Tendency), Anticipation, Decisions and Agility. Concentration and Positioning drop to preferable, with Eccentricity and Acceleration.
- The in-possession roles differ only in distribution attributes. The out-of-possession roles differ only in sweeping attributes.
- No goalkeeper role lists Jumping Reach, Strength, Bravery, Pace, First Touch, Technique or Vision.

So the game marks Communication and Command of Area as key for all six roles and Positioning for five, and the FM27 tests find nothing measurable for Communication and Positioning and only an unconfirmed lean for Command of Area. The role lists and the tests are two separate bodies of evidence, and they disagree here.

**Tendencies against abilities.** The game's own role data writes "Rushing Out (Tendency)" [35]. A fan site's FM27 wording gives Eccentricity as a "Tendency to attempt unusual or unconventional actions. A high value is not necessarily better.", and Punching and Rushing Out as how inclined a goalkeeper is to punch or to leave his goal [REPRO] [36]. The other eight are worded as abilities. The CA tables agree: the three tendencies cost nothing. A rating that adds a tendency as "more is better" has no support in the wording, the costs or the tests.

**Definitions** [REPRO] [36][37]. One fan site gives short FM27 wording and longer FM24 wording, neither attributed to Sports Interactive. Both say Aerial Reach is the goalkeeper's reach for high balls and crosses, Communication is organising the defence, and Command of Area concerns crosses. On Kicking they differ: the FM27 wording says distance ("distribute the ball over distance using kicks"), the FM24 wording says distance and accuracy.

**From FM24 to FM26** [OPINION: a fan site's conversion table] [39]. FM24 had Goalkeeper (Defend) and Sweeper Keeper on three duties, which tied sweeping and risky passing together. FM26 and FM27 split them: the in-possession role is the distribution style and the out-of-possession role is the sweeping.

**Guides** [OPINION] [38][39]. No guide that could be read ranks goalkeeper attributes on the strength of a test. They group attributes by situation or restate the game's key lists.

**Changes announced** [SI] [14][22]. FM26: new goalkeeper animations and unspecified "upgrades to their save logic". FM27: the only goalkeeper feature in the match-engine article is a touchline tweak to send the goalkeeper forward. Nothing official says a goalkeeping attribute changed meaning or weight in either version.

**Could not be verified:**

- The FM26 and FM27 manual text and the in-game tooltips. Reading the tooltips on a goalkeeper's profile in the game would settle the definitions.
- Any Sports Interactive staff statement on which general attributes a goalkeeper uses, whether his Jumping Reach is used, how height enters, or whether his weaker foot affects distribution.
- The in-game description of each of the six roles. Every description found is a guide writer's.
- Which attributes each goalkeeping training session raises. One user reports that FM26 does not say [extract only].
- Goalkeeper player traits. Nothing was found.

## What other tools do

- **A scoring tool for FM27** [OPINION] [40]. Hand-set goalkeeper weights: Reflexes 5; Agility 5; Acceleration 3; Aerial Reach 3; Command of Area 2; Positioning 2; Anticipation, Communication, Composure, Concentration, Decisions, One on Ones and Passing 1 each; Handling, Kicking and Throwing 0.5 each. Its file says its positions were weighted by hand against an outfield test. No footedness term.
- **An attribute comparator on FM24 weights** [29]. Points and goals against for 20 against 8: Reflexes 8 and −10; Agility 6 and −8; Acceleration 2 and −3; One on Ones 0.3 and −1; seven others 0.1 and −0.25 each. No Pace, Kicking, Throwing or Decisions.
- **A calculator built on FM-Arena research** [extract only] [17]. FM24 goalkeeper weights, until an FM26 goalkeeper test exists.
- **FM27Manager** [42]. Goalkeepers are rated on role fit only, the average of the role's key attributes. Its outfield engine weights are Fm-Match-Lab's xG values, a measure that cannot see goalkeeping.
- **Genie Scout.** Its default goalkeeper weights were not found in any readable source. The two conversions above, from the FM27 tests, were made for it. Users report its files rating poor goalkeepers highly [extract only], and a 2010 report has a two-footed CA 82 goalkeeper rated above a CA 108 one [OPINION] [41].
- **None uses the CA weights as a rating.** Those that publish weights take them from match tests or set them by hand, and all put Reflexes and Agility far above everything else. That is the opposite emphasis from the CA table, where Decisions and Handling cost as much or more.

## What this means for the app's goalkeeper rating

### How the app rates a goalkeeper now

The position weights are carried over from the old code, with Kicking dropped and the rest renormalised to sum to 1 (they sum to 0.975 as written). The position score is 70% of the rating. The other 30% is the plain average of the role's key attributes. Every attribute is on a straight line from 1 to 20. Acceleration and Pace carry no weight.

**Where the table came from** [23]. No published table with these numbers was found. Its top three are Orion's FM24 coefficients multiplied by ten and rounded: 0.146, 0.128 and 0.118 against the app's 0.140, 0.130 and 0.110. Communication 0.070 fits Orion's "Com" (0.074) the same way. One On Ones 0.095, Positioning 0.080 and the lower rows match no test found and look like the untested "key attributes" lists of the guides. The 17 original weights sum to exactly 1.000, the mark of a hand-built table. Orion's study is of match ratings, not results.

### The app's weights beside the FM27 evidence

"App, Agility = 100" scales the app's position weights so Agility is 100. "FM27, Agility = 100" does the same for campaign B's points a season a point; a figure in brackets is not confirmed. "Share of the whole rating" is for a Ball-Playing Goalkeeper: 0.7 × the normalised weight, plus 0.3 ÷ 9 when the attribute is one of the role's nine key attributes. All three columns are this report's arithmetic.

| Attribute | App weight | App, Agility = 100 | FM27, Agility = 100 | Share of the whole rating | Verdict |
|---|---|---|---|---|---|
| Agility | 0.140 | 100 | 100 | 13.4% | Agrees: first. |
| Reflexes | 0.130 | 93 | 90 | 12.7% | Agrees. |
| Aerial Reach | 0.110 | 79 | 38 | 11.2% | Over-weighted by about two times. |
| One On Ones | 0.095 | 68 | 0 | 6.8% | No support. Zero in three FM27 tests and in FM24. |
| Handling | 0.085 | 61 | (14) | 9.4% | Over-weighted above 8. |
| Positioning | 0.080 | 57 | 0 | 9.1% | No support. |
| Communication | 0.070 | 50 | 0 | 8.4% | No support on results in any version. |
| Decisions | 0.065 | 46 | 0 | 4.7% | No support on results. |
| Throwing | 0.060 | 43 | 0 | 4.3% | No support on results. |
| Composure | 0.045 | 32 | 0 | 3.2% | No support. |
| Anticipation | 0.020 | 14 | (12) | 1.4% | About right, if the lean is real. |
| Concentration | 0.020 | 14 | 26 | 4.8% | Under-weighted in the position table; the role share makes it up. |
| First Touch | 0.020 | 14 | 0 | 1.4% | No support. |
| Passing | 0.015 | 11 | 0 | 1.1% | No support. |
| Command Of Area | 0.010 | 7 | (14) | 4.1% | The role share lifts it above the tests' lean. |
| Rushing Out | 0.010 | 7 | (−8) | 0.7% | The tests lean the other way. |
| Kicking | dropped | 0 | 0 | 3.3% | Dropped from the table, and back through the role share. |
| Acceleration | none | 0 | (14) | 0% | Left out. Small and unconfirmed in campaign B; clear in study 13b. |

Reading it:

- **Where it agrees.** Agility first and Reflexes just behind, at 93% of Agility against the tests' 90%.
- **Where it gives weight the tests do not support.** Aerial Reach stands at 85% of Reflexes; the tests put it at 42% in campaign B and about a third in the other two. One On Ones is the fourth-largest weight and has no measurable effect in any test in any version. Positioning, Communication, Decisions, Throwing and Composure have none on results either.
- **What it leaves out.** Acceleration, which is small and unconfirmed in one campaign and clear in another. And most of Concentration's small confirmed effect: 0.020 in the position table against Aerial Reach's 0.110, where the tests put Concentration at about two-thirds of Aerial Reach.
- **In sum, for a Ball-Playing Goalkeeper:** about 42% of the rating rests on the four attributes with a confirmed effect, about 15% on unconfirmed leans (Handling, Command of Area, Anticipation), and **about 42% on attributes with no measurable effect** (Positioning, Communication, One on Ones, Decisions, Throwing, Kicking, Composure, First Touch, Passing).

### A candidate weight table, for the owner to accept or not

This is a candidate. Nothing here is decided.

**Added later on 28 November 2026.** The owner then asked for the goalkeeper's rating to be reworked on this research. What was built is the variant in the list below that counts the four positive leans (divisor 1.54), with no role share for a goalkeeper; the project notes (`CLAUDE.md`, "The goalkeeper's rating") say why and what it changed. The table and the worked example below are left as written, before that.

**How each number was derived.** It rests on Purity's campaign B alone [2], because that is the only goalkeeper campaign with intervals and a confirmation rule. Each weight is the attribute's league points a season a point, divided by the sum of those figures over the attributes kept: 0.50 + 0.45 + 0.19 + 0.13 = 1.27.

| Attribute | Campaign B, points a season a point (±95%) | Candidate weight | Derivation |
|---|---|---|---|
| Agility | +0.50 (±0.05) | 0.394 | 0.50 ÷ 1.27 |
| Reflexes | +0.45 (±0.06) | 0.354 | 0.45 ÷ 1.27 |
| Aerial Reach | +0.19 (±0.05) | 0.150 | 0.19 ÷ 1.27 |
| Concentration | +0.13 (±0.05) | 0.102 | 0.13 ÷ 1.27 |
| Every other attribute | | 0 | see below |

What was done with the rest:

- **Unconfirmed effects are set to 0**: Acceleration, Command of Area, Handling, Anticipation, Work Rate and Rushing Out. They fail campaign B's own rule. If the owner would rather count the four positive leans at their campaign B values, the divisor becomes 1.54 and the weights are Agility 0.325, Reflexes 0.292, Aerial Reach 0.123, Concentration 0.084, Acceleration 0.045, Command of Area 0.045, Handling 0.045 and Anticipation 0.039 (0.998 after rounding).
- **Attributes tested and found to have no measurable effect are 0.** That is a finding, not a gap.
- **Important Matches is left out**, though campaign B confirms it. It is hidden, campaign A finds nothing for it, and it is not significant in any level band.
- **The straight line from 1 to 20 is kept.** Campaign B's bands for Agility and Reflexes overlap from 8 to 20.

The other two FM27 tests support the same order. Reflexes stands at 81% to 90% of Agility in all three. Aerial Reach stands at 26% to 38% of Agility, so campaign B is its highest reading.

**Its limits:**

- **One goalkeeper at one club.** Campaign B shifts attributes around one real Premier League goalkeeper, behind one Premier League side, in one formation, against Premier League shooting.
- **The low range is thinly sampled.** Reflexes from 1 to 8 is not significant, and Agility from 1 to 8 has an interval of ±0.63. Campaign A suggests the slope is steeper below 8, and that Handling matters there (1.56 points from 1 to 8). A table with Handling at 0 would rate a goalkeeper with Handling 3 the same as one with 15. That is wrong at the bottom of the scale, by an amount nobody has measured well.
- **The owner's squad plays at a much lower level**, with goalkeeper attributes around 10 to 14. Those values are inside the 8 to 16 bands the campaign sampled. The opposition is not: nobody has tested a goalkeeper against lower-league shooting.
- **Concentration is disputed** between the two testers.
- **27.0.x only.** No per-attribute goalkeeper test has been run on 27.1.0.
- **It is an all-matches average.** No test separates crosses, one-on-ones, penalties, a sweeper keeper under a high line, or distribution instructions.
- **Four weights make ties likely**, and the table says nothing to break them.

### What the role-score share does for a goalkeeper

The role share is a plain average, so every key attribute counts the same. For the four roles with eight key attributes, each key attribute carries 3.75% of the whole rating; for a Ball-Playing Goalkeeper's nine, 3.3%; for a Sweeper Keeper's ten, 3%.

- **Communication and Positioning each count as much as Agility** inside the role share. The tests find nothing measurable for either. For a Ball-Playing Goalkeeper, Kicking counts the same too, though the position table dropped it.
- **Of the eight shared key attributes**, four have a confirmed effect (Agility, Reflexes, Aerial Reach, Concentration), two an unconfirmed lean (Command of Area, Handling) and two nothing (Communication, Positioning). So a quarter of the role share, 7.5% of the rating, rests on attributes found to do nothing; with Kicking for a Ball-Playing Goalkeeper, a third of it, 10%.
- **The Sweeper Keeper's list fares worse.** Of its ten, three have a confirmed effect (Agility, Reflexes, Aerial Reach), three an unconfirmed lean (Command of Area, Handling, Anticipation), three nothing (Communication, One on Ones, Decisions), and one, Rushing Out, leans negative. Concentration is not on it.
- **It flattens the top.** With the role share, Aerial Reach stands at 89% of Reflexes in the whole rating, against 85% in the position table and about 40% in the tests.
- **It would undo part of any new table.** With the candidate table as the position score and the role share kept, goalkeeper A of the example below would still come out level with B or a shade ahead (worked below).
- **No test of a goalkeeper's role exists**, in any version. The six role lists differ only in distribution and sweeping attributes, and the tests confirm an effect for none of those.

The choices open to the owner: keep the 70/30 split as it is for every position; rate goalkeepers on the position score alone; or keep a role share and build it only from key attributes with a measured effect. The evidence favours a smaller role share for goalkeepers than for outfield players. It does not say how small.

## A worked example: goalkeeper A (CA 94) and goalkeeper B (CA 114)

The app rates A 117.9 and B 115.3.

Where they differ (A / B): Aerial Reach 17 / 12, Command Of Area 10 / 13, Communication 16 / 12, Eccentricity 5 / 12, Handling 11 / 10, Rushing Out 10 / 12, Punching 15 / 10, Throwing 10 / 11, Agility 10 / 12, Anticipation 10 / 12, Concentration 10 / 11, Decisions 9 / 11, Composure 13 / 10, Bravery 11 / 14, Acceleration 5 / 16, Pace 6 / 13, Strength 11 / 8, Jumping Reach 15 / 12, First Touch 6 / 10, Passing 7 / 10, Leadership 10 / 6, Teamwork 7 / 9, Balance 11 / 10, Stamina 8 / 3, weaker foot 4 / 11. Equal: Kicking 13, One On Ones 13, Reflexes 14, Positioning 12, Technique 6, Vision 12, Work Rate 8.

### (a) Where B's extra 20 CA sits

This is an estimate. It uses the FM27 fit's CA a point (Table B) and its curve, read as: each point above 12 counts 1.017, and each point above 14 counts 1.162. So Acceleration from 5 to 16 is 11 + 4 × 0.017 + 2 × 0.145 = 11.358 counted points, times 1.036, which is 11.77 CA.

The fit puts A at 93.4 and B at 112.9. The game says 94 and 114. So the fit accounts for 19.5 of the 20, and both players are well inside its usual error.

| Where B is higher | Points | CA a point | CA |
|---|---|---|---|
| Acceleration | +11 | 1.036 | +11.77 |
| Decisions | +2 | 1.878 | +3.76 |
| Weaker foot | +7 | 0.470 | +3.29 |
| Pace | +7 | 0.449 | +3.15 |
| Bravery | +3 | 0.986 | +2.99 |
| Agility | +2 | 1.457 | +2.91 |
| Command Of Area | +3 | 0.958 | +2.89 |
| Passing | +3 | 0.470 | +1.41 |
| Concentration | +1 | 0.949 | +0.95 |
| Anticipation | +2 | 0.447 | +0.89 |
| First Touch | +4 | 0.178 | +0.71 |
| Teamwork | +2 | 0.251 | +0.50 |
| Throwing | +1 | 0.432 | +0.43 |
| **B ahead, total** | | | **+35.66** |

| Where A is higher | Points | CA a point | CA |
|---|---|---|---|
| Aerial Reach | −5 | 1.006 | −5.55 |
| Communication | −4 | 0.784 | −3.42 |
| Strength | −3 | 0.661 | −1.98 |
| Handling | −1 | 1.427 | −1.43 |
| Leadership | −4 | 0.280 | −1.12 |
| Composure | −3 | 0.340 | −1.03 |
| Stamina | −5 | 0.171 | −0.86 |
| Jumping Reach | −3 | 0.149 | −0.48 |
| Balance | −1 | 0.294 | −0.29 |
| **A ahead, total** | | | **−16.15** |

Net: 35.66 − 16.15 = **19.51 CA** in B's favour. (The rows are rounded to two decimals, so they add to 35.65 and 16.16.) Eccentricity, Punching and Rushing Out cost nothing.

By group: the eight goalkeeping attributes −7.07 (A is ahead); mental +6.95; physical +14.22; First Touch, Passing and Technique +2.12; weaker foot +3.29. Total +19.51.

What this says:

- **Speed is the largest part.** Acceleration and Pace together are 14.9 CA. With the weaker foot it is 18.2, nearly the whole gap.
- **Decisions and Bravery are another 6.8 CA.** Neither shows anything measurable in the tests.
- **In the four attributes with a confirmed effect, B has spent less than A.** Agility +2.91, Concentration +0.95, Aerial Reach −5.55, Reflexes level: a net −1.69 CA. All of B's extra 20 CA, and a little more, sits outside them.

### (b) Which of the two concedes fewer

**On confirmed effects only** (campaign B, league points a season; B minus A):

| Attribute | B minus A | Points a point (±95%) | Points a season |
|---|---|---|---|
| Agility | +2 | +0.50 (±0.05) | +1.00 (±0.10) |
| Reflexes | 0 | +0.45 (±0.06) | 0 |
| Aerial Reach | −5 | +0.19 (±0.05) | −0.95 (±0.25) |
| Concentration | +1 | +0.13 (±0.05) | +0.13 (±0.05) |
| **Total** | | | **+0.18 (about ±0.27)** |

The ±0.27 is this report's own combination of the three intervals, taking their errors as independent: the square root of 0.10² + 0.25² + 0.05².

In goals conceded, by the same campaign: B concedes 2 × 0.71 + 0.17 = 1.59 fewer through Agility and Concentration, and 5 × 0.26 = 1.30 more through Aerial Reach. Net, **B concedes about 0.3 fewer a season**. In goal difference, +0.30 (about ±0.38).

**That is within the noise. On the confirmed effects the two are level.** B's two points of Agility are worth what A's five points of Aerial Reach are worth.

The other two tests, on the same three attributes, also put B level or slightly ahead: campaign A, read by level band, +0.93 points (Agility from 10 to 12 worth 1.31; Aerial Reach from 12 to 17 worth 0.50; Concentration 0.11); study 13b +0.36 points (Agility +1.16, Aerial Reach −0.80, Concentration nothing).

**With the unconfirmed effects added** (campaign B):

| Attribute | B minus A | Points a point (±95%) | Points a season |
|---|---|---|---|
| Acceleration | +11 | +0.07 (±0.05) | +0.77 (±0.55) |
| Command of Area | +3 | +0.07 (±0.05) | +0.21 (±0.15) |
| Anticipation | +2 | +0.06 (±0.05) | +0.12 (±0.10) |
| Handling | −1 | +0.07 (±0.05) | −0.07 (±0.05) |
| Rushing Out | +2 | −0.04 (±0.05) | −0.08 (±0.10) |
| Work Rate | 0 | +0.04 (±0.05) | 0 |
| **Unconfirmed, total** | | | **+0.95 (about ±0.59)** |
| **Confirmed and unconfirmed** | | | **+1.13 (about ±0.65)** |

In goals conceded that is about 1.4 fewer a season for B; in goal difference +1.69 (about ±0.82).

The uncertainty is larger than the interval shows:

- **Nearly all of it is Acceleration**: 0.77 of the 0.95. Without Acceleration the total is +0.36.
- **Acceleration is not confirmed in campaign B**, and its three readings span a wide range for these 11 points: about +0.3 points on campaign A, +0.77 on campaign B, +1.76 on study 13b.
- **Eleven points is outside what was tested.** The campaigns mostly shifted attributes by 5 either way, and A's Acceleration of 5 is in the thinly sampled low range.
- On study 13b's table as a whole (Agility, Aerial Reach, Acceleration, Handling), B is ahead by +2.07 points and about 2.3 goals a season.

**The answer.** The evidence favours B, weakly. On what is confirmed the two are level, within the noise. On everything measured B is ahead by something between 0.4 and 2 points a season, and how much depends on what a goalkeeper's Acceleration is really worth, which the tests do not agree on. Nothing in the FM27 evidence puts A ahead. B's extra 20 CA buys him, at most, a point or two a season in goal.

Not counted, because nothing measures them: the weaker foot (4 against 11), Eccentricity (5 against 12) and Punching, beyond the "nothing measurable" of campaign A. Important Matches is hidden and its value for the two is not in the figures given. All of it assumes Premier League effects hold at the owner's level and on 27.1.

**Why the app puts A ahead** (this report's arithmetic on the weights, on the 1 to 20 scale, not the app's own output). In the position score A leads by 0.35 of an attribute point: Aerial Reach gives him 0.56, Communication 0.29, Composure 0.14 and Handling 0.09, against B's 0.29 from Agility, 0.13 from Decisions and smaller amounts. In the role share for a Ball-Playing Goalkeeper A leads by 0.44: his nine key attributes average 12.56 against B's 12.11, again through Aerial Reach and Communication. Three of the four attributes that carry A's lead show nothing above an unconfirmed lean in the FM27 tests, and the fourth, Aerial Reach, is weighted at about twice what the tests support.

**Under the candidate table.** The position score would be 12.46 for A and 12.61 for B, on the 1 to 20 scale: B ahead by 0.14, which is the same "level" the points give. With the 30% role share kept, 0.7 × 0.14 − 0.3 × 0.44 = −0.03: A a hair ahead again. The role share, not the position table, would then decide between them.

## What is still unknown

- **27.1.0.** No per-attribute goalkeeper test since the patch that changed rushing out.
- **The lower leagues.** No test of a goalkeeper with attributes around 5 to 12 against lower-league shooters. Every FM27 figure comes from a Premier League side or an invented mid-table one.
- **Below 8.** Too little data to trust the bands there. Handling's low-end effect rests on campaign A alone.
- **Acceleration.** Three tests, three sizes.
- **Concentration and Important Matches.** Disputed between testers, or between one tester's two campaigns.
- **Situations and roles.** No test separates one-on-ones, crosses, penalties or long shots, a sweeper keeper from a line keeper, or long kicks from short passing. "One on Ones has no effect" is an all-matches average.
- **The weaker foot and height.** No results test of a goalkeeper's weaker foot in any version. Height was not varied in either FM27 goalkeeper campaign; the general finding is no effect.
- **A goalkeeper-only CA test,** and a plain swap of a strong real goalkeeper for a weak one.
- **FM26.** No goalkeeper measurement at all. A 2026 thread and a pinned-ability regression on FM-Arena may hold some and could not be read.
- **The FM24 results table in full.** Only its six leaders, One on Ones, Jumping Reach and height were retrieved.
- **Orion's "Com".**
- **The game's own FM26 or FM27 CA table.** Table A is FM2021's and Table B is a fit. Neither says whether Heading still counts for a goalkeeper.
- **The manual, the tooltips, the role descriptions, and anything from Sports Interactive's staff.**
- **Where the app's goalkeeper table came from.**

## Sources

Read status is given for each: "direct" (opened and read through an automated page reader), "extract" (search-result extract only; the page could not be opened), or as stated.

FM27 tests and patches

1. FM-Arena, "FM27 match engine: what we know so far" (caiograco, from 13 November 2026; Purity's campaign A is in it). Direct, pages 1 to 4. https://fm-arena.com/threads/fm27-match-engine-what-we-know-so-far.122/ (also `/page-2`, `/page-3`, `/page-4`)
2. FM-Arena, "Attribute importance by position in FM27: a test on my own tactic" (Purity, campaign B, 14 November 2026). Direct, pages 1 and 2. https://fm-arena.com/threads/attribute-importance-by-position-in-fm27-a-test-on-my-own-tactic.125/
3. FM-Arena, "Inside the FM27 match engine: how it actually works" (caiograco, 14 November 2026). Direct. https://fm-arena.com/threads/inside-the-fm27-match-engine-how-it-actually-works.140/
4. FM-Arena, "FM27 Match Lab (macOS): Tool to simulate matches outside the game" (caiograco, 11 to 12 November 2026). Direct. https://fm-arena.com/threads/fm27-match-lab-macos-tool-to-simulate-matches-outside-the-game.96/
5. fm-scoring, a third party's copy of campaign A as a CSV, with a README listing the no-effect attributes. Direct. https://raw.githubusercontent.com/jamiebolden/fm-scoring/main/docs/gk_attribute_test_fm27.csv and https://github.com/jamiebolden/fm-scoring/tree/main/docs
6. Fm-Match-Lab, study 13b, value by position with random configurations. Direct. https://github.com/caiograco289/Fm-Match-Lab/blob/main/docs/studies/13b-value-by-position-random.md
7. Fm-Match-Lab, study 21, goalkeepers. Direct. https://github.com/caiograco289/Fm-Match-Lab/blob/main/docs/studies/21-goalkeepers.md
8. Fm-Match-Lab, study 20, current ability. Direct. https://github.com/caiograco289/Fm-Match-Lab/blob/main/docs/studies/20-current-ability.md
9. Fm-Match-Lab, study 5, everything else. Direct. https://github.com/caiograco289/Fm-Match-Lab/blob/main/docs/studies/05-everything-else.md
10. Fm-Match-Lab, study 30, game update 27.1. Direct. https://github.com/caiograco289/Fm-Match-Lab/blob/main/docs/studies/30-game-update-27-1.md
11. FMPortugal, "most important attributes in FM27" (22 November 2026, updated 27 November 2026). Direct; a secondary summary with no data of its own. https://fmportugal.net/en/atributos-mais-importantes-fm27/
12. SEGA, Football Manager 27 update 27.1.0 changelist (17 November 2026). Direct; an official regional mirror. https://footballmanager.sega.com/asia-en/info/details/000290.html . Sports Interactive's own copy was not readable (403): https://community.sports-interactive.com/forums/topic/613284-fm27-update-2710-changelist/
13. Press coverage of 27.1.0. Direct. https://games.gg/news/football-manager-27-update-27-1-0/ and https://realsport101.com/article/football-manager-27-update-2710-arrives-with-major-match-engine-and-ui-overhauls
14. Sports Interactive, "FM27: Tactical Tweaks and Match Engine Upgrades". Direct. https://www.footballmanager.com/node/1108

FM26

15. PlayGM, mirror of harvestgreen22's FM26 attribute test (31 October 2025). Fetched but mis-encoded; the goalkeeper statement is from a search extract. https://playgm.cc/thread-976155-1-1.html
16. FM-Arena, "I tested the attributes of FM26 and some other things". Extract (dead address). https://fm-arena.com/thread/15933-i-tested-the-attributes-of-fm26-and-some-other-things/ and `/page-2/`
17. FM Arena Player Calculator, getting started. Extract; the page returned only its title. https://www.fmarenacalc.com/getting-started
18. FM-Arena, "Summary of recent findings for optimal play in FM24 & FM26", pages 10 and 15. Extract (dead address). https://fm-arena.com/thread/15934-summary-of-recent-findings-for-optimal-play-in-fm24-amp-fm26/page-10/
19. FM-Arena comments 53193 and 53230. Extract (dead addresses). https://fm-arena.com/find-comment/53193/ and https://fm-arena.com/find-comment/53230/
20. FM-Arena, "Goalkeepers: Attributes and Rating". Title and one extract only (dead address). https://fm-arena.com/thread/20363-goalkeepers-attributes-and-rating/
21. FM26 patch notes as relayed by news sites. Extract. https://www.footballmanagerblog.org/2025/10/fm26-bug-fixes-hotfix-patch-notes.html ; https://www.escapistmagazine.com/news-football-manager26-910-patch-notes/ ; https://playday.one/2025/12/08/football-manager-update-26-1-0-available-now-full-patch-notes/ ; https://vortexgaming.io/en/postdetail/672550 ; https://fpfrance.com/en/football-manager-26-deployment-of-update-1-008-with-version-26-1-3/
22. Sports Interactive, FM26 feature articles. Direct. "In Possession, Out of Possession: FM26's New Tactical Evolution", https://www.footballmanager.com/node/976 ; "Where Storytelling Evolves: FM26's Match Day Experience", https://www.footballmanager.com/node/973

FM24

23. PlayGM, repost of Orion's all-positions table (6 February 2025). Direct. https://playgm.cc/thread-971917-1-1.html
24. FM-Arena, Orion, "[FM24] [Experiment] UPDATE - New match engines - Most important attributes for each respecitve positions with their coefficients". Extract (dead address). https://fm-arena.com/thread/14201-fm24-experiment-update-new-match-engines-most-important-attributes-for-each-respecitve-positions-with-their-coefficients/
25. Sports Interactive forum, Orion's two threads. Extract (403). https://community.sports-interactive.com/forums/topic/589513-fm24-experiment-attributes-influence-on-average-rating-for-goalkeepers-in-various-domestic-leagues/ and https://community.sports-interactive.com/forums/topic/590669-fm24-experiment-most-important-attributes-for-each-respecitve-positions-with-their-coefficients/
26. FM-Arena, "(FM24) I re-tested the goalkeeper's attributes (using newer test league)", and comments 50380, 50791 and 40091 that repeat it. Extract (dead addresses). https://fm-arena.com/thread/18816-fm24-i-re-tested-the-goalkeeper-s-attributes-using-newer-test-league/ ; https://fm-arena.com/find-comment/50380/ ; https://fm-arena.com/find-comment/50791/
27. FM-Arena, "test the attribute of the Goalkeeper". Extract (dead address). https://fm-arena.com/thread/13908-test-the-attribute-of-the-goalkeeper/
28. FM-Arena, "Attribute Testing - Football Manager 24". Extract, low confidence (dead address). https://fm-arena.com/thread/14009-attribute-testing-football-manager-24/
29. fm-attributes-comparator, goalkeeper weights and its impact model. Direct. https://github.com/Ryoshiin/fm-attributes-comparator/blob/master/src/index.html and https://github.com/Ryoshiin/fm-attributes-comparator/blob/master/docs/impact-model.md
30. FM-Arena, "Player Attributes" (new address). Direct for two posts; opinion. https://fm-arena.com/threads/player-attributes.59/

Current ability

31. FM Scout, "The Definitive Guide to Current Ability in Football Manager" (updated 5 January 2021), and its chart "Attributes Weights For Positions in FM2021". Chart image direct; the guide's text partly extract. https://www.fmscout.com/a-guide-to-current-ability-in-football-manager.html and https://fmshots.com/images/2020/12/16/new_weights893ab7fb53c64148.png
32. FMLibreEditor, the fitted ability model, its method README and pull request 285 (committed 28 November 2026). Direct. https://github.com/tozmoz/FMLibreEditor/blob/main/app/src/abilityModel.ts ; https://github.com/tozmoz/FMLibreEditor/blob/main/tools/ability/README.md ; https://github.com/tozmoz/FMLibreEditor/pull/285
33. fm-scoring, "CA cost of each attribute by position", labelled FM27 with no origin. Direct. https://github.com/jamiebolden/fm-scoring/blob/main/docs/ca_costs_fm27.csv
34. Sports Interactive forum, "How many CA points does a point of weaker foot ability cost". Extract (403); opinion. https://community.sports-interactive.com/forums/topic/425011-how-many-ca-points-does-a-point-of-weaker-foot-ability-cost/

The game's own account

35. This repository: `docs/Research/fm27-tactical-effectiveness-and-roles.md`, sections 3.2 and 3.4, and `docs/Research/fm27_roles.json` (FM27's in-game role data). Read directly.
36. FIFPlay, "Football Manager 27 attributes". Direct; origin of the wording unstated. https://www.fifplay.com/football-manager-27-attributes/
37. FIFPlay, "Football Manager 2024 – Player Attributes". Direct; origin of the wording unstated. https://www.fifplay.com/football-manager-2024-player-attributes/
38. Passion4FM, "Key Goalkeeping Player Attributes and Requirements" (22 May 2021). Direct; opinion. https://www.passion4fm.com/football-manager-goalkeeper-attributes/
39. FM Scout, "Football Manager 2026 player roles" and "Book of Roles: Goalkeepers". Direct; opinion. https://www.fmscout.com/a-football-manager-2026-player-roles.html and https://www.fmscout.com/a-book-of-roles-goalkeepers.html

Other tools

40. fm-scoring, goalkeeper weights and scoring code. Direct. https://github.com/jamiebolden/fm-scoring/blob/main/weights/fm27v2.toml and https://github.com/jamiebolden/fm-scoring/blob/main/score.py
41. Genie Scout reports. FM Scout forum, direct, opinion: https://www.fmscout.com/q-1729-Goalkeeper-rating-and-twofootedness.html . FM-Arena comments, extract: https://fm-arena.com/find-comment/53041/ and https://fm-arena.com/find-comment/52967/
42. FM27Manager, as recorded in this repository's `docs/Research/fm27-attribute-weights-and-role-thresholds.md` (its source 6). Not re-read for this report. https://github.com/StrawzyCode/FM27Manager
