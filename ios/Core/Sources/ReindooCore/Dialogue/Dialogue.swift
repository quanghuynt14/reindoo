import Foundation

/// Une petite conversation entre deux animaux, faite pour ses tournures :
/// « donner un coup de main » ne s'apprend pas dans une liste, mais dans la
/// bouche de quelqu'un qui en a besoin. Le contenu vient de `dictionnaire`.
public struct Dialogue: Codable, Equatable, Sendable, Identifiable {
    public struct Line: Codable, Equatable, Sendable {
        public var who: Int
        public var fr: String
        public var vi: String
        public var en: String
        public var marks: [Mark]?
    }

    /// Les mots d'une réplique qui portent une tournure.
    public struct Mark: Codable, Equatable, Sendable {
        public var text: String
        public var phrase: String
    }

    public struct Phrase: Codable, Equatable, Sendable {
        public struct Example: Codable, Equatable, Sendable {
            public var fr: String
            public var vi: String
        }

        public var fr: String
        public var vi: [String]
        public var en: [String]
        public var register: String?
        public var note: String?
        public var example: Example
    }

    public var id: String
    public var title: String
    public var vi: String
    public var en: String
    /// Un `Motif`.
    public var place: String
    /// Deux `Species`.
    public var cast: [String]
    public var lines: [Line]
    public var phrases: [Phrase]

    public var motif: Motif { Motif(rawValue: place) ?? .garden }
    public var species: [Species] { cast.compactMap(Species.init) }

    /// Une ligne illisible disparaît au lieu d'arrêter l'app ; un test vérifie
    /// qu'il n'y en a pas.
    public static let all: [Dialogue] = source.split(separator: "\n").compactMap {
        try? JSONDecoder().decode(Dialogue.self, from: Data($0.utf8))
    }
}
