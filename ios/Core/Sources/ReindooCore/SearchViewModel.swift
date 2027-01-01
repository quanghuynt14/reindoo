import Foundation
import Observation

/// L'écran de recherche : un champ, des complétions, et les mots récents. Qui
/// n'a encore rien cherché trouve un bonjour à la place.
@MainActor
@Observable
public final class SearchViewModel: Introspectable {
    public struct State: Codable, Equatable, Sendable {
        public var query = ""
        /// Le champ a le curseur, le clavier est levé. Revenir d'une entrée le
        /// rend vide et prêt : on tape le mot suivant tout de suite.
        public var isFieldActive = false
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
        public var searchHint = ""
        public var reorderHint = ""
        /// Ce que le réglage donne : « EN → VI, FR », une ligne par langue
        /// où l'on cherche, avec les onglets qu'un mot ouvrira.
        public var routesTitle = ""
        public var routes: [Route] = []
        public var prompt = ""
        /// La croix du champ.
        public var clearLabel = ""
        public var hideKeyboardLabel = ""
        /// Ce que l'utilisateur peut compléter. Vide quand le champ l'est.
        public var completions: [Row] = []
        /// Les derniers mots vus, douze au plus. Montrés quand le champ est vide.
        public var recents: [Row] = []
        /// Ce que dit l'app, sous le logo, tant qu'on n'a rien cherché.
        public var greeting: String?
        /// Cette ligne s'explique : on peut la toucher.
        public var canExplain = false
        /// L'explication, ouverte par-dessus la page.
        public var explanation: Explanation?
        public var listenLabel = ""
        /// Une phrase copiée peut se coller : chacun de ses mots se touche.
        public var canPaste = false
        public var passageTitle = ""
        /// La phrase collée, ouverte par-dessus la page.
        public var passage: Passage?
    }

    /// Les mots d'une ligne d'accueil, leur sens, et l'histoire derrière.
    public struct Explanation: Codable, Equatable, Sendable {
        public var title: String
        public var points: [Point]
        public var story: String
    }

    public struct Point: Codable, Equatable, Sendable, Identifiable {
        public var id: Int
        public var language: Language
        public var tag: String
        public var text: String
        public var meaning: String
        /// Le mot que la ligne ouvre dans le dictionnaire ; nil s'il n'y est pas.
        public var word: String?
    }

    public struct Route: Codable, Equatable, Sendable {
        public var from: String
        public var to: [String]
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
        /// La page n'est plus à l'écran. Si une entrée la couvre, l'ancien mot
        /// part maintenant : revenir n'a plus rien à refaire.
        case covered
        /// La page revient de sous l'entrée, et c'est sûr : le clavier part
        /// avec elle.
        case returning
        /// Revenu d'une entrée sur la page de recherche : l'ancien mot part.
        case returned
        /// Le champ a pris ou perdu le curseur, sous le doigt.
        case setFieldActive(Bool)
        /// La ligne d'accueil touchée : ce qu'elle veut dire.
        case explain
        case closeExplanation
        /// Un mot de l'explication : son entrée s'ouvre.
        case openPoint(Int)
        /// Coller un texte. Un mot seul va dans le champ ; une phrase s'ouvre.
        case paste(String)
        case closePassage
        /// Un mot de la phrase : son entrée s'ouvre, et garde la phrase.
        case openWord(Int)
    }

    public private(set) var state = State()

