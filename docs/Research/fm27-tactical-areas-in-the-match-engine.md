# FM27's eight tactical areas: what builds them and what they are worth in a match

Date: 30 November 2026. The owner supplied a screenshot of an FM-Arena thread on tactical effectiveness, the second for research documents to refine the app. This report covers that thread. It updates sections 1.2, 1.4 and 5.1 of `fm27-tactical-effectiveness-and-roles.md`, which drew on the same tester's earlier studies (10–11 November 2026). Where the two differ, this one is newer and more exact. It changes nothing in the app by itself.

## Answer in short

- **Two of the eight areas decide results.** Over a season of 38 matches, Chance Creation and Pressing Intensity are worth about 6 to 7 points each between a very low value and a very high one. Out-of-Possession Shape is worth about half that; the other five, about a point or less. [FM27-SIM]
- **The headline numbers do nothing measurable.** Overall Effectiveness, Player Buy-In and Next Match Info had no reliable effect on results in 80,000 simulated matches. [FM27-SIM]
- **An area works in bands.** The bands are below 16, 16–33, 34–40, 41–50, 51–66, 67–80, 81–90 and 91–100. A change matters only when it crosses a band edge. Above about 70 little is gained, and below 41 points start to go. [FM27-CODE]
- **The target is 51 or more in Chance Creation and Pressing Intensity for every regular starter.** Below 41 instead of just above 50 costs about 4 to 5 points a season in each of the two areas. Going on to 85–95 adds only 1 to 2 more. [FM27-SIM]
- **An area value is built from four parts:** a quarter of the player's tactical ability, 0.3 of his exposure to the exact settings played, a quarter of the tactic's simplicity, and 0.6 of his training number, capped at 100. The tester checked this exactly against 20,000 of the game's records. [FM27-CODE]
- **A player new to the tactic can be 30 points lower in every area.** Exposure is what he has played, so a newcomer starts near 0 while an established starter is at 99. Moving a setting one notch costs about 3 points in that area until it has been played. [FM27-CODE]
- **Complexity costs everyone.** Every 10 points of complexity cost 2.5 points in every area for every player. [FM27-CODE]
- **For the app:** none of these values is in the owner's pasted grids. The two things the app could act on are the cost of starting a player who is new to the tactic and the five attributes that make up tactical ability. Both are small next to a player's rating; section 5 says how small.

## How the source was read

