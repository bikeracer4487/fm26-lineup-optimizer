import Foundation
import LineupEngine

extension Importance {
    /// The importance's name on a badge or in a menu, in the engine's words.
    public var displayName: String { AdvisorText.name(self) }
}

extension TrainingIntensity {
    /// The game's own word for the intensity, as the engine's sentence under the setting uses it.
    public var displayName: String { AdvisorText.trainingIntensityName(self) }
}

/// Where a fixture stands on the game's current date.
public enum FixtureState: Equatable, Sendable {
    /// On or after today, with no lineup confirmed.
    case toPlay
    /// A lineup is confirmed for it, whatever its date.
    case confirmed
    /// Before today, with no lineup confirmed: the planner does not know who played.
    case pastNotConfirmed

    public var text: String {
        switch self {
        case .toPlay: "To play"
        case .confirmed: "Confirmed"
        case .pastNotConfirmed: "Past and not confirmed"
        }
    }
}

/// A fixture being added or edited, before it is saved.
public struct FixtureDraft: Equatable, Sendable {
    /// Nil for a fixture not saved yet.
    public let id: FixtureID?
    public var date: Day
    public var opponent: String {
        didSet {
            if !Self.isBlank(oldValue) && Self.isBlank(opponent) { problemIsDue = true }
            if oldValue != opponent { pasteProblem = nil }
        }
    }
    public var importance: Importance
    /// Nil: the primary tactic.
    public var tacticID: UUID?
    /// Nil until the owner says.
    public var competition: Competition?
    /// Nil until the owner says.
    public var opponentStrength: OpponentStrength?
    /// Nil until the owner says.
    public var venue: Venue?
    /// What the last pasted squad showed; nil until one was pasted. Picking a strength by hand leaves it as it was.
    public var opponentReading: OpponentReading?
    /// Why the last paste was refused, in plain words; nil after a paste that worked. Not saved with the fixture.
    public var pasteProblem: String?
    /// The other saved fixtures' opponents by day, the first in date order where a day has several: a club plays one
    /// match a day. The model fills it in.
    public var otherMatches: [Day: String] = [:]
    /// The names of the league table's other teams (the club's own left out), as the table spells them. The model fills
    /// it in, as it fills `otherMatches`; empty with no table.
    public var leagueTeams: [String] = []

    /// A new fixture of medium importance on the primary tactic.
    public init(date: Day) {
        self.id = nil; self.date = date; self.opponent = ""; self.importance = .medium; self.tacticID = nil
        self.competition = nil; self.opponentStrength = nil; self.venue = nil; self.opponentReading = nil
    }

    public init(_ fixture: StoredFixture) {
        self.id = fixture.id; self.date = fixture.date; self.opponent = fixture.opponent
        self.importance = fixture.importance; self.tacticID = fixture.tacticID
        self.competition = fixture.competition; self.opponentStrength = fixture.opponentStrength
        self.venue = fixture.venue
        self.opponentReading = fixture.opponentReading
    }

    public var isNew: Bool { id == nil }

    /// The league's teams in alphabetical order, to pick the opponent from; nil, so the text box is shown, unless the
    /// competition is the league and a table is held.
    public var opponentMenu: [String]? {
        guard competition == .league, !leagueTeams.isEmpty else { return nil }
        return leagueTeams.sorted { $0.localizedCaseInsensitiveCompare($1) == .orderedAscending }
    }

    /// The table's spelling of the opponent, when the competition is the league and the opponent is one of its teams.
    public var opponentInTable: String? {
        guard competition == .league else { return nil }
        let wanted = PlayerID.normalise(opponent)
        return leagueTeams.first { PlayerID.normalise($0) == wanted }
    }

    /// The engine's caution for an opponent in a league match that is in none of the table's teams; nil when it is
    /// blank, in the table, or the match is not a league match with a table held.
    public var opponentNotInTableText: String? {
        guard competition == .league, !leagueTeams.isEmpty, !Self.isBlank(opponent), opponentInTable == nil else { return nil }
        return AdvisorText.notInTheTable(opponent.trimmingCharacters(in: .whitespacesAndNewlines))
    }

