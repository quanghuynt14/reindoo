import Foundation
import Observation

/// Une entrée du dictionnaire — ou l'aveu qu'il n'y en a pas.
@MainActor
@Observable
public final class EntryViewModel: Introspectable, Identifiable {
    public struct State: Codable, Equatable, Sendable {
        public enum Status: String, Codable, Sendable { case found, notFound }

        public var status: Status = .notFound
        public var language: Language = .french
        /// Le titre : la vedette, ou « introuvable ».
        public var title = ""

        // Trouvé
        public var word = ""
        public var ipa = ""
        public var translated = ""
        /// Les deux autres langues en tête : la ligne du dessus, puis celle-ci,
        /// chacune avec son étiquette. Sans seconde langue, pas d'étiquette.
        public var translatedTag: String?
        public var alsoTranslated: String?
        public var alsoTranslatedTag: String?
        /// Les langues de glose qu'on peut montrer ou cacher : une puce par
        /// langue, seulement quand l'entrée en a deux. Le choix vaut pour
        /// tous les mots de la même langue.
        public var glossesTitle = ""
        public var glosses: [GlossOption] = []
        /// « allions » est une forme de « aller ».
        public var matchedNote: String?
        public var alsoFromTitle = ""
        public var alsoFrom: [String] = []
        public var senses: [SenseState] = []
        public var derivedTitle = ""
        public var derived: [String] = []
        public var wiki: String?
        /// Le cœur, le même que dans le reel : un mot aimé y revient plus souvent.
        public var isLiked = false
        public var likeLabel = ""
        public var listenLabel = ""
        /// Ce qui aide à retenir le mot. Absent : pas de bouton au cerveau.
        public var memo: MemoState?
        public var memoLabel = ""
        public var closeLabel = ""
        /// La note est ouverte, par-dessus l'entrée.
        public var isMemoShown = false

        // Introuvable
        public var hint: String?
        public var suggestions: [String] = []
        /// Le mot manque ici, mais l'autre dictionnaire l'a.
        public var elsewhere: [Elsewhere] = []
    }

    public struct Elsewhere: Codable, Equatable, Sendable {
        public var language: Language
        public var title: String
        public var word: String
        public var translated: String
    }

    public struct GlossOption: Codable, Equatable, Sendable {
        public var language: Language
        public var tag: String
        public var label: String
        public var isShown: Bool
    }

    public struct SenseState: Codable, Equatable, Sendable {
        /// Sa place dans l'entrée, de 0 : les numéros recommencent à 1 sous
        /// le titre du Wiktionnaire, l'index, lui, ne se répète pas.
        public var index: Int
        public var number: Int
        /// Le titre à poser au-dessus de ce sens, quand une partie commence :
        /// les sens reindoo d'abord, ceux du Wiktionnaire ensuite.
        public var heading: String?
        /// La langue de la glose : la marque [EN] ou [FR] est ôtée du texte
        /// et passe ici.
        public var language: Language
        public var explain: String
        /// Le même sens en anglais, sous le français (entrées reindoo).
        public var english: String?
        public var englishTag: String
        public var note: String?
        public var examples: [Example]
        public var synonymsTitle: String
        public var synonyms: [String]
        public var antonymsTitle: String
        public var antonyms: [String]
    }

    public enum Action: Sendable {
        /// Suivre un renvoi : synonyme, dérivé, proposition.
        case open(String)
        /// Ouvrir le mot dans l'autre dictionnaire, celui qui l'a.
        case openElsewhere(Language)
        /// Poser ou retirer le cœur.
        case like
        /// Ouvrir la note pour retenir le mot, s'il en a une.
        case showMemo
        case hideMemo
        /// Montrer ou cacher une langue de glose. La dernière montrée reste.
        case toggleGloss(Language)
    }

    public private(set) var state = State()

    private let open: (String, Language) -> Void
    private let user: UserStore
    private let copy: Copy
    private var entry: Entry?
    private var typed = ""

