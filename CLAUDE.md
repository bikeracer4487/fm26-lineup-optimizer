# CLAUDE.md

## What this project is

The FM27 lineup optimizer is a native Mac app for Football Manager 27: SwiftUI, with the selection engine in Swift, for one save on this Mac. It replaced a Python and Electron app for FM26, which was removed from the tree on 1 December 2026 and is at the tag `fm26-final`. The owner judges the work by what the app shows.

## Where the detail is

This file holds the commands and the rules. How each part works, and why, is in three notes, moved there word for word from this file on 30 November 2026. Read the section for the area you are changing before you change it, and keep it up to date when you change a rule:

- `docs/notes/engine.md`: what the engine has built, its test counts, the command line's options, and "How the engine works": Import, Identity, Rating profiles (the goalkeeper's rating among them), the port check, Selection (the picker's current rating among them), Planning, Advisors (Elevens, Depth, Training, retraining by choice, individual training, Rest, Player Removal, young players' reach, importance, opponent's strength, game plans, Mentoring), League table, Scouting, Jadedness trend, a stall, Offers, league points, Contracts and the wage range (who is worth renewing among them).
- `docs/notes/app.md`: the app's package, each screen (the advisor screens, Scouting, Fixtures, Match Selection and Settings in one section; then retraining by choice, individual training, Mentoring, Rest, League, Earlier matches, Offers, the top row's areas and tabs, Contracts), the tests' run times, which pictures were checked for each change, and the scroll check.
- `docs/notes/history.md`: every plan and change in the order built, with what the owner asked, what it showed on the real squad, and the calls that are the owner's to change. Changes built with no plan are recorded only there.

Each area in the notes is one line, some over 20,000 characters, under its own heading or opening with its name in bold. List them with `grep -noE '^ *- \*\*[^*]+\*\*|^#.*' docs/notes/engine.md` and read only the lines you need.

Each plan's closing sections list the decisions that changed during the build and the limits and small faults left. A "this design's call" or "call this plan makes" is the tool's and the owner's to change. When a change ships, add its entry to `docs/notes/history.md` and a line below, put how it works in the notes for its area, and keep this file to commands, rules and pointers.

Design and plans (`docs/superpowers/`), in the order built:

- Design: `specs/2026-11-12-fm27-native-app-design.md`; the look: `specs/2026-11-13-fm27-app-visual-direction.md`
- Engine: `plans/2026-11-12-fm27-engine-foundation.md`
- Planner: `plans/2026-11-13-fm27-planner.md`
- Advisors: `plans/2026-11-13-fm27-advisors.md`
- App, first screens: `plans/2026-11-13-fm27-app-first-screens.md`
- Advisor screens: `plans/2026-11-13-fm27-advisor-screens.md`
- Sale and loan marks: `plans/2026-11-14-fm27-sale-marks.md`, `specs/2026-11-14-fm27-sale-marks-design.md`
- Mentoring: `plans/2026-11-14-fm27-mentoring.md`, `specs/2026-11-14-fm27-mentoring-design.md` (its rules for who influences whom were replaced by the next)
- Mentoring arrows: `plans/2026-11-14-fm27-mentoring-arrows.md`, `specs/2026-11-14-fm27-mentoring-arrows-design.md` (wins over the first mentoring design; section 13a built with no plan)
- Money as FMRTE shows it (no plan): `specs/2026-11-14-fm27-money-as-fmrte-shows-it-design.md`
- Young players' development: `plans/2026-11-14-fm27-young-players-development.md`, `specs/2026-11-14-fm27-young-players-development-design.md`
- League situation and the opponent's squad: `plans/2026-11-15-fm27-league-situation-and-opponent-squad.md`, `specs/2026-11-15-fm27-league-situation-and-opponent-squad-design.md`
- Game plan advice (no plan): `specs/2026-11-15-fm27-game-plan-advice-design.md`
- Scouting: `plans/2026-11-18-fm27-scouting.md`, `specs/2026-11-18-fm27-scouting-design.md`
- League table: `plans/2026-11-19-fm27-league-table.md`, `specs/2026-11-19-fm27-league-table-design.md`
- Earlier matches: `plans/2026-11-20-fm27-earlier-matches.md`, `specs/2026-11-20-fm27-earlier-matches-design.md`
- Jadedness trend: `plans/2026-11-21-fm27-jadedness-trend.md`, `specs/2026-11-21-fm27-jadedness-trend-design.md`
- Scouting's best five and hidden candidates: `plans/2026-11-22-fm27-scouting-best-five-and-hidden.md`, `specs/2026-11-22-fm27-scouting-best-five-and-hidden-design.md` (wins over the first scouting design)
- Who the planner favours for minutes in a lesser fixture (Tasks 7 and 8 of the plan above): `specs/2026-11-22-fm27-minutes-and-development-favours-design.md`
- A young player's reach against a rival's ability (25 November 2026, no plan): `docs/notes/history.md`
- The picker's current rating (26 November 2026, no plan): `docs/notes/history.md`
- Offers: `plans/2026-11-22-fm27-offers.md`, `specs/2026-11-22-fm27-offers-design.md`
- Player Removal's row facts: `plans/2026-11-23-fm27-removal-row-facts.md`, `specs/2026-11-23-fm27-removal-row-facts-design.md`
- Menu, Contracts screen and wage range: `plans/2026-11-25-fm27-contracts-and-wage-range.md`, `specs/2026-11-25-fm27-contracts-and-wage-range-design.md`
- Wages by the year (no plan): `specs/2026-11-27-fm27-wages-by-the-year-design.md` (wins over the money design)
- Who is worth renewing: `plans/2026-11-27-fm27-renewal-worth.md`, `specs/2026-11-27-fm27-renewal-worth-design.md`
- The goalkeeper's rating (28 November 2026, no plan): `docs/notes/history.md`
- Lists that froze while scrolling (29 November 2026, no plan): `docs/notes/history.md`
- Forum research (30 November 2026): ten research documents and the owner's list of proposed changes, `docs/notes/proposed-changes-from-research.md`
- The four-tactic rating profile made the standard (30 November 2026, Part 1 of `specs/2026-11-30-fm27-forum-research-changes-design.md`): `docs/notes/history.md`
- Changes from the forum research (built on 30 November 2026, Tasks 1 to 18; the plan's closing sections list what changed and what is left): `plans/2026-11-30-fm27-forum-research-changes.md`, `specs/2026-11-30-fm27-forum-research-changes-design.md`
- Clean-up (run on 1 December 2026, Tasks 1 to 7; the plan's closing sections list what changed and what is left): `plans/2026-11-30-fm27-clean-up.md`
- One player's condition and sharpness, measured with FM27 Match Lab (`~/Github/Fm-Match-Lab`, a separate clone this project may read): `specs/2026-11-30-fm27-condition-sharpness-lab-study-design.md`. The owner ran it and two more studies (jadedness, position familiarity) on 1 December 2026. The lab writes each finding for this app in its `docs/app-findings/`; what they would change is P11 to P13 in `docs/notes/proposed-changes-from-research.md`. The owner's decision of 1 December 2026: build condition, sharpness and jadedness (P11, P12, built: the next line) before the clean-up, and hold familiarity (P13) for a further lab study, designed in `specs/2026-12-01-fm27-position-familiarity-neighbours-lab-study-design.md`, which the lab ran the same day as its Study 35 (its finding is final, and nothing from it is built or decided). Three more studies were designed the same day: `specs/2026-12-01-fm27-jadedness-and-sharpness-together-lab-study-design.md` (run as the lab's Study 34 and built: the line after next), `specs/2026-12-01-fm27-condition-at-full-time-lab-study-design.md` (the lab's Study 36) and `specs/2026-12-01-fm27-real-swap-lab-study-design.md` (its Study 37); both finished on 2 December 2026 (final). Three further designs were written on 2 December 2026: `specs/2026-12-02-fm27-squad-member-in-any-slot-lab-study-design.md` (the lab's Study 38, final the same day), `specs/2026-12-02-fm27-injuries-in-a-match-lab-study-design.md` (its Study 39, final that day) and `specs/2026-12-02-fm27-attribute-values-in-the-saved-tactic-lab-study-design.md` (its Study 40, final that day); both are built: the last line of this list. The app's rating was scored against Study 38's replays with `tools/lab_scoring`. What the lab found later and what these add is under "The lab's later findings" in `docs/notes/proposed-changes-from-research.md`. The lab's Studies 41 to 43 (3 December 2026: the app's own eleven in play, a man's fit to his role, Stamina with low condition) are read there too, under "Read again on 3 December 2026, after Studies 41 to 43"; nothing from them is built or decided. A further study is designed from them and not yet run: `specs/2026-12-03-fm27-familiarity-cost-size-in-play-lab-study-design.md` (the size of the familiarity cost, and the four cells, as arms of the app's own selection in play)
- Condition, sharpness and jadedness from the lab's measured costs (designed, built and installed on 1 December 2026, Tasks 1 to 7; the owner saw the comparison on the captured squad and his own before the install; the plan's closing sections list what changed and what is left): `plans/2026-12-01-fm27-lab-fitness-costs.md`, `specs/2026-12-01-fm27-lab-fitness-costs-design.md`
- Jadedness as lost sharpness (designed, built and installed on 1 December 2026, Tasks 1 to 5; it replaced the jadedness part of the line above; the owner saw the comparison on the captured squad and his own, and the review's points, before the install; the plan's closing sections list what changed and what is left): `plans/2026-12-01-fm27-jadedness-as-lost-sharpness.md`, `specs/2026-12-01-fm27-jadedness-as-lost-sharpness-design.md`
- Familiarity as a measured cost, the condition a match costs, and who counts as cover (designed and built on 2 December 2026, from the lab's Studies 36 to 38 and the app's scoring of Study 38; the owner chose what to build and what to hold; the plan's closing sections list what changed and what is left): `plans/2026-12-02-fm27-familiarity-cost-condition-loss-and-cover.md`, `specs/2026-12-02-fm27-familiarity-cost-condition-loss-and-cover-design.md`
- Individual training advice: which focus and which two roles to set for each player, on the Training screen's third tab (designed and built on 2 December 2026 while the owner was away, on the best guess the research supports; he checked the three open points of the lists in the game that evening, and "None" as a focus, the Set and Show all buttons, and the date and attribute readings kept with each Set the list of hidden players with Change focus, named roles for outfield players and positions in place of slots were added then with no plan, the design's sections 12 to 14): `plans/2026-12-02-fm27-individual-training-advice.md`, `specs/2026-12-02-fm27-individual-training-advice-design.md`
- Retraining by choice: the Retraining tab's table of every player's rating if natural, its top five and the planner's widened lines (designed and built on 2 December 2026 from the owner's words, no plan): `specs/2026-12-02-fm27-retraining-by-choice-design.md`
- Refresh from FMRTE: one button on the Squad screen that copies the three squads, the league table and the next opponent's squad out of FMRTE's window through macOS Accessibility and imports each, with the build signed by the owner's certificate (designed and built on 2 December 2026, Tasks 1 to 7; a dry run on the owner's save fetched all five; the install and the owner's checks are the plan's Task 8; the plan's closing sections list what changed and what is left): `plans/2026-12-02-fm27-refresh-from-fmrte.md`, `specs/2026-12-02-fm27-refresh-from-fmrte-design.md`
- The condition floor from measured injuries, the role score's share, four emphasis cells and league points (designed, built and installed on 3 December 2026, Tasks 1 to 8, from the lab's Studies 39 and 40 and the app's own scoring of Study 40; the owner made the four decisions and saw the comparison on the captured squad and his own, and the review's points, before the install; the plan's closing sections list what changed and what is left): `plans/2026-12-03-fm27-injury-floor-role-share-and-emphasis.md`, `specs/2026-12-03-fm27-injury-floor-role-share-and-emphasis-design.md`
- Four areas in the top row, and Settings checked against the lab (designed and built on 3 December 2026, Tasks 1 to 7; the owner chose four areas over a sidebar and a Today board, saw the header's pictures before the other screens were moved under it, and chose what to do with three Settings controls; the plan's closing sections list what changed and what is left): `plans/2026-12-03-fm27-four-areas-and-settings-wording.md`, `specs/2026-12-03-fm27-four-areas-and-settings-wording-design.md`
- Training and recovery, measured in the owner's save (designed and built on 3 December 2026, Tasks 1 to 8; the owner chose three game weeks of daily refreshes, Sat 26 January to Sat 16 February 2030 in the game, with a second at full time of each first-team match; the app keeps every import whole as a snapshot and the tool `tools/save_study` scores the engine's fitness forecast against them; the research document and the proposals are written when the stint ends, and reading the slow measures is designed at the season's end; the plan's closing sections list what changed and what is left): `plans/2026-12-03-fm27-training-and-recovery-save-study.md`, `specs/2026-12-03-fm27-training-and-recovery-save-study-design.md`
- The save study's figures in the engine, training by condition band, the lab's Studies 44 and 45, and a holiday note (designed, built and installed on 3 and 4 December 2026, Tasks 1 to 10; the owner approved P26 to P31, asked for a highlighted note on the Squad screen when a player needs a week's holiday, chose the Rest screen's line and a note with a row tag, saw the comparison on his own squad before the install, and chose that Rest counts a jaded player's days with no training; the plan's closing sections list what changed and what is left): `plans/2026-12-03-fm27-save-study-changes-and-holiday-note.md`, `specs/2026-12-03-fm27-save-study-changes-and-holiday-note-design.md`
- Fetch the next five or ten opponents: two buttons on the Squad screen that copy the squads of the next five or ten opponents from their tabs open in FMRTE and read them onto their fixtures, keeping importances set by hand (designed and built on 4 December 2026, Tasks 1 to 5; the owner chose to open the tabs himself over the app typing in FMRTE's search box; the plan's closing sections list what changed and what is left): `plans/2026-12-04-fm27-fetch-next-opponents.md`, `specs/2026-12-04-fm27-fetch-next-opponents-design.md`
- A Loans tab under Transfers: whom to loan out, to which tier of league and with what playing time, from the FM24 match-points code against staying (the youth credit, the owner's measured 6.3 full games), and Player Removal's "Loan for matches" from the same rule (designed and built on 4 December 2026, Tasks 1 to 9, from two research documents, `docs/Research/fm27-loan-playing-time.md` and `docs/Research/fm27-league-level-minutes-and-development.md`; the owner chose England only for a likely first-eleven player not yet home-grown, and the install before the unoptimized run; the plan's closing sections list what changed and what is left): `plans/2026-12-04-fm27-loans-tab.md`, `specs/2026-12-04-fm27-loans-tab-design.md`

## The engine: `LineupEngine/`

A Swift package (Swift 6, macOS 26, Swift Testing, Foundation only): the domain model, the FMRTE clipboard importer, the squad book, the FM27 role catalogue and tactics, the rating core, selection, the planner and the advisors. It has no UI and reads no files itself; it is handed data. Sources are in `Sources/LineupEngine/` (`Import/`, `Model/`, `Roles/`, `Rating/`, `Selection/`, `Planner/`, `Advisors/`, `Parameters/`, `Reporting/` for every sentence, `Resources/` for the rating profiles and tables and the role and training lists), and the command line is `Sources/lineup-cli/main.swift`, with its usage at the top.

Test it with:

    cd LineupEngine && swift test

Run one suite or test with `swift test --filter <name>`. Test output must be clean: no build warnings. The suite has 2,273 tests and takes about three minutes.

Try it on the captured squad. `select` prints the lineup with reasons; `--profile` picks the rating profile: `fm27` the standard (the four-tactic profile since 30 November 2026; `four-tactic` names the same one), `carried-over`, and, for `select` only, `both` (the standard and carried-over, compared, with the ratings that move most):

    cd LineupEngine && swift run -q lineup-cli select \
      --grids Tests/LineupEngineTests/Fixtures/captures/first-team.grids.json \
      --tactic Tests/LineupEngineTests/Fixtures/tactics/sample-4231.json \
      --first-team Tests/LineupEngineTests/Fixtures/captures/first-team.tsv \
      --u21 Tests/LineupEngineTests/Fixtures/captures/u21.tsv --own-club "Oxford City"

Plan the next five fixtures (`--saving 0` turns off saving players for bigger fixtures, `--development 0` the favour to young players):

    cd LineupEngine && swift run -q lineup-cli plan \
      --grids Tests/LineupEngineTests/Fixtures/captures/first-team.grids.json \
      --tactic Tests/LineupEngineTests/Fixtures/tactics/sample-4231.json \
      --first-team Tests/LineupEngineTests/Fixtures/captures/first-team.tsv \
      --u21 Tests/LineupEngineTests/Fixtures/captures/u21.tsv --own-club "Oxford City" \
      --fixtures Tests/LineupEngineTests/Fixtures/plans/sample-fixtures.json \
      --history Tests/LineupEngineTests/Fixtures/plans/sample-history.json --as-of 2026-11-13

Run every advisor:

    cd LineupEngine && swift run -q lineup-cli advise \
      --grids Tests/LineupEngineTests/Fixtures/captures/first-team.grids.json \
      --tactic Tests/LineupEngineTests/Fixtures/tactics/sample-4231.json \
      --first-team Tests/LineupEngineTests/Fixtures/captures/first-team.tsv \
      --u21 Tests/LineupEngineTests/Fixtures/captures/u21.tsv --own-club "Oxford City" \
      --fixtures Tests/LineupEngineTests/Fixtures/plans/sample-fixtures-with-competitions.json \
      --history Tests/LineupEngineTests/Fixtures/plans/sample-history.json --as-of 2026-11-13

`advise` also takes `--standings`, `--league-situation`, `--league-table` with `--league-format`, and (with `plan`) `--fitness-readings`; what each does, and the sample files to try them with, are in `docs/notes/engine.md`, "The command line's options".

Judge players pasted from FMRTE's search grid (`--candidates` is a saved paste, here the captured search of 109 players at other clubs; the captured U21 is the owner's own, so it is left out whole as candidates):

    cd LineupEngine && swift run -q lineup-cli scout \
      --grids Tests/LineupEngineTests/Fixtures/captures/first-team.grids.json \
      --tactic Tests/LineupEngineTests/Fixtures/tactics/sample-4231.json \
      --first-team Tests/LineupEngineTests/Fixtures/captures/first-team.tsv \
      --u21 Tests/LineupEngineTests/Fixtures/captures/u21.tsv --own-club "Oxford City" \
      --fixtures Tests/LineupEngineTests/Fixtures/plans/sample-fixtures-with-competitions.json \
      --history Tests/LineupEngineTests/Fixtures/plans/sample-history.json --as-of 2026-11-13 \
      --candidates Tests/LineupEngineTests/Fixtures/captures/scouting-search.tsv

Tools:

- `tools/capture_fmrte_paste.sh <name>` saves the clipboard and FMRTE's column layouts for the player grids and the standings grids (those with both a `TeamName` and a `Points` column) as a test fixture; `--list-grids` lists the grids it would save and writes nothing. It has not yet been run on a standings paste: `league-table` was rebuilt from the design's appendix, and a real capture should replace it. How each capture was taken: `LineupEngine/Tests/LineupEngineTests/Fixtures/captures/README.md`.
- `tools/make_app_icon.sh` rebuilds the app's icon from its source artwork.
- `tools/lab_scoring/` sets the app's rating against a FM27 Match Lab study (numpy for the scripts). Study 38: `swift run -q lab-scoring <the lab's squads.json> <pieces.json>` rates every player of the lab's squads in every slot with the app's profiles, and `python3 fit.py <pieces.json> <the lab's run folder>` fits the results on those ratings. Study 40: `swift run -c release -q lab-scoring study40 <the lab's run folder> <an output folder>` rates every configuration with the standard profile, and `python3 fit40.py <that folder>` (how well the rating follows the results), `cells40.py` (the multiplier the profile applies at each position, and the best value for a cell) and `worth40.py` (league points a level at the app's positions) read it. Study 42: `lab-scoring study42 <the lab's run folder> <an output folder>` and `python3 fit42.py <that folder>` (the rating and the familiarity cost's size, with men and roles drawn). The lab's files are private to the lab: every path lies outside this repository and nothing from them is committed.
- `tools/save_study/` sets the engine's fitness forecast against the snapshots the app keeps of every import (`snapshots/` beside the app's files) and the study's four hand-written files (`schedules.json`, `matches.json`, `bands.json`, `events.json`, kept in `study/` beside them; their shapes are in `Sources/SaveStudy/StudyFiles.swift`). From `tools/save_study`: `swift run -q save-study check <the app's data folder> <the study folder> <from day> <to day>` names what would spoil the study (a day with no refresh, a date used twice, a match with no refresh after it, a day with no schedule, a name that is no player's); `swift run -q save-study intervals <the app's data folder> <the study folder> <an output folder> [--no-schedules] [--allow-missing-matches]` writes one row for each pair of a player's consecutive readings, with the engine's forecast beside what happened, and stops at a day with no schedule or a match the files do not hold unless told not to; `python3 fit.py <that folder>` prints the fits (numpy; `--self-test` checks them on made-up rows); `backfill` writes the snapshots of an import made before the app kept them. Test it with `cd tools/save_study && swift test` (71 tests). Every path lies outside this repository and nothing from them is committed: the snapshots are the owner's save.
- `swift tools/read_screenshot.swift <image> <out-dir>` reads the text of a long screenshot with the Vision framework (`text.txt`, each line with its y and x in pixels) and cuts it into half-size tiles (`tile-NN.png`) to check it by eye. OCR can misread numbers and tables: check every figure taken from it against the image.

