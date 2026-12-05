# Proposed changes to the app from the forum research

**Gone through with the owner on 30 November 2026.** He took up all ten proposals, kept every position on one rating scale (Q2), left Q1 open, and added a league-points figure on Scouting and Contracts. What was decided is in `docs/superpowers/specs/2026-11-30-fm27-forum-research-changes-design.md`, which wins over this list where they differ; the plan is `docs/superpowers/plans/2026-11-30-fm27-forum-research-changes.md`. All of it is built, as the list under "What was built" says. The list below is as it stood before that session.

**What was built** (30 November 2026, to the plan above; its closing sections list what changed during the build and what is left):

- P1, the outfield rating from the four-tactic test: the new weights, curves and position emphasis are the standard rating (`fm27`); the command line compares them with the old (Tasks 2 to 5).
- P2, Pressure and the weaker foot: both count in the rating (Tasks 1 and 2).
- P3, a young player's reach capped below his potential: his likely ceiling, with its chance, is in his row and his verdict (Tasks 10 to 12).
- P4, Player Removal's points: Consistency and Important Matches are cautions, not points (Task 13).
- P5, ability and potential at every import: kept long enough to say when a young player has stalled at a cap (Tasks 9 and 10).
- P6, Contracts: says a renewal rolls a young player's tier again (Task 14).
- P7, Offers: advises against loan-listing a young player in the game (Task 15).
- P8, Training: states the rule for tactical training (Task 15).
- P9, Tactics: notes the cost of an unlearned tactic (Task 15).
- P10, the fixture's venue: a fixture can be marked home or away, and the game plan reads an away opponent a step stronger (Tasks 16 and 17).
- The league-points figure the owner added: shown on Scouting and Contracts (Tasks 6 to 8).
- Q1, whether out-of-possession familiarity counts in the match engine, is left open: there is no primary source. Q2 is decided: one rating scale for every position.

Started and finished on 30 November 2026, at the owner's request. The owner sent ten FM-Arena threads (screenshots, one with a workbook), each written up as a research document in `docs/Research/`. Every app change they suggest is recorded here, to be gone through together. **The research is complete. Nothing here is built or decided.** Each proposal names its evidence, what it would change on the owner's screens, and what is still open. Every proposal is the owner's to accept, change or turn down.

## For the planning session

- **Read first:** this list, then the research document behind each proposal taken up. The documents give the figures, checked against the images, and what each capture did not show.
- **How the proposals group:**
  - **The rating (P1, P2, and Q2 below).** One change to `Resources/rating_profile_fm27.json` and the code that reads it (`RatingProfile`, `RatingEngine`):
    - new outfield base weights and five-band curves to 20 (source 7);
    - position emphasis from Purity's table (source 10);
    - Pressure and the weaker foot.
    
    It moves every outfield rating and so every advisor and the plan. Comparing the old and new profiles on the owner's squad before deciding is the natural first step; `lineup-cli select --profile both` already compares profiles.
  - **Young players' growth (P3 and P5).**
    - P3 caps `Reach.estimate` below potential.
    - P5 adds ability and potential to the readings kept at each import (`FitnessReading`, `fitness.json`) and says when a young player has stalled at a cap.
    
    They touch Player Removal's young players, the planner's development favour, Scouting's later verdicts and Contracts' worth on reach.
  - **Player Removal's points (P4).** Three values in `removalRules` (`EngineParameters`). Small in code, but it changes who is advised to leave.
  - **Text only (P6 Contracts, P7 Offers, P8 Training, P9 Tactics).** Sentences in the engine's `AdvisorText`, shown by the app.
  - **The fixture's venue (P10).** A new field on `Fixture`, read as not known in older files.
- **Decide before building:** Q1 and Q2 below.
- **Not proposed, with reasons:** the last section.

Labels follow the research documents: FM27 measured, FM27 read from code or save files, carried over, or this tool's estimate.

## Sources so far

| # | Research document | Thread |
|---|---|---|
| 1 | `fm27-progression-tier-ca-cap.md` | "The hidden, variable, probabilistic cap to CA growth" (13 Nov) |
| 2 | `fm27-tactical-areas-in-the-match-engine.md` | caiograco, "What I've learned about tactical effectiveness" (16 Nov) |
| 3 | `fm27-player-traits.md` | "Player traits in FM: do they matter?" (17 Nov) |
| 4 | `fm27-match-packing-and-form-value.md` | Right Mate, Match Engine Study Part 2 (25 Nov) |
| 5 | `fm27-form-value-weight-by-match.md` | Right Mate, Part 3 (27 Nov) |
| 6 | `fm27-learning-a-tactic-and-form-attributes.md` | Right Mate, Part 4 (30 Nov) |
| 7 | `fm27-attribute-levels-four-tactics.md` | harvestgreen22, attribute test on four tactics, with its workbook (29 Nov) |
| 8 | `fm27-match-engine-internals.md` | caiograco, "Inside the FM27 match engine: how it actually works" (14–30 Nov, four pages) |
| 9 | `fm27-playbook-ai-summary.md` | hemu0522, "FM27 Playbook (27.1.0)", an AI-written summary of others' tests (18–19 Nov); its figures are second-hand |
| 10 | `fm27-attribute-value-by-position.md` | Purity, "Attribute importance by position in FM27: a test on my own tactic" (13–14 Nov), the outfield campaign |

## Proposals

Ordered by how much they would change the advice, largest first.

### P1. Rebuild the outfield rating from the four-tactic attribute test

- **Source:** 7. FM27 measured: about 1.05 million matches, four tactics, levels 1 to 20, a 27.1 build.
- **Now:** the "FM27 engine tests" profile's outfield weights and three-band curves (1–6, 6–12, 12–18) come from harvestgreen22's preview-build data.
- **Change:**
  - New base weights from each attribute's mean change from 1 to 20. Work Rate goes from 0.062 to about 0.038, and Heading from 0.019 to about 0.005. Composure, Decisions and Vision get about 0.015 each.
  - Five-band curves (1–4, 4–8, 8–12, 12–16, 16–20) from the four tests' means, so the slope above 16 is measured and a player with Pace 20 rates above one with 18.
  - Natural Fitness was not tested. Either keep its present weight, labelled as carried from the preview data, or drop it.
- **Would change:** every outfield rating, so the elevens, depth, Player Removal, Scouting, Contracts' worth and the plan. The top of the order (Pace, Acceleration, Stamina, Jumping Reach, Anticipation) holds, so most first choices should stay. A comparison of the two profiles on the owner's squad would show who moves before deciding. `--profile both` already does this for the carried-over profile.
- **Open:**
  - The tests move every outfield player at once; the rating uses them per player, as today.
  - Pace × Acceleration work together (1.4 to 1.8 times the sum), which an additive rating cannot show. That could be a later proposal.
  - Bohemka asked for the effects by position, unanswered. Positions still take their emphasis from the FM26 tables.
- **More evidence (source 8, read from code):** the shape fits the mechanism.
  - Pace, Acceleration and Stamina act through the real value, linearly (top speed 8.05 + 0.11 × Pace m/s), so their curves should keep rising to 20.
  - Work Rate's floor comes from its die's steep scale.
  - Most mental and technical attributes barely move results because most checks only ask whether the die is zero.
  - Strength and Balance count the same in duels.
- **Position emphasis from FM27 data (source 10, Purity, first-hand; source 9 quoted the same figures and wrongly credited them to caiograco's study 13b):** all 50 attributes, one player at a time, at striker, attacking midfielder (central), wing-back, centre-back and defensive midfielder, in a 3-4-2-1, 200,000 matches.
  - A striker's Pace is worth +0.90 goals a season a level, against +0.39 to +0.40 for an attacking midfielder or wing-back and +0.11 for a defensive midfielder.
  - Centre-backs are led by Jumping Reach (+0.35) and Acceleration (+0.34), defensive midfielders by Acceleration alone (+0.23).
  - 13 of 50 attributes differ by position.
  - **What a rebuild would look like:**
    - Weights at those five positions from each position's goals column: confirmed effects, or every positive value with a floor, normalised to 1 as the goalkeeper's are. This replaces today's multiplier from the FM26 tables (0.5 to 1.5 around the FM27 base weight).
    - The curves' shape from harvestgreen22's whole-team levels (source 7), since Purity's slopes are around real levels, mostly 8 to 18.
    - The FM26 tables kept, labelled carried over, only for positions Purity's tactic lacks: full-backs in a back four, central and wide midfielders, wide attacking midfielders.
  - **Open:**
    - One club and one tactic. The striker's estimates are the noisiest (one player).
    - The app normalises every position's weights to 1, so ratings at different slots are on the same scale though a striker's attribute points are worth two to three times a defensive midfielder's. Comparisons across slots (a player's best slot, Contracts' worth, a candidate's headline slot) assume alike scales. Changing that would change what a rating means; left as a question, not a proposal.

### P2. Count Pressure and the weaker foot in the rating

- **Source:** 7. FM27 measured.
- **Now:** the rating leaves out Pressure (hidden) and has no weaker-foot term.
- **Evidence:**
  - Pressure from 1 to 20 is worth about 20 win-rate points (as much as Anticipation), nearly all of it below 8. FMRTE pastes it (`PersonalityAttributes.Pressure`).
  - The weaker foot (tested on the left foot) is worth about 5, rising steadily. FMRTE pastes both feet.
- **Change:**
  - Pressure as a weight with a curve that flattens above 12. In effect, a penalty for a player with low Pressure.
  - The weaker foot as a small weight.
  - Both would need a missing-value rule: a paste without the column is an error naming it, as for any attribute.
- **Would change:** players with Pressure under 8 would rate lower, and one-footed players a little lower.
- **Open:** whether the owner's grids all carry Pressure. It is in the captured layouts.
- **More evidence (source 8, read from code):**
  - Pressure feeds a "nerves" term into every player's match-day modifier (a third to half a point on almost every mental and technical value from 1 to 20), has its own die, and appears again in the crowd term.
  - A strike on the weaker foot has its skill roll halved.
