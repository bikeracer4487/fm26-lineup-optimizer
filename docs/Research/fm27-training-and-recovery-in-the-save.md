# FM27 training and recovery, measured in the owner's save

Measured 3 December 2026 (real time), over 26 January to 16 February 2030 in the game. Label: **(s)**, measured in the owner's own save with FM27 as he plays it. The figures hold for this save and this setup, which is what the app is for. Every figure is a count, a mean or a fitted coefficient; no player is named and no row is kept here, since the readings are the owner's save. The study's design is `docs/superpowers/specs/2026-12-03-fm27-training-and-recovery-save-study-design.md`; the tool is `tools/save_study`.

## Setup

- **Staff and facilities:** every coach, physio and medic at maximum attributes, facilities at maximum, five stars and a "Light" load in every coaching category.
- **Training intensity by condition band, for all three squads:** no pitch or gym work at very poor, poor and fair condition, normal intensity at good, double at excellent.
- **Schedules:** the owner's own, different between squads (the youth squads with more physical conditioning). The calendars were not transcribed, so nothing below is split by session.
- **Readings:** the app kept every refresh of the three squads whole (69 players). The owner refreshed once a game day and again at full time of every first-team match. He recorded the game's clock for most refreshes.
- **Matches:** five first-team matches and six youth matches (U21s three, U18s three). Line-ups were read from the game's match screen: minutes, who came on and went off.
- **Rows:** 1,712 pairs of consecutive readings of a player. 1,254 used: 324 rows of players out on loan and 134 of injured players were left out. 55 players in the rows used.

## How the game's day runs

- **The day's update is applied between 22:00 and midnight.** Nothing moved for any of 51 available players between 00:00 and 14:00 on one day, or for any of 40 between the first pause and kick-off on another. Between 08:00 and midnight on a third, 47 of 50 changed. Three days after three matches, players read at 09:00, 09:00 and 22:00 had all had exactly one night's update. So any refresh up to 22:00 reads the start of that day. (s)
- **The condition hearts are bands of the stored condition**, with no overlap in about 60 players read at five refreshes: poor up to 65%, fair from about 65.5%, good from about 75.7%, excellent from about 86.0%. (s) The hearts on a match screen show condition at the moment the screen is opened, not at full time.
- **Youth sides are filled out with players the game supplies**, who are in no squad. About half of each youth line-up.
- **FMRTE's appearance counts are senior matches only.** They rise for a loaned player's matches at his loan club and not for a youth match.
- **Second-half stoppage can be estimated from the distances the substitutes ran:** about 4, 7, 6, 7 and 8 minutes in the five first-team matches. First-half stoppage is not counted.

## Condition

| | Rows | Measured | The engine now | Label |
|---|---|---|---|---|
| A day with no match, double intensity (excellent) | 413 | +1.3 points (SE 0.04) | within 0.1 (SE 0.02) | (s) |
| A day with no match, normal intensity (good) | 40 | +5.5 points (SE 0.25) | within 0.0 (SE 0.21) | (s) |
| A day with no match, no training (fair and below) | 6 | +10.8 points (SE 1.1) | 2.4 too low (SE 1.0) | (s), few rows |
| The night after a match, no training | 41 | +5.7 points (SE 0.26) | 3.8 too high (SE 0.27) | (s) |
| The night after a match, normal | 26 | +5.9 points (SE 0.27) | 1.0 too high (SE 0.29) | (s) |
| The night after a match, double | 26 | +1.9 points (SE 0.21) | within 0.2 | (s) |

- **Over every day with no match (696 rows), the engine's forecast is off by 0.0 on average and 0.3 a row.** Over gaps of two and three days (103 rows), it is 0.8 too high. The daily curve, carried over from FM26 and scaled by the app's single intensity setting ("high"), is right for this save.
- **The fitted day (461 rows):** a day gives back 0.256 of the gap to full condition (SE 0.010), plus 0.055 points for each Natural Fitness point above 10 (SE 0.009). No training adds 3.2 points (SE 0.29) and double intensity takes off 1.2 (SE 0.16), against normal. Each 1,000 of jadedness takes 0.4 points off the day (SE 0.2).
- **Condition on the mornings after a match of 60 minutes or more:** 79.8% one day after (86 rows), 88.8% two days after, 90.4% three days after, 95.2% four or more. Under double intensity a player near the excellent line stops climbing quickly.

## A match's condition cost

| | Rows | Measured | The engine now | Label |
|---|---|---|---|---|
| Outfield, played 84 minutes or more, first team | 32 | 23.5 points (SE 0.5) | 2.3 too low (SE 0.5) | (s) |
| Outfield, played 84 or more, U21s | 13 | 23.7 points (SE 1.9) | no forecast (no position) | (s) |
| Outfield, played 84 or more, U18s | 20 | 27.2 points (SE 0.6) | no forecast | (s) |
| Starters taken off between 60 and 83 minutes | 18 | 17.3 points (SE 0.6) | 4.6 too high (SE 0.7) | (s) |
| Substitutes, under 60 minutes, per 90 | 30 | 14.1 points per 90 (SE 1.8) | none: the app counts no substitute | (s) |
| Goalkeepers, whole match | 5 | 10.0 points (SE 0.5) | 4.9 too low (SE 0.5) | (s), few rows |

