import Foundation
import Observation

/// L'écran de recherche : un champ, des complétions, et les mots récents.
@MainActor
@Observable
public final class SearchViewModel: Introspectable {
    public struct State: Codable, Equatable, Sendable {
        public var query = ""
        /// La langue choisie, ou aucune : on cherche alors dans les trois, et
        /// chaque mot dit la sienne. C'est le départ — choisir avant de
        /// chercher était un pas de trop pour qui apprend les trois.
        public var language: Language?
        public var languages: [LanguageOption] = []
        /// Le menu réglages de la page : où chercher, puis la langue des
        /// sens — les deux, ou une seule. Ce second choix vaut pour chaque
        /// mot ouvert ; il n'encombre plus l'entrée.
        public var settingsTitle = ""
        public var searchInTitle = ""
        public var meaningsTitle = ""
        public var meanings: [LanguageOption] = []
        public var prompt = ""
        /// Ce que l'utilisateur peut compléter. Vide quand le champ l'est.
        public var completions: [Row] = []
        /// Les derniers mots vus. Montrés quand le champ est vide.
        public var recents: [Row] = []
        public var recentsTitle = ""
        /// Dit quoi faire quand il n'y a ni saisie ni passé.
        public var emptyMessage: String?
    }

    /// `language` absent : « Toutes les langues », ou, pour les sens, « Les
    /// deux ».
    public struct LanguageOption: Codable, Equatable, Sendable {
        public var language: Language?
        public var label: String
        public var isSelected: Bool
    }

    /// Un mot proposé. Dans les trois langues à la fois, il porte son
    /// étiquette (« FR ») et sa première glose : « pain » français et
    /// « pain » anglais ne se confondent plus.
    public struct Row: Codable, Hashable, Sendable {
        public var word: String
        public var language: Language
        public var tag: String?
        public var detail: String?
    }

    public enum Action: Sendable {
        case appear
        case setQuery(String)
        case setLanguage(Language?)
        /// Lire les sens dans les deux langues (nil), ou une seule.
        case showLanguages(Language?)
        case submit
        case open(String, Language?)
        case clear
    }

    public private(set) var state = State()

    private let lexicon: Lexicon
    private let user: UserStore
    private let open: (String, Language) -> Void
    private let copy: Copy
    /// La langue du dernier écran « introuvable », quand aucune n'est choisie.
    private static let fallback: Language = .french

    init(lexicon: Lexicon, user: UserStore, copy: Copy, open: @escaping (String, Language) -> Void) {
        self.lexicon = lexicon
        self.user = user
        self.copy = copy
        self.open = open
        state.recentsTitle = copy.recents
        state.settingsTitle = copy.dictionarySettings
        state.searchInTitle = copy.searchIn
        state.meaningsTitle = copy.meaningsIn
        refresh()
    }

    public func send(_ action: Action) {
        switch action {
        case .appear:
            break
        case .setQuery(let text):
            state.query = text
        case .setLanguage(let language):
            state.language = language
        case .showLanguages(let language):
            EntryViewModel.showLanguages(language, user: user)
        case .clear:
            state.query = ""
        case .submit:
            let typed = state.query.trimmingCharacters(in: .whitespacesAndNewlines)
            guard !typed.isEmpty else { return }
            // Sans langue choisie : la première qui connaît le mot ou une de
            // ses formes (« allions »). Aucune : l'écran « introuvable » dit
            // où chercher.
            let language = state.language
                ?? (try? lexicon.bestLanguage(for: typed)) ?? nil
                ?? state.completions.first?.language
                ?? Self.fallback
            open(typed, language)
        case .open(let word, let language):
            guard !word.isEmpty else { return }
            let language = language
                ?? state.completions.first(where: { $0.word == word })?.language
                ?? state.recents.first(where: { $0.word == word })?.language
                ?? state.language
                ?? (try? lexicon.bestLanguage(for: word)) ?? nil
                ?? Self.fallback
            open(word, language)
        }
        refresh()
    }