    private let lexicon: Lexicon
    private let user: UserStore
    /// L'heure du téléphone ; les tests donnent la leur.
    private let hour: () -> Int
    private let chance: (Int) -> Int
    /// La ligne du moment. Elle ne change pas sous les yeux : seulement au
    /// retour d'une entrée, ou quand l'heure a tourné.
    private var greeting: Greeting?
    private var moment: Greeting.Moment?
    /// Un mot est ouvert par-dessus la page.
    private var isAway = false
    /// La page couverte s'est déjà vidée.
    private var isReset = false
    /// La langue de la phrase collée.
    private var passageLanguage: Language?
    private let open: (String, Language, SentenceDraft?) -> Void
    private let copy: Copy
    /// Les langues que l'app offre, dans l'ordre de l'édition.
    private let languages: [Language]
    private let edition: Edition
    /// Les sens des lignes déjà montrées : décoder une entrée coûte, et les
    /// mêmes mots reviennent à chaque lettre. Vidé quand les langues changent.
    private var known: [WordKey: [Meaning]] = [:]
    /// La langue du dernier écran « introuvable », quand aucune n'est choisie.
    private var fallback: Language { languages.first ?? .french }

    init(lexicon: Lexicon, user: UserStore, copy: Copy, languages: [Language], edition: Edition, hour: @escaping () -> Int, chance: @escaping (Int) -> Int, open: @escaping (String, Language, SentenceDraft?) -> Void) {
        self.lexicon = lexicon
        self.hour = hour
        self.chance = chance
        self.user = user
        self.copy = copy
        self.languages = languages
        self.edition = edition
        self.open = open
        state.clearLabel = copy.clearField
        state.hideKeyboardLabel = copy.hideKeyboard
        state.listenLabel = copy.listen
        state.settingsTitle = copy.dictionarySettings
        state.searchInTitle = copy.searchIn
        state.meaningsTitle = copy.meaningsIn
        state.reorderHint = copy.reorderHint
        state.routesTitle = copy.tabsExample
        // Le chinois n'a pas d'espaces : ses phrases ne se découpent pas ainsi.
        state.canPaste = edition == .reindoo
        state.passageTitle = copy.passageTitle
        greet()
        refresh()
    }

