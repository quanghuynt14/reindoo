import Foundation
import Observation

/// L'écran de recherche : un champ, des complétions, et les mots récents.
@MainActor
@Observable
public final class SearchViewModel: Introspectable {
    public struct State: Codable, Equatable, Sendable {
        public var query = ""
        /// La seule langue cochée pour chercher ; nil : plusieurs. On ne
        /// choisit pas avant de taper : le mot dit sa langue.
        public var language: Language?
        /// Le panneau réglages de la page : à gauche les langues où l'on
        /// cherche, à droite celles des sens, une flèche entre les deux.
        /// Chaque ligne se coche d'un toucher et se range d'un glisser ; le
        /// haut passe devant. Le choix des sens vaut pour chaque mot ouvert.
        public var searchLanguages: [LanguageOption] = []
        public var meaningLanguages: [LanguageOption] = []
        public var settingsTitle = ""
        public var searchInTitle = ""
        public var meaningsTitle = ""
        public var reorderHint = ""
        public var prompt = ""
        /// Ce que l'utilisateur peut compléter. Vide quand le champ l'est.
        public var completions: [Row] = []
        /// Les derniers mots vus. Montrés quand le champ est vide.
        public var recents: [Row] = []
        public var recentsTitle = ""
        /// Dit quoi faire quand il n'y a ni saisie ni passé.
        public var emptyMessage: String?
    }

    /// Une ligne du panneau. Le nom de la langue suit l'interface.
    public struct LanguageOption: Codable, Equatable, Sendable {
        public var language: Language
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
        /// Le mot dans les langues de sens cochées, dans leur ordre ; deux
        /// lignes au plus, comme en tête de l'entrée.
        public var meanings: [Meaning] = []
    }

    public struct Meaning: Codable, Hashable, Sendable {
        public var tag: String?
        public var text: String
    }

    public enum Action: Sendable {
        case appear
        case setQuery(String)
        case toggleSearch(Language)
        case moveSearch(from: Int, to: Int)
        case toggleMeaning(Language)
        case moveMeaning(from: Int, to: Int)
        /// Raccourcis des tests et des arguments de lancement : une seule
        /// langue cochée, ou toutes (nil). Pour les sens, elle passe devant.
        case setLanguage(Language?)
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
        state.reorderHint = copy.reorderHint
        refresh()
    }

    public func send(_ action: Action) {
        switch action {
        case .appear:
            break
        case .setQuery(let text):
            state.query = text
        case .toggleSearch(let language):
            change(LanguageChoice.searchKey, LanguageChoice.search(user)) { $0.toggle(language) }
        case .moveSearch(let from, let to):
            change(LanguageChoice.searchKey, LanguageChoice.search(user)) { $0.move(from: from, to: to) }
        case .toggleMeaning(let language):
            change(LanguageChoice.meaningsKey, LanguageChoice.meanings(user)) { $0.toggle(language) }
        case .moveMeaning(let from, let to):
            change(LanguageChoice.meaningsKey, LanguageChoice.meanings(user)) { $0.move(from: from, to: to) }
        case .setLanguage(let language):
            change(LanguageChoice.searchKey, LanguageChoice.search(user)) { $0.only(language, first: false) }
        case .showLanguages(let language):
            change(LanguageChoice.meaningsKey, LanguageChoice.meanings(user)) { $0.only(language, first: true) }
        case .clear:
            state.query = ""
        case .submit:
            let typed = state.query.trimmingCharacters(in: .whitespacesAndNewlines)
            guard !typed.isEmpty else { return }
            // Sans langue choisie : la première qui connaît le mot ou une de
            // ses formes (« allions »). Aucune : l'écran « introuvable » dit
            // où chercher.
            let language = state.language
                ?? (try? lexicon.bestLanguage(for: typed, in: searched)) ?? nil
                ?? state.completions.first?.language
                ?? Self.fallback
            open(typed, language)
        case .open(let word, let language):
            guard !word.isEmpty else { return }
            let language = language
                ?? state.completions.first(where: { $0.word == word })?.language
                ?? state.recents.first(where: { $0.word == word })?.language
                ?? state.language
                ?? (try? lexicon.bestLanguage(for: word, in: searched)) ?? nil
                ?? Self.fallback
            open(word, language)
        }
        refresh()
    }