Rules for the engine:

- No silent defaults. A missing column, unknown role, or blank or out-of-range value is an error that names the player and the column.
- Every tunable number for a rating or selection rule lives in `EngineParameters` or a `RatingProfile`, with an evidence label (FM27 measured, FM27 official, FM27 observation, carried over from FM26, derived) and a source. A `Parameter` keeps its value off the stack and is one pointer wide: `EngineParameters` goes down every call by value, and the engine's tests run on small stacks, so keep it small (a test holds it under 1 KB).
- Every rule gets a test where it changes an outcome and a test where it does not.
- The same inputs always give the same lineup: sums run in a fixed order.
- Errors and warnings become plain-words sentences in `Reporting/ErrorDescriptions.swift`; every `switch` over them is exhaustive, with no `default`.

## The app: `LineupApp/`

The Mac app: a second Swift package beside the engine, depending on it by path (Swift 6, macOS 26, SwiftUI and Observation, Swift Testing, no third-party code). Three targets:

- `LineupAppCore`: the app's state and every action, with no views. `AppModel` (observable, on the main actor, split by area into `AppModel+*.swift`) holds the state, saves each change through `Store` as versioned JSON, plans by calling the engine's `Planner` and works out the advice when it is first read after a change. Everything a screen shows that is built from data is worked out here (`*Presentation.swift`), with tests.
- `LineupAppUI`: the SwiftUI views and `Theme`. Views hold layout only.
- `LineupApp`: the few lines that start the app.