The source is one FM-Arena thread, "What I've learned about tactical effectiveness", in Guides, Researches and Hints, started 16 November 2026 by caiograco. The owner supplied it as one screenshot (2876 × 10010 pixels; the copy attached to the conversation was shrunk, and the full-size file was in the owner's Downloads). The screenshot does not show the thread's web address.

- **The text was read by OCR**, using `tools/read_screenshot.swift`. Every table and figure here was checked by eye against the image. The OCR lost the "0" column of section 4's table in all but one row, and read "−2.3" as "-23". The image is what is given here.
- **What it covers:** the whole thread, posts #1 to #7, down to the page's footer. Two images did not load in the capture: the attachment in posts #5 and #7 ("View attachment 1075", a training schedule shared by squirrel_plays) and ZaZ's "Training - Example.webp" in post #7. **Neither schedule was seen.**
- **Quotations** are short and as the image shows them. Everything else is a summary.

Labels on findings:

- **[FM27-CODE]**: read from FM27's match engine, decompiled by the tester. Where he says "checked", his formula reproduced the game's own numbers.
- **[FM27-SIM]**: from his simulation studies, running FM27's match engine outside the game with settings he controls. The FM27 build is not stated in the thread. His earlier studies used 27.0.0 and 27.0.1. A patch came out on 17 November 2026, the day after (post #6); nothing says whether it changed any of this.
- **[OPINION]**: experience or reasoning with no data.
- **[CHECK]**: arithmetic done for this report on the thread's own figures.

The opening post says it was written with the help of AI, from the tester's own experiments and decompilation.

## 1. What the Tactical Familiarity screen shows [FM27-CODE]

| Panel item | What it is | How sure (the tester's words) |
|---|---|---|
| Tactical Areas pies | The area values, 0–100. In Player View a player's pie is his average over all eight areas | Checked (a PSV match, 11 players) |
| Player Tactical Ability | From his mental attributes (section 2) | Checked, exact |
| Tactical Complexity | Three complexity numbers (section 2) | Checked (order), code |
| Capability, Role Suitability | Position rating and role fit; they feed only the overall figure | Code |
| Player Buy-In | Coaching, relationships, head-coach tendencies | Checked (order) |
| Next Match Info | The opposition report and player knowledge | Checked (order) |
| Overall Effectiveness | 0.5 × average of the eight areas + 0.25 × buy-in + 0.15 × next match + 0.1 × player ability | Checked, exact |

"The pies are the result, not the training input": they already include tactical ability, exposure, complexity and training. A pie has 10 segments of 10 points.

## 2. What goes into an area value [FM27-CODE]

> area value = round(0.25 × tactical ability + 0.3 × exposure + 0.25 × (100 − complexity)) + round(0.6 × training), kept between 0 and 100

The tester says this was "checked exactly on 20,000 records". At most that is 25 points from tactical ability, 30 from exposure, 25 from a simple tactic and 60 from training; anything above 100 is cut off.

- **Tactical ability** is the middle value (the median) of Anticipation, Decisions, Composure, Concentration and Versatility, put on 0–100 as (middle − 1) × 100 / 19. A middle value of 14 gives 68, which is 17 points in every area. Versatility is a hidden attribute.
- **Match exposure.** The team remembers how familiar it is with every setting it has used in each area. A player's exposure is his familiarity with the nearest setting he knows, less 10 for each notch away from it. Fully used to a setting (99) and moved one notch, it is about 89, and the area loses about 3 points. In- and out-of-possession shape come from the two formations. In the PSV match, established starters had 99 and newer players 0 to 26, which cost them up to 30 points in every area. The earlier studies found exposure rises by about 2 per area per match, for starters only.
- **Training.** Each area has a training number, 12 to 68 in the PSV line-up. Sessions raise it, and untrained areas fade. Every 10 training points add 6 to the area. How sessions become this number is outside the match engine and was not decoded.
- **Complexity** is 60% a team part, 30% an instructions-and-roles part (instructions switched on, plus each player's role and duty) and 10% a formation part, which was 0 in all his cases. The PSV tactic's team part was 78; a Chelsea tactic he tested had 4. Complexity 78 adds 5.5 points instead of up to 25, so about 20 points are lost in every area.

**Two PSV starters, one area** (the tester says both match the game's records; sums checked [CHECK]):

| | Starter 1 | Starter 2 |
|---|---|---|
| Tactical ability | 68 → 17 | 53 → 13.25 |
| Exposure | 99 → 29.7 | 0 → 0 |
| Complexity | 70 → 7.5 | 77 → 5.75 |
| Base (rounded) | 54 | 19 |
| Training | 39 → 23 | 20 → 12 |
| **Area value** | **77** | **31** |

"Most of the gap is exposure: Starter 2 was new to the tactic."

## 3. What an area value does in a match [FM27-CODE]

Every few seconds the engine rolls a die for each mental and technical attribute: between 0 and about the attribute + 2, rolled again for the team about every 24 seconds of match time. Play reads the die, not the attribute, so a player with 15 Anticipation plays each moment like whatever he just rolled. After each roll, the area values stretch or shrink two dice:

| Area value | <16 | 16–33 | 34–40 | 41–50 | 51–66 | 67–80 | 81–90 | 91–100 |
|---|---|---|---|---|---|---|---|---|
| Die × | 0.50 | 0.75 | 0.85 | 1.00 | 1.15 | 1.30 | 1.45 | 1.60 |

The change is capped at 5 either way, roughly 2 to 3 attribute points on the 1–20 scale. At ×1.30 about half of all rolls already hit the cap, "so going above about 70 adds little, while dropping below 41 starts taking points away".

| Area | Dice it scales |
|---|---|
| Chance Creation | Anticipation, Off the Ball |
| Pressing Intensity | Anticipation, Tackling |
| Out-of-Possession Shape | Concentration, Marking |
| Passing Style | Decisions, Composure |
| Pressing Trap | Decisions, Positioning |
| Build-Up | Technique, Vision |
| In-Possession Shape | First Touch, team cohesion |
| Line of Engagement | Work Rate, Aggression |

The headline numbers scale other dice: Overall Effectiveness a morale die on dribbles and placed shots; Buy-In Sportsmanship, Teamwork and Professionalism; Next Match Info Pressure. "In 80,000 simulated matches none had a reliable effect on results."

## 4. What each area is worth [FM27-SIM]

In 80,000 simulated matches the tester set one area to a chosen value for every player at once, with the other areas random. He measured league points per season (38 matches) against a baseline of 45, where the dice are unchanged, "accurate to about ±1":

| Area value | 8 | 25 | 37 | 45 | 58 | 73 | 85 | 95 |
|---|---|---|---|---|---|---|---|---|
| Chance Creation | −3.6 | −3.2 | −2.5 | 0 | +2.1 | +2.4 | +2.9 | +3.2 |
| Pressing Intensity | −3.3 | −3.0 | −2.7 | 0 | +1.8 | +2.8 | +3.1 | +3.5 |
| Out-of-Possession Shape | −2.3 | −1.7 | −1.2 | 0 | +0.2 | +0.8 | +1.3 | +0.9 |
| Build-Up | −0.5 | +0.1 | −0.3 | 0 | +0.6 | +1.2 | +1.0 | +1.2 |
| Passing Style | −0.8 | −0.5 | −0.3 | 0 | +0.3 | +0.4 | +0.5 | +0.7 |
| In-Possession Shape | −0.6 | −0.2 | −0.2 | 0 | +0.3 | +0.3 | +0.7 | +0.5 |
| Pressing Trap | −0.3 | −0.1 | −0.3 | 0 | +0.2 | +0.3 | +0.3 | +0.1 |
| Line of Engagement | −1.1 | +0.2 | −0.2 | 0 | −0.4 | −0.6 | −0.8 | −0.5 |

(The post marks in bold the cells it treats as clear. The bold cells are all of Chance Creation and Pressing Intensity except their 0, Out-of-Possession Shape's 8, 25, 37 and 85, and Build-Up's 73 and 95.)

"Why this order? An area matters as much as the attributes behind its dice." Anticipation is the only attribute with a large effect on its own, and it sits under two areas. Concentration comes next; "the rest are worth little". This agrees with the FM27 attribute tests the app's rating already uses (`fm27-attribute-weights-and-role-thresholds.md`).

Line of Engagement is negative above 45 in every column. The thread does not comment on it, and the values are within the stated ±1.

### What the tester advises (post #1)

- Get Chance Creation and Pressing Intensity above 50 for every regular starter (a pie of 6 or more segments). Then Out-of-Possession Shape. "Leave the other five to match play."
- Check players, not the team pie: one starter at 30 loses while a teammate at 90 gains, and the team pie hides it. New signings and players in new positions are usually the low ones, and training is the quickest fix for them.
- Bands, not points: 70 to 78 changes nothing; 48 to 52 does.
- Simple tactics help everyone.
- Don't change settings right before a match: each notch costs about 3 points in that area until the team has played it.

### The replies

- **"So we can really say now that the impact of this is not so strong"** (Falbravv, #2). The tester's answer (#3): getting the top two areas right is worth 3 to 6 points a season, "which could decide a championship or a place in the european leagues. But yeah, you are better off focusing on hiring the best players you can."
- **A training schedule** (squirrel_plays, #4; not seen). The tester (#5) expects something like it to become the meta, but says the study shows what affects results, not how training builds the areas or what it trades off.
- **One session a week is not enough** (ZaZ, #7) [OPINION, experiments not shown]. One session per week reached about 57% "in experiments (with top training facilities and staff)"; two per week reached 100%. ZaZ's schedule "maxes the three most important areas and reaches 57% in the fourth" (not seen). What the 57% measures is not said; it is probably the training number of section 2.
- **Did the 17 November patch change it?** (Beurer, #6, unanswered.)

## 5. What this means for the app

The app's ratings come from attributes and positional familiarity. Selection multiplies by condition, sharpness and jadedness, and it has a stability term for keeping a lineup together. It reads no tactical area value. None of the eight areas, tactical ability, exposure or training numbers is in the owner's FMRTE grids. Whether FMRTE27 can show them was not checked.

1. **A player new to the tactic plays below his rating, but by little per match.** A newcomer can be up to 30 points lower in every area, which drops a starter from the 67–80 band to the 41–50 band. Section 4's table moves all eleven players at once. Taking one player as one eleventh of that is this report's assumption, not the thread's [CHECK]. On that assumption, 73 to 45 in Chance Creation, Pressing Intensity and Out-of-Possession Shape is worth about (2.4 + 2.8 + 0.8) / 11 ≈ 0.55 points a season, about 0.015 a match. That is far smaller than the gap in rating between most first and second choices. It does support the planner's stability term, which favours the players the team is used to. It is no reason for a large penalty on new players.
2. **The five attributes of tactical ability already count.** Anticipation, Decisions, Composure and Concentration are in the rating's weights, and the FM27 attribute tests rank Anticipation and Concentration highly. Versatility is hidden and not pasted. Nothing to add.
3. **Training advice.** The Training screen advises on position retraining only. The thread gives a clear rule for tactical training: Chance Creation and Pressing Intensity at 51 or more for every regular starter, then Out-of-Possession Shape. The app cannot read the values, so it could only state the rule. The owner can read each player's pies in the game.
4. **Complexity.** A tactic's complexity costs every area for everyone. The app's tactics hold the formation and roles, not the instructions, so it cannot work out complexity. Nothing to do.
5. **Changing a setting before a match costs about 3 points an area per notch.** This is advice for the owner in the game. The app's tactic is formation and roles, and it does not see settings.

## 6. Evidence gaps

- **The build.** The thread does not name the FM27 build, and a patch came out the next day. A repeat after the 17 November patch would settle Beurer's question.
- **How training sessions become the training number**, and how fast it fades. "Not decoded yet" (#1). ZaZ's figure of 57% from one session a week, and two needed for 100%, comes without a method.
- **One player's share of a team effect.** Section 4 moved every player at once. The cost of one low player (section 5, point 1) is an assumption of this report.
- **Whether FMRTE27 can show the area values or a player's exposure.** If it can, the app could read the real values rather than guess.
- **The two training schedules**, which did not load in the capture.

## Sources

1. FM-Arena, Guides, Researches and Hints: "What I've learned about tactical effectiveness", started 16 November 2026 by caiograco. Read from a screenshot supplied by the owner on 30 November 2026, by OCR checked by eye; web address not shown in the screenshot.
   - #1, caiograco, 16 Nov (last edited 16 Nov): the summary, glossary, panel table, area formula, PSV starters, dice bands, dice per area, the 80,000-match table and the advice.
   - #2, Falbravv, 16 Nov.
   - #3, caiograco, 16 Nov: 3 to 6 points a season for the top two areas; hiring better players matters more.
   - #4, squirrel_plays, 16 Nov: a training schedule (attachment 1075, not seen).
   - #5, caiograco, 16 Nov: the study does not cover how training builds the areas.
   - #6, Beurer, 17 Nov: asks for a re-test after that day's patch.
   - #7, ZaZ, 17 Nov: one session a week reaches about 57%, two reach 100%; a schedule (not seen).
2. `fm27-tactical-effectiveness-and-roles.md`, sections 1.2, 1.4 and 5.1, for the same tester's earlier studies.
