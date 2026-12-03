# FM27 Lineup Optimizer

> A native Mac app that picks the starting eleven for Football Manager 27 fixtures and gives a reason for every pick and omission.

## Contents

- [What it is](#what-it-is)
- [Screens](#screens)
- [Requirements](#requirements)
- [Build and install](#build-and-install)
- [Try it without a save](#try-it-without-a-save)
- [The command line](#the-command-line)
- [Repository layout](#repository-layout)
- [Development](#development)
- [Where the numbers come from](#where-the-numbers-come-from)
- [The old FM26 app](#the-old-fm26-app)
- [License](#license)

## What it is

A SwiftUI app for one save on one Mac. It was built for its author's own use and is published as it stands.

- **Squad data comes in by copy and paste.** You copy player rows from [FMRTE](https://www.fmrte.com) 27's grids, and the app reads the clipboard and FMRTE's own column layout. It reads nothing from the game itself and changes nothing in it.
- **It plans the next fixtures together, not one at a time.** Each player's condition, match sharpness and jadedness are projected forward, so a player can be saved for a bigger match and a tired one rested before he needs to be.
- **Every pick and every omission has a reason,** in plain words, and so does every piece of advice.
- **Every number says where it came from.** A measurement in FM27, a figure carried over from FM26, or the tool's own estimate are labelled as such.

## Screens

The top row has four areas, each with its screens as tabs, and Settings.

Match day:

- **Match Selection:** the planned eleven for each fixture, with reasons. You can choose a player for a slot or rule one out, and confirm the lineup you played.
- **Fixtures:** the matches to plan, each with its opponent, date, importance, competition and venue, and the matches already played.
- **League:** the league table, pasted from FMRTE, and what the club is playing for.
- **Rest:** who needs a rest, and how each player's jadedness is moving.

Squad:

- **Players:** paste the first team, the under-21s and the under-18s, and see who was read and any warnings.
- **Tactics:** your formations, with each slot's role in and out of possession.
- **Elevens:** the first and second elevens for a tactic.
- **Depth:** the cover at each slot.

Training:

- **Retraining:** who is worth retraining to which position.
- **Mentoring:** mentoring groups.
- **Individual:** which focus and roles to set for each player.

Transfers:

- **Scouting:** players pasted from FMRTE's search grid, judged against what the squad needs.
- **Player Removal:** who to move on, and why.
- **Contracts:** who is worth renewing, and a wage range for each.
- **Offers:** offers received for your players, with advice on each.

## Requirements

- macOS 26 on Apple Silicon
- A Swift 6 toolchain (Xcode, or the command-line tools)
- [FMRTE](https://www.fmrte.com) 27, to use it on your own save
- No third-party packages

## Build and install

From the repository root:

```bash
tools/build_app.sh
```

It builds the app, checks that the build can load its own resources, closes any open copy, and installs it as `/Applications/FM27 Lineup Optimizer.app`. The app is signed for the Mac it was built on only.

The app keeps its data in `~/Library/Application Support/FM27 Lineup Optimizer/`, and reads FMRTE's column layout from `~/Library/Application Support/FMRTE27/config.json`.

## Try it without a save

```bash
cd LineupApp
swift run LineupApp --sample-data ..
```

This opens the app on the squad captured in the test fixtures, in a temporary directory. It does not touch real data, the clipboard or FMRTE's file.

## The command line

The engine has a command-line tool, `lineup-cli`, which runs on the same captured squad. Each command prints what it read, then its result with reasons. Each example below starts from the repository root.

Pick one lineup (`--profile` picks the rating profile: `fm27` is the standard, `carried-over` the FM26 weights, and `both` compares them):

```bash
cd LineupEngine && swift run -q lineup-cli select \
  --grids Tests/LineupEngineTests/Fixtures/captures/first-team.grids.json \
  --tactic Tests/LineupEngineTests/Fixtures/tactics/sample-4231.json \
  --first-team Tests/LineupEngineTests/Fixtures/captures/first-team.tsv \
  --u21 Tests/LineupEngineTests/Fixtures/captures/u21.tsv --own-club "Oxford City"
```

Plan the next five fixtures:

```bash
cd LineupEngine && swift run -q lineup-cli plan \
  --grids Tests/LineupEngineTests/Fixtures/captures/first-team.grids.json \
  --tactic Tests/LineupEngineTests/Fixtures/tactics/sample-4231.json \
  --first-team Tests/LineupEngineTests/Fixtures/captures/first-team.tsv \
  --u21 Tests/LineupEngineTests/Fixtures/captures/u21.tsv --own-club "Oxford City" \
  --fixtures Tests/LineupEngineTests/Fixtures/plans/sample-fixtures.json \
  --history Tests/LineupEngineTests/Fixtures/plans/sample-history.json --as-of 2026-11-13
```

Run every advisor:

```bash
cd LineupEngine && swift run -q lineup-cli advise \
  --grids Tests/LineupEngineTests/Fixtures/captures/first-team.grids.json \
  --tactic Tests/LineupEngineTests/Fixtures/tactics/sample-4231.json \
  --first-team Tests/LineupEngineTests/Fixtures/captures/first-team.tsv \
  --u21 Tests/LineupEngineTests/Fixtures/captures/u21.tsv --own-club "Oxford City" \
  --fixtures Tests/LineupEngineTests/Fixtures/plans/sample-fixtures-with-competitions.json \
  --history Tests/LineupEngineTests/Fixtures/plans/sample-history.json --as-of 2026-11-13
```

Judge players pasted from FMRTE's search grid:

```bash
cd LineupEngine && swift run -q lineup-cli scout \
  --grids Tests/LineupEngineTests/Fixtures/captures/first-team.grids.json \
  --tactic Tests/LineupEngineTests/Fixtures/tactics/sample-4231.json \
  --first-team Tests/LineupEngineTests/Fixtures/captures/first-team.tsv \
  --u21 Tests/LineupEngineTests/Fixtures/captures/u21.tsv --own-club "Oxford City" \
  --fixtures Tests/LineupEngineTests/Fixtures/plans/sample-fixtures-with-competitions.json \
  --history Tests/LineupEngineTests/Fixtures/plans/sample-history.json --as-of 2026-11-13 \
  --candidates Tests/LineupEngineTests/Fixtures/captures/scouting-search.tsv
```

Every option is listed at the top of [`LineupEngine/Sources/lineup-cli/main.swift`](LineupEngine/Sources/lineup-cli/main.swift).

## Repository layout

```
LineupEngine/                  the engine: a Swift package with no user interface, handed its data
  Sources/LineupEngine/
    Import/                    FMRTE clipboard importer, grid detection, squad book
    Model/                     players, positions, attributes
    Roles/                     FM27 role catalogue and tactics
    Rating/                    rating engine and rating profiles
    Selection/                 fitness factors, risk rules, assignment solver, lineup selector
    Planner/                   the plan across fixtures, projected fitness, saving players
    Advisors/                  elevens, depth, training, rest, removal, scouting, offers, contracts, league
    Parameters/                every tunable number, with its evidence label and source
    Reporting/                 every sentence the engine says
    Resources/                 the role list, the standard rating profile and the FM26 rating tables
  Sources/lineup-cli/          the command-line tool
  Tests/LineupEngineTests/     tests and fixtures (captured pastes, tactics, reference cases)
LineupApp/                     the Mac app: a second Swift package that depends on the engine
  Sources/LineupAppCore/       the app's state and every action, with no views
  Sources/LineupAppUI/         the SwiftUI views
  Sources/LineupApp/           the few lines that start the app
docs/superpowers/              the designs (specs/) and the plans they were built from (plans/)
docs/notes/                    how each part works and why, and the history of the build
docs/Research/                 FM27 research, and FM26 research used where FM27 is silent
docs/new-research/             more FM26 research, from the old app's design (with docs/player-data-extraction-research.md)
tools/                         build_app.sh, test_app.sh, capture_fmrte_paste.sh,
                               make_app_icon.sh (with make_app_icon.swift), read_screenshot.swift
```

## Development

Each from the repository root:

```bash
(cd LineupEngine && swift test)      # the engine's tests
tools/test_app.sh                    # the app's tests, from an optimized build
(cd LineupApp && swift test)         # the app's tests unoptimized: slower, with every assertion
```

Test output must be clean, with no build warnings. [`CLAUDE.md`](CLAUDE.md) has the rules for working on the engine and the app, and [`docs/notes/`](docs/notes/) says how each part works.

## Where the numbers come from

Every tunable number in the engine carries an evidence label and a source:

- **FM27 measured:** a test in the FM27 match engine. The cost of a starter's condition, match sharpness and jadedness, for example, was measured by replaying saved matches thousands of times.
- **FM27 official:** stated by the game's maker.
- **FM27 observation:** seen in the game or its tools, not tested.
- **Carried over from FM26:** FM26 research or the old app's values, used where FM27 evidence is silent.
- **Derived:** this tool's own estimate.

The research behind them is in [`docs/Research/`](docs/Research/).

## The old FM26 app

This project began as a Python and Electron app for Football Manager 26 on Windows. The Mac app replaced it, and the old code was removed from the tree on 1 December 2026.

It is still in the history, at the tag `fm26-final`:

```bash
git show fm26-final:README.md
```

Where a source in the engine names a `.py` file, it means the file at that tag.

## License

MIT. See [`LICENSE.md`](LICENSE.md).
