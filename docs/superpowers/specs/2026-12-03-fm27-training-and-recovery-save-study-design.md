# Training and recovery, measured in the owner's save: design

Written 3 December 2026. Nothing here is built. It is a study run in the owner's own save, not in FM27 Match Lab: the lab replays matches and cannot run the days between them.

## 1. Intent

The lab has measured what happens inside a match. What is left unmeasured happens over days and weeks: the condition a player gets back each day, the sharpness he loses without a match and gains from one, the jadedness a match adds and a day takes off, and, more slowly, how attributes, position familiarity and personality move. The app's figures for these are carried over from FM26 or are its own guesses (section 3).

The owner's save can measure them, because the app already reads every player's figures out of FMRTE at each refresh. This design says what the app must keep, when the owner refreshes, what else he sends from the game, and how the result is read.

## 2. What the owner said and decided (3 December 2026)

- Every coach, physio and medic has maximum attributes, the facilities are at their maximum, and every coaching category has five stars and a "Light" load.
- Training intensity for all three squads is set by condition: no pitch or gym work at very poor, poor and fair condition, normal intensity at good, double intensity at excellent.
- The training schedules differ between the squads (the younger squads have much more physical conditioning), and so do the fixture lists. He takes these to be the last factors the app does not know.
- He chose a daily stint of three game weeks, then match-day refreshes as before. A second stint with two squads' schedules swapped was offered and not chosen; it can be decided after the first is read.
- The app's present state is the import taken just before the match against Mansfield on Sat 26 January 2030. A copy of it is kept (section 6.6).

## 3. What the app holds now

