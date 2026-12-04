import Foundation
import Testing
import LineupEngine
@testable import LineupAppCore

@Suite struct LaunchOptionsTests {
    @Test func noArgumentsOpenTheAppOnItsOwnFiles() throws {
        #expect(try LaunchOptions.parse([]) == LaunchOptions(picturesDirectory: nil, sampleDataRoot: nil))
    }

    @Test func eachOptionTakesTheValueAfterIt() throws {
        #expect(try LaunchOptions.parse(["--pictures", ".build/pictures"])
            == LaunchOptions(picturesDirectory: ".build/pictures", sampleDataRoot: nil))
        #expect(try LaunchOptions.parse(["--sample-data", ".."])
            == LaunchOptions(picturesDirectory: nil, sampleDataRoot: ".."))
        #expect(try LaunchOptions.parse(["--sample-data", "..", "--pictures", "out"])
            == LaunchOptions(picturesDirectory: "out", sampleDataRoot: ".."))
    }

    @Test func anOptionWithoutItsValueIsRefused() {
        #expect(throws: LaunchOptionsError(description: "--pictures needs one directory, for example --pictures .build/pictures")) {
            try LaunchOptions.parse(["--pictures"])
        }
        #expect(throws: LaunchOptionsError(description: "--pictures needs one directory, for example --pictures .build/pictures")) {
            try LaunchOptions.parse(["--pictures", "--sample-data", ".."])
        }
        #expect(throws: LaunchOptionsError(description: "--sample-data needs the repository's root, for example --sample-data ..")) {
            try LaunchOptions.parse(["--sample-data"])
        }
    }

    @Test func anOptionGivenTwiceIsRefused() {
        #expect(throws: LaunchOptionsError(description: "--pictures was given twice.")) {
            try LaunchOptions.parse(["--pictures", "a", "--pictures", "b"])
        }
    }

    @Test func anUnknownArgumentIsRefused() {
        #expect(throws: LaunchOptionsError(description:
            "The argument \"--colour\" is not known. "
            + "The options are --pictures <directory>, --sample-data <repository root>, --scroll-check and "
            + "--fmrte-dry-run --club <name> [--league-tab <name>] [--opponent <name>] [--opponents-only].")) {
            try LaunchOptions.parse(["--colour", "blue"])
        }
    }

    @Test func theScrollCheckTakesNoValueAndStandsAnywhereAmongTheOthers() throws {
        let checked = LaunchOptions(picturesDirectory: nil, sampleDataRoot: "..", scrollCheck: true)
        #expect(try LaunchOptions.parse(["--sample-data", "..", "--scroll-check"]) == checked)
        #expect(try LaunchOptions.parse(["--scroll-check", "--sample-data", ".."]) == checked)
        // Without it nothing is scrolled.
        #expect(try LaunchOptions.parse(["--sample-data", ".."]).scrollCheck == false)
        // A word after it is not its value.
        #expect(throws: LaunchOptionsError(description: "The argument \"squad\" is not known. "
            + "The options are --pictures <directory>, --sample-data <repository root>, --scroll-check and "
            + "--fmrte-dry-run --club <name> [--league-tab <name>] [--opponent <name>] [--opponents-only].")) {
            try LaunchOptions.parse(["--sample-data", "..", "--scroll-check", "squad"])
        }
    }

    @Test func theScrollCheckNeedsTheSampleDataAndNoPictures() {
        #expect(throws: LaunchOptionsError(description: "--scroll-check scrolls the sample's screens, so it needs --sample-data "
            + "<repository root>, for example --sample-data .. --scroll-check")) {
            try LaunchOptions.parse(["--scroll-check"])
        }
        #expect(throws: LaunchOptionsError(description: "--scroll-check and --pictures cannot be given together.")) {
            try LaunchOptions.parse(["--sample-data", "..", "--pictures", "out", "--scroll-check"])
        }
        #expect(throws: LaunchOptionsError(description: "--scroll-check was given twice.")) {
            try LaunchOptions.parse(["--sample-data", "..", "--scroll-check", "--scroll-check"])
        }
    }

    @Test func dryRunTakesItsNames() throws {
        let options = try LaunchOptions.parse(["--fmrte-dry-run", "--club", "Oxford City", "--opponent", "Wycombe"])
        #expect(options.fmrteDryRun == FMRTEDryRun(club: "Oxford City", leagueTab: nil, opponent: "Wycombe"))
        #expect(options.picturesDirectory == nil && options.sampleDataRoot == nil && !options.scrollCheck)
        // The league's tab, and in any order.
        #expect(try LaunchOptions.parse(["--league-tab", "Sky Bet League One", "--club", "Oxford City", "--fmrte-dry-run"])
            .fmrteDryRun == FMRTEDryRun(club: "Oxford City", leagueTab: "Sky Bet League One", opponent: nil))
        // Without it there is no dry run.
        #expect(try LaunchOptions.parse([]).fmrteDryRun == nil)
    }

    @Test func dryRunNeedsAClub() {
        #expect(throws: LaunchOptionsError(description: "--fmrte-dry-run needs --club <name>")) {
            try LaunchOptions.parse(["--fmrte-dry-run", "--opponent", "Wycombe"])
        }
        // Its names go only with it, and it goes with nothing else.
        #expect(throws: LaunchOptionsError(description: "--club, --league-tab, --opponent and --opponents-only go only with --fmrte-dry-run.")) {
            try LaunchOptions.parse(["--club", "Oxford City"])
        }
        #expect(throws: LaunchOptionsError(description: "--fmrte-dry-run cannot be given with --pictures, --sample-data "
            + "or --scroll-check.")) {
            try LaunchOptions.parse(["--fmrte-dry-run", "--club", "Oxford City", "--sample-data", ".."])
        }
        #expect(throws: LaunchOptionsError(description: "--club needs a name, for example --club \"Oxford City\"")) {
            try LaunchOptions.parse(["--fmrte-dry-run", "--club"])
        }
        #expect(throws: LaunchOptionsError(description: "--opponent was given twice.")) {
            try LaunchOptions.parse(["--fmrte-dry-run", "--club", "A", "--opponent", "B", "--opponent", "C"])
        }
    }

    /// The fetch of the next opponents, timed against the real FMRTE: several opponents, with no squads or table.
    @Test func opponentsOnlyTakesSeveralOpponents() throws {
        let options = try LaunchOptions.parse(["--fmrte-dry-run", "--club", "Oxford City", "--opponents-only",
                                               "--opponent", "Wycombe", "--opponent", "Barnet"])
        let dryRun = try #require(options.fmrteDryRun)
        #expect(dryRun.opponentsOnly)
        #expect(dryRun.opponents == ["Wycombe", "Barnet"])
        #expect(dryRun.opponent == "Wycombe")
        // A refresh's dry run is as it was.
        let refresh = try #require(try LaunchOptions.parse(["--fmrte-dry-run", "--club", "A", "--opponent", "B"]).fmrteDryRun)
        #expect(!refresh.opponentsOnly)
        #expect(refresh.opponents == ["B"])
    }

    @Test func opponentsOnlyNeedsAnOpponentAndTheDryRun() {
        #expect(throws: LaunchOptionsError(description: "--opponents-only needs at least one --opponent <name>.")) {
            try LaunchOptions.parse(["--fmrte-dry-run", "--club", "A", "--opponents-only"])
        }
        #expect(throws: LaunchOptionsError(description: "--opponents-only was given twice.")) {
            try LaunchOptions.parse(["--fmrte-dry-run", "--club", "A", "--opponents-only", "--opponents-only",
                                     "--opponent", "B"])
        }
        #expect(throws: LaunchOptionsError(description:
            "--club, --league-tab, --opponent and --opponents-only go only with --fmrte-dry-run.")) {
            try LaunchOptions.parse(["--opponents-only"])
        }
    }
}