    public func send(_ action: Action) {
        switch action {
        case .appear:
            // Sous une explication ouverte, la ligne ne change pas.
            if state.explanation == nil, Greeting.Moment(hour: hour()) != moment { greet() }
        case .setQuery(let text):
            state.query = text
        case .toggleSearch(let language):
            change(LanguageChoice.searchKey, search) { $0.toggle(language) }
        case .moveSearch(let from, let to):
            change(LanguageChoice.searchKey, search) { $0.move(from: from, to: to) }
        case .toggleMeaning(let language):
            change(LanguageChoice.meaningsKey, meanings) { $0.toggle(language) }
        case .moveMeaning(let from, let to):
            change(LanguageChoice.meaningsKey, meanings) { $0.move(from: from, to: to) }
        case .setLanguage(let language):
            // Une langue que l'édition n'a pas n'existe pas pour l'écran.
            if let language, !languages.contains(language) { break }
            change(LanguageChoice.searchKey, search) { $0.only(language, first: false) }
        case .showLanguages(let language):
            if let language, !edition.meaningDefaults.contains(language) { break }
            change(LanguageChoice.meaningsKey, meanings) { $0.only(language, first: true) }
        case .clear:
            state.query = ""
        case .covered:
            // Un changement d'onglet la cache aussi : le mot tapé reste.
            guard isAway, !isReset else { return }
            isReset = true
            state.query = ""
            greet()
        case .returning:
            // Le doigt a lâché la page : la pile ne le dira qu'une fois le
            // retour fini, et le clavier n'attend pas.
            guard isAway, isReset else { return }
            state.isFieldActive = true
            return
        case .returned:
            if !isReset {
                state.query = ""
                greet()
            }
            (isAway, isReset) = (false, false)
            state.isFieldActive = true
        case .setFieldActive(let active):
            // Rien d'autre ne change : relire la base ici faisait attendre le
            // clavier.
            state.isFieldActive = active
            return
        case .explain:
            state.explanation = explanation()
            return
        case .closeExplanation:
            state.explanation = nil
            return
        case .openPoint(let id):
            guard let point = state.explanation?.points.first(where: { $0.id == id }), let word = point.word else { return }
            state.explanation = nil
            state.isFieldActive = false
            isAway = true
            open(word, point.language, nil)
            return
        case .paste(let raw):
            guard state.canPaste else { return }
            let text = SentenceText.clean(raw)
            guard !text.isEmpty else { return }
            let pieces = SentenceText.pieces(text)
            let words = pieces.filter(\.isWord).map(\.text)
            // « faire du vélo » a son entrée : ce n'est pas une phrase à ouvrir.
            let isEntry = words.count <= 6 && searched.contains { (try? lexicon.knows(text, in: $0)) == true }
            guard words.count > 1, !isEntry else {
                state.query = isEntry ? text : words.first ?? text
                break
            }
            passageLanguage = language(of: words)
            state.isFieldActive = false
            state.passage = Passage(pieces: pieces)
            return
        case .closePassage:
            state.passage = nil
            return
        case .openWord(let id):
            guard let pieces = state.passage?.pieces, pieces.indices.contains(id), pieces[id].isWord else { return }
            let word = pieces[id].text
            // « pain » dans une phrase anglaise est anglais. Un mot que la
            // langue de la phrase n'a pas se cherche partout.
            let own = passageLanguage.flatMap { (try? lexicon.knows(word, in: $0)) == true ? $0 : nil }
            let language = own ?? (try? lexicon.bestLanguage(for: word, in: searched)) ?? passageLanguage ?? fallback
            state.passage = nil
            state.isFieldActive = false
            isAway = true
            open(word, language, SentenceDraft(text: SentenceText.excerpt(pieces, around: id), form: word))
            return
        case .submit:
            let typed = state.query.trimmingCharacters(in: .whitespacesAndNewlines)
            guard !typed.isEmpty else { return }
            // Sans langue choisie : la première qui connaît le mot ou une de
            // ses formes (« allions »). Aucune : l'écran « introuvable » dit
            // où chercher.
            let language = state.language
                ?? (try? lexicon.bestLanguage(for: typed, in: searched)) ?? nil
                ?? state.completions.first?.language
                ?? fallback
            state.isFieldActive = false
            isAway = true
            open(typed, language, nil)
        case .open(let word, let language):
            guard !word.isEmpty else { return }
            let language = language
                ?? state.completions.first(where: { $0.word == word })?.language
                ?? state.recents.first(where: { $0.word == word })?.language
                ?? state.language
                ?? (try? lexicon.bestLanguage(for: word, in: searched)) ?? nil
                ?? fallback
            state.isFieldActive = false
            isAway = true
            open(word, language, nil)
        }
        refresh()
    }

    /// La langue qui connaît le plus de ces mots ; à égalité, la première du
    /// réglage. Le début suffit à le savoir.
    private func language(of words: [String]) -> Language? {
        let sample = words.prefix(40)
        var best: (language: Language, count: Int)?
        for language in searched {
            let count = sample.count { (try? lexicon.knows($0, in: language)) == true }
            if count > (best?.count ?? 0) { best = (language, count) }
        }
        return best?.language
    }

    /// Une autre ligne que celle qu'on vient de lire.
    private func greet() {
        let now = Greeting.Moment(hour: hour())
        let pool = Greeting.pool(now, edition: edition).filter { $0 != greeting }
        moment = now
        greeting = pool[min(max(chance(pool.count), 0), pool.count - 1)]
    }

    private func explanation() -> Explanation? {
        guard state.canExplain, let greeting, let note = greeting.note.flatMap(GreetingNote.of) else { return nil }
        return Explanation(
            title: greeting.text(copy.ui),
            points: note.points.enumerated().map { id, point in
                // L'édition Hán n'a pas tous ces dictionnaires.
                let found = point.word.flatMap { word in
                    languages.contains(point.language) ? (try? lexicon.entry(word, in: point.language)) ?? nil : nil
                }
                return Point(
                    id: id, language: point.language, tag: copy.languageTag(point.language), text: point.text,
                    meaning: point.meaning.text(copy.ui), word: found == nil ? nil : point.word
                )
            },
            story: note.story.text(copy.ui)
        )
    }