- **More evidence (source 10):** Pressure +0.06* goals a season a level for the team and +0.13* for the striker (the only position confirmed). No weaker-foot attribute was in that test.

### P3. Cap a young player's reach below his potential

- **Source:** 1.
  - The caps at 70/75/85/95/100% of potential: FM27 read from save files.
  - The tier table and the score: carried over from FM24 and a video, version not stated.
- **Now:** `Reach.estimate` lets a young player's ability grow up to his potential ability.
- **Evidence:** most players stop at 85% or 95% of potential. At a typical score the expected cap is about 88% of potential.
- **Change:** cap the reach at an estimate of his ceiling. Either:
  - **(a)** the expected cap for his score, worked out from Professionalism, Ambition and Determination, with facilities typed once in Settings and morale held neutral; or
  - **(b)** a range from the most likely cap to his potential.

  Labelled this tool's estimate.
- **Would change:** every young player's reach, so Player Removal's young players (could pass the first choice, cover at best), the planner's development favour, Scouting's later verdicts and Contracts' worth on reach. A player of potential 91 would reach about 77 to 86, not 91.
- **Open:**
  - The score's terms are not confirmed in FM27.
  - Morale, club value and relationships are not pasted.

### P4. Drop or shrink Player Removal's points for Consistency and Important Matches

- **Sources:**
  - 6: ±4 for the whole matchday squad made no clear difference over 8,000 matches per version.
  - 7: worth +7.4 and +2.8 points from 1 to 20.
  - 4 and 5: the mechanism, through the match-day form value.
  - 10: Consistency 0 for the team; Important Matches +0.04* real points a season a level in one player, so four levels below 8 cost about 0.16 points a season.
- **Now:** 25 points for Consistency under 8, 15 for Consistency 8, 20 for Important Matches under 8, and 20 and 15 in the loan review. Carried over from FM26, with no stated test.
- **Change:**
  - **(a)** No points; keep them as cautions, as Scouting shows them. This is the closest to the evidence.
  - **(b)** Shrink them to about 5, labelled this tool's estimate.
  - **(c)** Keep them.
- **Would change:** who is advised to leave. Players with low Consistency or Important Matches lose up to 45 points of pressure to go.
- **Open:** if kept as cautions, their wording could say when each matters: Important Matches in big league matches against strong sides, Consistency in cups and against weak sides (source 5).

### P5. Record each player's ability and potential at every import, and say when a young player has stalled at a cap

- **Source:** 1.
- **Now:** the readings kept at each import (`fitness.json`) hold jadedness, condition and sharpness, not ability.
- **Change:** add current and potential ability to each reading. On Player Removal's Young players part, say when a player of 24 or under has not grown for some months and sits at about 0.70, 0.75, 0.85 or 0.95 of his potential: "his growth seems to have stopped at 85% of his potential". That evidence is stronger than any estimate, and it would correct P3's estimate for that player.
- **Would change:** a new line on young players, and the inputs to P3 once enough imports are kept.
- **Open:** how many months without growth count as a stall; caiograco's FM27 save analysis used 10.

### P6. On Contracts, say that a renewal rolls a young player's tier again

- **Source:** 1. Carried over from FM24; the opening post agrees.
- **Change:** for a player of 24 or under in the last year, a line saying a new contract rolls his growth tier again on the day it starts. For one whose growth has stalled (P5) it is a chance of a higher ceiling; for one growing well, a risk. The best time is when his morale is high, and as captain or vice-captain if his Leadership is 9 or more.
- **Would change:** a line of text on Contracts. No list or order changes.

### P7. On Offers, advise against loan-listing a young player in the game

- **Source:** 1. Carried over from FM24.
- **Change:** for a development loan, a note: "Offer him to clubs directly rather than loan-listing him in the game: being listed can only lower his growth tier." Offers already says not to transfer-list a player for sale.
- **Would change:** one line in a development loan's terms.

### P8. State the rule for tactical training on the Training screen