@MainActor @Suite struct PictureModelTests {
    @Test func theEmptyModelHasNothingInItAndNoNotices() throws {
        let model = SampleData.emptyModel()
        #expect(model.players.isEmpty)
        #expect(model.notices.isEmpty)
        #expect(model.lastImport == nil)
        #expect(model.tactics.isEmpty && model.fixtures.isEmpty)
    }

    @Test func theFailedImportModelKeepsTheSampleSquadAndSaysWhy() throws {
        let sample = try SampleData.model(repositoryRoot: Captures.repositoryRoot)
        let model = try SampleData.modelWithFailedImport(repositoryRoot: Captures.repositoryRoot)
        #expect(model.players == sample.players)
        #expect(model.notices.isEmpty)
        guard case .failed(_, let reason)? = model.lastImport else {
            Issue.record("expected a failed import, got \(String(describing: model.lastImport))")
            return
        }
        #expect(reason == ErrorDescriptions.describe(ImportError.notAnFMRTEGrid(reason: "first line has no tab separators")))
    }

    @Test func theImportedModelShowsASecondImportOfTheFirstTeamWithItsChanges() throws {
        let sample = try SampleData.model(repositoryRoot: Captures.repositoryRoot)
        let model = try SampleData.modelAfterImport(repositoryRoot: Captures.repositoryRoot)
        #expect(model.notices.isEmpty)
        guard case .imported(let summary)? = model.lastImport else {
            Issue.record("expected an import summary, got \(String(describing: model.lastImport))")
            return
        }
        #expect(summary.squad == .firstTeam)
        #expect(model.players.count == sample.players.count)
        let report = model.report(of: summary)
        #expect(report.lines.last?.hasPrefix("Since the last import:") == true)
    }
}
