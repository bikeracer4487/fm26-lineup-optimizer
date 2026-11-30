# Inside FM27's match engine: how attributes, dice, the crowd and the AI reach the pitch

Date: 30 November 2026. The owner supplied four screenshots, one for each page of caiograco's FM-Arena thread "Inside the FM27 match engine: how it actually works". It is the eighth source for research documents. caiograco is the tester behind `fm27-tactical-areas-in-the-match-engine.md` and the trait results in `fm27-player-traits.md`. This thread reads the engine's code to explain why the measured attributes matter and the others do not. It changes nothing in the app by itself; the proposals are in `docs/notes/proposed-changes-from-research.md`.

## Answer in short

- **The engine is a step simulation:** about 24,000 steps of a quarter-second a match. About 70% of its work is players deciding what to do. Its busiest piece is a "who gets there first" estimate, run for many players whenever anyone considers a pass. [FM27-CODE]
- **Pace, Acceleration and Stamina act through their real value, every step.** They set top speed (about 8.05 + 0.11 × Pace m/s), how fast a player gets going, and a sprint-energy tank. This is why they are worth about twice anything else in the tests. Their dice are rolled but never read. [FM27-CODE, FM27-SIM]
- **Most mental attributes act through dice, and most checks only ask whether the die is zero.** For Decisions, Positioning, Marking, Composure, Concentration, Anticipation, Vision, Technique and Off the Ball, the chance of a zero is 4.0% at 5 and 1.9% at 20. So +5 moves it by about half a point, and these attributes barely move results though the engine reads them hundreds of thousands of times. Work Rate, Bravery and Aggression sit on a steeper scale (13% at 5, 4.5% at 20), which gives Work Rate its floor. [FM27-CODE]
- **Skill attributes decide how well, not what.** A player picks the option with the highest score from the situation, his instructions and his traits. His Passing, Finishing or Dribbling is not in the score; it comes in when he strikes the ball. Above a modest roll there is no error. A shot is chosen by the engine's own xG model, which reads no attributes. [FM27-CODE]
- **Condition and sharpness take whole points off a player.** At 70% condition, about 2.7 to 3.3 points off Pace, Acceleration, Decisions, Positioning and Marking. At 60% sharpness, about 2.8 off Pace and Acceleration. Morale moves most things by under a point. [FM27-SIM, one match]
- **Pressure is a "nerves" term** that lifts almost every mental and technical value by a third to half a point from 1 to 20. **Current ability is not used in play** beyond a limit that sits at its floor for established players. [FM27-CODE]
- **Home advantage is mostly the crowd.** Each side's share of the attendance, scaled by the stadium, moves every player's match-day values. At a full 60,000 ground, home players end about 1.5 points above away players on every mental and technical attribute and 0.7 on every physical one: about 0.2 xG difference a game. The home flag itself does little. [FM27-CODE]
- **The AI sets up by an expected goal margin** from club and squad reputation, missing key players and a home bonus, judged match by match against the opponent. [FM27-CODE, read from notes]
- **For the app:**
  - This supports the shape of the proposed rating rebuild (P1) and adding Pressure and the weaker foot (P2).
  - It adds a case for recording home or away on fixtures (new P10).
  - It confirms that a player's match ratings and current ability are poor guides to his worth, which the app already avoids.

## How the source was read

The source is the FM-Arena thread "Inside the FM27 match engine: how it actually works", in Guides, Researches and Hints, started 14 November 2026 by caiograco. The owner supplied four screenshots, one per page of the thread (2876 pixels wide; 21,996, 23,706, 26,178 and 10,066 tall). Read by OCR with `tools/read_screenshot.swift`; every table used here was checked by eye against the image. Dates such as "Wednesday at 21:55" are read against Monday 30 November 2026.

- **Pages 1 to 3 each start over from the top at about 16,400 pixels.** The capture repeats the page instead of continuing, so only each page's first 16,400 pixels are unique. **Not seen:**
  - most of #14, and #15 to #20 (page 1);
  - most of #38, and #39 and #40 (page 2);
  - most of #54, and #55 to #60 (page 3).
  
  Two of caiograco's missing posts are partly recovered through quotations: "How a player picks his action", quoted whole in #44, and the shot-power answer, quoted in #45. #38 begins "Where home advantage comes from?" and says the crowd explains most of it; #51 gives the detail.
