# Individual Training Advice Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** A third tab on the Training screen that tells the owner, for every player the club can train, which focus, In Possession role and Out of Possession role to set in the game.

**Architecture:** The engine gains the training screen's lists as a resource with a loader (`TrainingCatalog`) and a new advisor (`IndividualTraining`) that scores every option by the app's own rating. The app reads the advisor's report when the tab is first shown, keeps it with the rest of the advice, and draws it; every sentence is the engine's.

**Tech Stack:** Swift 6, Swift Testing, SwiftUI; no new dependency.

**Spec:** `docs/superpowers/specs/2026-12-02-fm27-individual-training-advice-design.md`

## Global Constraints

- No silent defaults: an unknown attribute, audience or role in a data file, and a player's missing attribute or position rating, is an error that names it.
- The same inputs give the same advice: every sum runs in a fixed order (attributes by raw value).
- No number for a rule is written into the advisor: the rule in the spec's section 6 has none. The count of attributes named in "worth most" (four) is a named constant.
- `fm27_roles.json` is not changed; no existing rating or test figure moves.
- The engine decides, the app shows: every sentence about advice is in `AdvisorText`; a view holds layout only; every colour, typeface and measure comes from `Theme`.
- No lazy stack holds rows; the scroll check passes.
- Nothing from the owner's save goes into the repository. Tests use built players and the captured fixtures.
- Engine test output stays clean (no build warnings). Engine: `cd LineupEngine && swift test`. App: `tools/test_app.sh`, and `cd LineupApp && swift test` once at the end, in the background.

## Review Focus

- A player whose attribute is at 20 in the best option: the option must lose to one that can still grow, and must not be credited for the maxed attribute.
- A player with no own slot in the tactic (a centre midfielder in a tactic with no central midfield): he gets a row, judged where he rates best, and the row says so.
- A goalkeeper: offered only the goalkeeper and shared focuses and the goalkeeper roles, never an outfield slot; an outfield player never the goalkeeper's slot.
- A player with an accepted retraining to a position the tactic has: the advised In Possession role is one of that position's.
- A player out on loan gets no row; a player on loan to the club does.

---

### Task 1: The training screen's lists

**Files:**
- Create: `LineupEngine/Sources/LineupEngine/Resources/fm27_training.json` (written already from the owner's reading; check it against the research document's tables)
- Create: `LineupEngine/Sources/LineupEngine/Roles/TrainingCatalog.swift`
- Test: `LineupEngine/Tests/LineupEngineTests/TrainingCatalogTests.swift`

**Interfaces:**
- Produces:
  ```swift
  public struct TrainingFocus: Equatable, Sendable {
      public enum Audience: String, Sendable { case everyone, outfield, goalkeeper }
      public let name: String
      public let audience: Audience
      public let attributes: [Attribute]
  }
  public struct TrainingCatalog: Sendable {
      public init(fm27JSON: Data) throws          // CatalogError.malformed(reason:)
      public static func fm27() throws -> TrainingCatalog
      public let focuses: [TrainingFocus]          // the game's menu order
      public func focuses(forGoalkeeper: Bool) -> [TrainingFocus]
      /// A role's key attributes, then its preferable ones not already key, as the training screen marks them.
      public func marked(for role: Role) -> [Attribute]
  }
  ```

- [ ] **Step 1: Write the failing tests**: the bundled file has 28 focuses, 12 for a goalkeeper and 24 for an outfield player; Quickness is Acceleration and Pace; Ball Retention is First Touch, Composure, Concentration, Decisions, Teamwork; `marked(for:)` gives the catalogue's key then preferable for Wing-Back, leaves Agility out for the In Possession Deep-Lying Playmaker, gives the same 13 attributes for the three In Possession goalkeeper roles, and leaves the Out of Possession Goalkeeper as the catalogue has it; a file with an unknown attribute, an unknown audience, a focus with no attributes, a repeated focus name, or an unknown phase throws `CatalogError.malformed` naming it.
- [ ] **Step 2: Run them and see them fail** (`swift test --filter TrainingCatalogTests`; the type does not exist).
- [ ] **Step 3: Write the loader.** File shape: `focuses[]` with `name`, `for`, `attributes`; `trainingScreenRoles[]` with `name`, `phase`, `key`, `preferable`.
- [ ] **Step 4: Run them and see them pass.**
- [ ] **Step 5: Commit.**