    /// Tout ce qui se déduit de (saisie, langue, base) se recalcule ici.
    private func refresh() {
        let language = state.language
        state.prompt = language.map(copy.searchPrompt) ?? copy.searchPromptEverywhere
        state.languages = [LanguageOption(language: nil, label: copy.allLanguagesShort, isSelected: language == nil)]
            + Language.allCases.map {
                LanguageOption(language: $0, label: copy.languageShort($0), isSelected: $0 == language)
            }
        let viewed = EntryViewModel.viewed(user)
        state.meanings = [LanguageOption(language: nil, label: copy.bothLanguages, isSelected: viewed == nil)]
            + EntryViewModel.menuOrder.map {
                LanguageOption(language: $0, label: copy.languageShort($0), isSelected: $0 == viewed)
            }
        let keys: [WordKey]
        if let language {
            keys = ((try? lexicon.completions(for: state.query, in: language)) ?? []).map { WordKey(language, $0) }
        } else {
            keys = (try? lexicon.completionsEverywhere(for: state.query)) ?? []
        }
        state.completions = keys.map(row)
        state.recents = ((try? user.history(limit: 50)) ?? [])
            .filter { language == nil || $0.key.language == language }
            .prefix(12)
            .map { row($0.key) }
        state.emptyMessage = state.query.isEmpty && state.recents.isEmpty ? copy.searchEmpty : nil
    }

    /// L'étiquette et la glose ne servent que si les langues se mêlent.
    private func row(_ key: WordKey) -> Row {
        guard state.language == nil else { return Row(word: key.word, language: key.language) }
        let detail = ((try? lexicon.entry(key.word, in: key.language)) ?? nil)?.translated
        return Row(
            word: key.word, language: key.language, tag: copy.languageTag(key.language),
            detail: detail?.isEmpty == false ? detail : nil
        )
    }

    // MARK: Introspection

    public var nodeName: String { "search" }
    public func nodeState() throws -> Data { try Input.encode(state) }
    public var childNode: (any Introspectable)? { nil }
    public var nodeActions: [(name: String, input: String)] {
        [("appear", ""), ("setQuery", "{text}"), ("setLanguage", "{name: all|french|english|vietnamese}"), ("showLanguages", "{name: both|french|english|vietnamese}"), ("submit", ""), ("open", "{word, language?}"), ("clear", "")]
    }

    public func perform(_ action: String, input: Data?) throws -> Bool {
        switch action {
        case "appear": send(.appear)
        case "setQuery": send(.setQuery(try Input.decode(Input.Text.self, input, action: action, expected: "{text}").text))
        case "setLanguage":
            let name = try Input.decode(Input.Name.self, input, action: action, expected: "{name}").name
            if name == "all" {
                send(.setLanguage(nil))
            } else if let language = Language(rawValue: name) {
                send(.setLanguage(language))
            } else {
                throw IntrospectionError.badInput(action: action, expected: "{name: all|french|english|vietnamese}")
            }
        case "showLanguages":
            let name = try Input.decode(Input.Name.self, input, action: action, expected: "{name}").name
            guard name == "both" || Language(rawValue: name) != nil else {
                throw IntrospectionError.badInput(action: action, expected: "{name: both|french|english|vietnamese}")
            }
            send(.showLanguages(Language(rawValue: name)))
        case "submit": send(.submit)
        case "open":
            let word = try Input.decode(Input.Word.self, input, action: action, expected: "{word}").word
            send(.open(word, Self.language(in: input)))
        case "clear": send(.clear)
        default: return false
        }
        return true
    }
}

extension SearchViewModel {
    /// `{"word": "pain", "language": "english"}` : la langue est facultative.
    fileprivate static func language(in input: Data?) -> Language? {
        guard let input, let object = try? JSONSerialization.jsonObject(with: input) as? [String: Any],
              let name = object["language"] as? String else { return nil }
        return Language(rawValue: name)
    }
}