    /// What the opponent menu shows before the teams when nobody is chosen; also the text box's prompt.
    public static let opponentPrompt = "Who the match is against"

    /// What the opponent menu shows as chosen: the table's spelling when the opponent is one of its teams, otherwise the
    /// name as saved ("" when blank).
    public var opponentMenuSelection: String { opponentInTable ?? opponent }

    /// The opponent menu's entries: a saved name that is not in the table (or the prompt, when blank) first, so it stays
    /// chosen until a team is picked, then the table's teams.
    public var opponentMenuEntries: [(value: String, title: String)] {
        let teams = (opponentMenu ?? []).map { (value: $0, title: $0) }
        guard opponentInTable == nil else { return teams }
        let current = opponentMenuSelection
        return [(value: current, title: current.isEmpty ? Self.opponentPrompt : current)] + teams
    }

    /// Takes a team from the table's menu as the opponent.
    public mutating func pick(opponent team: String) {
        opponent = team
    }

    /// The competition menu: "Not set", then each competition in the engine's words.
    public static var competitionChoices: [(value: Competition?, title: String)] {
        [(nil, notSet)] + Competition.allCases.map { (Competition?.some($0), AdvisorText.name($0)) }
    }

    /// The opponent menu: "Not set", then each strength in the engine's words, strongest first.
    public static var opponentChoices: [(value: OpponentStrength?, title: String)] {
        [(nil, notSet)] + OpponentStrength.allCases.map { (OpponentStrength?.some($0), AdvisorText.name($0)) }
    }

    /// The venue menu: "Not set", then home and away in the engine's words.
    public static var venueChoices: [(value: Venue?, title: String)] {
        [(nil, notSet)] + Venue.allCases.map { (Venue?.some($0), AdvisorText.name($0)) }
    }

    public static let pasteButtonTitle = "Paste their squad"

    /// The engine's sentence for the reading, with the day it was made; nil when none was pasted.
    public var opponentReadingText: String? {
        opponentReading.map { AdvisorText.opponentReading($0, on: DayText.short($0.day)) }
    }

    public static let notSet = "Not set"
    public static let competitionLabel = "Competition"
    public static let opponentStrengthLabel = "Their strength"
    public static let venueLabel = "Venue"

    /// Takes the suggested importance as the draft's; the fixture changes only when the draft is saved.
    public mutating func take(_ suggestion: SuggestionNote) {
        importance = suggestion.importance
    }

    public var saveButtonTitle: String { isNew ? "Add fixture" : "Save changes" }

    /// Whether the owner has tried to save, or typed an opponent and cleared it. Until then a blank opponent is not
    /// yet a mistake, so it is not pointed out.
    public private(set) var problemIsDue = false

    /// Why the draft cannot be saved, or nil when it can: a blank opponent, then another match on the same day.
    public var problem: String? {
        opponentProblem ?? dayProblem
    }

    /// `problem`, the blank opponent only once it is due; another match on the day at once.
    public var shownProblem: String? {
        (problemIsDue ? opponentProblem : nil) ?? dayProblem
    }

    private var opponentProblem: String? {
        Self.isBlank(opponent) ? "Say who the match is against." : nil
    }

    private var dayProblem: String? {
        otherMatches[date].map { "There is already a match on that day, against \($0)." }
    }

    public mutating func noteSaveAttempt() {
        problemIsDue = true
    }

    private static func isBlank(_ text: String) -> Bool {
        text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }
}

/// A suggested importance as the Fixtures screen and its editor show it: "Suggested: High", the engine's reasons as
/// written, its evidence note, and whether it differs from the importance chosen.
public struct SuggestionNote: Equatable, Sendable {
    public static let useItTitle = "Use it"

