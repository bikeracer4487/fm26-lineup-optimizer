# The save study's changes, the lab's Studies 44 and 45, and a holiday note on the Squad screen: design

Written 3 December 2026. Nothing here is built.

## 1. Intent

The owner measured three game weeks of his own save (`docs/Research/fm27-training-and-recovery-in-the-save.md`). The engine's daily condition is right; its jadedness falls three times too fast, a match adds too little, the sharpness a match gives is too small, and the one Training intensity setting does not match how the game trains (by condition band). He approved the six proposals that came from it. Separately, the lab finished Studies 44 and 45. And he wants to be told, on the Squad screen and hard to miss, when a player is jaded enough to send on a week's holiday.

## 2. What the owner said and decided (3 December 2026)

- **Approved:** P26 to P31 in `docs/notes/proposed-changes-from-research.md`, as written there, with P29 changed as below.
- **"A highlighted message on the squad screen when a player's jadedness gets high enough that I should send them on a week-long vacation."**
  - **When:** the Rest screen's own line. A player needs a holiday when his jadedness is more than `holidayMargin` (200) above his own limit (`restLimitRules`: 200 to 550, usually 400). One rule in both places.
  - **How it looks:** a pink note above the squad table naming each such player, and a "Needs a holiday" tag in his row's Status column.
- **"The next app update should also account for the findings in the latest lab research"**: Studies 44 and 45 (section 6).
- **P29, changed at my proposal and not objected to.** The owner refreshes at full time, so the app already starts from what each man actually lost, substitutes included. Recording substitutions when confirming would only help for a match not refreshed after. What still matters is the planner's assumption about matches to come, so only that changes (section 5.4).
- **Not approved, so not built:** P24 (advice on which role to choose). It is updated with Study 45's six roles and stays the owner's call.

## 3. Goals, non-goals, anti-goals

**Goals**
- The engine's jadedness, sharpness and training follow what the save measured, each figure labelled with its source.
- Settings holds the game's own table of training intensity by condition band, in place of the one Training intensity setting.
- The Squad screen says plainly who needs a week's holiday, and the row shows it.
- The notes, the evidence and P24 say what Studies 44 and 45 found.

**Non-goals**
- Condition's daily curve: the save found it right. Its numbers do not change (section 5.3 says how it is kept the same).
- Recording substitutions or minutes when a match is confirmed (P29 as changed).
- Stamina's match cost and the goalkeeper's load (P31: nothing changes).
- The familiarity cost and the emphasis cells: Study 44 says keep them.
- Role advice (P24).

**Anti-goals**
- The holiday note must never disagree with the Rest screen.
- The Squad screen must not get slower: the note must not wait for the whole advice to be worked out.
- No figure from the owner's save in the repository beyond the counts and fitted figures already in the research document.

## 4. Approaches

The engine's part has one sensible way: new figures in `EngineParameters`, and the one intensity replaced by a table the projection reads each day. Keeping the single setting and fitting one figure to it was set aside: the game has no single intensity, and the save's jadedness differs threefold between bands.

For the holiday note, three looks were shown with mock-ups; the owner chose the first:
- **A note above the table and a tag in the row (chosen).** Hard to miss on opening the screen, and the player is found in the table too.
- A tag in the row only: quiet, easily missed when he is far down the table.
- A note under the top row on every screen: hardest to miss, but it takes room on screens that have nothing to do with it.

## 5. The engine

Every new or changed figure is in `EngineParameters`, labelled `.fm27Measured` with a source naming the owner's save and the research document, or `.derived` where the save had too few rows (this design's call: the save is FM27 measured; the source tells it from the lab). Every rule gets a test where it changes an outcome and one where it does not. The port check (`RatingReferenceTests`) is untouched: nothing here is in the rating core.

### 5.1 Training intensity by condition band (P28)

- **The game's choices** replace `TrainingIntensity` (low, medium, high): No pitch or gym work, Half Intensity, Normal Intensity, Double Intensity (the game's own words, `docs/Research/fm27-training-intensity-by-condition.md`).
- **The bands:** very poor, poor, fair, good, excellent. A player's band on a day is read from the condition he starts it with, against new lines in `EngineParameters`:
  - fair from 0.655, good from 0.757, excellent from 0.860: measured in the save (about 60 players at five refreshes, no overlap);
  - poor from 0.55: derived. No heart below poor was read. The owner's table gives the same choice at very poor, poor and fair, so the guess changes nothing for him.