- **Readings.** 37 game days from 14 July 2029 to 26 January 2030, for all 69 players (39 first team, 17 U21, 13 U18): condition, sharpness, jadedness, whether injured, ability and potential (`FitnessState`, `fitness.json`). Nearly all were taken on the morning of a first-team match, so each gap holds one match and three to six days of training. That cannot separate the match from the days.
- **Two refreshes on one day are one reading:** the later replaces the earlier. A reading before a match and one at full time cannot both be kept.
- **Whole records are kept for the last two imports only** (`squad.json`, current and previous). Attributes are kept over time only for players with an individual focus Set, familiarity only for an accepted retraining, personality at intervals for Mentoring.
- **The date is the owner's.** An import is dated `settings.currentDate`, which he moves on the board. A refresh made without moving it is dated the day before.
- **Youth matches are unknown.** The app has the first team's fixtures and confirmed starters. FMRTE's appearance counts (now in the owner's layout) look like senior matches only: 12 of the 13 U18s are at zero. Minutes are not in FMRTE's grid.
- **The figures this study can replace or confirm** (`EngineParameters`):

  | Figure | Now | Evidence now |
  |---|---|---|
  | `conditionRecoveryPerDay` | 12.4% of the gap a day at 70%, 8.1% at 80%, 2.8% at 90% | carried over from FM26 |
  | `naturalFitnessRecoveryPerPoint` | 1.67% a point from 10 | carried over |
  | `trainingIntensityRecovery` | low 1.2, medium 1.0, high 0.8 | carried over |
  | `conditionRecoveryByJadedness` | 1 at 0, 0.832 at 500, 0.574 at 1,000 | FM27 anchors; applied day by day as this tool's own |
  | `sharpnessDecayPerDay` | 0.5 points a day | FM27 measured (ZaZ) |
  | `sharpnessDecayNaturalFitnessPerPoint` | 8% a point | carried over |
  | `sharpnessGainPerMinute`, `sharpnessGainTaper` | 0.1 point a minute; two thirds at 80%, two ninths at 90% | measured; the taper carried over |
  | `jadednessPerMatch`, `jadednessRecoveryPerDay` | 60 and 20 | carried over |
  | `holidayJadednessRecoveryPerDay` | 50 | carried over |
  | the match's condition cost (Study 36) | measured in the lab | checked here in a real save |

## 4. Goals, non-goals, anti-goals

**Goals**

- Every refresh is kept whole and dated from now on, so nothing more has to be remembered to measure the slow things later.
- Three game weeks of daily readings, with a second reading at full time of each first-team match, for all three squads.
- The app's own forecast (`FitnessProjection`) is set against what happened, interval by interval, as `tools/lab_scoring` sets the rating against the lab's results.
- A research document and numbered proposals come back. The owner decides what is built.

**Non-goals**

- Changing any engine figure. That is a later design, written from the findings.
- A screen for schedules or youth fixtures. They are transcribed from the owner's screenshots into the study's private files.
- Measuring the rest limits by age and Injury Proneness. Three weeks hold a handful of injuries; they are listed and counted, with no rate drawn.
- The slow measures' analysis (attributes, familiarity, personality, ability). The data are kept from now; the reading is designed when a season's worth exists.

**Anti-goals**

- Nothing from the owner's save goes in this public repository: the research document gives counts and fitted figures, no player and no row.
- The app must not start or refresh noticeably slower.
- The plan and the jadedness trend must not behave differently because the snapshots are kept.

## 5. Approaches

**How much refreshing**

| | What it gives | Cost |
|---|---|---|
| **Daily for three weeks, and at full time (chosen)** | About 1,400 player-days under three schedules; the match apart from the night after it and from each training day | A date move and a refresh each game day |
| Match days only, plus full time | The match's cost in the save and the average recovery between matches | Least effort; cannot tell one day or one session from another |
| Daily, then a second stint with schedules swapped | Also separates the schedule from the players' age | Six weeks, and it changes real training |

The U18s are both the youngest and on the heaviest physical schedule, so the chosen stint cannot say which of the two causes a difference between squads. The swap is the answer if the first reading shows a difference worth explaining.

**Where whole refreshes are kept**

- **One file for each import in a folder (this design's call).** Written once, never read by the app, so launch and saving are as fast as now.
- One growing file through `Store`. It would be loaded at every launch and rewritten whole at every refresh: 27 MB after a season.
- Widening `FitnessReading`. It mixes the trend's data with an archive, and the trend thins its readings after 120 days.

## 6. The design

### 6.1 The app keeps every import whole

- At each import of a squad (`importSquad`), after the book is updated, the app writes a snapshot file under `snapshots/` in its data directory (the same directory `Store` is handed, so a test, a picture run and a sample-data run write to their temporary directories and never to `~/Library/Application Support`).
- A snapshot holds: a version, the squad, the day (`settings.currentDate`), its order among that day's snapshots of that squad (1, 2, ...), the real clock time it was taken, the fixtures of the confirmed lineups still awaiting that squad's import (as `FitnessReading.includes`), and the squad's players as imported, whole (`Player`, with familiarity and FMRTE's extra columns).
- The file is named by day, squad and order, so a second refresh on one day is a second file and replaces nothing.
- The app never reads, thins or deletes a snapshot. A whole refresh of 69 players is about 275 KB; a season of them is about 30 MB.
- A snapshot that cannot be written gives a notice and the import goes on.
- The opponent's squad and the league table are not snapshotted.
- **The fitness readings and the trend stay as they are:** a second refresh on a day still replaces the first there. Daily readings are within the trend's 1 to 14 days and need no change. What changes is the owner's routine, not the code: on a match day the trend's reading is now the full-time one, so the match falls in the day before's interval and the night after it is an interval with no start.
- **A forgotten date is made visible.** Refresh's heading says when the refresh is not the first of its date, for example "Refreshed for Sat 26 Jan, the second time that day". At full time that is expected; on any other day it tells the owner the date was not moved.

### 6.2 What the owner does in the game

**The stint: Sat 26 January to Sat 16 February 2030** (first-team matches on 26 and 30 January and 2, 9 and 16 February).

- **Each game day:** at the first stop of the day, move the app's date to that day and press Refresh. Do this before a match if there is one.
- **A first-team match day:** confirm the lineup in the app before the match, as now, then refresh again at full time, before pressing Continue. The order matters: a lineup confirmed after the full-time refresh would wait for another import (`confirm` marks every squad as awaiting one), so the plan would charge the match to its starters a second time and the next morning's reading would count a match in a night that had none. This is a rule for the owner, not a change to the app (this design's call); `check` names a match where the full-time snapshot does not list the fixture among those it includes.
- **A day the game does not stop on** is left out. Two days between readings are still used.
- **Change nothing about training:** no schedule, intensity rule or staff. Pick teams, rest players and set individual focuses as he would anyway.
- The stint ends with the full-time refresh on 16 February.