    /// Le réglage de la page, borné aux langues de l'édition.
    private var search: LanguageChoice { LanguageChoice.search(user, languages) }
    private var meanings: LanguageChoice { LanguageChoice.meanings(user, edition) }

    /// Les langues cochées pour chercher, dans l'ordre.
    private var searched: [Language] { search.chosen }

    private func change(_ key: String, _ choice: LanguageChoice, _ edit: (inout LanguageChoice) -> Void) {
        var choice = choice
        edit(&choice)
        choice.save(key, user)
    }

    private func options(_ choice: LanguageChoice) -> [LanguageOption] {
        choice.order.map { LanguageOption(language: $0, label: copy.languageName($0), isSelected: choice.checked.contains($0)) }
    }

    /// Tout ce qui se déduit de (saisie, langues, base) se recalcule ici.
    /// L'état ne se pose que s'il a changé : le même, reposé, redessinait la
    /// page, liste comprise.
    private func refresh() {
        var state = self.state
        defer { if state != self.state { self.state = state } }
        let search = self.search
        let searched = search.chosen
        let language = searched.count == 1 ? searched[0] : nil
        state.language = language
        state.prompt = language.map(copy.searchPrompt) ?? copy.searchPromptEverywhere
        state.searchLanguages = options(search)
        state.searchHint = copy.searchHint(only: language)
        let meanings = self.meanings
        state.routes = searched.map { from in
            let read = meanings.chosen.filter { $0 != from }
            // Seule sa propre langue est cochée : l'entrée montre toutes les autres.
            let to = read.isEmpty ? meanings.order.filter { $0 != from } : read
            return Route(from: copy.languageTag(from), to: to.map(copy.languageTag))
        }
        let meaningOptions = options(meanings)
        if meaningOptions != state.meaningLanguages { known = [:] }
        state.meaningLanguages = meaningOptions
        let keys: [WordKey]
        if let language {
            keys = ((try? lexicon.completions(for: state.query, in: language)) ?? []).map { WordKey(language, $0) }
        } else {
            keys = (try? lexicon.completionsEverywhere(for: state.query, in: searched)) ?? []
        }
        state.completions = keys.map { row($0, tagged: language == nil) }
        // Cachés pendant la frappe : les relire à chaque lettre la ralentirait.
        if state.query.isEmpty {
            state.recents = ((try? user.history(limit: 50)) ?? [])
                .filter { searched.contains($0.key.language) }
                .prefix(12)
                .map { row($0.key, tagged: language == nil) }
        }
        state.greeting = state.query.isEmpty && state.recents.isEmpty ? greeting?.text(copy.ui) : nil
        state.canExplain = state.greeting != nil && greeting?.note != nil
    }

    /// L'étiquette de langue ne sert que si les langues se mêlent ; les
    /// sens, toujours, dans les langues cochées.
    private func row(_ key: WordKey, tagged: Bool) -> Row {
        var row = Row(word: key.word, language: key.language, tag: tagged ? copy.languageTag(key.language) : nil)
        if let meanings = known[key] {
            row.meanings = meanings
        } else if let entry = (try? lexicon.entry(key.word, in: key.language)) ?? nil {
            row.meanings = EntryViewModel.meanings(of: entry, edition: edition, copy: copy, user: user)
            if known.count > 500 { known = [:] }
            known[key] = row.meanings
        }
        return row
    }

    // MARK: Introspection