Build and test it with:

    cd LineupApp && swift build
    tools/test_app.sh                           # from the repository root: every test, in about two minutes
    tools/test_app.sh --filter ScoutingTests    # one suite or test

`tools/test_app.sh` runs the tests from an optimized build kept in `LineupApp/.build/tests`; use it while working (1,464 tests). `cd LineupApp && swift test` is the unoptimized run, with the assertions an optimized build leaves out. It takes about eight to twelve minutes, longer than a foreground command is given, so run it in the background, and run it once before work is called finished.

Run it:

- `cd LineupApp && swift run LineupApp --sample-data ..` opens it on the engine's captures in a temporary directory. It does not touch real data, the clipboard or FMRTE's file; its Refresh from FMRTE copies from a scripted FMRTE built from the captures.
- `cd LineupApp && swift run LineupApp --fmrte-dry-run --club <name> [--league-tab <name>] [--opponent <name>]` runs Refresh from FMRTE's copies against the real FMRTE (running, with the game loaded and its window on screen; the terminal needs the Accessibility permission) and prints each part's row count or its sentence, whether the clipboard was put back, what FMRTE showed before and after, and the time taken. It imports nothing, touches none of the app's files, reads FMRTE's settings file only to recognise the league table, and prints no row. With `--opponents-only` and `--opponent <name>` given once or more, it copies only those clubs' squads, as Fetch next opponents does, and prints the seconds at each club.
- `tools/build_app.sh`, from the repository root, builds `build/FM27 Lineup Optimizer.app`, checks it can load the engine's resources, closes any open copy of the app and installs the build as `/Applications/FM27 Lineup Optimizer.app`, replacing what is there; if it closed an open copy, it opens the new one. That is the real app: it reads the clipboard and `~/Library/Application Support/FMRTE27/config.json`, and saves under `~/Library/Application Support/FM27 Lineup Optimizer/`. It is signed with the owner's Apple Development certificate, named in the git-ignored `tools/signing-identity` or in `LINEUP_SIGNING_IDENTITY`, so macOS's Accessibility permission (which Refresh from FMRTE needs) survives a reinstall; with neither it signs ad hoc and says so.