### Task 2: The advisor

**Files:**
- Create: `LineupEngine/Sources/LineupEngine/Advisors/IndividualTraining.swift`
- Test: `LineupEngine/Tests/LineupEngineTests/IndividualTrainingTests.swift`

**Interfaces:**
- Consumes: `TrainingCatalog` (Task 1); `ElevensReport`, `Depth.isOwnSlot`, `Depth.isOption`, `RatingEngine.rating(for:in:)`, `Tactic.assignments(catalog:)`, `LoanStatus.of`, `Retraining`.
- Produces:
  ```swift
  public struct TrainingOption: Equatable, Sendable {
      public let name: String
      public let attributes: [Attribute]
      public let worth: Double                    // rating points, spec section 6
  }
  public enum TrainingSlotBasis: Equatable, Sendable { case retraining, firstEleven, secondEleven, ownSlot, noOwnSlot }
  public struct IndividualTrainingAdvice: Equatable, Sendable {
      public let player: PlayerID
      public let name: String
      public let age: Int
      public let squad: Squad
      public let slot: SlotID
      public let basis: TrainingSlotBasis
      public let focus: TrainingOption
      public let ipRole: TrainingOption
      public let ipRoleIsTheTactics: Bool
      public let oopRole: TrainingOption
      public let oopRoleIsTheTactics: Bool
      public let worthMost: [Attribute]
  }
  public struct IndividualTrainingReport: Equatable, Sendable {
      public let advice: [IndividualTrainingAdvice]   // by squad (Squad.allCases order), the tactic's slot order, name, id
  }
  public enum IndividualTraining {
      public static func report(tactic: Tactic, players: [Player], ownClub: String?, elevens: ElevensReport,
                                accepted: [Retraining], catalog: RoleCatalog, training: TrainingCatalog,
                                profile: RatingProfile, parameters: EngineParameters) throws -> IndividualTrainingReport
  }
  ```

- [ ] **Step 1: Write the failing tests**, each a rule where it changes an outcome and where it does not:
  - the focus is the one worth most (a built winger short of Pace gets Quickness; the same player with Pace and Acceleration at 20 does not);
  - an option's worth is the sum of its attributes' worth less the player's average (checked against `RatingEngine` by hand for one focus);
  - an attribute at 20 is worth 0;
  - a goalkeeper is offered no outfield focus and an outfield player no goalkeeper focus;
  - the In Possession role is among the slot position's roles, and when the tactic's role ties for best `ipRoleIsTheTactics` is true (every goalkeeper);
  - the Out of Possession role is among the slot's Out of Possession position's roles;
  - the slot: an accepted retraining's position wins; a first-eleven place that is his own slot; a first-eleven place that is not his own gives way to his best own slot; a second-eleven place; no own slot gives `.noOwnSlot` at his best-rated slot;
  - a player out on loan has no advice and a player loaned in has;
  - the order of the advice, and the same advice whatever order the players come in;
  - a player with no value for a trainable attribute throws `RatingError.missingAttribute`;
  - on the captured squads every listed player has advice, and the focuses are those the trial gave (Quickness for most, Resistance and GK Shot Stopping among the rest).
- [ ] **Step 2: Run them and see them fail** (`swift test --filter IndividualTrainingTests`).
- [ ] **Step 3: Write the advisor** to the spec's section 6.
- [ ] **Step 4: Run them and see them pass; run the whole engine suite.**
- [ ] **Step 5: Commit.**

### Task 3: The sentences and the command line

**Files:**
- Create: `LineupEngine/Sources/LineupEngine/Reporting/AdvisorText+IndividualTraining.swift`
- Modify: `LineupEngine/Sources/lineup-cli/main.swift` (the `advise` branch and the usage text)
- Test: `LineupEngine/Tests/LineupEngineTests/IndividualTrainingTextTests.swift`

