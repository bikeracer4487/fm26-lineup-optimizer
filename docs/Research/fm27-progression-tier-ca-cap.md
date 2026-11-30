# FM27's hidden cap on a young player's growth: the progression tier

Date: 30 November 2026. The owner supplied a screenshot of an FM-Arena thread on how far a player's current ability can grow towards his potential, and asked for research documents to refine the app's behaviour. This report covers that one thread. It changes nothing in the app by itself; the recommendations at the end are for the owner to accept or not.

## Answer in short

- **A player does not grow to his potential ability (PA) by default.** Every player carries a hidden value from 1 to 5, called his tier here (Sports Interactive's tools call it the Progression Factor). Tiers 1 to 4 stop his current ability (CA) at 70%, 75%, 85% or 95% of his PA. Tier 5 sets no cap below PA. [FM27-SAVE, CARRY-FM24]
- **FM27 save files confirm the caps.** One tester read the tier from FM27 save files across 12 seasons. Young players whose CA had stopped growing pile up at exactly 0.70, 0.75, 0.85 and 0.95 of PA, by tier. Players within 2 points of their cap hardly grow. [FM27-SAVE]
- **The tier is rolled from a score of 1 to 20 against a fixed table.** The score is mostly (Professionalism + Ambition + Determination) / 3 − 4, plus training facilities / 4 and (morale − 10) / 2, with smaller terms for club atmosphere, relationships, captaincy, language and the manager's standing. A typical promising player scores about 13. At that score the most likely result is tier 3 (55%, a cap at 85% of PA), then tier 4 (30%). Even a score of 20 gives tier 5 only 35% of the time. [VIDEO, CARRY-FM24; the score's FM27 parts are not confirmed]
- **The tier is rolled again often.** It is rolled again when a contract starts, when a move completes, when a new manager is hired and when the training facilities change. Each of these can raise or lower it. Being transfer- or loan-listed, going AWOL, an injury or ban of 14 days or more, and a personality change also cause a new roll, but those can only lower it. While a player is transfer-listed his score also takes −3. [CARRY-FM24, partly FM27-SAVE]
- **A player already above a new cap keeps his CA.** He stops growing until a later roll raises the cap. [VIDEO; the FM20 mini editor shows the same]
- **The game hints at tiers 1 and 5 only.** It does so in the social feed: praise ("He's putting the work in…") for tier 5, worry about his work ethic for tier 1, and the second only when an unidentified flag is set. FMRTE's grids do not show the tier. The owner's pasted grids carry none of the score's inputs except Professionalism, Ambition, Determination and Leadership. [CARRY-FM24]
- **For the app:** a young player's reach is now capped at his PA. The evidence says it should usually be capped lower: about 85% to 95% of PA for a promising player, and 70% to 75% for a poor score. Transfer- or loan-listing a young player in the game can only lower his tier. A renewal is a fresh roll, which helps a player whose growth has stalled and is a risk for one who is growing well.

## How the source was read