Draw the screens without opening a window, from the repository root, on the test script's optimized build (a few minutes; an unoptimized run takes over ten):

    swift run --package-path LineupApp --scratch-path LineupApp/.build/tests -Xswiftc -O -q LineupApp --sample-data "$(pwd)" --pictures "$(pwd)/LineupApp/.build/pictures"

That writes a PNG of every screen and its variants, light and dark. A screen is not done until its pictures have been looked at. The pictures draw buttons as an inactive window would, and a picture does not scroll; judge the real look in the running app, and say what was not checked there. Which pictures were checked for each change is in `docs/notes/app.md`.

Scroll the screens without opening a window (about 45 seconds; run it after changing a screen that scrolls):

    swift run --package-path LineupApp --scratch-path LineupApp/.build/tests -Xswiftc -O -q LineupApp --sample-data "$(pwd)" --scroll-check

It scrolls every list of the sample's screens in the default and the smallest window and exits 0 when every list kept one length throughout, 1 naming those that changed length while only their position changed, and 3 when a position did not settle in 20 seconds.

Rules for the app:

- The engine decides; the app shows. A view never computes a rating, a reason or a rule. Sentences for errors, warnings and reasons are the engine's (`ErrorDescriptions.describe`, and the reasons on picks and omissions), shown as written. Where the engine has no sentence for something, add one to the engine.
- Every word about advice (level names, actions, verdicts, evidence notes and sentences) comes from the engine (`AdvisorText`, `PositionText`, and the reasons on the reports), shown as written. Core holds only plain labels and headings.
- The Training screen ignores a training action within half a second of the end of the last one (`AppModel.trainingActionInterval`): accepting or turning down a card moves the next card's buttons under the pointer, so a double-click would otherwise act on the next player too.
- No lazy stack (`LazyVStack`, `LazyHStack`, a `List`) holds a screen's rows: it estimates its length, and an estimate that changed at every pass froze the app (29 November 2026). A list is a plain stack in a scroll view, headings that must stay in sight use `PinnedHeadingsTable`, and the scroll check passes.
- Logic for a screen lives in `LineupAppCore` with tests. If a view needs an `if` about data, that is a sign it belongs in Core.
- The look is the Tactics board in `docs/superpowers/specs/2026-11-13-fm27-app-visual-direction.md`. Its two typefaces, Bricolage Grotesque and Figtree, ship with their licences in `LineupAppUI`'s resources and are registered when the app starts. Every colour, typeface and measure comes from `Theme`; no view holds a literal colour, font name or measure.
- Nothing the owner reads is an id or a code: slots are "D L" on a token and "left back" in a sentence; fixtures are named by opponent and date.
- A file that cannot be read gives a notice and a fresh start for that file, and the unreadable file is kept aside. Nothing in a test, a picture run or a sample-data run touches `~/Library/Application Support` or the real clipboard.
- Unsaved changes to a tactic are kept in the model until saved or reverted. Only the earliest planned fixture can be confirmed. A confirmed match keeps its load on its starters in later fixtures until their squad is imported again.

