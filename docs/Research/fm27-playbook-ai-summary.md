# FM27 Playbook (27.1.0): an AI summary of the community's tests, and what it adds

Date: 30 November 2026. The owner supplied a screenshot of an FM-Arena thread, the ninth source for research documents. The thread is not a study. Its author says it was written "entirely by an AI (Claude, by Anthropic)" from the 27.1.0 tactic-testing aggregator and the community's studies. Its figures are second-hand: each is only as good as the study it names, and some of those studies are not in this research. It adds three things not covered elsewhere here:

- per-position attribute values, credited there to caiograco's study 13b but in fact Purity's (see the correction in section 1);
- a training test by jamiebolden;
- a summary of what the top-scoring test tactics share.

## Answer in short

- **Attribute values by position** [SECONDARY, credited to caiograco's study 13b; in fact Purity's replay study of Brentford's 3-4-2-1, 200,000 matches, now read first-hand in `fm27-attribute-value-by-position.md`]. +1 level in one player, in goals a season:
  - **Striker:** Pace +0.90, Jumping Reach +0.73, Acceleration +0.70, Anticipation +0.37, Stamina +0.34, Finishing +0.27.
  - **Other positions:** the same physical attributes lead, at roughly a third to a half of the striker's size.
  - **Defensive midfielder:** Acceleration +0.23 and Pace +0.11; nothing else listed.
  - **No measurable effect at the position named:** Decisions, Positioning, Tackling, Marking, Passing, Vision, Composure and others, although they cost current ability.
- **A training test** [SECONDARY, jamiebolden's Bradford test, three runs a setup]:
  - With no tactical sessions, a season gave 63.7 points. With 8 a month it gave 68.0, and with 24 a month 69.3, but with more days injured.
  - Leaving training to the assistant manager gave 50.0 points and the most injuries.
  - Full rest days skip the training-injury roll: 13.8% → 4.0% injury risk, with near-identical development.
- **The top test tactics** mostly defend with a back five in a 5-2-3 shape from a deep line while pressing high. They attack direct, fast and narrow. Their points differ within the noise band of about ±2.6 a season. [SECONDARY, the 27.1.0 aggregator]
- **A reply says the match engine reads only a player's in-possession role** (HaylingZar, #3) [OPINION, no source]. If true, the app's demand for familiarity in both phases would be stricter than the engine.
- **For the app:**
  - The per-position values bear on P1: the position emphasis of a rebuilt rating, which the four-tactic test could not give.
  - The training test bears on P8.
  - The in-possession claim needs a primary source before it can change anything.

  See `docs/notes/proposed-changes-from-research.md`.

## How the source was read

The source is the FM-Arena thread "FM27 Playbook (27.1.0): what the tests say wins matches [AI analysis]", in Guides, Researches and Hints, by hemu0522: #1 and #2 on 18 November 2026, #3 by HaylingZar on 19 November. The owner supplied one screenshot (2876 × 7920 pixels; the full-size file was in the owner's Downloads). It was read by OCR with `tools/read_screenshot.swift`, and the tables were checked by eye.

- **Covered:** the whole thread.
- **Hidden by the site's pinned menu bar:** one line, recovered from the image ("Almost every tactic, good or bad, already uses Attacking mentality, More Direct, Much Higher tempo, High Press and Get Stuck In").
- **Not seen:** a folded spoiler with the three picked tactics' team instructions, and the linked studies themselves (caiograco's study 13b, post 523 of the Fm-Match-Lab thread; jamiebolden's fm-scoring test).

Labels:

- **[SECONDARY]**: a figure from another study, as the AI summary reports it. Check the primary source before building on it.
- **[OPINION]**: no data.
- **[CHECK]**: a comparison made for this report.

The thread's own caution: the tactic settings were read off screenshots by an AI and "small reading errors are possible", and values around ±0.05 do not agree across studies.

## 1. Attribute values by position [SECONDARY]

**Corrected 30 November 2026:** these figures are Purity's, first-hand in `fm27-attribute-value-by-position.md` (every figure matches Purity's goals table, and the setup is Purity's); the AI summary's credit to caiograco's study 13b is wrong.

"Goals per season for +1 level in one player (Brentford 3-4-2-1 replay study, 200k matches), with the attributes that cost CA but show no effect":

| Position | Worth buying | Costs CA, worth about nothing |
|---|---|---|
| Striker | Pace +0.90, Jumping Reach +0.73, Acceleration +0.70, Anticipation +0.37, Stamina +0.34, Finishing +0.27 | Composure, Off the Ball, Agility |
| AM / winger | Pace +0.39, Acceleration +0.30, Strength +0.26, Stamina +0.20, Anticipation +0.15, Dribbling +0.14 | Vision, Decisions, First Touch, Technique, Passing, Crossing |
| Wing-back / full-back | Pace +0.40, Acceleration +0.33, Stamina +0.28, Strength / Anticipation / Dribbling +0.15 | Decisions, Positioning, Tackling, Agility (Crossing only +0.05) |
| Centre-back | Jumping Reach +0.35, Acceleration +0.34, Pace +0.23, Stamina / Anticipation +0.14 | Decisions, Positioning, Marking, Heading, Tackling |
| Defensive midfielder | Acceleration +0.23, Pace +0.11 | Decisions, Tackling, Positioning, Vision, Passing |
| Goalkeeper | Agility and Reflexes (about 0.5 points a season per level each) | Handling tiny; Kicking, Communication, Passing show nothing |

The summary adds:

- Work Rate, Anticipation and Strength hurt badly below 6 but gain little above 12.
- Jumping Reach is convex: little below 12, one of the best attributes above it.
- Pressure, Important Matches and Determination are positive and cost no current ability.

**Against the rest of this research [CHECK]:**

- **The order agrees with harvestgreen22's four-tactic test** (`fm27-attribute-levels-four-tactics.md`). Both show the shape of Work Rate and Pressure, and Jumping Reach rising at the top.
- **"Important Matches positive"** agrees in sign with that test (+2.8 from 1 to 20), not in size. Right Mate's Part 4 found no clear effect from ±4 (`fm27-learning-a-tactic-and-form-attributes.md`).
- **The goalkeeper row** is Purity's FM27 test, already the basis of the app's goalkeeper rating (`fm27-goalkeeper-attributes.md`).
- **What is new is the size by position.** A striker's Pace is worth about 2.3 times a winger's or a full-back's (0.90 against about 0.39 to 0.40), and 8 times a defensive midfielder's (0.11). The four-tactic test moved every outfield player at once, so it could not show this. The app takes its position emphasis from the FM26 tables.
- **Units.** The figures are "goals per season", except the goalkeeper's, given in points. They come from one tactic (a 3-4-2-1) at one club.

## 2. Tactical familiarity [SECONDARY]

The table is caiograco's 80,000-match result, already in `fm27-tactical-areas-in-the-match-engine.md`, section 4, and matches it.

## 3. Training [SECONDARY]

jamiebolden's test: one Bradford Premier League season, three runs per setup.

| Setup | Points | Win rate | xGD per 90 | Days injured |
|---|---|---|---|---|
| No tactical sessions | 63.7 | 48.2% | +0.59 | 362 |
| 8 tactical sessions a month | 68.0 | 50.9% | +0.60 | 469 |
| 24 tactical sessions a month | 69.3 | 52.6% | +0.85 | 846 |
| Assistant manager | 50.0 | 36.0% | +0.08 | 1,072 |

The summary's advice:

- Seniors: at least 8 tactical sessions a month, aimed at Chance Creation, Pressing Intensity, then Out-of-Possession Shape. Under-18s: no tactical sessions.
- Individual focus: Quickness for outfielders, Agility and Reflexes for goalkeepers.
- Group sessions on as few days as possible. Full rest days skip the training-injury roll (13.8% → 4.0% injury risk, with near-identical development).
- Full rest the day after a match. Double intensity only at Good or Excellent condition.
- The fitness coach group covers about 46% of the attribute weight that wins matches, so hire there first.

Three runs a setup is a small sample, and a season's points vary by several between runs. The ordering by sessions is plausible; the sizes are not firm. The advice on intensity agrees with `fm27-training-intensity-by-condition.md`.

## 4. What the top test tactics share [SECONDARY]

Each tactic on the 27.1.0 aggregator plays 1,350 matches, so its points per 38 games are accurate to about ±2.6. Two tactics must differ by about 3.8 before the gap is more than luck. The top 23 (66 to 71 points) are effectively one group, and points correlate with xG difference at 0.66.

| Setting | Group | Tactics | Average points | Average goals against |
|---|---|---|---|---|
| Defensive shape | Back five | 22 | 66.6 | 51.9 |
| | Back four | 11 | 65.4 | 57.6 |
| Style preset | Clean Slate | 27 | 67.1 | 52.7 |
| | Gegenpress | 3 | 62.3 | 61.3 |
| Out-of-possession shape | 5-2-3 | 20 | 67.0 | 51.5 |
| | 4-2-2-2 | 5 | 64.6 | 59.2 |
| Striker | Strikerless | 8 | 66.6 | 52.6 |
| | With striker | 27 | 65.8 | 54.3 |

"These are group averages and the tactics differ in more than one setting, so read them as direction, not exact size." The gaps between groups are mostly inside the ±2.6 band. Tactics are the owner's choice in the game, and the app does not judge them.

## 5. The reply on in-possession roles [OPINION]

The summary advised against one top tactic because its wide midfielders must play full-back out of possession, and few real players are familiar in both positions. HaylingZar (#3) answered that this "is irrelevant. The ME only cares about players IP role, so if they are Accomplished WM IP and Awkward FB OOP, the result is the same as if they are Accomplished in both positions." No source is given.

The app rates a player at a slot from his familiarity in both phases. Depth and Scouting count a player as solid only at 15 or over in both. If the engine read only the in-possession position, those rules would be stricter than the game. `fm27-tactical-effectiveness-and-roles.md` found no FM27 evidence on how the engine combines the two phases. Sports Interactive's own example says a player loses effectiveness in an out-of-possession role he lacks familiarity for. This needs a primary source; see the proposals list.

## 6. What this means for the app

- **P1 (rebuild the outfield rating)** gains a source for its open question on position emphasis: values by position. They are Purity's, read in full in `fm27-attribute-value-by-position.md` (corrected 30 November 2026; this document first credited them to caiograco's study 13b).
- **P8 (training advice)** gains jamiebolden's test: tactical sessions help, assistant-run training is far worse, and rest days cut injuries.
- **A new question for the list:** whether out-of-possession familiarity counts in the engine.

## Sources

1. FM-Arena, Guides, Researches and Hints: "FM27 Playbook (27.1.0): what the tests say wins matches [AI analysis]", hemu0522, #1 and #2 on 18 November 2026; HaylingZar #3 on 19 November 2026. Read from a screenshot supplied by the owner on 30 November 2026, by OCR checked by eye; web address not shown.
2. Named in it, not read: caiograco's Fm-Match-Lab studies 13b (post 523), 24 and 03, and post 613; jamiebolden's fm-scoring Bradford test; harvestgreen22's attribute and 50-schedule training tests; Purity's goalkeeper test; ZaZ's Player Attributes notes.
