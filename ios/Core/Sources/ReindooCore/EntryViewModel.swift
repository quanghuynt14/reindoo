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
        /// Ce que la voix dit de la puce : maintenir pour la déplacer.
        public var glossesHint = ""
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
        /// Le même sens dans l'autre langue, sous la glose (entrées reindoo) :
        /// l'anglais sous le français, ou l'inverse si l'anglais passe devant.
        public var also: String?
        public var alsoTag: String?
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
        /// Déplacer une langue de glose : maintenir la puce, la glisser.
        /// `to` est sa nouvelle place parmi les puces.
        case moveGloss(Language, to: Int)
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
        state.glossesHint = copy.glossesHint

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

    /// Un seul choix pour tout le dictionnaire : l'ordre des langues de sens,
    /// et celles qu'on cache. « ladder » et « maison » se lisent dans le même
    /// ordre ; on ne règle pas chaque langue à part.
    static let orderKey = "meanings.order"
    static let hiddenKey = "meanings.hidden"

    private func languages(_ key: String) -> [Language] {
        let raw = (try? user.setting(key)) ?? nil
        return (raw ?? "").split(separator: ",").compactMap { Language(rawValue: String($0)) }
    }

    /// Les trois langues, dans l'ordre choisi. Celles qui manquent au réglage
    /// suivent, dans l'ordre par défaut : vietnamien, français, anglais.
    private var priority: [Language] {
        var order = languages(Self.orderKey)
        for language in [Language.vietnamese, .french, .english] where !order.contains(language) {
            order.append(language)
        }
        return order
    }

    /// Les sens et la tête, selon les langues montrées.
    private func layout() {
        guard let entry else { return }
        let order = priority.filter { $0 != entry.language }
        let available = Self.glosses(of: entry, copy: copy, order: order, hidden: []).languages
        var hidden = Set(languages(Self.hiddenKey)).intersection(available)
        // Tout caché pour cette langue : la première reste, la page n'est
        // jamais vide.
        if let first = available.first, hidden.count == available.count { hidden.remove(first) }
        let shown = Self.glosses(of: entry, copy: copy, order: order, hidden: hidden)
        state.senses = shown.senses
        state.translated = shown.top.first?.text ?? Text.withoutAsides(entry.translated)
        state.translatedTag = nil
        state.alsoTranslated = nil
        state.alsoTranslatedTag = nil
        if shown.top.count > 1 {
            state.translatedTag = copy.languageTag(shown.top[0].language)
            state.alsoTranslated = shown.top[1].text
            state.alsoTranslatedTag = copy.languageTag(shown.top[1].language)
        }
        state.glosses = available.count > 1
            ? available.map {
                GlossOption(language: $0, tag: copy.languageTag($0), label: copy.languageShort($0), isShown: !hidden.contains($0))
            }
            : []
    }

    /// Les sens, rangés par langue dans l'ordre choisi ; dans une langue, ceux
    /// de reindoo avant ceux du Wiktionnaire. Huy apprend les trois ensemble :
    /// « maison » se lit en vietnamien, puis en anglais, ou l'inverse.
    /// Une entrée d'une seule partie n'a pas de titre, comme avant.
    struct Glosses {
        var senses: [EntryViewModel.SenseState]
        /// Les langues de sens que l'entrée a, dans l'ordre choisi.
        var languages: [Language]
        /// Les lignes du haut, une par langue montrée, deux au plus.
        var top: [(language: Language, text: String)]
    }

    static func glosses(of entry: Entry, copy: Copy, order: [Language], hidden: Set<Language> = []) -> Glosses {
        let home: Language = entry.language == .vietnamese ? .french : .vietnamese
        let third = Language.allCases.first { $0 != entry.language && $0 != home }!
        let rank = { (language: Language) in order.firstIndex(of: language) ?? order.count }
        struct Part {
            var own: Bool
            var language: Language
            var sense: Sense
            var explain: String
            /// Le même sens dans une autre langue, sous la glose.
            var also: (language: Language, text: String)?
        }
        var parts: [Part] = entry.explains.map { sense in
            let english = sense.en?.isEmpty == false ? sense.en : nil
            if !sense.isOwn, let mark = Text.foreignMark(sense.explain) {
                return Part(own: false, language: mark.language, sense: sense, explain: mark.explain)
            }
            return Part(own: sense.isOwn, language: home, sense: sense, explain: sense.explain,
                        also: english.map { (third, $0) })
        }
        let languages = [home, third]
            .filter { language in parts.contains { $0.language == language || ($0.also != nil && language == third) } }
            .sorted { rank($0) < rank($1) }
        let summaries = [home, third].reduce(into: [Language: String]()) { out, language in
            out[language] = summary(parts.map { ($0.own, $0.language, $0.explain, $0.also?.text) }, of: language, home: home, entry: entry)
        }

        parts = parts.compactMap { part in
            var part = part
            if part.also.map({ hidden.contains($0.language) }) == true { part.also = nil }
            guard part.own, let also = part.also else {
                return hidden.contains(part.language) ? nil : part
            }
            // Un sens reindoo porte le français et l'anglais. La langue placée
            // devant passe en glose, l'autre dessous ; cachée, elle s'efface.
            let category = part.explain.hasPrefix("(") ? String(part.explain.prefix { $0 != ")" }) + ") " : ""
            if hidden.contains(part.language) || rank(also.language) < rank(part.language) {
                let french = Text.bareSense(part.explain)
                part.also = hidden.contains(part.language) || french.isEmpty ? nil : (part.language, french)
                part.language = also.language
                part.explain = category + also.text
            }
            return part
        }

        func group(_ part: Part) -> Int { rank(part.language) * 2 + (part.own ? 0 : 1) }
        // Tri stable : l'ordre des sens dans une partie ne bouge pas.
        let sorted = parts.enumerated().sorted { (group($0.element), $0.offset) < (group($1.element), $1.offset) }.map(\.element)
        let many = Set(sorted.map(group)).count > 1

        var number = 0
        let senses = sorted.enumerated().map { index, part in
            let starts = index == 0 || group(sorted[index - 1]) != group(part)
            number = starts ? 1 : number + 1
            let heading = part.own ? copy.ownSenses : copy.wiktionarySenses(in: part.language)
            // La note est écrite en français : elle part avec le français.
            let french = part.language == home || part.also?.language == home
            return SenseState(
                index: index, number: number,
                heading: many && starts ? heading : nil,
                language: part.language, explain: part.explain,
                also: part.also?.text, alsoTag: part.also.map { copy.languageTag($0.language) },
                note: part.own && !french ? nil : part.sense.note,
                examples: part.sense.exampleSentences,
                synonymsTitle: copy.synonyms, synonyms: part.sense.synonyms,
                antonymsTitle: copy.antonyms, antonyms: part.sense.antonyms
            )
        }

        let top = languages.filter { !hidden.contains($0) }
            .compactMap { language in summaries[language].map { (language, $0) } }
        return Glosses(senses: senses, languages: languages, top: Array(top.prefix(2)))
    }

    /// La ligne courte d'une langue. Dans la langue du dictionnaire, c'est
    /// `translated`, s'il en a un sens ; sinon `translated` a été tiré de
    /// l'anglais. Ailleurs : l'anglais des sens reindoo d'abord, sinon les
    /// premières gloses du Wiktionnaire.
    private static func summary(
        _ parts: [(own: Bool, language: Language, explain: String, english: String?)],
        of language: Language, home: Language, entry: Entry
    ) -> String? {
        if language == home {
            guard parts.contains(where: { $0.language == home }) else { return nil }
            let line = Text.withoutAsides(entry.translated)
            return line.isEmpty ? nil : line
        }
        return thirdSummary(parts, third: language)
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
            var shown = Set(state.glosses.filter(\.isShown).map(\.language))
            if option.isShown {
                // Cacher la dernière langue laisserait une page vide.
                guard shown.count > 1 else { return }
                shown.remove(language)
            } else {
                shown.insert(language)
            }
            // Le réglage prend ce que la page montre, pour toutes ses puces :
            // une langue montrée faute d'autre ne reste pas cachée en dessous.
            let options = Set(state.glosses.map(\.language))
            let hidden = Set(languages(Self.hiddenKey)).subtracting(options).union(options.subtracting(shown))
            try? user.setSetting(Self.hiddenKey, hidden.map(\.rawValue).sorted().joined(separator: ","))
            layout()
        case .moveGloss(let language, let to):
            var options = state.glosses.map(\.language)
            guard let from = options.firstIndex(of: language) else { return }
            let to = min(max(to, 0), options.count - 1)
            guard to != from else { return }
            options.insert(options.remove(at: from), at: to)
            // Les puces de cette page reprennent leurs places dans l'ordre
            // général ; la langue absente d'ici ne bouge pas.
            var order = priority
            let slots = order.indices.filter { options.contains(order[$0]) }
            for (slot, language) in zip(slots, options) { order[slot] = language }
            try? user.setSetting(Self.orderKey, order.map(\.rawValue).joined(separator: ","))
            layout()
        }
    }

    // MARK: Introspection

    public var nodeName: String { "entry" }
    public func nodeState() throws -> Data { try Input.encode(state) }
    public var childNode: (any Introspectable)? { nil }
    public var nodeActions: [(name: String, input: String)] { [("open", "{word}"), ("openElsewhere", "{name: french|english|vietnamese}"), ("like", ""), ("showMemo", ""), ("hideMemo", ""), ("toggleGloss", "{name: french|english|vietnamese}"), ("moveGloss", "{name, to}")] }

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
        case "moveGloss":
            let move = try Input.decode(Input.Move.self, input, action: action, expected: "{name, to}")
            guard let language = Language(rawValue: move.name) else {
                throw IntrospectionError.badInput(action: action, expected: "{name: french|english|vietnamese, to}")
            }
            send(.moveGloss(language, to: move.to))
        default: return false
        }
        return true
    }
}

extension EntryViewModel: Hashable {
    public nonisolated static func == (lhs: EntryViewModel, rhs: EntryViewModel) -> Bool { lhs === rhs }
    public nonisolated func hash(into hasher: inout Hasher) { hasher.combine(ObjectIdentifier(self)) }
}