## Research

`docs/Research/fm27-*.md` and `docs/Research/fm27_roles.json` are FM27; the other files in `docs/Research/` are FM26. Prefer FM27 evidence. Where it is silent, use the FM26 research and label it as carried over (the owner's rule: a lot carries over between game years). An attribute FM27 tested and found to have no effect is a finding, not a gap.

The owner supplies forum threads as long screenshots to be turned into research documents. The copy attached to the conversation is shrunk too small to read; the full-size file is in `~/Downloads` (`screenshot-<date>-<time>.png`). Read it with `tools/read_screenshot.swift` into the scratchpad, check every number, table and list against the image, and watch for a capture that repeats the page from the top. Keep the transcript out of the repository, since forum posts are not ours to publish: the document summarises them, quotes briefly and says what was not seen. The first was `docs/Research/fm27-progression-tier-ca-cap.md` (30 November 2026).

Every change to the app that the forum research suggests goes in `docs/notes/proposed-changes-from-research.md`, at the owner's request of 30 November 2026. Add to it with each new research document. The owner went through the first ten documents' changes on 30 November 2026 and they were built the same day: what he decided is in `docs/superpowers/specs/2026-11-30-fm27-forum-research-changes-design.md` and the plan that built it is `docs/superpowers/plans/2026-11-30-fm27-forum-research-changes.md`. Q1 stays open.

## The old FM26 app

It is not in the tree. It is at the tag `fm26-final` and on `origin/customizable-tactics`, the same commit; read a file with `git show fm26-final:<path>`.

- A source in `EngineParameters` or a `RatingProfile` that names a `.py` file "(branch customizable-tactics)" means the file there. Those strings are tested; do not reword them.
- What the old Python ran, and what it wrote but never connected, is in the design, `docs/superpowers/specs/2026-11-12-fm27-native-app-design.md`, section 7.
- The port check (`RatingConfiguration.fm26Reference`, `RatingReferenceTests`) holds the rating core to 594 cases the old Python produced. Where they came from, and where the tool that made them is now, is in `LineupEngine/Tests/LineupEngineTests/Fixtures/reference/README.md`.
- The engine-tests rating profile, the standard until 30 November 2026, is no longer a choice. Its loader stays for the tests that use it, and its numbers are the fixture `LineupEngine/Tests/LineupEngineTests/Fixtures/profiles/rating_profile_fm27.json`.

## Data and privacy

This repository is public. Player data and app state never go in it, except test fixtures under `LineupEngine/Tests/LineupEngineTests/Fixtures/`. The only thing taken from `~/Library/Application Support` is FMRTE's column layouts for the player grids and the standings grid, which the capture tool saves beside each fixture; copy nothing else from there. The old app's player files were removed from the tree at the clean-up and remain in the history, which is public. Before a push, look at every unpushed commit, not only the files at the head: a later commit does not remove what an earlier one added.

## Git

Work on branch `fm27-native`. Say why in commit messages. The rewrite stays in this repository (the owner's decision of 1 December 2026): `main` is the Mac app since that day, moved forward to `fm27-native` with no merge commit, and the repository was renamed `fm27-lineup-optimizer` (GitHub redirects the old address; the folder on this Mac keeps the name `fm26-lineup-optimizer`, because Claude Code's memory for the project is filed under the folder's path). When a piece of work is finished and pushed, move `main` forward to it the same way (`git fetch . fm27-native:main && git push origin main`); do not open a pull request unless asked. `origin/customizable-tactics` is the old app's last commit, which the tag `fm26-final` marks; do not delete the branch or the tag: the engine's sources name the branch, and the README, this file and the reference fixtures' note name the tag.