- **Source:** 2. FM27 read from code and simulated.
- **Change:** a short passage on the Training screen: keep Chance Creation and Pressing Intensity at 51 or more for every regular starter, then Out-of-Possession Shape; the other five matter little. The app cannot read the values, so this is advice only.
- **Would change:** text on one screen.
- **More evidence (source 8, the author's study 24):** lowering Chance Creation or Pressing Intensity to 20 cost about 0.07 to 0.08 points a game under two tactics; raising them to 80 added at most +0.02.
- **More evidence (source 9, second-hand from jamiebolden's test, three runs a setup):**
  - 8 tactical sessions a month gave 68.0 points against 63.7 with none, and 24 gave 69.3 with more injuries.
  - Training left to the assistant manager gave 50.0.
  - Full rest days skip the training-injury roll (13.8% → 4.0%).
  
  The passage could add: at least 8 tactical sessions a month for seniors, none for under-18s, run training yourself, and rest the day after a match. The order is firmer than the sizes.

### P9. Note the cost of an unlearned tactic on the Tactics screen

- **Source:** 6. FM27 measured, one club.
- **Change:** one sentence: a tactic the squad has not learned wins about 10 fewer matches in 100 at first, and learning it wins back about 8.
- **Would change:** text on one screen. Optional.

### P10. Record home or away on each fixture

- **Source:** 8. FM27 read from code: the crowd formula, from the 27.0.1 engine, checked in one real match.
- **Now:** a fixture has a competition, an opponent and the opponent's strength, but no venue. The suggested importance and the game-plan advice cannot tell a home match from an away one.
- **Evidence:** home advantage is mostly the crowd. Each side's share of the attendance, scaled by the stadium, moves every player's match-day values. At a full 60,000 ground the home players ended about 1.5 points above the away players on every mental and technical attribute and 0.7 on every physical one, about 0.2 xG difference a game. A full big ground gives about twice the effect of a full small one. The AI also sets up from an expected margin that includes a home bonus.
- **Change:** a Home/Away choice on each fixture (absent in older files, read as not known). Use it where the app weighs a fixture: for example, treat an away match at a big ground as a step harder in the suggested importance or the game-plan advice. The size would be this tool's estimate, since the thread gives no points a season.
- **Would change:** the fixture editor (one control), and the suggested importance and game plan for away matches.
- **Open:**
  - Attendance and stadium size are not pasted, so "big ground" would be the owner's choice or ignored.
  - Right Mate's Part 3 found home or away moves the form weight by only about 1 in 20 (source 5).

## Questions to settle before deciding

- **Q2. Should a rating show that a position's attributes are worth more?** (source 10, from P1.) Purity's table shows a striker's attribute points worth two to three times a defensive midfielder's. The app normalises every position's weights to 1, so ratings at different slots share one scale. A player's best slot, Contracts' worth and a candidate's headline slot all compare across slots on that assumption. Keeping the normalisation (P1 as written) changes the order of attributes within a position, not the scale. Dropping it would change what a rating means everywhere. The owner's call.
- **Q1. Does out-of-possession familiarity count in the match engine?** (source 9, #3: "The ME only cares about players IP role", no source given; source 8 records the question asked and not answered.)
  - The app rates a player at a slot from both phases. Depth, Training and Scouting count him as solid only at 15 or over in both.
  - If only the in-possession position counted, those rules would be stricter than the game and would hide usable cover, such as a winger who must play full-back out of possession.
  - Sports Interactive's FM27 example says the opposite. Needs a primary source (a code reading or a test) before any change.

## What the captures did not show

Each research document says what it could not read. The gaps a recapture could fill:

- Source 1: the rest of post #11 (caiograco's FM27 save tables) and any later posts.
- Source 3: a few lines of post #3, under the menu bar (opinion only).
- Source 8: posts #14 to #20, #38 to #40 and #54 to #60 (each page's capture restarted from the top).
- Source 10: everything after post #9, including page 2.
- Sources 2 and 9: the training schedules and a spoiler with tactic instructions, which did not load or were folded.
- Not supplied: Right Mate's Part 1, and the primary posts that source 9 cites (jamiebolden's training test, harvestgreen22's 50-schedule test).

## Considered and not proposed

- **A selection factor for Consistency and Important Matches by match** (sources 4 and 5). The weight that decides which attribute counts is known, but neither attribute's effect is large enough to measure (sources 6 and 7). Not unless a later test sizes it.
- **A penalty for players new to the tactic** (source 2). Up to 30 points lower in every tactical area, but about 0.015 points a match for one player on this report's assumption. The planner's stability favour already leans the right way.
- **Player traits** (source 3). They change style, not points, and are not pasted.
- **Tactic complexity, settings changes before a match, and the AI's approach by reputation** (sources 2 and 5). Not visible to the app.
- **Changing the condition and sharpness curves** (source 8). The thread's sizes (70% condition about −3 points on the key attributes) are of the same order as the app's curves, which the same tester's results anchored. Pace and Acceleration act mostly through the real value, so curves built from effective-value cuts would overstate the loss.
- **Counting skill attributes as a player's choice of risk** (source 8, #62). One account says high Passing and Dribbling make a player attempt more from further out, which hurts with poor physicals. The author's code reading says skill is not in the option score. No formula or test supports the first.
- **Using current ability or average match ratings** (source 8). Current ability does nothing in play, and the thread shows ratings misleading. The app uses neither for worth, beyond the known proxies (the goalkeeper's weak line in Scouting, a young player's reach against a rival's ability).
- **Judging tactics** (source 9). The top test tactics share a back five, a deep line with a high press and a direct, narrow attack, but their points differ inside the noise band, and the app does not judge tactics.
- **The pack-to-pack luck of a match** (source 4). A yardstick for later research: a difference of a few points from 200 matches on one pack means nothing.

## From the lab: FM27 Match Lab's findings (1 December 2026)

The owner ran Studies 31 to 33 in FM27 Match Lab (`~/Github/Fm-Match-Lab`) and wrote each up for this app in `docs/app-findings/` there, one file per finding, naming the app's parameters. Read on 1 December 2026, with each file's "Now (app)" column checked against `EngineParameters.fm27` and found right. **Nothing here is built or decided.** The design for the first study is `docs/superpowers/specs/2026-11-30-fm27-condition-sharpness-lab-study-design.md`; its section 7 says how results change the app and which calls are the owner's.

| # | Finding (in the lab's `docs/app-findings/`) | Study |
|---|---|---|
| L1 | `2026-12-01-condition-sharpness.md`, final | 31: seven runs, six on levelled squads and one of 15,000 replays on the owner's own squad |
| L2 | `2026-12-01-jadedness.md`, final for the cost in a match | 32: one run, the whole squad set to each level |
| L3 | `2026-12-01-position-familiarity.md`, final for a player's rating in his own slot | 33: one run of 10,000 replays; Study 17b agrees |

**The unit.** Each finding gives a cost as E: how many points lower on every attribute a starter would have to be to cost the same. The app's factor is `1 − E × ΔR / R̄`, where ΔR is how much a slot rating rises when every attribute is one point higher and R̄ is the starting eleven's average slot rating. The findings' "Suggested" columns assume a rating on 0 to 100 with a straight line per attribute (ΔR 5.26, R̄ 50 or 60). **The app's standard rating is not on that scale** (a first-team starter on the captured squad rates about 106 under the four-tactic profile, whose curves are in bands), so those columns cannot be copied: the engine has to work ΔR / R̄ out from its own `RatingProfile`. That figure is not yet known, and it sizes all three proposals.

### P11. Condition and sharpness: the curves from the lab's measured costs

- **Source:** L1. FM27 measured (FM27 Match Lab, Study 31).
- **Now:** `conditionCurve` is ×0.94 at 90%, ×0.82 at 80%, ×0.58 at 60% and ×0.30 at 0; `sharpnessCurve` is ×0.92 at 75%, ×0.78 at 50% and ×0.70 at 35% and below. Both are labelled derived, anchored on two whole-squad lab figures each.
- **Evidence:** E is the same in all seven runs (ability 8, 12 and 16, three tactics, the owner's squad). Condition: 1.1 at 90%, 1.7 at 85%, 2.1 at 80%, 3.2 at 70%, 4.3 at 60%. Sharpness: 0.2 at 90%, 1.0 at 75%, 1.7 at 60%, 2.1 at 50%, 2.7 at 35%. Standard errors are 0.05 to 0.17. No position has its own curve. Below 60% condition and 35% sharpness was not tested.
- **Change:** new points on both curves (85% and 70% condition; 90% and 60% sharpness), each value from E through the app's own ΔR / R̄, labelled FM27 measured. The untested ends stay derived. A goalkeeper uses the same curves.
- **Would change:** every pick's condition and sharpness lines, who the planner rotates, Rest and the sharpness fixture. On the lab's scale the present curve is too lenient at 90% condition and a little harsh at 35% to 50% sharpness for a squad like the owner's.
- **Also in L1:**
  - `conditionFloor` (0.85, carried over): 85% costs 1.7 attribute points, so a fully fit backup more than about 1.7 points worse on the slot's attributes is the worse choice for that one match. The floor is a rule in `RiskRules`, not a factor.
  - `assumedMinutes` (90, derived): starters at 100% play 93.8 minutes with stoppage time, and 82.7 at 60% condition.
  - The owner's tactic pays about 0.02 to 0.03 points a game more for sharpness of 60% to 90% than the two presets.

### P12. Jadedness: far smaller factors above 400

- **Source:** L2. FM27 measured (FM27 Match Lab, Study 32).
- **Now:** `jadednessSteps` is ×1.00 up to 400 and ×0.70 up to 700; `jadednessAbove` is ×0.40. A player above 400 is left out of everything but high-importance matches.
- **Evidence:** no cost at −500, 0, 200 or 400. Then E per player is 0.2 at 500, 0.7 at 600, 0.9 at 700, 1.3 at 850 and 1.8 at 1,000. A starter at 700 costs about what 90% condition costs. The lab puts the present ×0.70 at about 2.9 attribute points and ×0.40 at about 5.7 on its scale, three to six times the measured cost.
- **Change:** steps at 500, 600, 700, 850 and 1,000 (or a curve through them), each from E through the app's ΔR / R̄; ×1.00 up to 400 becomes FM27 measured.
- **Would change:** the jadedness line on picks, and how readily the planner plays a jaded player.
- **Open:**
  - The cost was measured with the whole squad at each level and divided by 11. That the costs add up over players was checked for condition and sharpness, not for jadedness.
  - The rule that leaves a player above 400 out of lesser matches, and Rest's advice, rest on recovery and injury, which a single match cannot measure. The finding says only that the cost in the match is small until about 600.

### P13. Position familiarity: far milder steps below 15

- **Source:** L3. FM27 measured (FM27 Match Lab, Study 33; Study 17b agrees).
- **Now:** `familiaritySteps` is ×1.00 from 18, ×0.95 from 15, ×0.90 from 13, ×0.80 from 10, ×0.60 from 8, ×0.35 from 5 and ×0.10 below (carried over). `outOfPositionBelow` is 10.
- **Evidence:** a straight line, 0.07 attribute points for each rating point below 20: E is 0.35 at 15, 0.5 at 13, 0.7 at 10, 0.8 at 8 and 1.0 at 5. One starter at 10 in every game costs about 1 expected point a season. A better player loses no more than a weaker one. No position differs.
- **Change:** the steps follow the line (the finding says to use the line, not the single levels: 13 measured worse than 10, which is noise). Below 5 was not tested and would be labelled derived.
- **Would change:** every rating at a slot the player is not natural in, so the elevens, Depth, Training's retraining, Scouting's verdicts and the picker. Players the app now treats as unusable out of position would rate close to their natural rating.
- **Open:**
  - **The measured cost is a floor, not the whole cost.** Only the slot's own rating was lowered. A real player out of position usually has low ratings for the positions around his slot too, and Study 17b found capping every position rating costs three times as much as capping only the slot's. How much of that falls on one player is not measured.
  - Not for goalkeepers: a goalkeeper at 10 concedes about 0.7 more goals a game (Studies 17b and 21).
  - This bears on Q1 above (does out-of-possession familiarity count): the run lowered the rating in and out of possession together.

### What the owner decided (1 December 2026)

- **P11 and P12 are to be built**, before the clean-up.
- **P13 is held.** Familiarity stays as it is until the lab has measured a player's ratings for the positions around his slot. That study is designed in `docs/superpowers/specs/2026-12-01-fm27-position-familiarity-neighbours-lab-study-design.md`. Q6 is settled by this. (Later the same day the lab ran its Parts A and C as Study 35: see "The lab's later findings" below.)
- **P11 and P12 are built (1 December 2026)** by `docs/superpowers/plans/2026-12-01-fm27-lab-fitness-costs.md`, to the design in `docs/superpowers/specs/2026-12-01-fm27-lab-fitness-costs-design.md`: the factors for condition, sharpness and jadedness are the lab's costs in attribute points, turned into a share of rating by a point scale the engine measures on the squad and tactic at hand (Q4 is settled by the design's approach B, and the condition and sharpness part of Q5 by keeping the form a multiplier; familiarity's part of Q5 waits with P13, held for a further lab study). The rule that rests a player above jadedness 400 is unchanged, which answers Q7: only the factor changed. The result is in `docs/notes/history.md`.
- **Q3 is answered.** On the captured squad, under the standard profile, one point lower on every attribute takes an outfield starter's rating to ×0.898 (×0.88 to ×0.91 by player), two to ×0.791, three to ×0.679, four to ×0.569 and five to ×0.462: about 10.5% a point. That is close to the lab's "R̄ = 50" column. Worked out with a throwaway calculation, not kept; the inputs and the eleven are in `docs/superpowers/specs/2026-12-01-fm27-lab-fitness-costs-design.md`, section 7.2, which the owner chose to build by its approach B (the engine converts).

### The lab's later findings (read at 15:10 on 1 December 2026; both provisional, nothing here is built or decided)

The lab ran the study P13 was held for and found how jadedness acts in a match. Each file's "Now (app)" column was checked against `EngineParameters.fm27` and found right.

| # | Finding (in the lab's `docs/app-findings/`) | Study | Status when read |
|---|---|---|---|
| L4 | `2026-12-01-position-familiarity-all-ratings.md`, which supersedes L3 | 35, Parts A and C: 14,972 replays of 16 saved matches, each outfield starter's rating for his slot, for the positions next to it and for every other position drawn separately | Provisional: Part D, the swap check, was running (about 1,600 of 11,900 matches done, about an hour left). Its first run moved nobody on the pitch and was discarded |
| L2, updated | `2026-12-01-jadedness.md`: a "Mechanism" section added | 32, with readings taken while Study 34 was built | Provisional until Study 34 (one player at a time), which was built and not started |

L1 (condition and sharpness) is unchanged and final.

**P13 as Study 35 leaves it.** The study answers the caveat P13 was held on:

- **The slot's own rating.** E = 0.06 × (20 − the rating, taken as 5 when lower): 0.3 attribute points at 15, 0.6 at 10, 0.9 at 5 and below (5 and 1 measured the same). At the app's exchange rate that is ×0.97, ×0.94 and ×0.91, where `familiaritySteps` now gives ×0.95, ×0.80, ×0.35 and ×0.10. Study 33's figures agree within one standard error at every level.
- **The ratings around the slot** cost about 0.3 attribute points a group (next to the slot; every other position), no more at 1 than at 10, and add to the slot's cost. Everything at 1 measured 1.3 points (×0.86). Study 17b's larger figure is ten of these small costs added up. The finding says the app may leave these terms out: between two real candidates they differ by at most 0.55 points and usually far less, a typical natural with his saved ratings costs 0.20 (SE 0.20) against natural everywhere, and a specialist should rate at most about ×0.03 below a versatile player. No single term reached |t| 3 (2.8 pooled), so the design's Part B was not run.
- **Both phases count, which answers Q1.** For starters whose two positions differ, the out-of-possession rating at 1 alone cost −0.029 expected points a game (t −3.5) and the in-possession rating −0.022 (t −2.7); the two cannot be told apart. The forum's account that only the in-possession position counts does not hold.
- **Other parameters the finding names:** `depthSolidFamiliarity` 15 to 10 (likely); `depthCoverFamiliarity` 10 to 5 or no floor (likely); `otherPhaseWeightIP` 0.7 to 0.5 (weak: the measured in-possession share is 0.43, standard error about 0.12); `defensivePhaseWeightIP` stays 0.5; `outOfPositionBelow` stays 10 as a warning.
- **Not covered:** goalkeepers (a striker's ratings in goal conceded 0.48 more goals a game, SE 0.17); slot ratings of 2 to 4; ratings of 11 to 19 around the slot; how quickly a position is learned. Split starters at 1 in both phases measured 1.64 points against the rule's 0.9 (t −2.2, not solid).

**P14. Jadedness as lost sharpness (new, from L2's update).**

- **Evidence:** the engine lowers a jaded player's match sharpness at kick-off by about 1 percentage point for every 20 jadedness above about 390 (read from 33 starters' records: 5 to 7 points at 500, 11 at 600, 15 to 16 at 700, 22 to 23 at 850, 30 to 31 at 1,000), whatever the saved sharpness, and leaves condition alone. The sharpness FMRTE gives the app is the stored value, before this drop.
- **Now:** `jadednessCost` is Study 32's whole-squad cost divided by eleven: 0.2 attribute points at 500, 0.7 at 600, 0.9 at 700, 1.3 at 850 and 1.8 at 1,000, a factor of its own beside sharpness.
- **Change:** drop the separate factor and read the sharpness cost at sharpness − (jadedness − 390) ÷ 20 points. The finding says not to do both.
- **Would change:** a fully sharp starter would cost 0.1, 0.25, 0.5, 0.9 and 1.25 points at those levels, 0.1 to 0.55 less than now (up to about ×0.06), and the gap narrows for a player who is already unsharp (at 700 and 75% sharpness, about 1.7 points against 1.9 now). It touches only players above 400, whom the planner already keeps out of lesser matches.
- **Open:** whether the other third of Study 32's cost is real for one player or comes from jaded substitutes and fewer substitutions. Study 34 is to say.
- **Built (1 December 2026)** by `docs/superpowers/plans/2026-12-01-fm27-jadedness-as-lost-sharpness.md`, to the design in `docs/superpowers/specs/2026-12-01-fm27-jadedness-as-lost-sharpness-design.md`, on the lab's final rule and not this entry's first reading of it: the line is 383, not 390, and there is a floor of 50% to which a jaded player stored below it is lifted. `jadednessCost` is gone and `kickOffSharpness` holds the rule. The owner chose that a pick shows it in one line ("Sharpness 75%, 59% at kick-off with jadedness 700 (×0.82)") and that the Jadedness card keeps its figure with no factor. The rule that rests a player above 400 is unchanged. One limit is recorded and not corrected for: a sharp starter at 600 to 700 is charged 0.4 to 0.5 attribute points less than the lab measured for him. The result is in `docs/notes/history.md`.

**Questions these raise:**

- **Q8. The goalkeeper's familiarity.** `familiaritySteps` is one table for every position. If the outfield steps become mild, the goalkeeper needs his own harsh table, a parameter of a new shape.
- **Q9. Whether the phase weights move on this evidence.** `otherPhaseWeightIP` blends the whole rating of the two phases, attributes and roles included, and the lab measured only the position rating's share with attributes levelled. The rule's even split could be applied to the familiarity cost alone and the blend left as it is.
- **Q10. What mild steps do to Training and Depth.** Retraining a player from 10 to natural would gain about ×0.06 where it now gains ×0.20, and nearly anyone would count as cover. Whether retraining advice is still worth a screen's space is the owner's call.
- **Q11. Whether to wait for Part D and Study 34** before designing either change. This tool's view: yes for both. Part D is the check that the rule predicts a real swap, and Study 34 decides between the two forms of the jadedness cost.

**What the lab had running and waiting when read, and what this tool would add (the owner's to decide; the lab keeps no queue file, its index is `docs/studies/README.md`):**

- **Running:** Study 35 Part D, four swaps on 19 saved matches of 125 seeds, every player levelled to 12. A swap exchanges the two players' position ratings and feet, because exchanging lineup places did not move anyone on the pitch.
- **Built, not started:** Study 34, 18,000 replays on the two clubs' own squads (not levelled): each starter's condition, sharpness, slot rating, a cap on his other position ratings and his jadedness (0 half the time, else 400 to 1,000), substitutes at 0. A jaded starter keeps his saved sharpness.
- **Add 1, before Study 34 starts: a jaded player who is also unsharp.** The kick-off drop was read only at saved sharpness of 94% to 100%, and Study 34 as built keeps every jaded starter there. P14's formula takes the drop as the same number of points at any sharpness. Reading the drop from the records of starters saved at 35% to 90% needs no replays; drawing sharpness for jaded starters too would measure the cost.
- **Add 2: condition at full time.** `matchConditionCost` (0.25, carried over), `staminaCostPerPoint` (this design's guess) and `positionConditionLoad` (no FM27 evidence) decide what condition the planner expects each player to have at his next fixture, and the measured condition cost is then read at that figure. L1 says this needs the host to report each player's condition at full time. If it can, Study 31's design already varies starting condition, attributes and position, and the jadedness and sharpness on the same record would show whether the match itself moves them.
- **Add 3, after Part D: the swap with the players' own attributes.** Part D levels attributes, so it checks the rule for ratings and not "play this man there". With mild familiarity factors, the only thing keeping a centre back out of the striker's slot is the app's attribute rating. On unlevelled squads, exchange two starters' attributes with their ratings and feet, and compare the cost with what the app's ratings predict for both men.
- **Add 4, only if Part D's centre back and midfielder swap costs more than the rule predicts:** more replays on starters whose two positions differ, at 1 and 5 in both phases (1.64 points measured against the rule's 0.9, t −2.2).
- **The designs for these, written 1 December 2026 and not yet run** (in `docs/superpowers/specs/`): Add 1 is `2026-12-01-fm27-jadedness-and-sharpness-together-lab-study-design.md`; Add 2 is `2026-12-01-fm27-condition-at-full-time-lab-study-design.md`; Adds 3 and 4 are `2026-12-01-fm27-real-swap-lab-study-design.md` (Add 4 is its Part B). Working Add 2 through the app's recovery curve showed its worth is smaller than first put: a ten-point error in condition at the whistle is two to four points at a kick-off two or three days later, so it changes the app only if the real figures are off by about seven points or more.
- **Not worth a run for the app:** the goalkeeper's curve (any harsh figure keeps an outfield player out of goal, and there is a measured point at 10), slot ratings of 2 to 4, ratings of 11 to 19 around the slot, and Part B: all under the 0.3 attribute points the app can use.
- **Out of the lab's reach:** recovery, sharpness and jadedness between matches, and how quickly a position is learned.

**Read again at 19:55 on 1 December 2026. Both findings are now final; nothing is built or decided.**

- **Jadedness (L2, final; Study 34, the first design above).** The kick-off sharpness is the saved sharpness less (jadedness − 383) ÷ 20 points, never below 50%, and a jaded player saved below 50% is lifted to 50% (453 readings; points, not a share; condition, Stamina, Natural Fitness, age and starting or not each move it by under half a point). The finding says to build effective sharpness alone and drop `jadednessCost`: the present two factors overstate a jaded, unsharp starter by 0.73 attribute points (t +5.0), and at 1,000 one starter costs 1.01 (SE 0.14) where the app has 1.8. Costs add up over players up to 850. `sharpnessCostUntested` is never reached by a jaded player.
  - **One thing to settle in the design (this tool's reading of the file's figures).** One sharp starter measured 0.79 attribute points at 600 and 0.90 at 700 (SE 0.14), which is what the app charges now (0.7 and 0.9). Effective sharpness read on the app's present `sharpnessCost` gives 0.25 and 0.5 there, because the app has 0.2 at 90% sharpness (Study 31) where Study 34 measured 0.37 (SE 0.14). The lab's "nothing solid left over" is against its own run's curve. Pooling the two runs at 90% (about 0.3) would close most of the gap; otherwise the change under-charges a sharp player at 600 to 700 by 0.4 to 0.55.
- **Familiarity (L4, final; Study 35 Part D).** The four swaps cost a fifth to a half of what Part A's rule predicts (the order right, at 0.56 times its size, SE 0.25), so the rule is an upper bound: ×0.91 at 5 and below is the most a step should cost, and half of that (×0.95) is within what Part D supports, not solid. Study 34, on squads not levelled, agrees (10 and 5 in the slot about 0.85 attribute points; capping the other ratings at most −0.006 expected points). The centre back and midfielder swap cost less than the rule predicted, so the real-swap design's Part B (split slots) is not called for.
- **Condition at full time (Study 36, the second design).** Part 0 is done: the host reads condition during the match, and the check against the game passed (the condition the game stores after a match is the engine's at full time plus 6 points, and no more than at kick-off). The engine changes neither sharpness nor jadedness in a player's record during a match, so those cannot be measured this way. Part A (9,000 replays) was built and not started.
- **Two real players exchanging slots (Study 37, the third design).** Running, the 41,800-replay version, about a quarter done; it should finish at about 23:15.

**Read again at 01:35 on 2 December 2026. Nothing here is built or decided.**

- **Two real players exchanging slots (Study 37, final; the lab's `docs/app-findings/2026-12-02-real-swap.md`).** 42,403 replays, six swaps on the two saves' 19 matches.
  - A far swap costs about a third of what the lab's figures predict: centre back and striker 1.26 attribute points for the two together (SE 0.35) against 2.57, full back and central midfielder 0.65 against 3.21. The near swaps cost 0.2 to 1.0.
  - The position ratings carry nearly all of it (1.22 and 0.69); the attributes moved with the players cost about nothing (0.19 and −0.46, SE 0.34). The parts add up.
  - The assistant takes a player off early when his slot's ratings are far from it (78 minutes against 95), so a manager who leaves him on pays about ×1.15.
  - **For P13,** the lab now suggests half of Study 35's rule: 0.03 attribute points for each rating point below 20, at most 0.45 (×0.95), "likely", the scale being anywhere from 0.2 to 0.6 of the rule. It suggests no floor for cover (`depthCoverFamiliarity`) and 10 for `depthSolidFamiliarity`. All of P13's evidence is now in.
  - **Owed by the app, with no lab time:** the check the design's section 6 describes. The lab wrote `runs/study37-real-swap/swaps.json`; the app has not yet rated those players in their own slots and each other's. Until it has, it is not known whether the app's rating agrees that the attributes cost about nothing.
- **Condition at full time (Study 36).** Running: 4,600 of 9,000 replays at 01:37, at about 10,000 an hour.

**What the lab has not looked at, in the order this tool would have it run (designs written 2 December 2026, in `docs/superpowers/specs/`, none run):**

1. **Which squad member belongs in which slot** (`2026-12-02-fm27-squad-member-in-any-slot-lab-study-design.md`). The app's rating has never been set against results for real players, beyond Study 37's two pairs. 30% of every outfield rating is a role score chosen to match the game's role stars (`roleShare`, derived), and seven positions take their emphasis from FM26. One random run of 40,000 replays gives the cost of every pair of positions, pins the size of the familiarity rule, and leaves a file the app can score any rating against.
2. **Injuries in a match** (`2026-12-02-fm27-injuries-in-a-match-lab-study-design.md`). `conditionFloor` (0.85) and the rule that rests a player above jadedness 400 keep a player out whatever his rating, on injury risk nobody has measured in FM27. Its Part 0 finds whether the lab's host can see an injury at all; if it cannot, the study stops there.
3. **What each attribute is worth in each slot of the saved tactic** (`2026-12-02-fm27-attribute-values-in-the-saved-tactic-lab-study-design.md`). Study 13b on the owner's squads and tactic, with the feet: the measured emphasis for his full backs and wide attacking midfielders, and league points a level for `resultsWorthRules`.

**Not proposed:** a study of roles alone (the lab's study tool has no condition that writes a slot's role, and the first design tests the role score on the roles the saved tactics use); sharpness and jadedness gained between matches, which stay out of the lab's reach. **Not checked in this reading:** whether the app uses all it could of the lab's older studies (home advantage, tactical tweaks, personality).

**Read again at 08:10 on 2 December 2026, after the night's run. A design and a plan are written from it; nothing is built.**

The lab ran the three designs above as its Studies 38, 39 and 40.

| Study | State at 08:10 | Finding (in the lab's `docs/app-findings/`) |
|---|---|---|
| 36, condition lost in a match | final | `2026-12-02-condition-loss.md` |
| 37, two real players exchanging slots | final; its size is superseded by Study 38 | `2026-12-02-real-swap.md` |
| 38, any squad member in any slot | final, 39,927 replays | `2026-12-02-any-slot.md` |
| 39, injuries in a match | Part 0 passed; 13,000 of 40,000 replays, due at about 11:00 | none yet |
| 40, attribute values in the saved tactic | built, not started | none yet |

- **Study 36.** A whole match costs the average outfield starter 29.7 points of condition in the engine, and the game stores 6 points more afterwards, so the stored loss is 23.7. It is a number of points, not a share. Stamina moves it by 2.5% a level, Work Rate by 1%, Natural Fitness by nothing. By position: goalkeeper 0.21 of the outfield average, centre back 0.92, striker 0.90, full backs, wing backs and the defensive midfielder 1.00 to 1.11, the rest 0.96 to 1.10. The saved tactic, Gegenpress and Catenaccio differ by under 3 points. One match's readings put jadedness at about +85 for a whole match and the sharpness gained far below the app's figure; the finding calls both weak.
- **Study 38.** Out of his group a man costs 0.45 to 1.2 attribute points for his position, and who stands where is worth about half of how good the man is. Study 35's rule holds at 0.62 of its size (SE 0.06). Study 13b's attribute values are right in size (1.10, SE 0.08) and their differences between positions are worth about half (0.57, SE 0.18). The parts add up. The feet show nothing measurable. Current ability explains 80% of what the attribute values do. The lab left the app's own rating to the app.
- **Study 39, Part 0 only.** The lab's host can see an injury: about 1 starter in 180 a match. In 1,995 replays of Study 36's configurations the tested team, whose starters kicked off at 70 to 100% condition, had 6.7 injured starters in 1,000 against the untouched opponent's 4.4. The pilot showed the engine reads Injury Proneness. Nothing is to be taken from this before the run ends.

**The app's own scoring of Study 38** (`tools/lab_scoring`, which reads the lab's files where they are and writes nothing into this repository). Each configuration's ten outfield slots are rated with the standard profile and the result is fitted on the rating, with a constant for each match; a slope of 1 means rating differences are right in size. It replaces the check of Study 37's `swaps.json`, which is no longer owed.

- **The present familiarity steps are far too harsh.** The whole rating as the app has it predicts at a slope of 0.085 (SE 0.006). The steps' own part has a slope of 0.057, and beside Study 35's slot rule it adds nothing.
- **A slot-only cost fits at 0.047 attribute points for each rating point below 20, held at 5** (SE 0.005; 0.051 beside a position-blind score). By band: 0.11 at 18 to 19, 0.18 at 15 to 17, 0.46 at 12 to 14, 0.73 at 9 to 11, 0.81 at 6 to 8 and 0.69 at 1 to 5. Slots of two positions cost the same as slots of one. This is larger than the lab's 0.036 because the lab's figure comes with its "around the slot" terms and this one stands alone.
- **The standard profile's attribute part predicts at 0.74** (SE 0.05): differences between players are overstated by about a quarter. Its position score alone predicts at 0.91 and its role score alone at 0.27.
- **The role score's best share is 0.08** (SE 0.035), against 0.30 now, or 0.14 beside a position-blind score.
- **The emphasis by position is not supported:** slope −0.05 (SE 0.26), and −2.0 (SE 0.76) at the striker's slots. The run cannot rule out half size.
- **The carried-over profile predicts at 0.50,** so the standard profile is the better of the two. The app's foot term is consistent with the results. Current ability adds a little beside the app's rating (t 5).
- **Limits:** the lab's file has no personality attributes, so everyone has Pressure 10; the roles are the saved tactics' twenty; two saves.

**What the owner decided (2 December 2026):**

- **Build now:** the familiarity rule (P13, at the app's own fit), the condition lost in a match (P15 below) and the thresholds (solid from 10; anyone outfield an option at an outfield slot).
- **Hold:** the role score's share, until the lab's Study 40 has run.

**P15. The condition a match costs (new, from Study 36).** `matchConditionCost` 0.25 becomes 0.237, `staminaCostPerPoint` 0.015 becomes 0.025, and `positionConditionLoad` becomes 0.2 in goal, 0.9 for a centre back and a striker, 1.1 for full backs, wing backs and the defensive midfielder and 1.0 for the rest, all FM27 measured. A projected condition moves by 1 to 4 points at the whistle. Work Rate, `jadednessPerMatch` and `sharpnessGainPerMinute` are left as they are.

**The design and the plan:** `docs/superpowers/specs/2026-12-02-fm27-familiarity-cost-condition-loss-and-cover-design.md` and `docs/superpowers/plans/2026-12-02-fm27-familiarity-cost-condition-loss-and-cover.md`. **Built the same day** (P13 at the app's own fit, P15, and the two lines); what it showed is in `docs/notes/history.md`.

**Waiting on the lab (both read on 3 December 2026: see "Read again on 3 December 2026" below):**

- **P16, the rating profile (Study 40).** The role score's share (0.30 to about 0.10) and the emphasis by position, decided together from the attribute values the study measures in each slot of the saved tactic. `tools/lab_scoring` is to be pointed at its files.
- **P17, the rules that keep a player out for his fitness (Study 39).** `conditionFloor`, the rule that rests a player above jadedness 400, and `restLimitRules`.

**P18. Individual training advice on the Training screen (the owner's request of 2 December 2026; built the same day on the best guess the research supports, at his word, while he was away).** The Training screen's third tab, "Individual", lists the focus, the In Possession role and the Out of Possession role to set for every player the club can train. The design is `docs/superpowers/specs/2026-12-02-fm27-individual-training-advice-design.md`; how it works is in `docs/notes/engine.md` (Advisors, "Individual training"). It rests on `docs/Research/fm27-individual-training-focuses-and-roles.md`: the owner's reading of the game's training screen (all 28 focuses; the In Possession roles' key and preferable attributes, 37 of 40 as the roles file has them), one FM27 tester's finding that a focus moves growth and does not add to it, and Sports Interactive's FM26 guidance that both roles train attributes. The owner checked the three open points of the lists in the game the same evening (P19), noted that a player need not have a focus, and asked for a way to mark a player as set; "None" as a focus and the Set and Show all buttons were built that evening. **To follow up:** how much a role and a focus each train, how the two share, whether key attributes get more than preferable ones, and whether the Out of Possession role trains anything. FM27 Match Lab runs matches and cannot measure these. The owner's idea of 2 December 2026 is to follow players' attributes over time under the settings chosen, which needs a design: personality, age and the training schedule all move growth and would have to be recorded with it.

**P20. When a focus has stopped paying (the owner's request of 2 December 2026; settled the same evening).** The owner first asked how long to keep a focus that shows no rise. No source measures it (`docs/Research/fm27-individual-training-focuses-and-roles.md`, "How long a focus takes to show"), and the finer scale behind a displayed point cannot be read from FMRTE or the game's editor. He then pointed out that the game itself says when a player feels his focus is making no difference, and asked for that to drive it. **Built:** the hidden players can be listed, each with a Change focus button that rules the set focus out for him, so the next best is advised, or none; the focuses moved on from are listed with Offer again. **Dropped at his word:** the app trying to tell by itself that a focus is not helping. **Kept, to learn growth rates from his save:** the game's date and the player's attributes with each Set, a reading at each import that finds a change, and each ended setting with its readings.

**P19. Points where the game differs from the roles file (the owner's readings of 2 December 2026).** `fm27_roles.json` is also the engine's role catalogue, so a change to it moves role scores. (a) Deep-Lying Playmaker: the game's training screen shows no Agility among the preferable attributes; the file has it, and one of the file's three sources already left it out. **Done on 3 December 2026:** the owner sent a screenshot of the training screen with the role set and no focus, showing nine preferable attributes and no Agility; it was taken out of the file, and the training file's separate entry for the role removed. The rating at a Deep-Lying Playmaker slot moves by under a tenth of a rating point (measured on the captured squad's 22 outfield players: 0.04 on average, 0.09 at most, their order at the slot unchanged). (b) Ball-Playing Goalkeeper: the tactics screen shows eight key attributes, Kicking and no Concentration; the file had both. **Done on 2 December 2026:** Concentration taken out of its key list. No rating moves, because a goalkeeper's rating gives the role score no share. (c) Inside Wing-Back at D (R) and D (L): the owner confirmed the game offers it, as the file has it. **Closed.** (d) Wide Forward: the training screen's lists are the file's. **Closed.**

**Read again on 3 December 2026, after Studies 39 and 40 finished. A design is written from it; nothing is built.**

| Study | Finding (in the lab's `docs/app-findings/`) | Size |
|---|---|---|
| 39, injuries in a match | `2026-12-02-injuries.md`, final | 39,982 replays, 19,735 injured starters |
| 40, attribute values in the saved tactic | `2026-12-02-saved-tactic-values.md`, final | 39,960 replays |

- **Study 39.** Injury risk follows the condition at kick-off, and is nearly flat to 75% and steep below 70%: 8.7 injured in 1,000 starters at 95 to 100%, 9.8 at 85 to 89%, 11.5 at 75 to 79%, 13.0 at 70 to 74%, 23 at 65 to 69%, 52 at 60 to 64%. Jadedness moves it by ×1.12 at most. Injury Proneness 16 to 20 is ×1.5 against 1 to 5 and multiplies with low condition. Older players were hurt less. A substitute is hurt at a fresh starter's rate a minute. How long a player is out, and injuries in training, are not measured, and the check against the game could not be made. **The finding puts its step for the injury-prone as a condition limit in `restLimitRules`, which are jadedness limits.**
- **Study 40.** The owner's tactic values the same attributes in the same order as the forum's four-tactic test (correlation 0.94). No bend within ±4 levels, nothing measurable for the weaker foot, the goalkeeper's table within its errors. Finishing and shot-stopping show only in real points.
- **The finding's "Now (app)" column for `measuredEmphasis` is wrong,** and was checked against the weights the engine builds. It takes the multiplier as the position's value ÷ the team's, capped at 2; the profile divides by the position's level first and leaves a cell within the margin alone. The striker's real multipliers are 1.00 (Pace), 0.85, 0.74, 1.37 and 1.00, not 2.0, and have the lab's measured shape. The owner's full backs play at D (L) and D (R), whose Jumping Reach is 1.15 against the lab's 1.07; the finding set them against the wing backs' 0.45. So its "striker emphasis too steep" and "full backs want Jumping Reach" call for nothing.

**The app's own scoring of Study 40** (a throwaway tool on 3 December 2026; the design keeps it in `tools/lab_scoring`).

- **The whole rating predicts at a slope of 1.04** (SE 0.03): right in size.
- **The role score adds nothing beside the position score:** best share 0.04 (SE 0.025). With Study 38's 0.08 (SE 0.035), about 0.05. At 0.05 the rating explains about 10% more of the results.
- **The present emphasis helps** (0.65 of its size, SE 0.10; 0.98 at the centre backs and 1.25 at the strikers), and the lab's values by group, used in its place, predict worse on replays they were not fitted on.
- **Four cells disagree by more than 2.5 standard errors:** Stamina at AM (L) and AM (R) (0.69 now, about 1.5 measured), Jumping Reach at DM (1.00, about 0.3), Stamina at D (C) (1.00, about 0.5) and Acceleration at DM (1.49, about 1.1). A fifth, Jumping Reach at M (C), was shown to the owner and did not hold up: it cannot be told from the DM's cell, and with that set its best value is where it is now.
- **League points at the app's positions** agree with the finding's table. The striker's row is about half the app's present one.

**P16 as it now stands (the rating profile).** Role share 0.30 to 0.05; the four cells; the base weights, curves, foot and goalkeeper's table left. **P17 as it now stands (fitness rules).** `conditionFloor` 0.85 to 0.70, with 0.75 for a player whose Injury Proneness is 15 or more; the rule that rests a player above jadedness 400 and Rest's limits kept, their stated reasons corrected.

**P21. League points from the lab (new, from Study 40).** `resultsWorthRules` takes the lab's figures for the striker, the centre back and the defensive midfielder, and gains rows for D (L), D (R), AM (L), AM (R) and M (C), where Scouting and Contracts now say "not measured". Purity's rows stay for the central attacking midfielder, the wing backs and the goalkeeper.

**What the owner decided (3 December 2026),** each from a choice put with the figures: the role share is 0.05; the cells are built and the base weights left; the floor is 70%, and 75% for the injury-prone; the 400 rule and Rest's limits stay with their reasons corrected. P21 is this tool's call, his to change.

**Considered and not proposed:** an injury cost in the rating (+0.001 to +0.005 injuries a match between 70% and 95%, and no measure of how long a player is out); the lab's base weights for this tactic (0.0006 more of the variance, on the replays they were fitted on); a weight for each slot (one level on every attribute measured 1.45 league points a season in a striker and 0.76 in a central midfielder, about 2 standard errors apart).

**The design:** `docs/superpowers/specs/2026-12-03-fm27-injury-floor-role-share-and-emphasis-design.md`.

**Built on 3 December 2026** (P16, P17 and P21) by `docs/superpowers/plans/2026-12-03-fm27-injury-floor-role-share-and-emphasis.md`. Two things the build added to what was decided: `ratingAbilityOffset` was fitted again, 70 to 90, because its own test (within 10 of the captured squads' fit) failed once the role score's share fell; and the scoring of Study 38 with the new profile, which had no part in choosing the cells, moved from a slope of 0.746 to 0.920. What the comparison showed is in `docs/notes/history.md`.

**Read again on 3 December 2026, after Studies 41 to 43. Nothing here is built or decided.**

The lab corrected its findings for Studies 39 and 40 against the app's code (its commit f0e33b4) and ran three more studies the same day (f768fd3). Each file's "Now (app)" column was checked against the engine as it is now and found right.

| Study | Finding (in the lab's `docs/app-findings/`) | Size | App tested |
|---|---|---|---|
| 41, the app's eleven in play | `2026-12-03-app-lineup.md`, final | 32,406 replays: seven ways of picking the eleven in each of 1,140 drawn fitness states and 19 saved ones | the engine at 7228d6b, before the build of the same day |
| 42, a man's fit to his role | `2026-12-03-role-fit.md`, final | 23,968 replays, roles and men drawn at each outfield slot | the app's scores at 7228d6b |
| 43, Stamina and low condition | `2026-12-03-stamina-condition.md`, final | 15,968 replays | none: the engine's behaviour |

- **Study 41 is the first test of the app's own picks.** The lab ran `LineupSelector.select` on its squads and played the elevens.
  - **With tired players the app's eleven is worth +0.18 expected points a game** over a pick by position rating (SE 0.011), and +0.17 over the eleven the owner saved. Nearly all of it is the fitness costs: against the app picking as if everyone were fit, +0.151 (SE 0.011), about 7 points a 46-match season.
  - **With everyone as saved, the app, the saved eleven and a pick by position rating cannot be told apart** (within ±0.025 a game, SE 0.02). The rating itself adds +0.023 a game (SE 0.011) over a pick by position rating when fitness is ignored by both. On a fit squad the app's gain over picking the most natural man at each slot is small.
  - **The 70% floor is confirmed in play:** +0.029 a game against 85% (SE 0.010), +0.037 where 85% left enough players. Its injury price is about 0.0004 more injuries a match.
  - **The familiarity cost earns its place:** switched off, −0.051 a game (SE 0.011). Its size was not varied.
  - **The role share does not matter between 0.08 and 0.30** for results (−0.002 a game, SE 0.009), though half the elevens change.
  - **Not tested:** the injury-prone floor, the four emphasis cells, the planner (one match at a time, importance high, so the 400 rule never applied). In 363 of the 1,140 states the 85% floor left one to six slots unfilled, and the lab's harness filled them, not the app.
- **Study 42.** With roles varied as well as men, the role score's best share is 0.06 (SE 0.04). With the app's 0.083 (SE 0.035) on Study 38 and 0.041 (SE 0.025) on Study 40, the three weighted by their errors give 0.056 (SE 0.018): the app's 0.05 stands.
  - **Which role is chosen matters more than how well the man fits it:** up to 0.03 to 0.05 expected points a game at one slot, against about 0.004 for ten points of role score. On the owner's tactic, in possession: Poacher +0.022 and Channel Forward +0.016 at striker, Target Forward −0.024 and False Nine −0.021; Channel Midfielder +0.020 and Box-to-Box Midfielder +0.014 at defensive midfield; No-Nonsense Centre-Back −0.017. Out of possession: Screening Central Midfielder −0.031, Central Midfielder +0.018, Holding Full-Back −0.014, Tracking Winger +0.012, Inside Outlet Winger −0.015. The lab calls any single one provisional (18 of 59 reached |t| 2; one squad, one tactic, duties not varied).
  - **The position score's scale is confirmed:** 5.4 score points for one point on every attribute, where the straight line gives 5.26.
  - **(Corrected by Study 45, Part 0, on 3 December 2026: the app's names are the game's own, read from its language file; the lab's labels differed and are now corrected. Nothing to change in the app.)** **Three role names differ from the game's catalogue as the lab reads it:** the app's roles file has "Half Back", "Wide Covering Central Midfielder" and "Wide Covering Defensive Midfielder"; the lab has "Half-Back", "Wide Cover Central Midfielder" and "Wide Cover Defensive Midfielder". (The app's scoring tool had already met a fourth: "Box-To-Box" in the file, "Box-to-Box" in the lab's.)
  - **The familiarity cost's size is put in question, which the finding does not say.** Beside the app's position score, Study 35's rule fits at 0.27 of its size (SE 0.07): 0.016 attribute points for each rating point below 20, about 0.24 at 5 and below. The app charges 0.05 and 0.75, from its own fit of Study 38 (0.047, SE 0.005), where the lab had the rule at 0.62 of its size. The two fits are about four standard errors apart. In Study 42 a man's attributes and ratings always move together, where Study 38 drew them apart, so the two may not be measuring the same thing; Study 41 says only that some cost is better than none.
- **Study 43. Stamina does not change what low condition costs** (−0.015 attribute points for a level of Stamina for each 10 points below 100%, SE 0.006; under 0.3 points over five levels). The app has no such term and should not gain one. `conditionCost` is confirmed: 1.11 at 90%, 2.41 at 80%, 3.36 at 70% and 4.60 at 60% (SE 0.13 each) against the app's 1.1, 2.1, 3.2 and 4.3. This answers the last item of "Not answered by the lab" below.

**What these would change:**

- **P22. Add Studies 41 and 42 to the evidence of three parameters (words only).** `roleShare` and `positionShare` (Study 42's 0.06; Study 41's "does not matter from 0.08 to 0.30"), `conditionFloor` (Study 41: +0.029 a game in play) and `familiarityCost` (Study 41: off costs 0.051 a game). No value moves.
- **P23. The four role names.** The Individual tab tells the owner which role to set in the game by name, so a name that is not the game's is a small fault he would see. A rename is not only words: saved tactics and the individual training marks hold role names, so the loader would have to accept the old spelling. To settle first: the owner's look at the game's menus, as for P19, or the lab's catalogue taken as read.
- **P24. Advice on which role to choose (new; the owner's call; not built).** The app rates a man in the role the tactic has and says nothing on the choice of role. Study 42 said the choice is worth several times the fit; **Study 45 (Part C) ran it again at the game's duties, and six effects hold in both runs** (expected points a game for one slot against the roles that share its places, the two runs weighted): in possession Ball-Playing Centre-Back +0.013, Box-To-Box Midfielder +0.016 and False Nine −0.019; out of possession on the wings Inside Outlet Winger −0.018, Tracking Winger +0.012 and Winger +0.009. Twelve of Study 42's eighteen do not hold (Poacher, Target Forward, Channel Midfielder and No-Nonsense Centre-Back among them), and a role's duty changed nothing measurable (FM27 gives each role one duty). If built, a line on the Tactics screen for each slot would name only those six; the largest, Inside Outlet Winger, is about 0.8 points a season for one slot. One squad and one tactic.
- **Q12. The size of the familiarity cost.** It decides how readily the plan plays a man out of position (the striker at centre-back the owner saw on 3 December 2026). Two ways to settle it: the app's own scoring of Study 42's files (the finding names `configs.jsonl`, `roles_input.json` and `role_scores.json`; no lab time, and `tools/lab_scoring` would gain a third study), or the lab's Study 41 again with the cost at half its size as an arm. This tool's view: the first, then the second only if the two fits still disagree.
- **Q12's first step is done (3 December 2026).** The app's own scoring of Study 42 (`tools/lab_scoring`, `lab-scoring study42` and `fit42.py`, on the engine as it is now) puts the cost at 0.025 attribute points a rating point (SE 0.006), held at 5, and 0.41 (SE 0.09) for a man rated 5 or less, where the app charges 0.05 and 0.75 and its fit of Study 38 gave 0.047 (SE 0.005). The whole rating predicts Study 42 at 0.81 (SE 0.045) with the cost in and at 1.10 (SE 0.06) with it out; what the cost takes off fits at 0.52 of its size (SE 0.12). The two studies are about three standard errors apart, and weighted by their errors give 0.038 (SE 0.004). The role score's share on Study 42, with a constant for each role, is 0.03 (SE 0.04). So the two fits do still disagree, and the study below is designed: `docs/superpowers/specs/2026-12-03-fm27-familiarity-cost-size-in-play-lab-study-design.md` (the cost's size as six arms of the app's own selection in play, on tired squads and on fit squads with men missing; one arm for the four cells; the game's role names; and, only if P24 is wanted, the choice of role again with duties). Nothing is built on it until the lab has run it.
- **For the lab, if the owner wants it:** Study 41 again on the app as it is now (the finding puts it at about two hours), which would test the injury-prone floor and the four cells in play, with the arm for Q12 if it is still open.

**Considered and not proposed:**

- **Moving `conditionCost` to the two studies' average** (3.3 at 70%, 4.5 at 60%): within the noise, and the finding says keep.
- **A discount for high Stamina:** measured and found absent.
- **Anything from "the rating adds little on a fit squad":** it is a measure of how alike the squad's naturals are, not a fault to mend. It does say where the app's worth lies: in who it rests and who it plays tired.
- **Filling a slot the floor leaves empty:** in the lab's drawn states the old floor left slots unfilled a third of the time. With the floor at 70% and real fitness that is rare, the slot is shown as unfilled and the picker lists those a rule leaves out.

**P25. Condition recovery measured from the imports (new, from the check of Settings on 3 December 2026; not built, not decided).** The Training intensity setting scales how fast the plan brings condition back between matches (`trainingIntensityRecovery`: ×1.2, ×1.0 and ×0.8), and the fall in jadedness of a player whose own rates are not measured. Those figures are the old app's, FM27's testers report their direction and no size, and FM27 has no single intensity to set it from: five condition bands each take No pitch or gym work, Half, Normal or Double (`docs/Research/fm27-training-intensity-by-condition.md`). On the captured squad's five fixtures it moves the plan more than any other setting: High against Medium changes two or three of the eleven starters in every fixture. The lab cannot measure recovery, since it plays matches only. The owner's imports can: each `FitnessReading` holds the day, the condition and the matches since, which is how jadedness's own rates are measured already (`JadednessRates`). With a measured rate the setting would stop applying, as it already does for a measured player's jadedness, and could then be removed. Not checked: whether the readings are enough to fit a rate that depends on the condition a player starts the day at (`conditionRecoveryPerDay` is a curve), and how many imports that needs. Until then the setting is reworded to the game's own terms (`docs/superpowers/specs/2026-12-03-fm27-four-areas-and-settings-wording-design.md`, section 7.1).

### Questions these raise

- **Q3. The app's own ΔR / R̄.** To be worked out from the standard profile on the captured squad before anything else. With it, the present and proposed factors can be set side by side.
- **Q4. One factor per level for every squad, or one worked out from the eleven's average rating?** The lab found E the same at every ability, so a stronger squad gets milder factors. A parameter that depends on the squad's ratings is a new shape; a fixed curve worked out for the owner's squad is the smaller change and would drift as his squad improves.
- **Q5. Multiplier or fixed cost.** For condition and sharpness the truth is about half-way between (a better player loses more, but half as much more as a multiplier says); for familiarity a fixed cost fits as well. The difference is 0.01 to 0.02 points a game for a starter two points above his team-mates. The study's design names this as the owner's call.
- **Q6. How far to take P13 given its caveat.** Options: the measured line as it is; the line made steeper by a stated allowance for the neighbouring positions (this tool's estimate, labelled so); or wait for a run that measures them.
- **Q7. Whether P12 changes the rule that rests a jaded player**, or only the factor.

### What the lab's findings mean for the list above

- "Changing the condition and sharpness curves", under "Considered and not proposed", was set aside on a forum thread's figures. L1 measures the curves directly and replaces that judgement: see P11.
- The research document the study's design asks for, `docs/Research/fm27-condition-and-sharpness-per-player.md`, is not yet written. The lab's findings files and study pages hold the figures.

### Not answered by the lab

Recovery and sharpness between matches, jadedness's effect on recovery and injury (`conditionRecoveryByJadedness`, `jadednessPerMatch`, `jadednessRecoveryPerDay`), and how quickly a position is learned (`learnabilityRules`). (Two items that stood here are answered: the condition lost during a match, by Study 36 on 2 December 2026, and whether a high-Stamina player loses less at the same condition, by Study 43 on 3 December 2026: he does not.)

## From the owner's save: training and recovery (3 December 2026)

**Source S1:** `docs/Research/fm27-training-and-recovery-in-the-save.md`, measured in the owner's save over 26 January to 16 February 2030 in the game (1,254 usable rows, eleven matches). Label: measured in this save, under its setup (maximum staff, the owner's intensity by condition). Nothing here is built or decided. P26 to P31 continue the numbers above.

**P26. Jadedness falls about a third as fast as the app takes it (not built, not decided).**
- **Now:** `jadednessRecoveryPerDay` 20, scaled by `trainingIntensityRecovery` (×0.8 at the owner's "high"): 16 a day. Carried over from FM26.
- **Evidence (S1):** −4.4 a day at double intensity (631 rows, SE 0.15), −6.7 at normal (40), −13 with no training (6), −8.0 the night after a match (93); about −10 a day from 100 up. The engine's day is 11.1 too low on average (696 rows) and 30 over three days.
- **Change:** a day's fall by the training the owner's rule gives (P28), from S1, labelled measured in the save; the steeper fall from 100 up as a second step or a slope.
- **Would change:** every plan that looks more than a day or two ahead. The app now thinks a player rested for a week is about 80 less jaded than he is, so Rest's dates and the planner's rotation come later than they should.
- **Open:** where a player's own trend is measured (`JadednessRates`), it already replaces the fixed figures. Daily readings give it far more to measure from, so this may matter most for players with few readings.

**P27. A first-team match adds about 80 jadedness, not 60 (not built, not decided).**
- **Now:** `jadednessPerMatch` 60 for every start, carried over from FM26; nothing for a substitute or a youth match.
- **Evidence (S1):** +78 for an outfield first-team player who played 84 minutes or more (32 rows, SE 3), +84 when the previous match was three or four days before (13 rows); +28 for players aged 15 to 18 in a whole youth match (41 rows), +74 for older players in one (5 rows); a goalkeeper +57 (5 rows). The engine's match is 15.8 too low as the app plans (123 rows).
- **Change:** 80 for a whole first-team match, labelled measured in the save. Whether a youth match counts less, and whether by the match or by age, is left open.
- **Would change:** how quickly the planner sees a starter tire over a run of matches.

**P28. Train by condition band as the game does, with the measured lines (not built, not decided).**
- **Now:** one Training intensity setting for every player and every day (`trainingIntensityRecovery`, ×1.2, ×1.0, ×0.8). P25 above proposed measuring it from the imports.
- **Evidence (S1):** the owner's bands give no training up to fair, normal at good and double at excellent. Each player's band is read from his condition: lines at about 65.5% (fair), 75.7% (good) and 86.0% (excellent), with no overlap in about 60 players read at five refreshes. A day's condition gain differs by band as the fit says: +3.2 points with no training and −1.2 at double, against normal (461 rows). The daily condition curve itself is right: the engine's day is off by 0.0 on average (696 rows).
- **Change:** Settings holds the game's table of intensity by band (as the game's screen does), and the projection picks each day's intensity from the condition the player starts it with. The single setting goes, which answers P25.
- **Would change:** recovery after a match for a player whose condition falls below good, who trains less and recovers faster; and P26's jadedness by band.
- **Open:** the night after a match recovers less than the curve says for a player below fair (3.8 too high, 41 rows), perhaps because the night's update comes before the day's training.

**P29. Count the minutes a starter plays, and the substitutes (not built, not decided).**
- **Now:** `assumedMinutes` 90 for every starter; a substitute's minutes are not counted. A confirmed lineup holds only the eleven.
- **Evidence (S1):** a whole first-team match costs 23.5 points (32 rows), 2.3 more than the engine gives; a starter taken off at about 70 loses 17.3 (18 rows), 4.6 less; substitutes lose about 14 points per 90 (30 rows) and gain jadedness and sharpness the app never sees. As the app plans, its condition after a match is 8.9 points too high (123 rows). Stoppage adds 4 to 8 minutes to a whole match.
- **Change:** Match Selection's confirm step records who came on and when (the game's match screen shows it), and the projection scales a match by minutes: about 23.5 points of condition for each 97 minutes, labelled measured in the save. The lab's 93.8 minutes for a starter at full condition (Study 31) agrees with the stoppage seen.
- **Would change:** the condition, sharpness and jadedness carried into the next fixture for every man who did not play exactly 90 minutes.

**P30. A match's sharpness gain is about half as large again (not built, not decided).**
- **Now:** `sharpnessGainPerMinute` 0.1 a minute (FM27 measured, ZaZ) under `sharpnessGainTaper` (×1.0 to 65%, ×0.667 at 80%, ×0.222 at 90%, carried over from FM26).
- **Evidence (S1):** 13 points for 90 minutes from 60% to 80% (10 rows), 6.8 from 80% to 90% (9), 3.2 from 90% (31); the fit is 0.434 − 0.412 × sharpness points a minute (75 rows). The app's sharpness after a match is 2.7 too low as it plans (123 rows). A day without a match loses 0.5 below 90% and 0.28 above, as the engine has it below 90%.
- **Change:** the taper's points from S1, labelled measured in the save; the daily loss above 90% at 0.3.
- **Would change:** how many matches the planner thinks a player short of sharpness needs, and the sharpness fixture.

**P31. Stamina and the goalkeeper's cost: two figures to look at again (not built, not decided).**
- **Now:** `staminaCostPerPoint` 0.025 and the goalkeeper's `positionConditionLoad` 0.2, both FM27 measured (Study 36).
- **Evidence (S1):** Stamina made no difference to the condition a whole match cost (−0.18 points a point above 10, SE 0.23, 50 rows); goalkeepers lost 10.0 points a match against the engine's 4.9 (5 rows).
- **Change:** none yet. Both disagree with the lab on few rows. The goalkeeper's five rows are one man's. A lab study of Stamina at full condition would settle the first.

**Read again on 3 December 2026, after Studies 44 and 45. Built as evidence only; nothing changes value.**

- **Study 44, the familiarity cost's size in play** (lab `docs/app-findings/2026-12-03-familiarity-cost-size.md`, final, 73,939 replays): keep 0.05. Any size from 0.0375 to 0.075 plays the same (all within 0.003 expected points a game, SE 0.003); 0.025 loses 0.012 a game and no cost 0.062 (2.8 points a season). The gain is in attack. The four emphasis cells are worth +0.004 a game (SE 0.003, weak), all of it in tired states: kept. Both sources now name Study 44.
- **Study 45, Part 0, the game's roles** (lab `docs/app-findings/2026-12-03-role-names-and-duties.md`): every one of the game's 79 roles is in the app's file, spelled as the game spells it; FM27 gives each role one duty. Nothing to change.
- **Study 45, Part C, the choice of role again** (lab `docs/app-findings/2026-12-03-role-choice-duties.md`): six of Study 42's role effects hold; P24 above is rewritten with them. Not built.
- **P25 is answered by P28** (built 3 December 2026): the one intensity setting is gone, the table holds the game's bands.
- **P26 to P30 are built** (3 December 2026, `docs/superpowers/plans/2026-12-03-fm27-save-study-changes-and-holiday-note.md`), P29 as changed with the owner: no recording of substitutions, a match of 96 minutes. P31 left as it was, its sources naming the save's figures.

## From the research on loans, league level and minutes (4 December 2026)

**Sources:** `docs/Research/fm27-league-level-minutes-and-development.md` (L1: the FM24 match-points code as FM-Arena decoded it in November 2026, Troodon's FM27 youth study, a tier list of European leagues; carried over from FM24 except where it says FM27; with the owner's save's youth playing time for 2029/30) and `docs/Research/fm27-loan-playing-time.md` (L2: no version measures the games a promised loan status delivers). Asked for by the owner's request of 4 December 2026 for a Loans tab under Transfers, which is being designed. Nothing here is built or decided. P32 to P35 continue the numbers above.

**P32. The Loans tab (the owner's request; in design).**
- **What it would say:** which of his own players would grow more on loan than staying, the lowest and the best tier of league to loan each to, and the lowest playing-time status to accept.
- **Evidence (L1):** growth reads a month's match points in bands, with the step that matters at about 125; a full senior match is worth about 36 to 50 points to a young player from the National League to the Championship and a youth game about 25; players to about 18 get a floor of band 2 to 4 whether or not they play. Never loan below the level he has established (11+ league appearances in a season). In the owner's save a U21-based player gets a median of 6.3 competitive full games a season.
- **Evidence (L2):** an offer shows only a status; Regular Starter or higher is the only status that implies 3 to 4 starts a month, by Sports Interactive's definition, not a measurement. A loanee's games at the loan club are in the FMRTE paste.
- **Open:** the competition's reputation of a league abroad, and a player's established level, are not in what the app imports now.

**P33. The young players' "loan for matches" advice and the planner's favour (not built, not decided).**
- **Now:** Player Removal advises a loan for matches at 18 to 23 when he is worth developing, not getting his matches, not needed as cover and has more than 12 months left (`Development.outlooks`); the planner favours young players' minutes in lesser fixtures (`--development`).
- **Evidence (L1):** at 18 and under the youth floor makes a thin loan, or a few first-team minutes, worth nothing unless they reach about 125 points in a month (3 to 4 full senior starts); from 19 a player kept in the U21s grows little (FM27: +1.67 to +2.00 CA a year at 20+ in youth or B squads).
- **Change:** to be settled with P32: one rule for both, or the Loans tab's rule replacing the "loan for matches" verdict. Whether the planner's favour should count only full games for players of 18 and under.

**P34. The reach estimate assumes a player plays (not built, not decided).**
- **Now:** `growthPerSeason` (18 points a season to 18, 14 to 20, 12 to 26, from FM24 and FM26 tests at 20 to 30 matches) is applied to every young player, scaled by personality.
- **Evidence (L1):** with no matches growth is about 60% of that at 14 to 18, 35% at 19 to 20 and about none at 21 to 26 (EBFM, carried over); the owner's U21-based players play about 6 competitive games a season.
- **Change:** scale a young player's reach by the football he is getting, or label the reach "if he plays". It moves Player Removal's, Scouting's, Contracts' and the planner's use of reach.

**P35. Test the match-points model in the owner's save (not built, not decided).**
- **Evidence (L1):** everything about match points is decoded from FM24; FM27 rebuilt training. L1 ends with a save-and-reload design (four branches, ten runs each: three League One matches, three U21 matches, two League One matches, none) that would say whether level matters, whether the 125 step is real, and whether the bands changed.
- **Change:** none until it is run; the Loans tab labels its thresholds carried over from FM24 until then.

**Built on 4 December 2026:** P32 (the Loans tab) and P33's first part (Player Removal's "Loan for matches" now comes from the Loans advice, `docs/superpowers/plans/2026-12-04-fm27-loans-tab.md`). Still open: P33's second part (the planner's favour to young players counting only full games at 18 and under), P34 and P35.