    /// Les langues cochées pour chercher, dans l'ordre.
    private var searched: [Language] { LanguageChoice.search(user).chosen }

    private func change(_ key: String, _ choice: LanguageChoice, _ edit: (inout LanguageChoice) -> Void) {
        var choice = choice
        edit(&choice)
        choice.save(key, user)
    }

    private func options(_ choice: LanguageChoice) -> [LanguageOption] {
        choice.order.map { LanguageOption(language: $0, label: copy.languageName($0), isSelected: choice.checked.contains($0)) }
    }

    /// Tout ce qui se déduit de (saisie, langues, base) se recalcule ici.
    private func refresh() {
        let search = LanguageChoice.search(user)
        let searched = search.chosen
        let language = searched.count == 1 ? searched[0] : nil
        state.language = language
        state.prompt = language.map(copy.searchPrompt) ?? copy.searchPromptEverywhere
        state.searchLanguages = options(search)
        state.meaningLanguages = options(LanguageChoice.meanings(user))
        let keys: [WordKey]
        if let language {
            keys = ((try? lexicon.completions(for: state.query, in: language)) ?? []).map { WordKey(language, $0) }
        } else {
            keys = (try? lexicon.completionsEverywhere(for: state.query, in: searched)) ?? []
        }
        state.completions = keys.map(row)
        state.recents = ((try? user.history(limit: 50)) ?? [])
            .filter { searched.contains($0.key.language) }
            .prefix(12)
            .map { row($0.key) }
        state.emptyMessage = state.query.isEmpty && state.recents.isEmpty ? copy.searchEmpty : nil
    }

    /// L'étiquette de langue ne sert que si les langues se mêlent ; les
    /// sens, toujours, dans les langues cochées.
    private func row(_ key: WordKey) -> Row {
        var row = Row(word: key.word, language: key.language, tag: state.language == nil ? copy.languageTag(key.language) : nil)
        if let entry = (try? lexicon.entry(key.word, in: key.language)) ?? nil {
            let shown = EntryViewModel.read(entry, copy: copy, user: user)
            row.meanings = EntryViewModel.topLines(shown, copy: copy)
                .filter { !$0.text.isEmpty }
                .map { Meaning(tag: $0.tag, text: $0.text) }
            if row.meanings.isEmpty, !entry.translated.isEmpty {
                row.meanings = [Meaning(text: Text.withoutAsides(entry.translated))]
            }
        }
        return row
    }

    // MARK: Introspection

    public var nodeName: String { "search" }
    public func nodeState() throws -> Data { try Input.encode(state) }
    public var childNode: (any Introspectable)? { nil }
    public var nodeActions: [(name: String, input: String)] {
        [("appear", ""), ("setQuery", "{text}"), ("toggleSearch", "{name: french|english|vietnamese}"), ("moveSearch", "{from, to}"), ("toggleMeaning", "{name: french|english|vietnamese}"), ("moveMeaning", "{from, to}"), ("setLanguage", "{name: all|french|english|vietnamese}"), ("showLanguages", "{name: both|french|english|vietnamese}"), ("submit", ""), ("open", "{word, language?}"), ("clear", "")]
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
        case "toggleSearch", "toggleMeaning":
            let name = try Input.decode(Input.Name.self, input, action: action, expected: "{name}").name
            guard let language = Language(rawValue: name) else {
                throw IntrospectionError.badInput(action: action, expected: "{name: french|english|vietnamese}")
            }
            send(action == "toggleSearch" ? .toggleSearch(language) : .toggleMeaning(language))
        case "moveSearch", "moveMeaning":
            let move = try Input.decode(Move.self, input, action: action, expected: "{from, to}")
            send(action == "moveSearch" ? .moveSearch(from: move.from, to: move.to) : .moveMeaning(from: move.from, to: move.to))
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
    /// Le geste de `onMove`, en nombres.
    fileprivate struct Move: Decodable { var from: Int; var to: Int }

    /// `{"word": "pain", "language": "english"}` : la langue est facultative.
    fileprivate static func language(in input: Data?) -> Language? {
        guard let input, let object = try? JSONSerialization.jsonObject(with: input) as? [String: Any],
              let name = object["language"] as? String else { return nil }
        return Language(rawValue: name)
    }
}
