# FM27 player traits: what they switch in the match engine, and whether they win points

Date: 30 November 2026. The owner supplied a screenshot of a short FM-Arena discussion thread, the third for research documents to refine the app. It has no large study, but one post reads the traits from FM27's decompiled match engine and reports small tests. Before this, the research held nothing on player traits in FM27 (`fm27-goalkeeper-attributes.md` found none for goalkeepers). It changes nothing in the app.

## Answer in short

- **A trait is a switch the engine checks at certain decisions.** Most traits widen or narrow what a player's instructions allow, so each acts like a personal instruction that is always on. [FM27-CODE]
- **Traits change how a side plays, not how many points it wins.** Changing a trait for the whole squad moved the style clearly (shots, passes, possession), with no major effect on points or expected-goal difference. These tests were few, by the tester's own account. [FM27-SIM]
- **"Shoots From Distance" is the clearest case.** It gave 4.6 more shots a game, all from 20–30 m, with no gain in expected-goal difference. [FM27-SIM]
- **Traits also feed the AI manager's judgement of how well a player suits a role.** That changes whom an AI club picks, not how the match plays out. [FM27-CODE]
- **For the app:** nothing to change. The app does not read traits, and they are not in the owner's FMRTE grids. The evidence gives no reason to start: no FM27 test shows a trait winning points.

## How the source was read

