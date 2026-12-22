import Foundation

/// Quelle app tourne. Un même code, deux dictionnaires :
///
/// - `reindoo` : le français et l'anglais expliqués en vietnamien, le
///   vietnamien en français ;
/// - `han` (Reindoo Hán Việt) : le chinois expliqué en vietnamien, le vietnamien
///   en chinois.
///
/// L'app la lit au lancement, dans la clé `ReindooEdition` de son Info.plist.
/// Sans clé, c'est reindoo : l'app d'origine n'a rien à déclarer.
public enum Edition: String, Codable, Sendable, CaseIterable {
    case reindoo
    case han

    public static let infoKey = "ReindooEdition"

    public init(name: String?) {
        self = Edition(rawValue: name ?? "") ?? .reindoo
    }

    /// Les langues que l'app propose, dans l'ordre du sélecteur.
    public var languages: [Language] {
        switch self {
        case .reindoo: [.french, .english, .vietnamese]
        case .han: [.chinese, .vietnamese]
        }
    }

    /// Les onglets. Les histoires de Parler sont en français : l'édition Hán
    /// ne l'a pas.
    public var tabs: [AppModel.Tab] {
        switch self {
        case .reindoo: [.search, .review, .dialogue, .talk, .history]
        case .han: [.search, .review, .history]
        }
    }

    /// Les langues de sens, dans l'ordre par défaut du réglage. Le vietnamien
    /// d'abord : c'est la langue de Huy.
    var meaningDefaults: [Language] {
        switch self {
        case .reindoo: [.vietnamese, .french, .english]
        case .han: [.vietnamese, .chinese]
        }
    }

    /// La langue des sens sans marque d'un mot de cette langue : le
    /// vietnamien pour un mot étranger ; pour un mot vietnamien, le français
    /// chez reindoo, le chinois chez Hán.
    func home(of language: Language) -> Language {
        switch self {
        case .reindoo: language == .vietnamese ? .french : .vietnamese
        case .han: language == .vietnamese ? .chinese : .vietnamese
        }
    }

    /// La troisième langue d'une entrée : celle des sens marqués [EN] ou [FR],
    /// et de l'anglais que portent les sens reindoo. Hán n'en a pas : depuis
    /// 1.1, son dictionnaire n'est fait que de ses propres entrées, sans
    /// l'anglais du Wiktionnaire.
    func third(of language: Language) -> Language? {
        let home = home(of: language)
        switch self {
        case .reindoo: return languages.first { $0 != language && $0 != home }
        case .han: return nil
        }
    }

    /// Les langues que ce lexique sert vraiment. Le fichier Việt–Trung peut
    /// manquer encore : on ne propose pas un dictionnaire vide. Un lexique
    /// vide de tout garde la liste entière, plutôt que rien.
    @MainActor
    func languages(in lexicon: Lexicon) -> [Language] {
        let served = languages.filter { ((try? lexicon.count($0)) ?? 0) > 0 }
        return served.isEmpty ? languages : served
    }

    /// Le petit lexique de Core, quand l'app n'a pas le vrai.
    public var sampleNDJSON: String {
        switch self {
        case .reindoo: Fixture.sampleNDJSON
        case .han: Fixture.hanSampleNDJSON
        }
    }

    /// Les verbes de l'échantillon. Hán n'a pas de français à conjuguer.
    public var sampleVerbs: Data? {
        switch self {
        case .reindoo: Data(Fixture.sampleVerbsJSON.utf8)
        case .han: nil
        }
    }
}
