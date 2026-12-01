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