    /// What VoiceOver says for "Use it" in the table, naming the match.
    public static func useItLabel(opponent: String) -> String {
        "Use the suggested importance for the match against \(opponent)"
    }

    /// What a click on the line in the table does.
    public static func clickHelp(_ shown: Bool) -> String {
        shown ? "Hide the reasons" : "Show the reasons"
    }

    public let importance: Importance
    /// "Suggested: High", in the engine's words.
    public let text: String
    /// The engine's reasons, in its order.
    public let reasons: [String]
    /// The evidence note in brackets: "(this tool's estimate)"; nil for FM27 evidence.
    public let noteText: String?
    /// Whether the suggestion differs from the importance chosen, so "Use it" is offered.
    public let showsUseIt: Bool

    public init(_ suggestion: ImportanceSuggestion, chosen: Importance) {
        importance = suggestion.importance
        text = AdvisorText.suggested(suggestion)
        reasons = suggestion.reasons
        noteText = AdvisorText.note(for: suggestion.basis).map { "(\($0))" }
        showsUseIt = suggestion.importance != chosen
    }
}

extension AppModel {
    /// The suggestion for the fixture as the draft has it, against the importance the draft has chosen; nil when
    /// there is none.
    public func suggestionNote(for draft: FixtureDraft) -> SuggestionNote? {
        suggestion(for: draft).map { SuggestionNote($0, chosen: draft.importance) }
    }

    /// The line under a fixture's importance in the table: its suggestion, only when that differs from the importance
    /// the owner chose, no lineup is confirmed for it and it is not past (`isPast`).
    public func suggestionLine(for fixture: StoredFixture) -> SuggestionNote? {
        guard state(of: fixture) != .confirmed, !isPast(fixture.date), let suggestion = suggestions[fixture.id],
              suggestion.importance != fixture.importance else { return nil }
        return SuggestionNote(suggestion, chosen: fixture.importance)
    }

    public func state(of fixture: StoredFixture) -> FixtureState {
        if history.contains(where: { $0.lineup.fixture == fixture.id }) { return .confirmed }
        return fixture.date < settings.currentDate ? .pastNotConfirmed : .toPlay
    }

    /// Deleting a confirmed fixture deletes its confirmed lineup too, so the owner is asked first.
    public func asksBeforeDeleting(_ fixture: StoredFixture) -> Bool {
        state(of: fixture) == .confirmed
    }

    /// For a fixture with a confirmed lineup, what editing it does to that lineup; nil for any other.
    public func confirmedNote(for draft: FixtureDraft) -> String? {
        guard let id = draft.id, history.contains(where: { $0.lineup.fixture == id }) else { return nil }
        return "A lineup is confirmed for this match. A new date moves it too; to pick the eleven again, "
            + "unlock it in Match Selection."
    }

    /// "Primary: <name>", or what is missing when there is no tactic.
    public var primaryTacticText: String {
        primaryTactic.map { "Primary: \($0.tactic.name)" } ?? "No tactic yet"
    }

    /// The fixture's own tactic by name, else the primary as `primaryTacticText` writes it.
    public func tacticText(for fixture: StoredFixture) -> String {
        if let id = fixture.tacticID, let own = tactics.first(where: { $0.id == id }) {
            return own.tactic.name
        }
        return primaryTacticText
    }

    /// A new fixture on the day after the last fixture from today on, or today in the game when there is none.
    public func newFixtureDraft() -> FixtureDraft {
        let last = fixtures.last { $0.date >= settings.currentDate }
        var draft = FixtureDraft(date: last.map { $0.date.adding(days: 1) } ?? settings.currentDate)
        draft.otherMatches = matches(besides: nil)
        draft.leagueTeams = leagueTeamNames
        return draft
    }

    /// A draft of the saved fixture, to edit.
    public func fixtureDraft(for fixture: StoredFixture) -> FixtureDraft {
        var draft = FixtureDraft(fixture)
        draft.otherMatches = matches(besides: fixture.id)
        draft.leagueTeams = leagueTeamNames
        return draft
    }