- **Page 4** (#61 to #63) is complete. The menu bar covers part of a profile screenshot in #62, not text.
- **The method, by the author's account** (#1, #37): an AI agent traced FM27's engine while it replayed saved matches from exact seeds. It recorded which routines read each attribute and checked the formulas it extracted against live replays. Some findings the author marks "confident" (formula found and checked); others "our best reading". Both are kept apart below.

Labels:

- **[FM27-CODE]**: read from FM27's engine and checked in replays, where the author says so.
- **[FM27-READ]**: the author's "best reading" of the code, not checked.
- **[FM27-SIM]**: the author's simulations (Fm-Match-Lab), replaying saved matches.
- **[OPINION]**: experience or reasoning with no data.
- **[CHECK]**: arithmetic done for this report.

The author's posts are AI-assisted summaries (#1, #50, #51 say so). One reply (#26) objects to that.

## 1. How a match runs [FM27-CODE, #2]

Each live step, in order:

1. Everyone moves along their path, and tiredness updates.
2. The engine picks who re-thinks this step: about half the players, 10 or 11 of 22.
3. It reads each team's shape.
4. It deals with a high ball.
5. The chosen players decide.
6. The ball moves.
7. Contact is settled: body contests, tackles and loose balls.

About 70% of the work is step 5, half of it the man on the ball and half the other 21 choosing where to be. Physics is about a tenth.

One traced decision by a defensive midfielder:

- His Vision die decided whom he noticed, and his Anticipation die whether he read their runs.
- Every pass was worked out as it would be kicked.
- For each pass the engine estimated who would get there first, using everyone's Pace, Acceleration and Agility.
- It also considered a dribble and a shot.

The decision read over 13,000 attribute values in a quarter-second, mostly other players'.

## 2. Real values, effective values and dice [FM27-CODE, #3, #37]

**Three forms of each attribute:**

- **The real value:** the number on screen.
- **The effective (match-day) value:** about 1.5 × the attribute + 17 on the engine's scale, so a 5 is about 24 and a 20 about 47. Condition, sharpness, morale and the crowd move it. It is reworked at kick-off and at breaks in play.
- **A die:** rolled from 0 to the effective value for 28 attributes, again for the team about every 24 seconds. Ball skills (Passing, Finishing) have no die and are read directly.

**Chance of a zero die** (checked by eye):

| Attributes | at 5 | at 10 | at 15 | at 20 |
|---|---|---|---|---|
| Decisions, Positioning, Marking, Composure, Concentration, Anticipation, Vision, Technique, Off the Ball | 4.0% | 2.9% | 2.3% | 1.9% |
| Work Rate, Bravery, Aggression | 13% | 8% | 6% | 4.5% |
| Teamwork | 8% | 5% | 3% | 2.4% |

For Decisions, about 255 of its 300 checks ask only whether the die is zero.

**How often each die is read**, per outfield player per 90 minutes:

| Die | Reads |
|---|---|
| Vision | about 310,000 |
| Anticipation | 240,000 |
| Decisions | 210,000 |
| Concentration | 150,000 |
| Agility | 90,000 |
| Balance | 70,000 |
| Strength | 60,000 |
| Jumping Reach | 40,000 |
| Passing | 30,000 |
| Pace | 25,000 |
| Acceleration | 25,000 |
| Finishing | about 100 |

"Pace and Acceleration aren't read more than the others, they are read in the places that decide what happens."

**Which form carries the effect** (#37). The author built switches that move one form at a time: 10 saved matches × 30 seeds per condition, about 13,500 matches. The figures are xG difference per game for +5; t in brackets; checked by eye:

| Attribute | Attribute itself | Effective value and die | Effective only | Die only | Where it comes from |
|---|---|---|---|---|---|
| Pace | +0.41 (9.5) | +0.11 (5.4) | +0.11 | never read | about 3/4 real value |
| Acceleration | +0.43 (10.1) | +0.12 (6.1) | +0.12 | exactly 0 | about 3/4 real value |
| Stamina | +0.29 (7.0) | +0.06 (2.9) | +0.06 | no die | about 4/5 real value |
| Jumping Reach | +0.30 (7.6) | +0.29 (14.0) | +0.29 | no die | almost all effective value |
| Anticipation | +0.27 (6.6) | +0.18 (8.6) | +0.01 | +0.19 (9.9) | the in-play part from the die |
| Dribbling | +0.22 (5.2) | +0.14 (7.0) | +0.12 | +0.02 | mostly effective value |
| Concentration | +0.16 (4.3) | +0.10 (4.9) | +0.09 | +0.05 | about 2/3 effective, 1/3 die |

The shares are rough: the switches were fitted on one match, with one newly promoted Premier League squad and its tactic. The zeros and the near-total Jumping Reach are, in the author's word, "solid". About a third of Anticipation's effect and 40% of Concentration's sit outside both switches. The author's guess is tactical familiarity, since both are among the five attributes behind tactical ability (`fm27-tactical-areas-in-the-match-engine.md`).

## 3. The physical attributes [FM27-CODE, #4, #37]

| Attribute | What it does | At 10 | At 20 |
|---|---|---|---|
| Pace | Top speed: about 8.05 + 0.11 × Pace m/s | 9.2 m/s | 10.3 m/s |
| Acceleration | How quickly he gets going: about 2.2 + 0.09 × Acceleration | 3.1 | 4.0 |
| Agility | How fast he turns: about 1.55 + 0.0225 × Agility, capped at 2.0 | 1.78 | 2.0 |
| Stamina | Tiring above 75% of top speed, against a Stamina-20 player: 2.5 − 0.075 × Stamina | 1.75× as fast | 1× |
| Stamina | Recovery when jogging: 0.5 + Stamina/40 | 0.75× | 1× |
| Jumping Reach | Jump above standing reach: (Jumping Reach + 5)/30 m | 0.50 m | 0.83 m |

- **Pace:** +5 is a flat 6% faster everywhere.
- **Stamina:** a sprint-energy tank. A full tank lasts about 16 seconds of sprinting, and an empty one costs about 3.5 m/s of top speed. Below a quarter of a tank a player stops closing down and stops making forward runs (#37, correcting #4).
- **Strength and Balance count exactly the same in body contests,** the most frequent check: half from each attribute, half from its die.
- **Jumping Reach:** about 3.3 cm a point. A ball out of reach cannot be played. Height counts, through standing reach.
- **Dribbling** sets how close to top speed a player runs with the ball, so Dribbling and Pace multiply each other.
- **Kick range:** Strength counts three times as much as Long Shots.

## 4. Mental attributes, decisions and shots [FM27-CODE unless marked, #5, #6, #44, #45, #47–#49]

**Mental attributes:**

- **Vision and Anticipation.** Every step, for every other player, the engine compares that player's distance (× 0.4) with the observer's Vision die, and then the Anticipation die decides whether he reads where that player is going. A Vision-10 player takes in players up to about 40 m away, and a Vision-20 player about 60 m.
- **Concentration** is reaction speed. A low roll makes a player wait a full second instead of half a second before he can respond.
- **Determination** decides whether he keeps the better or the worse of two Concentration rolls.
- **Decisions, Positioning, Marking and Composure** work mostly as on/off switches.
- **Work Rate** sets a minimum effort [FM27-READ].
- **Off the Ball** (attacking) and **Concentration** (defending) hold a player on the offside line: off by up to 2 m with a zero die, 1 m at 10, nothing from 20.

**How he picks an action** (#44, quoting a missing post). He scores each option and takes the highest: "300 of 300" decisions checked live.

- The randomness is in the dice that feed the scores. A zero Decisions die adds 20% noise.
- **Two filters:** a Flair roll against the player's attacking-risk level, which jumps to maximum when the team is one or two goals short; and Composure under pressure, which cuts him to hurried options.
- **The score is built from** how far an option moves the ball forward, the receiver's space, the opponents in the lane, the tactic's passing directness, and his traits. **His Passing is not in it** (#49). "A player with Passing 5 scores a 40-yard switch the same way as a player with Passing 20". Passing enters only as each option's own roll, where a zero marks the option down.

**Shots.**

- He decides on the engine's own xG (distance, angle, defenders), which reads no attributes. Chances above about 0.15 and 0.30 xG get a boost.
- **How well he strikes it:**
  - Finishing inside 18 yards.
  - A straight blend from 18 to 22 yards.
  - Long Shots beyond 22.
  - Heading for headers.
  - The lower of Technique and Finishing for volleys and first-time shots.
  - Free Kick Taking for direct free kicks, with Long Shots beyond 22 yards.
  - Penalty Taking for penalties.
- The roll loses pressure, difficulty and **weaker-foot** penalties. On the weaker foot the roll is halved (#44).
- **The type of shot** is separate. Shoots With Power and Places Shots tilt it. A placed shot goes for the corner only with a Technique roll of 16 or more on the engine's scale.
- Kick power comes from Long Shots and Strength.

**Goalkeepers** [FM27-READ, #6]: Reflexes and Agility set reaction; Aerial Reach acts like Jumping Reach; Handling takes pace off the shot. It all happens at the save, so it changes goals and not xG. This agrees with `fm27-goalkeeper-attributes.md`.

**Traits** (#7, #45). Switches inside decisions: "a trait changes what a player tries, not how well he does it". The author tested 25 traits on a whole squad, 300 paired matches each, and none changed results. Shoots With Power, Places Shots and Rounds Keeper were not yet tested. This adds to `fm27-player-traits.md`.

## 5. What else feeds a player's match [#7, #12, #47; FM27-SIM where sized]

**One modifier, added to every attribute's effective value.** Sizes are in attribute points on the 1–20 scale, from one match and one squad changed one thing at a time ("take the exact sizes as rough"); checked by eye:

| Change | Pace, Acceleration | Decisions, Positioning, Marking | Vision, Anticipation, Composure, Concentration | Technical (Passing, Finishing…) |
|---|---|---|---|---|
| Condition 90% | −0.8 | −0.9 to −1.1 | −0.4 to −0.6 | about 0 |
| Condition 70% | −2.7 | −2.8 to −3.3 | −1.8 to −2.3 | −1.0 |
| Sharpness 80% | −1.3 | −0.7 to −0.9 | −0.4 to −0.6 | −0.2 to −0.5 |
| Sharpness 60% | −2.8 to −2.9 | −1.7 to −2.1 | −1.1 to −1.5 | −0.7 |
| Morale 1 (from 13) | 0 | −0.6 to −0.9 | −0.3 to −0.6 | −0.4 to −0.6 (Flair −1.6) |
| Team cohesion 30 (from 76) | −0.4 | −1.1 to −1.2 | −0.5 to −0.7 | −0.5 |

Low sharpness also cuts effective Stamina. **One caution:** #37 later found that Pace and Acceleration act about three-quarters through their real value. So the effective-value cut above reaches only part of their effect. The author does not say how far this changes the condition and sharpness sizes.

**Other inputs:**

- **Pressure** feeds a "nerves" term into the same modifier, worth a third to half a point on almost every mental and technical value from 1 to 20, and has its own die. **Professionalism** adds a smaller term. **Adaptability** is not used in the match.
- **Current ability** is read only as a limit through the gap between potential and current ability, which sits at its floor for established players. "CA does nothing in the match."
- **Consistency and Important Matches** (#12) are one roll before kick-off. The size of the match against the player's reputation sets the blend between the two. With his condition and fatigue, that sets the odds of a "bad day" taken off all his effective values for the match. This agrees with Right Mate's Parts 2 and 3 (`fm27-match-packing-and-form-value.md`, `fm27-form-value-weight-by-match.md`); the size is not given.
- **Tactical familiarity** scales two dice per area, ×0.5 to ×1.6, at most 5 either way. It works on the mental side, never the body, which is why "attributes and familiarity just add up". This is the same table as `fm27-tactical-areas-in-the-match-engine.md`.
  - The author's study 24 (#27, [FM27-SIM]): lowering Chance Creation or Pressing Intensity to 20 cost about 0.07 to 0.08 points a game (t −5.6 to −7.2), under both Gegenpress and Control Possession. Raising them to 80 added at most +0.02. The other six areas were within about ±0.03.
- **Mentality and tempo** (#47). Mentality is a preset that moves several per-player settings at once:
  - the defensive line's height and the width of the wide players;
  - who makes forward runs;
  - each player's freedom (about 9 to 18 by position);
  - his attacking-risk level (in a balanced tactic about 9 for centre-backs, 14 to 16 for full-backs and midfielders, 20 for forwards);
  - a nudge to passing directness (about 10 to 15).

  Tempo is read in two places only: whether a player holds the ball, and whether he releases it quickly when opponents are near. "It isn't a 'speed of play' multiplier."

## 6. The crowd and the AI's expectation [FM27-CODE, #12, #50, #51]

**The crowd** (#51, read from the 27.0.1 engine, worked out once per player before kick-off; checked by eye):

- **Crowd score:** C = S + min(Morale ÷ 4, 2 × S) + P + Pressure × N ÷ 40.
  - S is his side's share of the attendance, in percent.
  - P is a club-standing term, (club value − 7), divided by 3 in league matches.
  - N is a nerves value that team talks change.
  - Players in good form and morale are topped up towards 50 when C is below 50.
- **Stadium factor:** D, 30 to 90, from the effective crowd and the empty seats.

  | Ground | D |
  |---|---|
  | 60,000, full | 30 |
  | 40,000, full | 40 |
  | 20,000, full | 55 |
  | 10,000, full | 60 |
  | 60,000, half full | 90 |

- **Crowd term:** T = (75 − 2 × C) × 10 ÷ D, taken off every match-day value, so a negative T is a boost.
  - T is zero at C = 37.5, a side with about a third of the crowd.
  - Boosts are scaled to 65% to about 98% by a club value; penalties are not.
- **Worked example:** a full 60,000 ground with 94% home fans, 5% away and morale 12.
  - Home: T = (75 − 194) × 10 ÷ 30 ≈ −40, scaled to about −30.
  - Away: T = (75 − 16) × 10 ÷ 30 ≈ +20. [CHECK: −39.7 and +19.7]
  - The engine gave −32 and +19 in a real match. Home players ended about 1.5 points higher than away players on every mental and technical attribute and 0.7 on every physical one: about 0.2 xG difference a game, "the largest single part of home advantage".
- A fan is worth the same to his own side at either end (1:1, not the FM24 forum's 4:1). A full big ground gives about twice the effect of a full small one, matching the author's measurement over 86 grounds.

**The home flag** (#12) is used mostly before kick-off. It gives each manager a better pre-match expectation for the home team. There is no direct boost during play.

**The AI's expectation** (#50, "I looked the AI notes and asked it to summarize"):

- **Each manager rates both teams** as the average of three things: the club's reputation, the squad's reputation, and the club's reputation reduced for each missing or unfit key player.
- **The gap becomes an expected goal margin,** with a home bonus that is bigger when the clubs do not share a ground. Two equal mid-table sides: the home side expects about +1.3, the away side about −0.8. Arsenal v Fulham: +2.4 and −2.0.
- **The margin sets** the AI's set-up against fixed cut-offs, its confidence, and its in-match changes. Those changes are judged on the score, the time left and morale against the margin. A side falling short of its expectation loses discipline late on.
- **Cups** have their own rules, where league position and form count. **Two-legged ties** are judged on aggregate and away goals.
- **Zippo's view** (#43, [OPINION]) was that the AI sets up for the season from the competition's reputation. The author answers that the match code compares the two teams match by match. How the AI picks its formation and mentality is outside the engine and was not read.

## 7. Disputes and opinion

- **fm27666 (#62)** [OPINION, with save anecdotes] reports what they say Chinese reverse engineers found (PlayGM / fm-tactics-lab). In this account Tackling and Dribbling set the reach from which a player attempts an action, not its success, so high Passing and Dribbling make a player with poor physicals try too much. They give two players from their own saves whose average ratings hid poor team results. This partly contradicts the author's #49: there, skill does not enter the option score. No formula or test is shown.
- **Roles** (ashibarshin, #24, their own AI-assisted reading). A role is partly a behaviour preset, plus rules that check roles directly, such as inverting defenders and playmakers as passing targets. No general system was found in which a role changes its highlighted attributes' weights. The "battle of shapes" mattered more in their testing than instruction tweaks.
- **Unanswered in the posts seen:**
  - whether to pick by in-possession or combined position (#62, quoting ZaxanFi);
  - how big a "bad day" is (#62, quoting Ruthys);
  - height and weight (#33);
  - how quick simulation differs (#11);
  - whether 27.1 changed anything (#54).

## 8. What this means for the app

The app's rating comes from measured attribute effects (`Resources/rating_profile_fm27.json`). Selection multiplies it by condition, sharpness and jadedness factors (`conditionCurve`: 90% ×0.94, 80% ×0.82; `sharpnessCurve`: 75% ×0.92, 50% ×0.78). Fixtures carry a competition and an opponent's strength but no venue.

1. **The rating's shape is supported** (P1).
   - Pace, Acceleration and Stamina act through the real value, linearly, so their curves should keep rising to 20. The four-tactic test measures that.
   - Work Rate's floor has a mechanism: its die's steep scale.
   - Most mental and technical attributes barely move results, for a reason now known.
   - Strength and Balance count the same in duels.
   - Nothing here gives new weights.
2. **Pressure and the weaker foot** (P2). Pressure has a nerves term in every player's modifier and its own die, and it appears again in the crowd term. A weaker-foot strike has its roll halved. Both support counting them.
3. **Condition and sharpness.** The thread's sizes (70% condition is about −3 points on the key attributes) are of the same order as the app's curves, which the same tester's Match Lab anchored. #37's correction (Pace and Acceleration mostly through the real value) means a curve built on effective-value cuts would overstate their loss. The app's curves are from results, not effective values, so nothing changes.
4. **Venue** (new P10). The crowd moves every player's match-day values by about 1.5 points on the mental and technical side at a full big ground, roughly the gap between a sharp and a 60%-sharp player. An away match at a big full ground works like a harder opponent. The app has no venue on a fixture. Recording it could move the suggested importance or the game-plan advice. The thread does not size the effect in points a season, so it would be this tool's estimate.
5. **Current ability and match ratings are poor guides.** CA does nothing in play, and #62's anecdotes show average ratings misleading. The app rates on attributes and uses no match ratings. Its comparisons by current ability (the goalkeeper's weak line in Scouting, a young player's reach against a rival's ability) remain proxies, as the app's notes already say.
6. **Consistency and Important Matches** (P4). The "bad day" mechanism agrees with Right Mate. With no size, nothing changes.

## 9. Evidence gaps

- The 15 posts not captured (#14–#20, #38–#40, #54–#60), including the first account of home advantage and the post on how a player picks his action, seen only as quoted.
- **Sizes:** the "bad day" odds and the crowd term in points a season.
- **Position choice:** whether in-possession or combined familiarity decides play (asked, not answered in what was seen).
- **The build:** most traces are on 27.0.x (the crowd formula on 27.0.1). Whether 27.1 changed anything is asked in #54 and unanswered in what was seen.
- The competing account in #62 has no formula or test behind it.

## Sources

1. FM-Arena, Guides, Researches and Hints: "Inside the FM27 match engine: how it actually works", started 14 November 2026 by caiograco; four pages, posts #1 to #63, of which #1–#13, #21–#37, #41–#53 and #61–#63 were read in full. Read from four screenshots supplied by the owner on 30 November 2026, by OCR checked by eye; web address not shown. Posts cited:
   - caiograco: #1–#8 (14 Nov), #12 (14 Nov), #22 and #27 (15 Nov), #28 (16 Nov), #37 and #38 (25 Nov), #42 (25 Nov), #47–#51 (28 Nov). #44 and #45 quote their missing posts.
   - Others: ashibarshin #24 (15 Nov); GeorgeFloydOverdosed #41 (25 Nov); Zippo #43 (26 Nov); trotter94 #44 (26 Nov); Germaniac #45 (27 Nov); fm27666 #62 (30 Nov); questions in #9–#11, #23, #25, #29–#36, #46, #52–#54, #61, #63.
2. caiograco, Fm-Match-Lab, `docs/studies/24-familiarity-areas.md` (named in #27). Not read; its table is in #27 and in `fm27-tactical-areas-in-the-match-engine.md`.
3. For comparison: `fm27-tactical-areas-in-the-match-engine.md`, `fm27-player-traits.md`, `fm27-match-packing-and-form-value.md`, `fm27-form-value-weight-by-match.md`, `fm27-attribute-levels-four-tactics.md`, `fm27-goalkeeper-attributes.md`; and the app's `EngineParameters.swift` (`conditionCurve`, `sharpnessCurve`) and `PlanInputs.swift` (`Fixture`).