**Interfaces:**
- Produces, on `AdvisorText`:
  ```swift
  public static let individualTrainingLines: [String]            // what the advice assumes; that the app cannot see the game's settings
  public static let playingPosition = "Playing position"
  public static func ipRole(_ advice: IndividualTrainingAdvice) -> String    // "Playing position (Wing-Back)" or "Wide Centre-Back"
  public static func oopRole(_ advice: IndividualTrainingAdvice) -> String   // the role's name
  public static func worthMost(_ advice: IndividualTrainingAdvice) -> String?
      // "Worth most to him at centre back: Jumping Reach, Anticipation, Acceleration and Pace"; nil with none
  public static func judgedAt(_ advice: IndividualTrainingAdvice) -> String?
      // .retraining: "Judged at left back, the position he is learning."
      // .noOwnSlot: "The tactic has no slot at a position he plays: judged at left back, where he rates best."
      // otherwise nil
  ```

- [ ] **Step 1: Write the failing tests** for each sentence, with one, two and four attributes in the list.
- [ ] **Step 2: Run and see them fail.**
- [ ] **Step 3: Write the sentences; print an "Individual training" part in `advise`** after Training: one line a player (`name (age)  slot  focus | IP role | OOP role`) and the worth-most line under it.
- [ ] **Step 4: Run the tests; run the `advise` command of CLAUDE.md on the captured squad and read the part.**
- [ ] **Step 5: Commit.**

### Task 4: The app's state and presentation

**Files:**
- Modify: `LineupApp/Sources/LineupAppCore/AdviceState.swift` (`TrainingView.individual`, titled "Individual"; `IndividualTrainingState`; `AdviceCache.individualTraining`)
- Modify: `LineupApp/Sources/LineupAppCore/AppModel.swift` (hold `trainingCatalog`, loaded where the role catalogue is)
- Modify: `LineupApp/Sources/LineupAppCore/AppModel+Training.swift` (the accessor)
- Create: `LineupApp/Sources/LineupAppCore/IndividualTrainingPresentation.swift`
- Test: `LineupApp/Tests/LineupAppCoreTests/IndividualTrainingPresentationTests.swift`; the test that lists the tabs' titles

**Interfaces:**
- Consumes: Tasks 2 and 3.
- Produces:
  ```swift
  public enum IndividualTrainingState: Equatable, Sendable {
      case notReady(AdviceState)
      case failed([String])
      case ready(IndividualTrainingReport)
  }
  extension AppModel { public var individualTraining: IndividualTrainingState }   // worked out when first read, kept until the next replan
  public struct IndividualTrainingRow: Identifiable, Equatable, Sendable {
      public let id: PlayerID
      public let name: String
      public let ageText: String        // "Age 22"
      public let slotText: String       // the slot's token text, "D L"
      public let focus: String
      public let ipRole: String
      public let oopRole: String
      public let worthMost: String?
      public let judgedAt: String?
      public var spokenText: String
  }
  public struct IndividualTrainingGroup: Identifiable, Equatable, Sendable {
      public let squad: Squad
      public let heading: String        // the squad's title as the app names squads elsewhere
      public let rows: [IndividualTrainingRow]
  }
  public enum IndividualTrainingPresentation {
      public static var explanation: [String]           // AdvisorText.individualTrainingLines
      public static let focusLabel = "Focus", ipLabel = "In Possession role", oopLabel = "Out of Possession role", slotLabel = "For", playerLabel = "Player"
      public static func groups(_ report: IndividualTrainingReport) -> [IndividualTrainingGroup]
      public static let nobody = "Nobody to list."
  }
  ```

- [ ] **Step 1: Write the failing tests**: the rows of the sample data's squads (count, grouping by squad, order, a goalkeeper's "Playing position" text, the worth-most line as the engine writes it); the state is `.notReady` with no squad and with no tactic, `.ready` on the sample, worked out once however often it is read and again after a replan; the tabs' titles are Retraining, Mentoring, Individual.
- [ ] **Step 2: Run and see them fail** (`tools/test_app.sh --filter IndividualTraining`).
- [ ] **Step 3: Write the state, the accessor and the presentation.**
- [ ] **Step 4: Run `tools/test_app.sh`.**
- [ ] **Step 5: Commit.**