    /// `remembers` : chercher un mot l'inscrit à l'historique ; le revoir en
    /// révision, non — sinon réviser changerait l'ordre de ce qu'on révise.
    init(
        query: String, language: Language, lexicon: Lexicon, user: UserStore, copy: Copy, remembers: Bool,
        open: @escaping (String, Language) -> Void
    ) {
        self.open = open
        self.user = user
        self.copy = copy
        state.language = language
        state.likeLabel = copy.like
        state.listenLabel = copy.listen
        state.memoLabel = copy.memo
        state.closeLabel = copy.close
        state.alsoFromTitle = copy.alsoFrom
        state.derivedTitle = copy.derived
        state.glossesTitle = copy.glossesIn

        let lookup = (try? lexicon.lookUp(query, in: language)) ?? .notFound(query: query, suggestions: [])
        switch lookup {
        case .found(let entry, let matchedForm, let alsoFrom):
            state.status = .found
            state.title = entry.word
            state.word = entry.word
            state.ipa = entry.ipa.joined(separator: " · ")
            self.entry = entry
            state.matchedNote = matchedForm.map { copy.matchedForm($0, entry.word) }
            state.alsoFrom = alsoFrom
            layout()
            state.derived = entry.derived
            state.wiki = entry.wiki
            state.memo = MemoState(entry.memo, word: entry.word, copy: copy)
            state.isLiked = (try? user.liked().contains(WordKey(language, entry.word))) ?? false
            // Chercher un mot, c'est aussi s'en souvenir — comme sur le site.
            if remembers { try? user.remember(WordKey(language, entry.word)) }
        case .notFound(let typed, let suggestions):
            state.status = .notFound
            state.title = copy.notFound(typed)
            self.typed = typed
            state.suggestions = suggestions
            // « went » tapé côté français : on ne l'invente pas, on dit où il est.
            state.elsewhere = Language.allCases.filter { $0 != language }.compactMap { other in
                guard !typed.isEmpty, case .found(let entry, _, _)? = try? lexicon.lookUp(typed, in: other) else { return nil }
                return Elsewhere(language: other, title: copy.foundElsewhere(other), word: entry.word, translated: entry.translated)
            }
            if !suggestions.isEmpty {
                state.hint = copy.notFoundHint
            } else if state.elsewhere.isEmpty {
                state.hint = copy.notFoundNoHint
            }
        }
    }

    static func hiddenKey(_ language: Language) -> String { "entry.hidden.\(language.rawValue)" }

    private var hiddenGlosses: Set<Language> {
        let raw = (try? user.setting(Self.hiddenKey(state.language))) ?? nil
        return Set((raw ?? "").split(separator: ",").compactMap { Language(rawValue: String($0)) })
    }

    /// Les sens et la tête, selon les langues montrées.
    private func layout() {
        guard let entry else { return }
        let all = Self.glosses(of: entry, copy: copy, hidden: [])
        let hidden = all.languages.count > 1 ? hiddenGlosses : []
        let shown = Self.glosses(of: entry, copy: copy, hidden: hidden)
        state.senses = shown.senses
        state.translated = shown.topText ?? entry.translated
        state.translatedTag = nil
        state.alsoTranslated = nil
        state.alsoTranslatedTag = nil
        if let also = shown.also {
            state.translatedTag = copy.languageTag(shown.top)
            state.alsoTranslated = also.text
            state.alsoTranslatedTag = copy.languageTag(also.language)
        }
        state.glosses = all.languages.count > 1
            ? all.languages.map {
                GlossOption(language: $0, tag: copy.languageTag($0), label: copy.languageShort($0), isShown: !hidden.contains($0))
            }
            : []
    }

    /// Les sens, rangés par partie : reindoo, puis le Wiktionnaire dans la
    /// langue du dictionnaire, puis dans la troisième langue. Huy apprend
    /// les trois ensemble : « maison » se lit en vietnamien, puis en anglais.
    /// Une entrée d'une seule partie n'a pas de titre, comme avant.
    struct Glosses {
        var senses: [EntryViewModel.SenseState]
        /// Les langues de glose que l'entrée a, dans l'ordre de la page.
        var languages: [Language]
        /// La langue de la ligne du haut, et cette ligne quand elle change
        /// (la langue du dictionnaire est cachée) ; nil : `translated` tel quel.
        var top: Language
        var topText: String?
        var also: (language: Language, text: String)?
    }

