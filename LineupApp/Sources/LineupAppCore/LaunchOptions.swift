/// Why the app's arguments could not be read, as a sentence for the terminal.
public struct LaunchOptionsError: Error, Equatable, CustomStringConvertible {
    public let description: String
}

/// What `--fmrte-dry-run` fetches: the club's three squads, the league (from its tab, or by searching when nil) and
/// the opponent's squad when one is named; with `--opponents-only`, the squad of each opponent named, as "Fetch next
/// opponents" copies them, and nothing else.
public struct FMRTEDryRun: Equatable, Sendable {
    public var club: String
    public var leagueTab: String?
    /// Each `--opponent`, in order: one for a refresh, one or more with `--opponents-only`.
    public var opponents: [String]
    public var opponentsOnly: Bool

    /// The refresh's one opponent: the first named.
    public var opponent: String? { opponents.first }

    public init(club: String, leagueTab: String?, opponent: String?) {
        self.init(club: club, leagueTab: leagueTab, opponents: opponent.map { [$0] } ?? [], opponentsOnly: false)
    }

    public init(club: String, leagueTab: String?, opponents: [String], opponentsOnly: Bool) {
        self.club = club; self.leagueTab = leagueTab; self.opponents = opponents; self.opponentsOnly = opponentsOnly
    }
}

/// What the app was started with: `--pictures <directory>` draws the screens and exits;
/// `--sample-data <repository root>` uses the engine's sample squads instead of the owner's files;
/// `--scroll-check`, with the sample data, scrolls the sample's screens and exits;
/// `--fmrte-dry-run --club <name> [--league-tab <name>] [--opponent <name>]` runs a refresh against the real FMRTE,
/// prints what each part copied and exits, importing nothing; with `--opponents-only` and `--opponent` given once or
/// more, it fetches only those opponents' squads, as "Fetch next opponents" does.
public struct LaunchOptions: Equatable, Sendable {
    public var picturesDirectory: String?
    public var sampleDataRoot: String?
    public var scrollCheck: Bool
    public var fmrteDryRun: FMRTEDryRun?

    public init(picturesDirectory: String?, sampleDataRoot: String?, scrollCheck: Bool = false,
                fmrteDryRun: FMRTEDryRun? = nil) {
        self.picturesDirectory = picturesDirectory; self.sampleDataRoot = sampleDataRoot; self.scrollCheck = scrollCheck
        self.fmrteDryRun = fmrteDryRun
    }

    public static func parse(_ arguments: [String]) throws(LaunchOptionsError) -> LaunchOptions {
        var options = LaunchOptions(picturesDirectory: nil, sampleDataRoot: nil)
        var dryRun = false
        var club: String?, leagueTab: String?
        var opponents: [String] = []
        var opponentsOnly = false
        var index = 0
        while index < arguments.count {
            let argument = arguments[index]
            let value = index + 1 < arguments.count && !arguments[index + 1].hasPrefix("--") ? arguments[index + 1] : nil
            /// One of the dry run's names, taken once.
            func name(_ slot: inout String?, example: String) throws(LaunchOptionsError) {
                guard let value else {
                    throw LaunchOptionsError(description: "\(argument) needs a name, for example \(argument) \"\(example)\"")
                }
                guard slot == nil else { throw LaunchOptionsError(description: "\(argument) was given twice.") }
                slot = value
            }
            switch argument {
            case "--pictures":
                guard let value else {
                    throw LaunchOptionsError(description: "--pictures needs one directory, for example --pictures .build/pictures")
                }
                guard options.picturesDirectory == nil else { throw LaunchOptionsError(description: "--pictures was given twice.") }
                options.picturesDirectory = value
            case "--sample-data":
                guard let value else {
                    throw LaunchOptionsError(description: "--sample-data needs the repository's root, for example --sample-data ..")
                }
                guard options.sampleDataRoot == nil else { throw LaunchOptionsError(description: "--sample-data was given twice.") }
                options.sampleDataRoot = value
            case "--scroll-check":
                // It takes no value, so only itself is passed over.
                guard !options.scrollCheck else { throw LaunchOptionsError(description: "--scroll-check was given twice.") }
                options.scrollCheck = true
                index += 1
                continue
            case "--opponents-only":
                // It takes no value.
                guard !opponentsOnly else { throw LaunchOptionsError(description: "--opponents-only was given twice.") }
                opponentsOnly = true
                index += 1
                continue
            case "--fmrte-dry-run":
                // It takes no value either.
                guard !dryRun else { throw LaunchOptionsError(description: "--fmrte-dry-run was given twice.") }
                dryRun = true
                index += 1
                continue
            case "--club":
                try name(&club, example: "Oxford City")
            case "--league-tab":
                try name(&leagueTab, example: "Sky Bet League One")
            case "--opponent":
                // Given more than once only with --opponents-only, which may come after them.
                var slot: String?
                try name(&slot, example: "Wycombe")
                if let slot { opponents.append(slot) }
            default:
                throw LaunchOptionsError(description: "The argument \"\(argument)\" is not known. "
                    + "The options are --pictures <directory>, --sample-data <repository root>, --scroll-check and "
                    + "--fmrte-dry-run --club <name> [--league-tab <name>] [--opponent <name>] [--opponents-only].")
            }
            index += 2
        }
        if dryRun {
            guard options.picturesDirectory == nil, options.sampleDataRoot == nil, !options.scrollCheck else {
                throw LaunchOptionsError(description: "--fmrte-dry-run cannot be given with --pictures, --sample-data "
                    + "or --scroll-check.")
            }
            guard let club else { throw LaunchOptionsError(description: "--fmrte-dry-run needs --club <name>") }
            if opponentsOnly {
                guard !opponents.isEmpty else {
                    throw LaunchOptionsError(description: "--opponents-only needs at least one --opponent <name>.")
                }
            } else if opponents.count > 1 {
                throw LaunchOptionsError(description: "--opponent was given twice.")
            }
            options.fmrteDryRun = FMRTEDryRun(club: club, leagueTab: leagueTab, opponents: opponents,
                                              opponentsOnly: opponentsOnly)
        } else if club != nil || leagueTab != nil || !opponents.isEmpty || opponentsOnly {
            throw LaunchOptionsError(description:
                "--club, --league-tab, --opponent and --opponents-only go only with --fmrte-dry-run.")
        }
        if options.scrollCheck {
            guard options.sampleDataRoot != nil else {
                throw LaunchOptionsError(description: "--scroll-check scrolls the sample's screens, so it needs --sample-data "
                    + "<repository root>, for example --sample-data .. --scroll-check")
            }
            guard options.picturesDirectory == nil else {
                throw LaunchOptionsError(description: "--scroll-check and --pictures cannot be given together.")
            }
        }
        return options
    }
}