**After the stint:** refresh on match days as before, with the full-time refresh kept as a habit where it is no trouble, through the end of the season (the last fixture is 4 May 2030) and pre-season.

### 6.3 What the owner sends from the game

Once, before or early in the stint:

- A screenshot of each squad's training calendar, and whether each schedule is fixed or the assistant's and changing by the week. If it changes, one each week of the stint. If the calendar does not show what a session does to condition, fatigue and sharpness, one screenshot of each different session's description.
- The U21 and U18 fixture lists.
- One squad-list screenshot for each squad with the condition hearts showing, taken at the same moment as a refresh on the morning after a match (27 January), when the bands differ most. It gives the condition figures of the five bands the intensity rule is set by.

During the stint:

- After every match of any squad, a screenshot showing who played and when each substitution was made.
- Any player sent on holiday or rested by hand, with the days.
- At the end, a screenshot of the injury list for the three weeks.

### 6.4 The study's private files

Kept in `study/` beside the app's files, outside the repository, written by hand from the screenshots (read with `tools/read_screenshot.swift`, every figure checked against the image):

- `schedules.json`: each squad's sessions for each day of the stint: the name as the game gives it, the game's group for it (physical, recovery, rest, match preparation and so on), and what the game says the session does to condition, fatigue and sharpness where the calendar shows it.
- `matches.json`: each match of each squad: the day, each player's minutes, and his position where the screenshot shows it. A first-team starter's position is also in the confirmed lineup (`history.json`), which the tool reads and which wins where the two differ.
- `bands.json`: each player's condition band at the named snapshot.
- `events.json`: holidays, rest by hand and injuries: the player, the days and, for an injury, whether in training or a match.

### 6.5 The tool: `tools/save_study/`

Built like `tools/lab_scoring`: a small Swift package that depends on the engine by path, and Python scripts (numpy) that read what it writes. Every path is an argument and lies outside the repository.

- **`check`** lists each day's snapshots for each squad and names what is missing or odd: a day with none, a date used twice outside a match day, a match with no minutes, a day with no schedule. Run after the third day of the stint, so a fault in the routine is caught early, and again at the end.
- **`intervals`** pairs each player's consecutive snapshots and writes one row for each pair: both ends' condition, sharpness and jadedness, his age, Natural Fitness, Stamina and Injury Proneness, his squad, the days between, his minutes in any match between, each day's sessions, the intensity his band gave him, and **the engine's own forecast of the later end from the earlier**, with the fixed figures and the Settings intensity as the app has it. There are two forecasts, since `afterMatch` takes a position and assumes a full match:
  - **As the app plans today:** a first-team starter in the confirmed lineup gets a full match at his slot's position (`afterMatch`), then the days (`afterDays`). Everyone else gets the days only: the app knows no substitute and no youth match. Its error is what the app gets wrong now, and the row's minutes show how much of that is a starter taken off or a man it did not know had played.
  - **With the match known:** any player with minutes and a position in `matches.json` gets a full match at that position. A player with minutes and no position has none.