    static func glosses(of entry: Entry, copy: Copy, hidden: Set<Language> = []) -> Glosses {
        let home: Language = entry.language == .vietnamese ? .french : .vietnamese
        let third = Language.allCases.first { $0 != entry.language && $0 != home }!
        typealias Part = (own: Bool, language: Language, sense: Sense, explain: String, english: String?)
        var parts: [Part] = entry.explains.map { sense in
            let english = sense.en?.isEmpty == false ? sense.en : nil
            if !sense.isOwn, let mark = Text.foreignMark(sense.explain) {
                return (false, mark.language, sense, mark.explain, nil)
            }
            return (sense.isOwn, home, sense, sense.explain, english)
        }
        let languages = [home, third].filter { language in
            parts.contains { $0.language == language || ($0.own && $0.english != nil && language == third) }
        }
        let summaryThird = thirdSummary(parts.map { ($0.own, $0.language, $0.explain, $0.english) }, third: third)

        if hidden.contains(third) {
            parts = parts.filter { $0.language != third }.map { ($0.own, $0.language, $0.sense, $0.explain, nil) }
        }
        if hidden.contains(home) {
            // Un sens reindoo caché en français garde son anglais : il devient
            // le sens, sous sa catégorie (« (Adjectif) beautiful »).
            parts = parts.compactMap { part in
                guard part.language == home else { return part }
                guard part.own, let english = part.english else { return nil }
                let category = part.explain.hasPrefix("(") ? String(part.explain.prefix { $0 != ")" }) + ") " : ""
                return (true, third, part.sense, category + english, nil)
            }
        }

        func order(_ part: Part) -> Int { part.own ? 0 : part.language == home ? 1 : 2 }
        // Tri stable : l'ordre des sens dans une partie ne bouge pas.
        let sorted = parts.enumerated().sorted { (order($0.element), $0.offset) < (order($1.element), $1.offset) }.map(\.element)
        let many = Set(sorted.map(order)).count > 1

        var number = 0
        let senses = sorted.enumerated().map { index, part in
            let starts = index == 0 || order(sorted[index - 1]) != order(part)
            number = starts ? 1 : number + 1
            let heading = part.own ? copy.ownSenses : copy.wiktionarySenses(in: part.language)
            // La note est écrite en français : elle part avec le français.
            let note = part.own && part.language != home ? nil : part.sense.note
            return SenseState(
                index: index, number: number,
                heading: many && starts ? heading : nil,
                language: part.language, explain: part.explain,
                english: part.english, englishTag: copy.languageTag(.english),
                note: note, examples: part.sense.exampleSentences,
                synonymsTitle: copy.synonyms, synonyms: part.sense.synonyms,
                antonymsTitle: copy.antonyms, antonyms: part.sense.antonyms
            )
        }

        // La ligne du haut est dans la langue du dictionnaire s'il y en a un
        // sens ; sinon elle a été tirée de l'anglais, et rien ne la double.
        let hasHome = entry.explains.indices.contains { i in
            !entry.explains[i].isOwn ? Text.foreignMark(entry.explains[i].explain) == nil : true
        }
        if hidden.contains(home) {
            return Glosses(senses: senses, languages: languages, top: third, topText: summaryThird ?? entry.translated, also: nil)
        }
        guard hasHome else { return Glosses(senses: senses, languages: languages, top: third, topText: nil, also: nil) }
        guard !hidden.contains(third), let summaryThird else {
            return Glosses(senses: senses, languages: languages, top: home, topText: nil, also: nil)
        }
        return Glosses(senses: senses, languages: languages, top: home, topText: nil, also: (third, summaryThird))
    }