    public var nodeName: String { "search" }
    public func nodeState() throws -> Data { try Input.encode(state) }
    public var childNode: (any Introspectable)? { nil }
    public var nodeActions: [(name: String, input: String)] {
        [("appear", ""), ("setQuery", "{text}"), ("toggleSearch", "{name: \(names)}"), ("moveSearch", "{from, to}"), ("toggleMeaning", "{name: \(meaningNames)}"), ("moveMeaning", "{from, to}"), ("setLanguage", "{name: all|\(names)}"), ("showLanguages", "{name: both|\(meaningNames)}"), ("submit", ""), ("open", "{word, language?}"), ("clear", ""), ("covered", ""), ("returning", ""), ("returned", ""), ("setFieldActive", "{active}"), ("explain", ""), ("closeExplanation", ""), ("openPoint", "{id}"), ("paste", "{text}"), ("closePassage", ""), ("openWord", "{id}")]
    }

    private var names: String { languages.map(\.rawValue).joined(separator: "|") }
    private var meaningNames: String { edition.meaningDefaults.map(\.rawValue).joined(separator: "|") }

    public func perform(_ action: String, input: Data?) throws -> Bool {
        switch action {
        case "appear": send(.appear)
        case "setQuery": send(.setQuery(try Input.decode(Input.Text.self, input, action: action, expected: "{text}").text))
        case "setLanguage":
            let name = try Input.decode(Input.Name.self, input, action: action, expected: "{name}").name
            if name == "all" {
                send(.setLanguage(nil))
            } else if let language = Language(rawValue: name), languages.contains(language) {
                send(.setLanguage(language))
            } else {
                throw IntrospectionError.badInput(action: action, expected: "{name: all|\(names)}")
            }
        case "toggleSearch", "toggleMeaning":
            let name = try Input.decode(Input.Name.self, input, action: action, expected: "{name}").name
            let allowed = action == "toggleSearch" ? languages : edition.meaningDefaults
            guard let language = Language(rawValue: name), allowed.contains(language) else {
                throw IntrospectionError.badInput(action: action, expected: "{name: \(action == "toggleSearch" ? names : meaningNames)}")
            }
            send(action == "toggleSearch" ? .toggleSearch(language) : .toggleMeaning(language))
        case "moveSearch", "moveMeaning":
            let move = try Input.decode(Move.self, input, action: action, expected: "{from, to}")
            send(action == "moveSearch" ? .moveSearch(from: move.from, to: move.to) : .moveMeaning(from: move.from, to: move.to))
        case "showLanguages":
            let name = try Input.decode(Input.Name.self, input, action: action, expected: "{name}").name
            guard name == "both" || Language(rawValue: name).map(edition.meaningDefaults.contains) == true else {
                throw IntrospectionError.badInput(action: action, expected: "{name: both|\(meaningNames)}")
            }
            send(.showLanguages(Language(rawValue: name)))
        case "submit": send(.submit)
        case "open":
            let word = try Input.decode(Input.Word.self, input, action: action, expected: "{word}").word
            send(.open(word, Self.language(in: input)))
        case "clear": send(.clear)
        case "covered": send(.covered)
        case "returning": send(.returning)
        case "returned": send(.returned)
        case "setFieldActive":
            send(.setFieldActive(try Input.decode(Active.self, input, action: action, expected: "{active}").active))
        case "explain": send(.explain)
        case "closeExplanation": send(.closeExplanation)
        case "openPoint": send(.openPoint(try Input.decode(Input.Number.self, input, action: action, expected: "{id}").id))
        case "paste": send(.paste(try Input.decode(Input.Text.self, input, action: action, expected: "{text}").text))
        case "closePassage": send(.closePassage)
        case "openWord": send(.openWord(try Input.decode(Input.Number.self, input, action: action, expected: "{id}").id))
        default: return false
        }
        return true
    }
}

extension SearchViewModel {
    /// Le geste de `onMove`, en nombres.
    fileprivate struct Move: Decodable { var from: Int; var to: Int }
    fileprivate struct Active: Decodable { var active: Bool }

    /// `{"word": "pain", "language": "english"}` : la langue est facultative.
    fileprivate static func language(in input: Data?) -> Language? {
        guard let input, let object = try? JSONSerialization.jsonObject(with: input) as? [String: Any],
              let name = object["language"] as? String else { return nil }
        return Language(rawValue: name)
    }
}