The source is one FM-Arena thread, "The hidden, variable, probabilistic cap to CA growth", in Guides, Researches and Hints, started 13 November 2026. The owner supplied it as one long screenshot (2876 × 26898 pixels; the copy attached to the conversation was shrunk too small to read, and the full-size file was in the owner's Downloads). The screenshot does not show the thread's web address.

- **The text was read by OCR**, using the Vision framework through `tools/read_screenshot.swift`. Every number, table and list used here was then checked by eye against the full-size image. Where OCR and image differed (a lost row label, "1#*" for a Chinese heading), the image is what is given here.
- **What it covers:** posts #1 to #10 whole, and #11 up to the fourth row of its second table, where the screenshot ends. From about 16,400 pixels down, the capture starts the thread again and repeats posts #1 to #8. **The rest of post #11, and any later posts, were not seen.**
- **Quotations** are short and as the image shows them. Everything else is a summary.

Labels on findings:

- **[FM27-SAVE]**: read from FM27 save files by a forum member (caiograco, post #11), with counts given. This is observation of the game's stored data, not a controlled test.
- **[CARRY-FM24]**: read from FM24's memory and code, and run in a development simulator built on it, by LightningFlik (posts #9 and #10). Carried over.
- **[VIDEO]**: a Chinese video on bilibili, summarised by the thread's opening poster (GeorgeFloydOverdosed, post #1) from an AI translation. The game version it studied is not stated. The poster says "one or two parts of the formula" were left out because the translation was vague.
- **[EDITOR-FM20]**: a screenshot of Sports Interactive's internal "mini editor", from the FM20 guide of the Italian researchers' community (post #4).
- **[OPINION]**: experience or reasoning with no data.
- **[CHECK]**: arithmetic done for this report on the thread's own figures.

## 1. What the tier does [FM27-SAVE, CARRY-FM24, VIDEO]

| Tier | CA stops at | Social-feed hint |
|---|---|---|
| 1 | 70% of PA | Worried posts about his work ethic, only when an unidentified flag is set |
| 2 | 75% of PA | none |
| 3 | 85% of PA | none |
| 4 | 95% of PA | none |
| 5 | no cap below PA (100%) | Praise: "He's putting the work in, and [club] staff have confirmed as much to me" |

A stored value of 0 means "not rolled yet". The first roll happens at the player's monthly development. [FM27-SAVE, CARRY-FM24]

**Where it is stored.** In an FM27 save, each player's record holds CA as a 16-bit value at +0, PA as a 16-bit value at +2 and the tier as one byte at +7 (caiograco). FM26 has a byte with the same 0 to 5 values in the same place, but his FM26 save was too early to confirm it behaves the same way. In FM24's memory it is at Player+0x263, four bytes after Happiness (LightningFlik). [FM27-SAVE, CARRY-FM24]

**A CA above a new cap is kept.** The opening poster's example: PA 150, tier 4, cap 142.5; he grows to 134; a new contract rolls tier 3, cap 127.5; "his CA stays at 134 CA until he declines or rolls a Tier 4/Tier 5 later on". [VIDEO] The FM20 mini editor shows the same thing for a player with score 17, CA 147 and PA 167. It gives a capped PA of 167 for the fastest tier and 158 for the next. For the three slower tiers it gives 147, his CA, although 85% of 167 is 141.95. 158 is 95% of 167 (158.65) rounded down. [EDITOR-FM20, CHECK]

### Evidence that the caps bind in FM27 [FM27-SAVE]

caiograco compared two saves of one FM27 career 10 months apart. Players who had stopped growing (same tier in both saves, PA unchanged, age 19 to 24, CA unchanged over the 10 months) cluster at their tier's cap:

| Tier | Players | Most common CA/PA | Median CA/PA |
|---|---|---|---|
| 1 | 1,827 | 0.69–0.70 | 0.71 |
| 2 | 5,398 | 0.74–0.75 | 0.75 |
| 3 | 10,771 | 0.84–0.85 | 0.85 |
| 4 | 3,175 | 0.94–0.95 | 0.93 |
| 5 | 882 | 0.99–1.00 | 0.94 |

Growth over the same 10 months against the room left under the cap (same tier in both saves, PA unchanged, age 18 to 25):

| CA against the cap | Players | Mean CA change | Share gaining 3+ |
|---|---|---|---|
| more than 10 above | 3,307 | −0.1 | 1% |
| 2 to 10 above | 5,308 | −0.2 | 2% |
| within 2 | 10,990 | −0.1 | 2% |
| 2 to 5 below | 2,631 | +0.6 | 19% |
| (the screenshot ends here) | | | |

So a player at or above his cap does not grow, and one a few points under it grows a little. The rows for players further below the cap were not seen. The first table counts only players who had stopped growing, so its shares (49% tier 3, 24% tier 2, 14% tier 4, 8% tier 1, 4% tier 5 [CHECK]) are not the shares of all players. Players in tier 5 seldom stop, so they are under-counted. caiograco says the stored value "behaves almost exactly as described above", meaning the posts before his. [FM27-SAVE]

### Evidence from a simulator [CARRY-FM24]

LightningFlik ran FM24's development code in a simulator: a youngster with CA 57 and PA 166, decent mentals, good coaches, lots of match experience and good facilities, five years across 100 seeds. Average CA:

| | Tier 1 | Tier 5 |
|---|---|---|
| 12 months | 88.53 | 97.2 |
| 24 months | 109.54 | 118.1 |
| 36 months | 116.13 | 135.64 |
| 48 months | 116.29 | 147.19 |
| 60 months | 116.44 | 161.17 |

At tier 1 he stops at 116, which is 70% of 166 (116.2) [CHECK]. At tier 5 he is still growing after five years. The two runs also differ before the cap is reached: 88.5 against 97.2 after one year. The thread does not explain that difference. The FM20 guide quoted in post #4 says the value gives "the likely speed" with which a player improves, which would fit, but nothing in the thread tests it.

## 2. How the tier is rolled

### The score

In one development step the game computes a score, clamped to 1–20, and rolls 0–99 against that score's row of a fixed table (LightningFlik). The thread does not say whether the score is rounded before the row is chosen. LightningFlik's order of terms, read from FM24 [CARRY-FM24]:

1. **Personality:** (Ambition + Professionalism + Determination) / 3 − 4.
2. **Training facilities:** + facilities / 4 (at most +5).
3. **Contract flag:** −3 if the player is transfer-listed. Being listed also triggers a new roll.
4. **Morale:** + (morale − 10) / 2.
5. **Club value, 1 to 20:** + (value − 10) / 3. It sits beside training facilities but is not a facility. It drifts with the first team's reputation and sets a new signing's starting morale, "so it looks like club atmosphere".
6. **Relationships,** at most ±5 in all: ±3 for liking or disliking the first-team manager; ±2 for the assistant manager and ±1 for each other staff member on the same senior or youth side; ±1 for each squad teammate.
7. **Captaincy:** +2 for captain or +1 for vice-captain of his own team, "but only with Leadership 9+".
8. **Language:** if he has 0 in the language of the first team's stadium's city, −1 when someone at the club shares one of his languages at level 2 or more and has been there over 100 days (or is staff), and −3 when nobody does.
9. **League or manager standing:** +1 if the first team's league is in some state LightningFlik has not pinned down (possibly an unloaded, view-only league). Otherwise, at a human-managed club, −2 to +2 from a manager-standing value of −100 to 100 (71 in his game, worth +2). AI clubs get nothing from this term.

The opening poster's shorter version, from the video, has terms 1, 2, 4 and 7 without the Leadership condition [VIDEO]. None of these terms has been confirmed in FM27. caiograco's post confirms the tier and its caps, not the score.

**Worked examples from the thread** [VIDEO, CHECK]:

- Professionalism 14, Ambition 12, Determination 12, facilities 14, morale 12, not captain: 8.67 + 3.5 + 1 = 13.17 (the post says 13.16). Tier 3 at 55%, tier 4 at 30%.
- Professionalism 14, Ambition 12, Determination 14, facilities 17, morale 15: 9.33 + 4.25 + 2.5 = 16.08. The poster calls this realistic. Morale of about 15 is held "with an exploit tactic".

### The table [VIDEO; it matches EDITOR-FM20 and CARRY-FM24]

The chance of each tier at each score, from the video's slide (headings 分数 "score" and N档 "tier N"). Every row sums to 100% [CHECK].

| Score | Tier 1 | Tier 2 | Tier 3 | Tier 4 | Tier 5 | Expected cap [CHECK] |
|---|---|---|---|---|---|---|
| 1 | 30% | 60% | 5% | 5% | 0% | 75.0% |
| 2 | 25% | 55% | 15% | 5% | 0% | 76.2% |
| 3 | 20% | 50% | 25% | 5% | 0% | 77.5% |
| 4 | 15% | 45% | 35% | 5% | 0% | 78.7% |
| 5 | 10% | 40% | 45% | 5% | 0% | 80.0% |
| 6 | 9% | 35% | 50% | 5% | 1% | 80.8% |
| 7 | 8% | 30% | 55% | 5% | 2% | 81.6% |
| 8 | 7% | 25% | 60% | 5% | 3% | 82.4% |
| 9 | 6% | 20% | 65% | 5% | 4% | 83.2% |
| 10 | 5% | 10% | 70% | 10% | 5% | 85.0% |
| 11 | 4% | 5% | 65% | 20% | 6% | 86.8% |
| 12 | 3% | 5% | 60% | 25% | 7% | 87.6% |
| 13 | 2% | 5% | 55% | 30% | 8% | 88.4% |
| 14 | 1% | 5% | 50% | 35% | 9% | 89.2% |
| 15 | 0% | 5% | 45% | 40% | 10% | 90.0% |
| 16 | 0% | 5% | 35% | 45% | 15% | 91.2% |
| 17 | 0% | 5% | 25% | 50% | 20% | 92.5% |
| 18 | 0% | 5% | 15% | 55% | 25% | 93.8% |
| 19 | 0% | 5% | 5% | 60% | 30% | 95.0% |
| 20 | 0% | 0% | 5% | 60% | 35% | 96.3% |

"Expected cap" is the average cap over the row's chances: a summary for this report, not something the game uses. The FM20 mini editor's row for score 17 reads 20 / 50 / 25 / 5 / 0 from tier 5 down to tier 1. That is this table's row 17 reversed [EDITOR-FM20, CHECK]. LightningFlik independently says score 20 gives tier 5 "only a 35% chance" [CARRY-FM24].

### When it is rolled again [CARRY-FM24; the opening poster's shorter list agrees]

**Replace mode:** the new roll replaces the old one, so the tier can rise or fall.

- The first roll, at monthly development, while the value is 0.
- A move completes: a transfer, a trade or a loan buy-back clause. The opening poster adds "Player moves on transfer/loan (but not when player returns from loan)".
- A contract starts. The opening poster says the roll is made "on date new contract starts".
- For everyone at the club: any change to the training facilities, and the hiring of a new manager.

**Lower-only mode:** the new value is the lower of the old one and the new roll, so the tier can only fall.

- He is transfer- or loan-listed.
- He goes AWOL.
- A long-term injury or ban (14 days or more, or high severity).
- His personality changes after an event.

The opening poster says these are "frequently" triggered in normal play without the human manager noticing [VIDEO]. LightningFlik's list is from FM24. In FM27, caiograco says only that the value behaves "almost exactly" as described, without listing which triggers he saw. [FM27-SAVE]

## 3. What the thread disputes or leaves open

- **"My edited newgens always reached their PA"** (meanonsunday, post #7) [OPINION]. He gave 15- and 16-year-olds edited to resemble historic players good CA and high Professionalism, Determination and Ambition, with no transfers and one or two new contracts. He suggests a rate limit rather than an absolute cap, perhaps varying with age. The opening poster's reply: there are more re-roll triggers than he listed, and a player held at a low cap resumes growing once a later roll raises it. caiograco's FM27 pile-up at exactly the cap fractions favours an absolute cap. A high score and several re-rolls over a decade could explain the anecdote. That is reasoning, not a test.
- **More match experience seemed to give a lower cap.** In the opening poster's simulator runs, 150 match experience stopped a PA-144 player at about 100 (70%) and 100 match experience at about 108 (75%). LightningFlik then found a fault in his simulator's GUI: it zeroed match experience after the first month instead of repeating it (post #9). The comparison was also between seeds that may have rolled different tiers. **Neither run shows that match experience lowers the cap.** [CARRY-FM24]
- **Coach workload.** The opening poster found that 80% coach workload gave the same final CA as 1%, and that 90% and 100% gave less. LightningFlik found any workload lowered coach effectiveness, from little testing. The opening poster later called his own simulator results inconsistent. **No conclusion.** [CARRY-FM24, OPINION]
- **Whether CA matters in the match engine** beyond the attributes, from an FM10 reverse-engineering, is raised and doubted by the opening poster (post #4). It is off this report's subject, and nothing was concluded.
- **Not covered:** how the tier interacts with age (the thread's FM27 figures are for ages 18 to 25); whether the score is rounded; what morale scale the formula uses; how "club value" and "manager standing" appear in the game; and the rest of post #11.

## 4. What this means for the app

The app's reach for a player of 23 or under (`Reach.estimate`; `docs/notes/engine.md`, "Advisors") grows his ability each season by an amount for his age, scaled for Professionalism, Ambition and Determination, "never above his potential". It is used in Player Removal's young-player advice, the planner's development favour, Scouting's later verdicts and the worth on Contracts.

1. **The reach's ceiling is probably too high.** By this evidence, a player's CA usually stops at 85% or 95% of PA, not 100%. For a young player of PA 91 the ceiling would be about 77 to 86, not 91. For PA 72 it would be about 61 to 68. Every comparison of a young player's reach with a rival's ability would move, and so would the bands built on it: could pass the first choice, close or on course, cover at best. [FM27-SAVE for the caps; the tier's odds are VIDEO]
2. **The tier itself cannot be read.** FMRTE's grids do not carry it. The app could estimate a ceiling from the score instead. It has Professionalism, Ambition and Determination for every player, and Leadership for the captaincy condition. Facilities could be typed once in Settings. Morale, club value, relationships and the manager's standing are not in the paste, and their total can move the score by several points. Two options:
   - **(a) The expected cap for his score**, from the table above, with unknown terms held neutral (morale 10, club value 10, no relationships). It is about 88% to 89% of PA for a player whose Professionalism, Ambition and Determination average 13 to 14, at facilities 14 (score 13 to 13.5).
   - **(b) A range** from the most likely cap to PA, shown as such.
   Either would be this tool's estimate, labelled with the evidence above.
3. **A stall is evidence of his tier.** A player of 24 or under whose CA has not moved for several months, and whose CA/PA sits at about 0.70, 0.75, 0.85 or 0.95, is probably capped at that tier. The app keeps a reading of every player at each import for the jadedness trend. Adding CA and PA to those readings would let it say "growth has stopped at 85% of his potential", which is stronger than any estimate. The readings do not keep CA today.
4. **Listing a young player in the game can only lower his tier.** Being transfer- or loan-listed rolls the tier again in lower-only mode, and takes 3 off his score while listed. Offers already tells the owner not to transfer-list a player for sale (for his value). The same advice holds for a young player loaned out for his development: offer him to clubs directly rather than loan-list him. The loan move itself rolls again in replace mode; returning from loan does not. [CARRY-FM24]
5. **A renewal is a fresh roll.** A new contract rolls again in replace mode on the day it starts. For a young player whose growth has stalled below his PA, a renewal is a chance of a higher cap. For one who is growing well, it is a risk. The best time to renew is when his score is highest: high morale, and captain or vice-captain if his Leadership is 9 or more. Contracts could say this for players of 24 or under; today it judges renewal by worth alone. [CARRY-FM24, VIDEO]
6. **Captaincy can be worth a little for a young player with Leadership 9+.** +2 as captain or +1 as vice-captain matters: at scores 11 to 15 each point adds about 6 percentage points to the chance of tier 4 or 5. It counts only at the moment of a roll. [CARRY-FM24]
7. **Club-wide re-rolls.** A facilities upgrade or a new manager rolls every player again. A facilities upgrade also raises every score by a quarter of a point per level. Nothing for the app to do but know it. [CARRY-FM24]

None of this touches players of 24 and over, except that a player of 24 to 25 can still be held at a cap (caiograco's growth table runs to 25).

## 5. Evidence gaps, and what would close them

- **The score in FM27.** No FM27 test confirms its terms. A reading of the FM27 tier for a few dozen young players at one club, against their Professionalism, Ambition, Determination, morale and the club's facilities, would show whether the table and terms hold. caiograco's updated save reader could do it if published.
- **The rest of post #11**, and any later posts, may hold more FM27 data: the growth of players far below their cap, and re-roll counts between saves. A screenshot of the rest of the thread would close this.
- **Whether FMRTE can show the tier.** A real-time editor reads memory. If FMRTE27 exposes the byte as a column, the app could import it and drop the estimate. Not checked.

## Sources

1. FM-Arena, Guides, Researches and Hints: "The hidden, variable, probabilistic cap to CA growth", started 13 November 2026 by GeorgeFloydOverdosed. Posts #1 to #11 (the last cut off), all dated 13 November 2026. Read from a screenshot supplied by the owner on 30 November 2026, by OCR checked by eye; web address not shown in the screenshot.
   - #1, GeorgeFloydOverdosed: the summary of the bilibili video, the tier table, the formula, the caps, the re-roll triggers, the simulator puzzle and coach workload.
   - #3, mitt: the Progression Factor was known around 2019–2020.
   - #4, GeorgeFloydOverdosed: the FM20 mini-editor screenshot and the FM20 guide's text.
   - #5, LightningFlik: the tier must be stored; any coaching workload lowered coach effectiveness.
   - #6, mitt: the video's tool (Python, open source) read the value for FM24, FM26 and FM27, but its FM27 version predates release and no longer works.
   - #7, meanonsunday: edited newgens reached their PA.
   - #8, GeorgeFloydOverdosed: the simulator's inconsistencies, and that CA does not decline when the tier falls.
   - #9, LightningFlik: the simulator GUI's match-experience fault.
   - #10, LightningFlik: FM24 memory offset, the 100-seed run, the score's terms and the two re-roll modes; links his tool fm24ctl.
   - #11, caiograco: FM27 save files over 12 seasons, the byte's place, the pile-up and growth tables.
2. The bilibili video referred to in post #1, with an AI-translated subtitle file linked there. Not seen; known only through post #1's summary.