    /// La ligne courte dans la troisième langue : l'anglais des sens reindoo
    /// d'abord, sinon les premières gloses du Wiktionnaire.
    private static func thirdSummary(_ parts: [(own: Bool, language: Language, explain: String, english: String?)], third: Language) -> String? {
        var lines: [String] = []
        let own = parts.filter(\.own).compactMap(\.english)
        let wiki = parts.filter { !$0.own && $0.language == third }.map { part in
            // « calm; peaceful; at ease » : le premier mot suffit en tête.
            // « Maison. Note d'usage : … » : la première phrase aussi.
            let bare = Text.bareSense(part.explain)
            let first = bare.components(separatedBy: ". ").first ?? bare
            return String(first.split(separator: ";").first ?? "").trimmingCharacters(in: .whitespaces)
        }
        for line in (own.isEmpty ? wiki : own) {
            let short = line.replacingOccurrences(of: #"\s*\([^)]*\)"#, with: "", options: .regularExpression)
                .trimmingCharacters(in: CharacterSet(charactersIn: " ,;."))
            // « Maison » deux fois, l'une avec un point : une seule ligne.
            if !short.isEmpty, !lines.contains(where: { $0.caseInsensitiveCompare(short) == .orderedSame }) {
                lines.append(short)
            }
            if lines.count == 3 { break }
        }
        return lines.isEmpty ? nil : lines.joined(separator: " / ")
    }

    public func send(_ action: Action) {
        switch action {
        case .open(let word):
            guard !word.isEmpty else { return }
            open(word, state.language)
        case .openElsewhere(let language):
            // On rouvre ce qui a été tapé : la note « est une forme de » suit.
            guard state.elsewhere.contains(where: { $0.language == language }) else { return }
            open(typed, language)
        case .like:
            guard state.status == .found else { return }
            let liked = !state.isLiked
            // S'il ne s'écrit pas, le cœur ne bouge pas : il ne ment pas.
            guard (try? user.setLiked(WordKey(state.language, state.word), liked)) != nil else { return }
            state.isLiked = liked
        case .showMemo:
            guard state.memo != nil else { return }
            state.isMemoShown = true
        case .hideMemo:
            state.isMemoShown = false
        case .toggleGloss(let language):
            guard let option = state.glosses.first(where: { $0.language == language }) else { return }
            var hidden = hiddenGlosses
            if option.isShown {
                // Cacher la dernière langue laisserait une page vide.
                guard state.glosses.filter(\.isShown).count > 1 else { return }
                hidden.insert(language)
            } else {
                hidden.remove(language)
            }
            try? user.setSetting(Self.hiddenKey(state.language), hidden.map(\.rawValue).sorted().joined(separator: ","))
            layout()
        }
    }

    // MARK: Introspection

    public var nodeName: String { "entry" }
    public func nodeState() throws -> Data { try Input.encode(state) }
    public var childNode: (any Introspectable)? { nil }
    public var nodeActions: [(name: String, input: String)] { [("open", "{word}"), ("openElsewhere", "{name: french|english|vietnamese}"), ("like", ""), ("showMemo", ""), ("hideMemo", ""), ("toggleGloss", "{name: french|english|vietnamese}")] }

    public func perform(_ action: String, input: Data?) throws -> Bool {
        switch action {
        case "open": send(.open(try Input.decode(Input.Word.self, input, action: action, expected: "{word}").word))
        case "openElsewhere":
            let name = try Input.decode(Input.Name.self, input, action: action, expected: "{name}").name
            guard let language = Language(rawValue: name) else {
                throw IntrospectionError.badInput(action: action, expected: "{name: french|english|vietnamese}")
            }
            send(.openElsewhere(language))
        case "like": send(.like)
        case "showMemo": send(.showMemo)
        case "hideMemo": send(.hideMemo)
        case "toggleGloss":
            let name = try Input.decode(Input.Name.self, input, action: action, expected: "{name}").name
            guard let language = Language(rawValue: name) else {
                throw IntrospectionError.badInput(action: action, expected: "{name: french|english|vietnamese}")
            }
            send(.toggleGloss(language))
        default: return false
        }
        return true
    }
}

extension EntryViewModel: Hashable {
    public nonisolated static func == (lhs: EntryViewModel, rhs: EntryViewModel) -> Bool { lhs === rhs }
    public nonisolated func hash(into hasher: inout Hasher) { hasher.combine(ObjectIdentifier(self)) }
}