### Task 5: The tab

**Files:**
- Create: `LineupApp/Sources/LineupAppUI/Advice/IndividualTrainingTab.swift`
- Modify: `LineupApp/Sources/LineupAppUI/Advice/TrainingScreen.swift` (the third case), `LineupApp/Sources/LineupAppUI/Theme.swift` (the tab's column widths, under `Theme.Training`), the picture list (a "training-individual" picture, light and dark, tall enough for both squads, and one in the smallest window's width), `LineupApp/Sources/LineupApp/main.swift` (the pictures' comment)

- [ ] **Step 1: Write the tab**: the gate the other tabs use while the advice is not ready; the explanation lines; per group a heading, a line of column labels and one row a player: name and age, the slot's token, the three settings, and under them the worth-most and judged-at lines. A narrow window stacks the settings under the name. A plain stack, no lazy container.
- [ ] **Step 2: Build, draw the pictures** (the command in CLAUDE.md) **and look at the new ones**, light, dark and small.
- [ ] **Step 3: Run the scroll check and `tools/test_app.sh`.**
- [ ] **Step 4: Commit.**

### Task 6: The record

**Files:**
- Modify: `docs/notes/engine.md` (Advisors: individual training; the test count), `docs/notes/app.md` (the Training screen's third tab; which pictures were looked at), `docs/notes/history.md` (this change), `CLAUDE.md` (the pointer line and the test counts), `docs/notes/proposed-changes-from-research.md` (P18 built; what is left to check and to measure), `docs/Research/fm27-individual-training-focuses-and-roles.md` (the owner's confirmation of "Playing position" and the online check of the three points)

- [ ] **Step 1: Write them.**
- [ ] **Step 2: Run the engine suite, `tools/test_app.sh`, and the unoptimized app run in the background.**
- [ ] **Step 3: Commit.**

---

## What changed during the build (2 December 2026)

Built in one session by the plan's author, with one fresh review of the whole change at the end.

- **The report also names players who are an option at no slot** (`withoutSlot`, with the sentence `AdvisorText.noSlotToJudge`). The plan's interface did not list it; a player dropped without a word would be a silent default. It cannot happen on the shipped lines.
- **The tab's view went in with Task 4.** The screen's switch over the tabs is exhaustive, so the package does not build with a new tab and no view for it. Task 5 was left with the pictures and what they showed.
- **The pictures found one fault:** the column labels pushed a narrow window wider than it is, because an `EmptyView` is no choice for `ViewThatFits`. A clear view of no height stands in.
- **The tab was added to the scroll check's list,** which the plan had only asked to be run.
- **The review found one fault, fixed with tests that failed first:** a retraining to a position the tactic uses only out of possession was ignored (the spec's section 11). The advice gained `ipPosition` and `ipRolePosition`, and the sentence for a player with no own slot was reworded.
- **It was tried on a copy of the owner's saved squad** outside the repository: 57 players in three squads, no failure, nobody judged at an unusual slot. Nothing from it was kept.

## Limits and small faults left

The spec's section 10 lists what the advice does not model. From the review, small and left as they are:

- Two accepted retrainings for one player: the earlier in the list wins without a word. The app cannot hold two.
- The tactic's own role wins a tie only when the two worths are equal to the last bit. Two roles that differ only in attributes worth nothing could, at the edge, differ there.
- A training file with focuses for outfield players and none for goalkeepers (or the reverse) is accepted, and would give rows with an empty focus. The bundled file has both.
- The row's spoken text reads the slot as its token ("D L"), not in words.
- The tests do not cover a retraining beating a place in the first eleven, the name-order tie between roles, or which focuses were offered (only which won).
- The labels over the columns and each row choose their layout apart. They agree while a row's note fits in the settings' width, which the longest note seen does with room to spare.
- Not looked at: the tall and empty pictures, and the running app.