The source is the FM-Arena thread "Player traits in FM: do they matter?", in Guides, Researches and Hints, started 17 November 2026 by john27. It has five posts, from 17 and 18 November 2026. The owner supplied it as one screenshot (2876 × 5152 pixels; the full-size file was in the owner's Downloads). Its web address is not shown.

- **The text was read by OCR** with `tools/read_screenshot.swift`, and the trait table was checked by eye against the image.
- **What it covers:** posts #1 to #5 and the page's footer. **The site's menu bar, pinned while the page was captured, covers a few lines of post #3** (DRAGN), between "…blazing the ball into the stands." and "…Foot" opposition instruction." Only the last of those lines is partly legible: something about a player using his weak foot to reduce errors, "even if it costs them a split second under pressure", and how that would interact with the "Show Onto Weaker Foot" opposition instruction. The trait it names is hidden. Post #3 is opinion, so nothing here rests on the lost lines.
- **Quotations** are short and as the image shows them.

Labels:

- **[FM27-CODE]**: read from FM27's decompiled match engine, by caiograco (post #4). He is the tester behind `fm27-tactical-areas-in-the-match-engine.md`.
- **[FM27-SIM]**: from his small simulation tests, running FM27's engine outside the game. The build is not stated.
- **[OPINION]**: experience or reasoning with no data.

## 1. What each trait does in the engine [FM27-CODE]

caiograco's examples (post #4), checked against the image:

| Trait | What it changes |
|---|---|
| Shoots From Distance | Shots considered from 30 m instead of 20 m |
| Avoids Long Shots | No shots from 20–30 m |
| Tries Killer Balls Often | Through balls attempted without needing a high Vision roll |
| Plays Short Simple Passes | Safe short passes favoured more (+9% on their score) |
| Runs With Ball Often | Dribbling valued up to about twice as much, depending on instructions |
| Runs With Ball Rarely | Dribbling cut by 25–55% |
| Tries To Break Offside Trap | Stands 1.5 m off the last defender instead of 3 m |
| Crosses Early | Crosses early unless told to work the ball into the box |
| Dives Into Tackles / Does Not Dive Into Tackles | Goes into challenges even with a low Aggression roll / holds off even with a high one |
| Marks Opponent Tightly | Picks up his man without the usual Teamwork and Positioning check |
| Dictates Tempo | Holds and recycles instead of forcing a pass |
| Possesses Long Flat Throw | +8 m on long throws, and preferred as the throw-in taker |

A "roll" is the engine's per-moment die for an attribute, described in `fm27-tactical-areas-in-the-match-engine.md`, section 3. Several traits work by skipping an attribute check (Vision for killer balls; Teamwork and Positioning for tight marking; Aggression for tackling). So a trait lets a player attempt something his attributes would often stop. Whether that helps depends on whether the attempt succeeds.

Traits also feed the AI manager's rating of how well a player suits a role, which "affects who it picks, not how the match plays out".

## 2. Do they win points? [FM27-SIM]

caiograco: "non-extensive experiments with traits (changing them for the whole squad) and didn't find any major effect on points/xG. Style moved clearly, as the table above predicts":

- **Shoots From Distance:** +4.6 shots a game (t 13) and 21 fewer passes, "but no gain in xG difference". The extra shots come from 20–30 m and are worth very little each.
- **Tries To Break Offside Trap:** 19 fewer passes and about 1 point less possession.
- **Runs With Ball Often:** about 28 fewer passes, in an earlier test.
- **Plays Short Simple Passes:** about 14 more passes.

Sample sizes, builds and the measure of points are not given. Expected-goal difference cannot see a change in how well shots are finished or saved (`fm27-goalkeeper-attributes.md` found this for goalkeepers). So "no gain in xG difference" does not by itself rule out a trait like Places Shots, which acts on finishing. Nobody tested that one (post #5 asks, unanswered).

GeorgeFloydOverdosed (post #2) [OPINION, tests not shown] tested traits by hand twice, including combinations that should suit each other, and "found no measurable difference in performance". His advice: if traits are valued at all, they should not contradict the tactic or the player's instructions.

## 3. Opinion in the thread [OPINION]

- **john27 (#1)** finds full-backs with "Gets Forward Whenever Possible" make his play more attacking, and other traits seem to do nothing. He asks whether training traits to suit a role is worth it. Nobody answered with data.
- **DRAGN (#3)** says traits override instructions, so they can make players play to their strengths or keep them from decisions they are bad at. He calls "Dives Into Tackles" and "Shoots From Distance" usually harmful without elite attributes, and "Does Not Dive Into Tackles" and "Refrains From Taking Long Shots" almost always helpful. He pairs traits with attributes: Gets Forward Whenever Possible for an attacking wing-back, Tries Killer Balls Often for midfielders with decent Vision and Passing, Places Shots for strikers with strong Finishing, Composure and Technique, Likes To Round Keeper for great Dribbling with poor Finishing, Shoots With Power for good Finishing with poor Composure. He says himself that "none of this is strictly proven yet". caiograco's Shoots From Distance result (no gain) agrees with DRAGN's caution about long shots. The rest is untested.

## 4. What this means for the app

The app rates players on attributes and positional familiarity, and reads no traits. FMRTE's grids the owner pastes have no trait column; whether FMRTE27 can add one was not checked. The FM27 evidence says traits change a side's style without a measurable gain in points, so there is no case for counting them in a rating or a lineup.

The one practical point is for the owner in the game, not the app. A trait that contradicts the tactic, such as Shoots From Distance in a side told to work the ball into the box, overrides it every time the decision comes up.

## 5. Evidence gaps

- No FM27 test of points for any single trait on one player, rather than the whole squad.
- No test of the finishing traits (Places Shots, Shoots With Power, Likes To Round Keeper), whose effect expected-goal measures cannot see.
- The few lines of post #3 hidden under the menu bar. A capture scrolled so the bar sits elsewhere would recover them.

## Sources

1. FM-Arena, Guides, Researches and Hints: "Player traits in FM: do they matter?", started 17 November 2026 by john27. Read from a screenshot supplied by the owner on 30 November 2026, by OCR checked by eye; web address not shown.
   - #1, john27, 17 Nov: the question.
   - #2, GeorgeFloydOverdosed, 17 Nov: his hand tests found no difference.
   - #3, DRAGN, 17 Nov: opinion on which traits suit which attributes (some lines hidden in the capture).
   - #4, caiograco, 17 Nov: the trait table from the decompiled engine, and his whole-squad tests.
   - #5, blackbird, 18 Nov: asks about Shoots With Power and Places Shots (unanswered).
