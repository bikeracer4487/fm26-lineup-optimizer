import Foundation

/// One Individual Training Focus: its name in the game's menu, who is offered it and the attributes the training
/// screen marks for it.
public struct TrainingFocus: Equatable, Sendable {
    public enum Audience: String, Sendable { case everyone, outfield, goalkeeper }

    public let name: String
    public let audience: Audience
    /// In the file's order, each once.
    public let attributes: [Attribute]

    public init(name: String, audience: Audience, attributes: [Attribute]) {
        self.name = name
        self.audience = audience
        self.attributes = attributes
    }
}

/// What the game's individual training screen marks: the attributes of each focus, and those of the roles it marks
/// differently from the role catalogue. The lists are the owner's reading of the screen on 2 December 2026
/// (`docs/Research/fm27-individual-training-focuses-and-roles.md`).
public struct TrainingCatalog: Sendable {
    /// The focus menu's entry for no focus at all.
    public static let noFocus = "None"

    /// In the game's menu order.
    public let focuses: [TrainingFocus]
    /// By phase and role name: the attributes the screen marks, key first.
    private let screenRoles: [String: [Attribute]]

    /// Loads the training file: `focuses[]` with `name`, `for` and `attributes`, and `trainingScreenRoles[]` with
    /// `name`, `phase`, `key` and `preferable`. Throws `CatalogError.malformed` naming what is wrong: an unknown
    /// attribute, audience or phase, a focus with no attributes, a name given twice, or no focuses at all.
    public init(fm27JSON: Data) throws {
        struct File: Decodable {
            struct Focus: Decodable {
                let name: String
                let `for`: String
                let attributes: [String]
            }
            struct ScreenRole: Decodable {
                let name: String
                let phase: String
                let key: [String]
                let preferable: [String]
            }
            let focuses: [Focus]
            let trainingScreenRoles: [ScreenRole]
        }
        let file: File
        do { file = try JSONDecoder().decode(File.self, from: fm27JSON) } catch {
            throw CatalogError.malformed(reason: "FM27 training file: \(error)")
        }
        guard !file.focuses.isEmpty else { throw CatalogError.malformed(reason: "FM27 training file has no focuses") }

        func resolve(_ names: [String], in owner: String) throws -> [Attribute] {
            var seen = Set<Attribute>()
            var result: [Attribute] = []
            for name in names {
                guard let attribute = Attribute(catalogName: name) else {
                    throw CatalogError.malformed(reason: "\(owner) has unknown attribute \(name)")
                }
                if seen.insert(attribute).inserted { result.append(attribute) }
            }
            return result
        }

        var names = Set<String>()
        focuses = try file.focuses.map { entry in
            guard names.insert(entry.name).inserted else {
                throw CatalogError.malformed(reason: "focus \(entry.name) is in the FM27 training file twice")
            }
            guard let audience = TrainingFocus.Audience(rawValue: entry.for) else {
                throw CatalogError.malformed(reason: "focus \(entry.name) is for unknown players: \(entry.for)")
            }
            let attributes = try resolve(entry.attributes, in: "focus \(entry.name)")
            guard !attributes.isEmpty else { throw CatalogError.malformed(reason: "focus \(entry.name) has no attributes") }
            return TrainingFocus(name: entry.name, audience: audience, attributes: attributes)
        }

        var roles: [String: [Attribute]] = [:]
        for entry in file.trainingScreenRoles {
            guard let phase = Phase(rawValue: entry.phase) else {
                throw CatalogError.malformed(reason: "training-screen role \(entry.name) has unknown phase \(entry.phase)")
            }
            let key = Self.key(entry.name, phase)
            guard roles[key] == nil else {
                throw CatalogError.malformed(reason: "training-screen role \(entry.name) is in the FM27 training file twice")
            }
            roles[key] = try resolve(entry.key + entry.preferable, in: "training-screen role \(entry.name)")
        }
        screenRoles = roles
    }

    /// The FM27 training file bundled with the library.
    public static func fm27() throws -> TrainingCatalog {
        guard let url = Bundle.module.url(forResource: "fm27_training", withExtension: "json") else {
            throw CatalogError.malformed(reason: "fm27_training.json is missing from the bundle")
        }
        return try TrainingCatalog(fm27JSON: Data(contentsOf: url))
    }

    /// The focuses a goalkeeper, or an outfield player, is offered, in the menu's order.
    public func focuses(forGoalkeeper: Bool) -> [TrainingFocus] {
        focuses.filter { $0.audience == .everyone || $0.audience == (forGoalkeeper ? .goalkeeper : .outfield) }
    }

    /// The attributes the training screen marks for a role: its key attributes, then its preferable ones not already
    /// key, as the role catalogue has them unless the training file gives the role its own lists.
    public func marked(for role: Role) -> [Attribute] {
        screenRoles[Self.key(role.name, role.phase)] ?? role.key + role.preferable.filter { !role.key.contains($0) }
    }

    private static func key(_ name: String, _ phase: Phase) -> String { "\(phase.rawValue)|\(name)" }
}