    /// The held table's teams other than the club's own, as the table spells them; empty with no table.
    private var leagueTeamNames: [String] {
        guard let table = league.table else { return [] }
        let own = ownClub.map(PlayerID.normalise)
        return table.teams.map(\.name).filter { PlayerID.normalise($0) != own }
    }

    /// Every saved fixture's opponent by day except `id`'s, the first in date order where a day has several.
    private func matches(besides id: FixtureID?) -> [Day: String] {
        var found: [Day: String] = [:]
        for fixture in fixtures where fixture.id != id && found[fixture.date] == nil {
            found[fixture.date] = fixture.opponent
        }
        return found
    }

    /// Saves the draft as a new fixture, or over the fixture it was made from, keeping that fixture's choices of
    /// players. The opponent is saved without spaces around it. Nil, with nothing saved, when the draft has a
    /// problem, judged against the fixtures saved now, or its fixture has been deleted.
    @discardableResult public func save(_ draft: FixtureDraft) -> FixtureID? {
        var checked = draft
        checked.otherMatches = matches(besides: draft.id)
        guard checked.problem == nil else { return nil }
        let opponent = draft.opponent.trimmingCharacters(in: .whitespacesAndNewlines)
        guard let id = draft.id else {
            let id = FixtureID(UUID().uuidString)
            fixtures.append(StoredFixture(id: id, date: draft.date, opponent: opponent, importance: draft.importance,
                                          tacticID: draft.tacticID, competition: draft.competition,
                                          opponentStrength: draft.opponentStrength,
                                          opponentReading: draft.opponentReading, venue: draft.venue))
            fixtures.sort(by: Self.dateOrder)
            save(.fixtures)
            replan()
            return id
        }
        guard var fixture = fixtures.first(where: { $0.id == id }) else { return nil }
        fixture.date = draft.date
        fixture.opponent = opponent
        fixture.importance = draft.importance
        fixture.tacticID = draft.tacticID
        fixture.competition = draft.competition
        fixture.opponentStrength = draft.opponentStrength
        fixture.venue = draft.venue
        fixture.opponentReading = draft.opponentReading
        update(fixture)
        return id
    }

    /// "Today in the game: Friday 13 November 2026".
    public var todayInTheGameText: String {
        "Today in the game: \(DayText.long(settings.currentDate))"
    }

    /// Moves the game's current date by whole days, back when negative.
    public func moveToday(by days: Int) {
        var changed = settings
        changed.currentDate = settings.currentDate.adding(days: days)
        update(changed)
    }

    /// The earliest fixture from today on with no lineup confirmed; nil when there is none. The Fixtures screen opens
    /// scrolled to it, and "Next match" moves today to its day.
    public var nextMatch: StoredFixture? {
        fixtures.first { state(of: $0) == .toPlay }
    }

    public static let nextMatchTitle = "Next match"

    /// Whether "Next match" has a day to move today to: there is a next match, and it is after today.
    public var canMoveTodayToNextMatch: Bool {
        nextMatch.map { $0.date > settings.currentDate } ?? false
    }

    /// What "Next match" would do, or why it can do nothing.
    public var nextMatchHelp: String {
        guard let next = nextMatch else { return "No match from today on is without a confirmed lineup." }
        guard next.date > settings.currentDate else {
            return "The next match with no lineup confirmed is today, against \(next.opponent)."
        }
        return "Sets today in the game to \(DayText.short(next.date)), the day of the next match with no lineup "
            + "confirmed, against \(next.opponent)."
    }

    /// Moves the game's current date on to the day of the next match; nothing happens when there is none after today.
    public func moveTodayToNextMatch() {
        guard canMoveTodayToNextMatch, let next = nextMatch else { return }
        var changed = settings
        changed.currentDate = next.date
        update(changed)
    }
}
