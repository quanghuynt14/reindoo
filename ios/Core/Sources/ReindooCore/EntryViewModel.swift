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
        /// « Hán Việt: nhĩ hảo », sous le pinyin d'un mot chinois. Absent ailleurs.
        public var hanViet: String?
        /// « Phồn thể: 學 », la graphie traditionnelle. Absente ailleurs.
        public var traditional: String?
        public var translated = ""
        /// Les deux autres langues en tête : la ligne du dessus, puis celle-ci,
        /// chacune avec son étiquette. Sans seconde langue, pas d'étiquette.
        public var translatedTag: String?
        public var alsoTranslated: String?
        public var alsoTranslatedTag: String?
        /// « allions » est une forme de « aller ».
        public var matchedNote: String?
        public var alsoFromTitle = ""
        public var alsoFrom: [String] = []
        /// « went » est une forme de « go » : le mot de base et son sens,
        /// sans avoir à l'ouvrir. Une ligne se touche pour l'ouvrir.
        public var rootsTitle = ""
        public var roots: [Root] = []
        /// « formons » ouvre « former » : la personne et le temps de ce qu'on a tapé.
        public var readings: [Reading] = []
        /// « suis » ouvre « être », et vient aussi de « suivre » : les autres
        /// verbes de la forme, chacun avec son sens et ses lectures.
        public var alsoFormsTitle = ""
        public var alsoForms: [Root] = []
        /// Le tableau du verbe, la forme cherchée surlignée. Seulement pour un
        /// verbe français que `conjugaison` connaît.
        public var conjugation: ConjugationState?
        public var senses: [SenseState] = []
        /// Les sens rangés pour l'œil : une carte par suite de même langue et
        /// de même catégorie. Une longue suite se replie.
        public var senseGroups: [SenseGroup] = []
        public var derivedTitle = ""
        public var derived: [String] = []
        public var wiki: String?
        /// Le cœur, le même que dans le reel : un mot aimé y revient plus souvent.
        public var isLiked = false
        public var likeLabel = ""
        /// Ce que le cœur vient de changer, une fois posé ou retiré.
        public var likedNotice = ""
        public var unlikedNotice = ""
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

    /// Une carte de sens : son titre de langue, sa catégorie, et les sens
    /// qu'elle montre, par leur index dans `senses`.
    public struct SenseGroup: Codable, Equatable, Sendable {
        public var id: Int
        public var heading: String?
        public var category: String?
        public var shown: [Int]
        /// « Xem thêm 12 nghĩa » : absent quand tout est montré.
        public var moreLabel: String?
    }

    public struct Root: Codable, Equatable, Sendable {
        public var word: String
        /// Ses sens dans les langues cochées, comme une ligne de recherche.
        public var meanings: [SearchViewModel.Meaning]
        /// Ce que la forme est dans ce verbe : « je forme », Indicatif présent.
        public var readings: [Reading] = []
    }

    /// Une lecture d'une forme : la forme conjuguée, sujet compris, et son temps.
    public struct Reading: Codable, Equatable, Hashable, Sendable {
        public var text: String
        public var tense: String
    }

    /// Le tableau d'un verbe, prêt à lire. Replié, il ne montre que les
    /// formes non conjuguées, le présent, et les temps où la forme cherchée
    /// paraît.
    public struct ConjugationState: Codable, Equatable, Sendable {
        public var title: String
        /// « se souvenir », avec son pronom.
        public var verb: String
        public var detail: String
        public var note: String?
        public var nonfinite: [Line]
        public var moods: [Mood]
        public var isExpanded: Bool
        public var toggleLabel: String

        public struct Line: Codable, Equatable, Sendable {
            public var label: String
            public var text: String
            public var isHighlighted: Bool
        }
        public struct Mood: Codable, Equatable, Sendable {
            public var title: String
            public var tenses: [Tense]
        }
        public struct Tense: Codable, Equatable, Sendable {
            public var title: String
            public var rows: [Row]
        }
        public struct Row: Codable, Equatable, Sendable {
            public var text: String
            /// La case n'existe pas : falloir n'a pas de « je ».
            public var isMissing: Bool
            public var isHighlighted: Bool
        }
    }

    public struct Elsewhere: Codable, Equatable, Sendable {
        public var language: Language
        public var title: String
        public var word: String
        public var translated: String
    }

    public struct SenseState: Codable, Equatable, Sendable {
        /// Sa place dans l'entrée, de 0 : les numéros recommencent à 1 sous
        /// chaque langue, l'index, lui, ne se répète pas.
        public var index: Int
        public var number: Int
        /// Le nom de la langue, au-dessus du premier sens de chacune, quand
        /// l'entrée en montre deux.
        public var heading: String?
        /// La langue de la glose : la marque [EN] ou [FR] est ôtée du texte
        /// et passe ici.
        public var language: Language
        /// La catégorie et le genre (« Nom masculin », « Verbe »), dans la
        /// langue du mot, quand ils changent : au-dessus du sens, pas dedans.
        public var category: String?
        public var explain: String
        /// La langue de la glose, quand une autre la suit : les deux lignes
        /// portent alors chacune leur étiquette.
        public var explainTag: String?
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
        /// Tous les temps du tableau, ou les seuls utiles.
        case toggleConjugation
        /// Déplier une carte de sens repliée.
        case showAllSenses(Int)
    }

    public private(set) var state = State()
    /// Ce qu'il faut pour redessiner le tableau, replié ou non.
    private var verb: (verb: Verb, aux: Verb?, highlight: String?)?

    private let open: (String, Language) -> Void
    private let user: UserStore
    private let languages: [Language]
    private let edition: Edition
    private let copy: Copy
    private var entry: Entry?
    private var typed = ""
    private var unfolded: Set<Int> = []

    /// `remembers` : chercher un mot l'inscrit à l'historique ; le revoir en
    /// révision, non — sinon réviser changerait l'ordre de ce qu'on révise.
    init(
        query: String, language: Language, languages: [Language], edition: Edition, lexicon: Lexicon, user: UserStore, copy: Copy, remembers: Bool,
        open: @escaping (String, Language) -> Void
    ) {
        self.open = open
        self.user = user
        self.languages = languages
        self.edition = edition
        self.copy = copy
        state.language = language
        state.likeLabel = copy.like
        state.likedNotice = copy.likedNotice
        state.unlikedNotice = copy.unlikedNotice
        state.listenLabel = copy.listen
        state.memoLabel = copy.memo
        state.closeLabel = copy.close
        state.alsoFromTitle = copy.alsoFrom
        state.derivedTitle = copy.derived

        let lookup = (try? lexicon.lookUp(query, in: language)) ?? .notFound(query: query, suggestions: [])
        switch lookup {
        case .found(let entry, let matchedForm, let alsoFrom):
            state.status = .found
            state.title = entry.word
            state.word = entry.word
            state.ipa = entry.ipa.joined(separator: " · ")
            state.hanViet = entry.hanViet.isEmpty ? nil : copy.hanViet(entry.hanViet)
            state.traditional = entry.traditional.map(copy.traditional)
            self.entry = entry
            state.matchedNote = matchedForm.map { copy.matchedForm($0, entry.word) }
            let roots = lexicon.roots(of: entry)
            state.rootsTitle = copy.formOf(entry.word)
            let form = entry.word.lowercased()
            state.roots = roots.map { root in
                Root(
                    word: root.word, meanings: Self.meanings(of: root, edition: edition, copy: copy, user: user),
                    readings: lexicon.verb(root.word).map { Self.readings(of: form, in: $0, copy: copy) } ?? []
                )
            }
            if entry.language == .french, let verb = lexicon.verb(entry.word) {
                // Tapé « formons », ouvert « former » : la forme se surligne.
                let typed = matchedForm?.lowercased()
                let readings = typed.map { Self.readings(of: $0, in: verb, copy: copy) } ?? []
                state.readings = readings
                self.verb = (verb, lexicon.verb(verb.auxiliary), readings.isEmpty ? nil : typed)
                drawConjugation(expanded: false)
            }
            // Les autres verbes de la forme tapée se lisent comme un mot de base.
            if entry.language == .french, let typed = matchedForm?.lowercased() {
                state.alsoFormsTitle = copy.alsoFormOf(typed)
                state.alsoForms = alsoFrom.compactMap { word in
                    guard let verb = lexicon.verb(word), let other = (try? lexicon.entry(word, in: entry.language)) ?? nil else { return nil }
                    let readings = Self.readings(of: typed, in: verb, copy: copy)
                    guard !readings.isEmpty else { return nil }
                    return Root(word: word, meanings: Self.meanings(of: other, edition: edition, copy: copy, user: user), readings: readings)
                }
            }
            // Un mot de base se lit avec son sens : il ne se répète pas en simple renvoi.
            let shown = Set(roots.map(\.word) + state.alsoForms.map(\.word))
            state.alsoFrom = alsoFrom.filter { !shown.contains($0) }
            layout()
            state.derived = entry.derived
            state.wiki = entry.wiki
            // « cet » ouvre « ce » ; l'anglais « CET » reste à un geste. Rien
            // des langues décochées, ni de ce qui ne s'écrit pas pareil.
            typed = query
            let searched = LanguageChoice.search(user, languages).chosen
            state.elsewhere = searched.filter { $0 != language }.compactMap { other in
                guard (try? lexicon.knows(query, in: other)) == true else { return nil }
                return Self.elsewhere(query, in: other, lexicon: lexicon, copy: copy)
            }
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
            state.elsewhere = languages.filter { $0 != language }.compactMap { Self.elsewhere(typed, in: $0, lexicon: lexicon, copy: copy) }
            if !suggestions.isEmpty {
                state.hint = copy.notFoundHint
            } else if state.elsewhere.isEmpty {
                state.hint = copy.notFoundNoHint
            }
        }
    }

    /// Ce que la saisie donne dans une autre langue.
    private static func elsewhere(_ typed: String, in other: Language, lexicon: Lexicon, copy: Copy) -> Elsewhere? {
        guard !typed.isEmpty, case .found(let entry, _, _)? = try? lexicon.lookUp(typed, in: other) else { return nil }
        return Elsewhere(language: other, title: copy.foundElsewhere(other), word: entry.word, translated: entry.translated)
    }

    /// Les sens et la tête, selon les langues montrées.
    private func layout() {
        guard let entry else { return }
        let shown = Self.read(entry, edition: edition, copy: copy, user: user)
        state.translated = shown.top.first?.text ?? Text.withoutAsides(entry.translated)
        let tops = Self.topLines(shown, copy: copy)
        state.translatedTag = tops.first?.tag
        state.alsoTranslated = tops.count > 1 ? tops[1].text : nil
        state.alsoTranslatedTag = tops.count > 1 ? tops[1].tag : nil
        state.senses = Self.withoutEcho(shown.senses, of: [state.translated, state.alsoTranslated].compactMap { $0 })
        group()
    }

    /// Un sens qui redit la ligne du haut, sans rien de plus, ne se lit pas
    /// deux fois : « went », « quá khứ của go », en tête puis dans la carte.
    /// Son titre et sa catégorie passent au sens suivant ; les numéros suivent.
    static func withoutEcho(_ senses: [SenseState], of tops: [String]) -> [SenseState] {
        func bare(_ text: String) -> String {
            Text.withoutAsides(text).lowercased()
                .trimmingCharacters(in: .whitespacesAndNewlines.union(.punctuationCharacters))
        }
        let echoes = Set(tops.map(bare))
        // La ligne du haut perd ses parenthèses : un sens qui en porte dit
        // quelque chose de plus, comme « (từ miệt thị, không nên dùng) ».
        func isEcho(_ sense: SenseState) -> Bool {
            !sense.explain.contains("(") && sense.also?.contains("(") != true
                && echoes.contains(bare(sense.explain)) && (sense.also.map { echoes.contains(bare($0)) } ?? true)
                && sense.examples.isEmpty && sense.note == nil && sense.synonyms.isEmpty && sense.antonyms.isEmpty
        }
        var kept: [SenseState] = []
        var carried: (heading: String?, category: String?, language: Language)?
        for sense in senses {
            var sense = sense
            if let carry = carried, carry.language == sense.language {
                sense.heading = sense.heading ?? carry.heading
                sense.category = sense.category ?? carry.category
            }
            carried = nil
            if isEcho(sense) {
                carried = (sense.heading, sense.category, sense.language)
                continue
            }
            kept.append(sense)
        }
        // Les index et les numéros se refont sur ce qui reste.
        var number = 0
        return kept.enumerated().map { index, sense in
            var sense = sense
            let starts = index == 0 || kept[index - 1].language != sense.language
            number = starts ? 1 : number + 1
            sense.index = index
            sense.number = number
            return sense
        }
    }

    /// Au-delà de cinq sens, une carte n'en montre que quatre : le reste se
    /// déplie à la demande. Les premiers sens sont les plus courants.
    private func group() {
        state.senseGroups = Self.groups(of: state.senses, unfolded: unfolded, copy: copy)
    }

    static func groups(of senses: [SenseState], unfolded: Set<Int>, copy: Copy) -> [SenseGroup] {
        var groups: [SenseGroup] = []
        var members: [[Int]] = []
        for sense in senses {
            if groups.isEmpty || sense.heading != nil || sense.category != nil {
                groups.append(SenseGroup(id: groups.count, heading: sense.heading, category: sense.category, shown: [], moreLabel: nil))
                members.append([])
            }
            members[members.count - 1].append(sense.index)
        }
        for id in groups.indices {
            let all = members[id]
            let folded = all.count > 5 && !unfolded.contains(id)
            groups[id].shown = folded ? Array(all.prefix(4)) : all
            groups[id].moreLabel = folded ? copy.moreSenses(all.count - 4) : nil
        }
        return groups
    }

    /// Les sens d'un mot tels que le réglage les veut lire. Un seul choix
    /// pour tout le dictionnaire, fait dans le panneau de la page : l'ordre
    /// des langues de sens, et celles qu'on lit. La liste des complétions le
    /// suit aussi.
    static func read(_ entry: Entry, edition: Edition, copy: Copy, user: UserStore) -> Glosses {
        let choice = LanguageChoice.meanings(user, edition)
        let order = choice.order.filter { $0 != entry.language }
        let available = glosses(of: entry, edition: edition, copy: copy, order: order, hidden: []).languages
        // Aucune langue cochée que ce mot a (seul l'anglais coché, pour un
        // mot anglais) : on lit tout, plutôt qu'une page vide.
        let read = available.filter(choice.checked.contains)
        let hidden = read.isEmpty ? [] : Set(available).subtracting(read)
        return glosses(of: entry, edition: edition, copy: copy, order: order, hidden: hidden)
    }

    /// Une ligne par temps : « je forme, il forme », Indicatif présent.
    static func readings(of form: String, in verb: Verb, copy: Copy) -> [Reading] {
        var readings: [Reading] = []
        for analysis in Conjugation.analyses(of: form, in: verb) where analysis.slot != "inf" {
            let tense = copy.tenseLabel(analysis.slot)
            if let at = readings.firstIndex(where: { $0.tense == tense }) {
                readings[at].text += ", " + analysis.conjugated
            } else {
                readings.append(Reading(text: analysis.conjugated, tense: tense))
            }
        }
        return readings
    }

    private func drawConjugation(expanded: Bool) {
        guard let (verb, aux, highlight) = self.verb else { return }
        let table = Conjugation.table(of: verb, aux: aux, highlighting: highlight)
        func rows(_ tense: Conjugation.Table.TenseRows) -> [ConjugationState.Row] {
            tense.rows.map { row in
                ConjugationState.Row(
                    text: row.forms.isEmpty ? copy.noSuchForm : row.forms.joined(separator: " ou "),
                    isMissing: row.forms.isEmpty, isHighlighted: row.isHighlighted
                )
            }
        }
        // Replié : le présent, et les temps où la forme cherchée paraît.
        let moods = table.moods.compactMap { mood, tenses -> ConjugationState.Mood? in
            let kept = tenses.filter { expanded || $0.slot == "ind.pres" || $0.isHighlighted }
            guard !kept.isEmpty else { return nil }
            return ConjugationState.Mood(
                title: copy.moodName(mood),
                tenses: kept.map { ConjugationState.Tense(title: copy.tenseName($0.slot), rows: rows($0)) }
            )
        }
        let nonfinite = table.nonfinite.map { tense in
            ConjugationState.Line(
                label: copy.tenseName(tense.slot),
                text: rows(tense).filter { !$0.isMissing }.map(\.text).joined(separator: ", ").ifEmpty(copy.noSuchForm),
                isHighlighted: tense.isHighlighted
            )
        }
        state.conjugation = ConjugationState(
            title: copy.conjugation, verb: Conjugation.lemma(verb),
            detail: copy.verbDetail(group: verb.group, auxiliary: verb.auxiliary), note: verb.note,
            nonfinite: nonfinite, moods: moods, isExpanded: expanded,
            toggleLabel: expanded ? copy.showFewerTenses : copy.showAllTenses
        )
    }

    /// Les lignes de sens d'un mot, dans les langues cochées : celles d'une
    /// ligne de recherche.
    static func meanings(of entry: Entry, edition: Edition, copy: Copy, user: UserStore) -> [SearchViewModel.Meaning] {
        let shown = read(entry, edition: edition, copy: copy, user: user)
        let lines = topLines(shown, copy: copy).filter { !$0.text.isEmpty }.map { SearchViewModel.Meaning(tag: $0.tag, text: $0.text) }
        if lines.isEmpty, !entry.translated.isEmpty { return [SearchViewModel.Meaning(text: Text.withoutAsides(entry.translated))] }
        return lines
    }

    /// Les lignes du haut, chacune derrière son étiquette — même seule :
    /// partout, un sens porte la marque de sa langue.
    static func topLines(_ shown: Glosses, copy: Copy) -> [(tag: String?, text: String)] {
        shown.top.map { (copy.languageTag($0.language), $0.text) }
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

    static func glosses(of entry: Entry, edition: Edition, copy: Copy, order: [Language], hidden: Set<Language> = []) -> Glosses {
        let home = edition.home(of: entry.language)
        let third = edition.third(of: entry.language)
        let rank = { (language: Language) in order.firstIndex(of: language) ?? order.count }
        struct Part {
            var own: Bool
            var language: Language
            var sense: Sense
            var explain: String
            /// Le même sens dans une autre langue, sous la glose.
            var also: (language: Language, text: String)?
            var gender: Text.Gender?
        }
        var parts: [Part] = entry.explains.map { sense in
            let english = sense.en?.isEmpty == false ? sense.en : nil
            if !sense.isOwn, let mark = Text.foreignMark(sense.explain) {
                return Part(own: false, language: mark.language, sense: sense, explain: mark.explain)
            }
            return Part(own: sense.isOwn, language: home, sense: sense, explain: sense.explain,
                        also: english.flatMap { text in third.map { ($0, text) } })
        }
        // « (Danh từ) [giống đực] thuê bao » : le genre sort de la glose et
        // rejoint la catégorie. Le lexique ne l'écrit qu'au premier d'une
        // suite de sens du même genre : les suivants le reprennent.
        var last: (category: String, gender: Text.Gender?)?
        for index in parts.indices {
            guard parts[index].own, let (raw, rest) = Text.leadingGroup(parts[index].explain) else {
                last = nil
                continue
            }
            if let (gender, gloss) = Text.leadingGender(rest) {
                parts[index].explain = "(\(raw)) \(gloss)"
                parts[index].gender = gender
            } else if let last, last.category == raw {
                parts[index].gender = last.gender
            }
            last = (raw, parts[index].gender)
        }
        let candidates = [home] + (third.map { [$0] } ?? [])
        let languages = candidates
            .filter { language in parts.contains { $0.language == language || ($0.also != nil && language == third) } }
            .sorted { rank($0) < rank($1) }
        let summaries = candidates.reduce(into: [Language: String]()) { out, language in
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
        // Les titres et les numéros suivent la langue, pas la source.
        let many = Set(sorted.map(\.language)).count > 1

        var number = 0
        var lastCategory: String?
        // « abonnement » est un « nom masculin », pas un « danh từ » : la
        // grammaire d'un mot se dit dans sa langue.
        let grammar = Copy.grammar(of: entry.language, otherwise: copy)
        let senses = sorted.enumerated().map { index, part in
            let starts = index == 0 || sorted[index - 1].language != part.language
            number = starts ? 1 : number + 1
            // « (Danh từ) Échelle. » : la catégorie sort du sens et se pose
            // au-dessus, une fois par suite de sens de même catégorie.
            var explain = part.explain
            var category: String?
            if let (raw, rest) = Text.leadingGroup(part.explain), let label = grammar.partOfSpeech(raw, part.gender) {
                explain = rest
                category = starts || label != lastCategory ? label : nil
                lastCategory = label
            } else {
                lastCategory = nil
            }
            // La note est écrite en français : elle part avec le français.
            let french = part.language == home || part.also?.language == home
            return SenseState(
                index: index, number: number,
                heading: many && starts ? copy.sensesHeading(part.language) : nil,
                language: part.language, category: category, explain: explain,
                explainTag: part.also == nil ? nil : copy.languageTag(part.language),
                also: part.also?.text, alsoTag: part.also.map { copy.languageTag($0.language) },
                note: part.own && !french ? nil : part.sense.note,
                examples: part.sense.exampleSentences.map {
                    $0.arranged(alsoFirst: part.own && part.language == third, both: part.also != nil)
                },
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
            // Les parenthèses partent d'abord : un « ; » ou un « . » qu'elles
            // contiennent ne coupe rien (« China (a country in Asia; …) »).
            let bare = Text.asideless(Text.bareSense(part.explain))
            let first = bare.components(separatedBy: ". ").first ?? bare
            return String(first.split(separator: ";").first ?? "").trimmingCharacters(in: .whitespaces)
        }
        for line in (own.isEmpty ? wiki : own) {
            let short = Text.asideless(line)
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
        case .toggleConjugation:
            guard let shown = state.conjugation else { return }
            drawConjugation(expanded: !shown.isExpanded)
        case .showAllSenses(let id):
            guard state.senseGroups.indices.contains(id) else { return }
            unfolded.insert(id)
            group()
        case .hideMemo:
            state.isMemoShown = false
        }
    }

    // MARK: Introspection

    public var nodeName: String { "entry" }
    public func nodeState() throws -> Data { try Input.encode(state) }
    public var childNode: (any Introspectable)? { nil }
    public var nodeActions: [(name: String, input: String)] { [("open", "{word}"), ("openElsewhere", "{name: \(names)}"), ("like", ""), ("showMemo", ""), ("hideMemo", ""), ("toggleConjugation", ""), ("showAllSenses", "{id}")] }

    private var names: String { languages.map(\.rawValue).joined(separator: "|") }

    public func perform(_ action: String, input: Data?) throws -> Bool {
        switch action {
        case "open": send(.open(try Input.decode(Input.Word.self, input, action: action, expected: "{word}").word))
        case "openElsewhere":
            let name = try Input.decode(Input.Name.self, input, action: action, expected: "{name}").name
            guard let language = Language(rawValue: name), languages.contains(language) else {
                throw IntrospectionError.badInput(action: action, expected: "{name: \(names)}")
            }
            send(.openElsewhere(language))
        case "like": send(.like)
        case "showMemo": send(.showMemo)
        case "hideMemo": send(.hideMemo)
        case "toggleConjugation": send(.toggleConjugation)
        case "showAllSenses": send(.showAllSenses(try Input.decode(Input.Number.self, input, action: action, expected: "{id}").id))
        default: return false
        }
        return true
    }
}

extension EntryViewModel: Hashable {
    public nonisolated static func == (lhs: EntryViewModel, rhs: EntryViewModel) -> Bool { lhs === rhs }
    public nonisolated func hash(into hasher: inout Hasher) { hasher.combine(ObjectIdentifier(self)) }
}

private extension String {
    func ifEmpty(_ other: String) -> String { isEmpty ? other : self }
}