- **The table** (band to choice) is a plan setting, `PlanSettings`, in place of `trainingIntensity`. Its default is the owner's own: no pitch or gym work at very poor, poor and fair; Normal at good; Double at excellent.
- **The projection** (`FitnessProjection.afterDays`) picks each day's choice from the player's condition at the start of that day, then applies that day's jadedness (5.2). Condition recovery does not depend on the choice (5.3).
- **Every caller** that now passes one intensity (the planner, Rest, Saving players, Rest before the line, the command line) passes the table instead. The command line's `--intensity` takes the table in a short form, or is replaced; the builder's call, kept simple.

### 5.2 Jadedness (P26, P27)

- **A day without a match** (the fixed fall, used for a player whose own rates are not measured) by the day's choice:

  | Choice | A day | Label |
  |---|---|---|
  | No pitch or gym work | −13 | measured in the save (6 rows; few) |
  | Half Intensity | −9.9 | derived: midway between none and normal |
  | Normal Intensity | −6.7 | measured in the save (40 rows) |
  | Double Intensity | −4.4 | measured in the save (631 rows) |

- **The night after a match:** −8, whatever the choice (measured in the save, 93 rows), and no sharpness lost that night, as now. It is the first night after a start in the projection, **and also the plan's first night for the starters of a match played on the plan's first day** (this design's call). The owner refreshes at full time, so a real match is always before the projection starts; without this, every starter's first night would take his band's figure. The starters are those of a confirmed lineup dated the plan's first day whose import already holds it (none of its squads still awaiting an import). Substitutes are not known and take their band's figure.
- **A start:** `jadednessPerMatch` 60 → 80 (measured in the save: +78, 32 rows, for a whole first-team match).
- **Replaced:** `jadednessRecoveryPerDay` (20) and the jadedness half of `trainingIntensityRecovery` go.
- **Rest's days to clear** for a player resting from matches with no measured fall of his own (where it now uses the 20 a day) walk the same daily figures day by day: his band's choice from his projected condition each day (this design's call). Rest says to rest him from matches, and the save measured days under the owner's table, so his training goes on. Rest's evidence for those days names the new figures. `daysToFloor` uses the same walk.
- **A holiday's rate stays** at 50 a day (`holidayJadednessRecoveryPerDay`, carried over from FM26). The save measured no holiday, so nothing replaces it. It sets the days the holiday note and Rest give, not who needs one. Its source gains that the save's day without training is −13, so the figure is unconfirmed.
- **A player's own measured rates** (`JadednessRates`) still replace the fixed figures, as now. `FitnessTrend` and its rules are untouched.
- **Not built:** the steeper fall seen from 100 up (about −10 a day), and youth matches adding less. Both are named in the research document as open.

### 5.3 Condition

- `trainingIntensityRecovery` scaled the daily curve by ×1.2, ×1.0 or ×0.8. The owner's setting was "high", ×0.8, and the save found the curve right at that scale for both normal and double days (453 rows, mean error under 0.1).
- **Change:** the curve's points (`conditionRecoveryPerDay`) are multiplied by 0.8 once and labelled measured in the save, and the scale goes. The projection gives the same condition as today for every player.
- The no-training rows (6 by day, 41 the night after) disagree with each other, so no separate figure is made for them.

### 5.4 A match's length (P29, as changed)

- `assumedMinutes` 90 → 96: second-half stoppage measured at 4 to 8 minutes in the save's five first-team matches, and the lab's starter at full condition plays 93.8 (Study 31). Labelled measured in the save.
- What it changes: the sharpness a planned start gives (5.5). The condition a match costs is a whole-match figure already (`matchConditionCost`, Study 36) and does not change.

### 5.5 Sharpness (P30)

- **The taper** (`sharpnessGainTaper`) becomes the save's fit, 4.34 − 4.12 × sharpness, at these points: 0.50 → 2.28, 0.65 → 1.66, 0.80 → 1.04, 0.90 → 0.63, 1.00 → 0.22. Measured in the save (75 rows). `sharpnessGainPerMinute` stays 0.001 (ZaZ). With 96 minutes, a start from 65% gives about 16 points, as the save measured.
- **A day's loss above 90%:** 0.003 a day (the save: 0.28, 189 rows); 0.005 at 90% and below stays (ZaZ, and the save agrees). Natural Fitness's cut of the loss stays.

### 5.6 What does not change (P31)

`staminaCostPerPoint` and the goalkeeper's `positionConditionLoad`: their sources gain a sentence that the save disagrees on few rows (P31), and their values stay.

## 6. The lab's Studies 44 and 45

- **Study 44 (`docs/app-findings/2026-12-03-familiarity-cost-size.md` in the lab):** `familiarityCost` stays 0.05, held at 5; its source gains "in play, any size from 0.0375 to 0.075 plays the same and smaller sizes lose (Study 44)". The four emphasis cells stay; their source gains Study 44's +0.004 a game (weak).
- **Study 45, Part 0:** the app's role names are already the game's. The note that three differ (in `CLAUDE.md`'s line for the familiarity study and in the proposals) is corrected: the lab's labels differed, not the app's. A role's duty follows from the role; nothing to model.
- **Study 45, Part C:** P24 is rewritten to name the six role effects that hold in both runs (Ball-Playing Centre-Back +0.013, Box-To-Box Midfielder +0.016, False Nine −0.019; out of possession Inside Outlet Winger −0.018, Tracking Winger +0.012, Winger +0.009), and that duty changes nothing. It stays the owner's call.
- A section "Read again on 3 December 2026, after Studies 44 and 45" goes in the proposals note, as before.

## 7. The holiday note on the Squad screen

- **Who:** every player the Rest advice puts at `RestLevel.holiday`, from every squad, whichever squad the table shows, worked out from `Rest.advice` alone for the squads as imported, not from the whole advice report, so the Squad screen opens as fast as now. Loaned-out and injured players are already left out by `Rest.advice`.
- **The note:** a pink note (`WarningNote`) above the squad table, after the squad's other warnings. Its heading and lines are the engine's (`AdvisorText`):
  - heading: "Send on a week's holiday";
  - a line for each player, most urgent first as Rest orders them: "Alfie Potter: jadedness 640, his limit 400." followed by the first of Rest's reasons for him.
- **The tag:** `PlayerStatus` gains a "Needs a holiday" status, shown in the Status column with the others, after them.
- **It goes by itself** when an import shows him under the line. No dismiss.
- **When Rest cannot be worked out** (the engine's parameters have problems, or a player lacks an attribute Rest needs), the note and the tags say nothing, so they never disagree with the Rest screen, which shows its own sentence then.
- **Where the words live:** the heading, the line and the tag's text in `AdvisorText+Rest.swift`.
- **Pictures:** a sample state with one player over the line, light and dark, at the default and the narrow width.

## 8. Settings

- The Training intensity control is replaced by the game's own five rows: a band's heart and name, and a menu of the four choices, like the game's Team Intensity panel (the owner's screenshot of 3 December 2026). Each change re-plans.
- Settings' explanation for it (`AdvisorText.trainingIntensityHelp`) is rewritten from the new figures.
- **The saved settings file** holds the table in place of `trainingIntensity`. A file saved before this is read with the owner's own table, and `trainingIntensity` is dropped (this design's call: one save, and his table is known).

## 9. Checks before the install

- Every test: the engine, `tools/test_app.sh`, the unoptimized app run, and `tools/save_study` (whose forecast uses the engine's projection: its `intensity` argument becomes the table).
- **The comparison on his squad and the captured one,** as before past installs: the five fixtures' plans before and after, which starters change, and Rest's list before and after. Shown to the owner before the install.
- `save-study intervals` and `fit.py` rerun on the stint: the forecast's jadedness error should fall from about −11 a day to near 0, and its sharpness error after a match from −2.7 to near 0.
- The pictures and the scroll check.

## 10. Notes to update

`CLAUDE.md` (a line in the list, test counts), `docs/notes/engine.md` (the projection, Rest, the parameters), `docs/notes/app.md` (the Squad note, Settings), `docs/notes/history.md`, and `docs/notes/proposed-changes-from-research.md` (P24, P25 answered by P28, P26 to P31 built, Studies 44 and 45).

## 11. Calls this design makes, the owner's to change

- The save's figures are labelled FM27 measured, with a source naming the save; the lab's keep theirs.
- The poor band's line (0.55) is a guess, and Half Intensity's −9.9 is midway between none and normal.
- The night after a match counts for the starters of a match played on the plan's first day.
- Rest's days to clear follow the owner's training table, not a day of no training.
- A holiday's rate stays at FM26's 50 a day.
- A settings file saved before this gets the owner's own table.

## 12. Left to the builder

The type names for the choices and the bands; how the command line takes the table; the note's exact layout within the house style; the order of the tasks.