- **The fitted outfield cost (50 first-team rows with a position):** 22.7 points for each 90 minutes played, stoppage included (SE 0.8). **Stamina made no difference:** −0.18 points a point above 10 (SE 0.23). The engine takes 0.6 points a Stamina point (2.5%, FM27 Match Lab, Study 36).
- **The engine is right on the average and wrong at both ends,** because it gives every starter a whole match and nobody else any. Its mean error over the first team's matches is +0.2 (55 rows), made of 2.3 too little for those who finished and 4.6 too much for those taken off at about 70.
- **As the app plans today** (a confirmed lineup's starters only), its condition after a match is 8.9 points too high on average (123 rows), since substitutes and youth matches are not counted.
- The lab measured the outfield average at 23.7 points (Study 36). The save agrees for a whole match.

## Jadedness

| | Rows | Measured | The engine now | Label |
|---|---|---|---|---|
| A day with no match, double intensity | 631 | −4.4 (SE 0.15) | −16 | (s) |
| A day with no match, normal | 40 | −6.7 (SE 0.6) | −16 | (s) |
| A day with no match, no training | 6 | −13.0 (SE 1.5) | −16 | (s), few rows |
| The night after a match | 93 | −8.0 (SE 0.2) | −16 | (s) |
| A day, starting at 100 or more | 76 | about −10 | −16 | (s) |
| A first-team match, outfield, 84 minutes or more | 32 | +78 (SE 3) | +60 | (s) |
| A youth match, outfield, 84 or more, aged 15 to 18 | 41 | +28 (SE 1) | +60 | (s) |
| A youth match, outfield, 84 or more, aged 22 and over | 5 | +74 (SE 8) | +60 | (s), few rows |
| Goalkeepers, whole match | 5 | +57 (SE 7) | +60 | (s), few rows |

- **The engine's day is three times too generous.** Its forecast of a day's jadedness is 11.1 too low on average (696 rows), and 30 too low over three days. The figures it uses (60 a match, 20 a day scaled by intensity) are carried over from FM26.
- **A day's fall is larger at higher jadedness:** about −4 below 100, about −10 from 100 up. (s)
- **A first-team match adds more than a youth match** to the same young players: 74 (12 rows) against 28 (41 rows) for those aged 15 to 18 who played 84 minutes or more, with the same condition lost. Older players in a youth match gained as much as in a first-team match (5 rows). Whether it is the match or the age is not settled by 46 rows of youth players.
- **Matches close together add more:** a first-team starter's gain was 84 after three or four days, 74 after five to seven and 71 after eight or more (5 to 13 rows each). Not yet a finding.
- The app's own jadedness trend, measured from readings, replaces the fixed figures for a player with enough of them. Daily refreshes give it far more readings than match-day ones.

## Sharpness

| | Rows | Measured | The engine now | Label |
|---|---|---|---|---|
| A day with no match, from 60% to 90% | 291 | −0.5 a day | −0.5 (FM27 measured) | (s) |
| A day with no match, from 90% | 189 | −0.28 a day (SE 0.03) | −0.5 | (s) |
| A match of 60 minutes or more, from 60% to 80%, per 90 | 10 | +13.0 (SE 1.8) | about +7 to +9 | (s) |
| The same, from 80% to 90% | 9 | +6.8 (SE 0.8) | about +6 to +2 | (s) |
| The same, from 90% | 31 | +3.2 (SE 0.35) | about +2 | (s) |
| A youth match and the night after, from 60% to 80%, per 90 | 10 | +16.1 (SE 2.0) | about +7 to +9 | (s) |

- **The fitted gain for each minute played (75 rows):** 0.434 points less 0.412 times the starting sharpness (SEs 0.025 and 0.031). About 15 points for 90 minutes from 65%, 6 from 90%, 2 from 100%.
- **As the app plans today, its sharpness after a match is 2.7 too low (123 rows).** On the first team's starters, near full sharpness, it is within 0.3.
- **No sharpness is lost the night after a match** (93 rows), as the engine has it.

## Not seen

- **Training sessions.** The calendars were not transcribed, so nothing is split by session or by schedule, and the youth squads' heavier physical work is not separated from their age.
- **Injuries.** None was recorded by cause; the injury list was not read. Nothing here bears on the rest limits by age and Injury Proneness.
- **Very poor condition.** No heart below poor was read, so the line between very poor and poor is not known.
- **The slow measures.** Attributes, position ratings, personality and ability are kept in every snapshot from 26 January 2030 and are not read here.
- **First-half stoppage**, and stoppage in matches with too few substitutes to estimate it (youth matches were given 3 minutes where the distances did not settle it).
- **Three days were skipped** (4, 11 and 12 February), when the game did not stop. The gaps they leave are used as two- and three-day rows.