- An interval is one of: **a match** (morning to full time, first team), **the night after** (full time to the next morning), **a day** (morning to the next morning, no match for him), **a youth match and its night** (the U21s and U18s have no full-time reading), or **several days** (a day was skipped).
- Left out of a fit, and counted: a player injured or on holiday at either end; for jadedness, either end at −500; for recovery, a later end at 100% (he recovered at least that much); for sharpness, either end at 100%.
- **The fits**, each with its count and standard error, and "too few" under 30 intervals (this design's call):
  1. Condition on the mornings one, two, three and four days after a match, by minutes played.
  2. A day's condition change by the condition he started it with, then by Natural Fitness, the intensity his band gave, the day's sessions, and jadedness.
  3. The match's condition cost by minutes, position and Stamina, beside Study 36's figures (players with a position only).
  4. Sharpness: a day's change without a match by level, Natural Fitness and the day's sessions; a match's gain by minutes and level.
  5. Jadedness: a match's addition by minutes, age, Natural Fitness and Stamina; a day's change by the intensity given and the day's sessions.
  6. Each forecast's error for each of the three figures, by interval kind and by days ahead.
- **How a day's sessions enter a fit (this design's call):** not by name. About 63 squad-days, fixed within each squad, cannot carry a term for each session. A day is described by how many of its sessions fall in each of the game's groups, and the groups used are settled once the three calendars are seen. The rows keep the sessions as recorded, so a fit can be redone on another grouping.
- Injuries are listed by cause and counted.

### 6.6 The refreshes made before this is built

The import of the morning of 26 January is copied as `squad.before-mansfield-2030-01-26.json` and `fitness.before-mansfield-2030-01-26.json` beside the app's files. The owner refreshes at full time with the app as it is and then holds the game there until the app's part is installed; `squad.json` then holds the morning as previous and full time as current.

- **The app's part is built and installed first** (6.1), and the tool after, so the owner waits for the first only.
- **A one-off command of the tool, `backfill`,** writes the two snapshots the app did not: the morning from the copy (order 1) and full time from `squad.json`'s current (order 2), both dated 26 January. Each one's included fixtures come from the 26 January readings (the copy's for the morning; the app's `fitness.json`, less the morning's, for full time), and its clock time from its file's. It refuses to overwrite a snapshot.
- If the owner played on before the install, whole records between are lost; the fitness readings are still kept daily, the fits for condition, sharpness and jadedness lose nothing, and `backfill` writes what `squad.json` still holds.

### 6.7 What comes back

- When the stint ends: `docs/Research/fm27-training-and-recovery-in-the-save.md` (the setup, the counts, the fits, what was not seen), and its proposals added to `docs/notes/proposed-changes-from-research.md`. Whether a figure from one save, under this setup, is labelled measured or observation is settled in the design that builds it.
- At the season's end and again after pre-season: a second design for reading the slow measures from the snapshots.

## 7. Limits

- **One save and one setup.** Maximum staff and facilities and the owner's intensity rule. The figures are for this save, which is what the app is for.
- **Squad and age move together** (section 5).
- **The intensity a player trained at is inferred** from his band in the morning; the game may judge the band at another moment.
- **A day the game does not stop on is not read.** If most days are skipped the daily fits thin out; `check` shows it by the third day.
- **Condition is censored at 100%, jadedness at −500.** Most of what recovery shows is in the first days after a match.
- **Substitutes' and youth players' minutes rest on screenshots.** A missed one leaves that match's intervals out.
- **Five first-team matches** give about 70 match intervals: enough for the cost by minutes, thin for position by Stamina.

## 8. Left to the builder

- The snapshot's file name and whether its JSON is compact.
- The tool's command names and the split between Swift and Python.
- The exact wording of the refresh heading, in the house style.
- The shape of the four private files.

## 9. How it is checked

- Tests: an import writes one snapshot with every field; a second on the same day is a second file with order 2; a failed write gives the notice and the import succeeds; the heading says "the second time that day" only then; no test writes outside its temporary directory.
- The tool's tests run on a small made-up set of snapshots, not the owner's.
- `tools/test_app.sh`, the unoptimized run once, and the engine's tests if the engine is touched.
- On the owner's data: `check` after the third day and at the end.

## 10. Notes to update when built

`CLAUDE.md` (a line in the list, and the tool under Tools), `docs/notes/app.md` (the snapshot under Refresh and the Squad screen), `docs/notes/history.md`.
