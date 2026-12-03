import Foundation

/// Whether FMRTE's window can be driven. `keyboardLayoutUnsupported`: the keyboard layout in use does not type "a" and
/// "c" on the keys the copy sends.
public enum FMRTEReadiness: Equatable, Sendable {
    case ready, notRunning, noPermission, windowNotReadable, noTabs, controlsMissing, keyboardLayoutUnsupported
}

/// FMRTE's window as the refresh drives it. Every call blocks; none is made on the main actor.
public protocol FMRTEWindow: Sendable {
    /// With `askingForPermission`, a missing permission also has macOS show its own prompt.
    func readiness(askingForPermission: Bool) -> FMRTEReadiness
    /// The open tabs' names in the strip's order. Names repeat: tabs are addressed by index.
    func tabs() -> [String]
    func selectedTab() -> Int?
    /// True once that tab is showing.
    func selectTab(at index: Int) -> Bool
    /// The side rail's section titles on the tab showing, and the one showing.
    func sections() -> [String]
    func selectedSection() -> String?
    func selectSection(_ title: String) -> Bool
    /// The squad rows' titles on a club's Squads section ("Oxford City", "Oxford City U21", ...).
    func squadRows() -> [String]
    func selectSquadRow(_ title: String) -> Bool
    /// True once `btnRefresh` was pressed and its wait has passed.
    func pressRefresh() -> Bool
    /// The clipboard's text when it changed after Command-A and Command-C were sent to the grid; nil when it did not.
    func copyGrid() -> String?
    /// Keeps every item on the clipboard, every type.
    func keepClipboard()
    /// Puts the kept items back, unless something other than the run wrote to the clipboard since its last copy:
    /// then leaves it and returns false.
    func restoreClipboard() -> Bool
}

/// No FMRTE: what the app's environment has until the live one is given. Every call answers "not running", empty or false.
public struct NoFMRTE: FMRTEWindow {
    public init() {}
    public func readiness(askingForPermission: Bool) -> FMRTEReadiness { .notRunning }
    public func tabs() -> [String] { [] }
    public func selectedTab() -> Int? { nil }
    public func selectTab(at index: Int) -> Bool { false }
    public func sections() -> [String] { [] }
    public func selectedSection() -> String? { nil }
    public func selectSection(_ title: String) -> Bool { false }
    public func squadRows() -> [String] { [] }
    public func selectSquadRow(_ title: String) -> Bool { false }
    public func pressRefresh() -> Bool { false }
    public func copyGrid() -> String? { nil }
    public func keepClipboard() {}
    public func restoreClipboard() -> Bool { false }
}
