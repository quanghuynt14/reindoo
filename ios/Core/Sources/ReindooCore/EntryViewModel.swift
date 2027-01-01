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
        /// Une page par langue où le mot se lit, dans l'ordre du réglage : un
        /// mot anglais a VI puis FR. Rien d'une langue ne passe dans l'autre.
        public var pages: [Page] = []
        /// La page sous les yeux. La première, tant qu'on n'a rien touché.
        public var tab: Language?
        /// « allions » est une forme de « aller ».
        public var matchedNote: String?
        public var alsoFromTitle = ""
        public var alsoFrom: [String] = []
        /// « went » est une forme de « go » : le mot de base et son sens,
        /// sans avoir à l'ouvrir (`Page.roots`).
        public var rootsTitle = ""
        /// « formons » ouvre « former » : la personne et le temps de ce qu'on a tapé.
        public var readings: [Reading] = []
        /// « suis » ouvre « être », et vient aussi de « suivre » : les autres
        /// verbes de la forme (`Page.alsoForms`), avec leur sens et leurs lectures.
        public var alsoFormsTitle = ""
        /// Le tableau du verbe, la forme cherchée surlignée. Seulement pour un
        /// verbe français que `conjugaison` connaît.
        public var conjugation: ConjugationState?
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
        /// La phrase où l'on a vu ce mot.
        public var sentence: SentenceState?
        /// « Ajouter la phrase… » : absent quand il y en a une, ou que
        /// l'édition n'en garde pas.
        public var addSentenceLabel: String?
        public var editSentenceLabel = ""
        /// La phrase qu'on écrit, par-dessus l'entrée.
        public var editor: SentenceEditor?

        // Introuvable
        public var hint: String?
        public var suggestions: [String] = []
        /// Le mot manque ici, mais l'autre dictionnaire l'a.
        public var elsewhere: [Elsewhere] = []
    }

    public struct SentenceEditor: Codable, Equatable, Sendable {
        public var title: String
        public var prompt: String
        public var text: String
        public var saveLabel: String
        public var cancelLabel: String
    }

    /// Le mot dans une seule langue : sa ligne du haut, ses sens, et les mots
    /// de base, lus dans cette langue eux aussi.
    public struct Page: Codable, Equatable, Sendable, Identifiable {
        public var id: Language { language }
        public var language: Language
        /// « VI », sur l'onglet ; le nom entier pour VoiceOver.
        public var tag: String
        public var name: String
        public var translated: String
        public var senses: [SenseState]
        /// Les sens rangés pour l'œil : une carte par suite de même
        /// catégorie. Une longue suite se replie.
        public var senseGroups: [SenseGroup] = []
        public var roots: [Root] = []
        public var alsoForms: [Root] = []
    }

    /// Une carte de sens : sa catégorie, et les sens qu'elle montre, par leur
    /// index dans `senses`.
    public struct SenseGroup: Codable, Equatable, Sendable {
        public var id: Int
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
        /// Sa place dans la page, de 0.
        public var index: Int
        public var number: Int
        /// La catégorie et le genre (« Danh từ giống đực »), dans la langue de
        /// la page, quand ils changent : au-dessus du sens, pas dedans.
        public var category: String?
        public var explain: String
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
        /// Lire le mot dans une autre langue : l'onglet touché, ou la page glissée.
        case showTab(Language)
        /// Poser ou retirer le cœur.
        case like
        /// Ouvrir la note pour retenir le mot, s'il en a une.
        case showMemo
        case hideMemo
        /// Tous les temps du tableau, ou les seuls utiles.
        case toggleConjugation
        /// Déplier une carte de sens repliée, sur la page ouverte.
        case showAllSenses(Int)
        /// Écrire, coller ou corriger la phrase où l'on a vu le mot.
        case editSentence
        case writeSentence(String)
        /// Une phrase vide retire celle qui était gardée.
        case saveSentence
        case closeEditor
    }

    public private(set) var state = State()
    /// Ce qu'il faut pour redessiner le tableau, replié ou non.
    private var verb: (verb: Verb, aux: Verb?, highlight: String?)?

    private let open: (String, Language, SentenceDraft?) -> Void
    private let lexicon: Lexicon
    /// La phrase d'où l'on vient, tant que le bon mot n'est pas trouvé.
    private let draft: SentenceDraft?
    private let user: UserStore
    private let languages: [Language]
    private let edition: Edition
    private let copy: Copy
    private var typed = ""
    private var unfolded: [Language: Set<Int>] = [:]

    /// `remembers` : chercher un mot l'inscrit à l'historique ; le revoir en
    /// révision, non — sinon réviser changerait l'ordre de ce qu'on révise.
    init(
        query: String, language: Language, languages: [Language], edition: Edition, lexicon: Lexicon, user: UserStore, copy: Copy, remembers: Bool,
        draft: SentenceDraft? = nil,
        open: @escaping (String, Language, SentenceDraft?) -> Void
    ) {
        self.open = open
        self.lexicon = lexicon
        self.draft = draft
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
        state.editSentenceLabel = copy.editSentence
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
            state.matchedNote = matchedForm.map { copy.matchedForm($0, entry.word) }
            let roots = lexicon.roots(of: entry)
            state.rootsTitle = copy.formOf(entry.word)
            let form = entry.word.lowercased()
            let rootRows = roots.map { root in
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
            var alsoForms: [Root] = []
            if entry.language == .french, let typed = matchedForm?.lowercased() {
                state.alsoFormsTitle = copy.alsoFormOf(typed)
                alsoForms = alsoFrom.compactMap { word in
                    guard let verb = lexicon.verb(word), let other = (try? lexicon.entry(word, in: entry.language)) ?? nil else { return nil }
                    let readings = Self.readings(of: typed, in: verb, copy: copy)
                    guard !readings.isEmpty else { return nil }
                    return Root(word: word, meanings: Self.meanings(of: other, edition: edition, copy: copy, user: user), readings: readings)
                }
            }
            // Un mot de base se lit avec son sens : il ne se répète pas en simple renvoi.
            let shown = Set(roots.map(\.word) + alsoForms.map(\.word))
            state.alsoFrom = alsoFrom.filter { !shown.contains($0) }
            layout(entry, roots: rootRows, alsoForms: alsoForms)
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
            if let draft { try? user.setSentence(WordKey(language, entry.word), draft.text, form: draft.form) }
            readSentence()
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

    /// Les pages, une par langue montrée.
    private func layout(_ entry: Entry, roots: [Root], alsoForms: [Root]) {
        // Une entrée sans sens a encore sa ligne courte : une page la porte.
        let read = Self.languages(of: entry, edition: edition, user: user)
        let shown = read.isEmpty ? [edition.home(of: entry.language)] : read
        state.pages = shown.map { language in
            let top = Self.topLine(of: entry, in: language, edition: edition) ?? Text.withoutAsides(entry.translated)
            let tag = copy.languageTag(language)
            // Un mot de base se lit dans la langue de la page. S'il ne l'a
            // pas, ce qu'il a vaut mieux qu'un mot nu.
            func inThisLanguage(_ rows: [Root]) -> [Root] {
                rows.map { row in
                    var row = row
                    let own = row.meanings.filter { $0.tag == tag }
                    if !own.isEmpty { row.meanings = own }
                    return row
                }
            }
            return Page(
                language: language, tag: tag, name: copy.languageName(language), translated: top,
                senses: Self.withoutEcho(Self.senses(of: entry, in: language, edition: edition, copy: copy), of: top),
                roots: inThisLanguage(roots), alsoForms: inThisLanguage(alsoForms)
            )
        }
        state.tab = state.pages.first?.language
        group()
    }

    /// Un sens qui redit la ligne du haut, sans rien de plus, ne se lit pas
    /// deux fois : « went », « quá khứ của go », en tête puis dans la carte.
    /// Sa catégorie passe au sens suivant ; les numéros suivent.
    static func withoutEcho(_ senses: [SenseState], of top: String) -> [SenseState] {
        func bare(_ text: String) -> String {
            Text.withoutAsides(text).lowercased()
                .trimmingCharacters(in: .whitespacesAndNewlines.union(.punctuationCharacters))
        }
        let echo = bare(top)
        // La ligne du haut perd ses parenthèses : un sens qui en porte dit
        // quelque chose de plus, comme « (từ miệt thị, không nên dùng) ».
        func isEcho(_ sense: SenseState) -> Bool {
            !sense.explain.contains("(") && bare(sense.explain) == echo
                && sense.examples.isEmpty && sense.note == nil && sense.synonyms.isEmpty && sense.antonyms.isEmpty
        }
        var kept: [SenseState] = []
        var carried: String?
        for sense in senses {
            var sense = sense
            sense.category = sense.category ?? carried
            carried = nil
            if isEcho(sense) {
                carried = sense.category
                continue
            }
            // Les index et les numéros se refont sur ce qui reste.
            sense.index = kept.count
            sense.number = kept.count + 1
            kept.append(sense)
        }
        return kept
    }

    /// Au-delà de cinq sens, une carte n'en montre que quatre : le reste se
    /// déplie à la demande. Les premiers sens sont les plus courants.
    private func group() {
        for index in state.pages.indices {
            let page = state.pages[index]
            state.pages[index].senseGroups = Self.groups(of: page.senses, unfolded: unfolded[page.language] ?? [], copy: copy)
        }
    }

    static func groups(of senses: [SenseState], unfolded: Set<Int>, copy: Copy) -> [SenseGroup] {
        var groups: [SenseGroup] = []
        var members: [[Int]] = []
        for sense in senses {
            if groups.isEmpty || sense.category != nil {
                groups.append(SenseGroup(id: groups.count, category: sense.category, shown: [], moreLabel: nil))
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

    /// Les langues où ce mot se lit, dans l'ordre du réglage. Un seul choix
    /// pour tout le dictionnaire, fait dans le panneau de la page de recherche.
    /// La liste des complétions le suit aussi.
    static func languages(of entry: Entry, edition: Edition, user: UserStore) -> [Language] {
        let choice = LanguageChoice.meanings(user, edition)
        let third = edition.third(of: entry.language)
        let parts = Self.parts(of: entry, edition: edition)
        let available = choice.order.filter { language in
            language != entry.language && parts.contains { $0.language == language || ($0.also != nil && language == third) }
        }
        // Aucune langue cochée que ce mot a (seul l'anglais coché, pour un
        // mot anglais) : on lit tout, plutôt qu'une page vide.
        let read = available.filter(choice.checked.contains)
        return read.isEmpty ? available : read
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
    /// ligne de recherche, chacune derrière son étiquette, deux au plus.
    static func meanings(of entry: Entry, edition: Edition, copy: Copy, user: UserStore) -> [SearchViewModel.Meaning] {
        let lines = languages(of: entry, edition: edition, user: user).prefix(2).compactMap { language in
            topLine(of: entry, in: language, edition: edition).map { SearchViewModel.Meaning(tag: copy.languageTag(language), text: $0) }
        }
        if lines.isEmpty, !entry.translated.isEmpty { return [SearchViewModel.Meaning(text: Text.withoutAsides(entry.translated))] }
        return lines
    }

    /// Un sens de l'entrée, avant de choisir la langue où il se lit.
    private struct Part {
        var own: Bool
        var language: Language
        var sense: Sense
        var explain: String
        /// Le même sens dans la troisième langue (entrées reindoo).
        var also: String?
        var gender: Text.Gender?
    }

    private static func parts(of entry: Entry, edition: Edition) -> [Part] {
        let home = edition.home(of: entry.language)
        let hasThird = edition.third(of: entry.language) != nil
        // « (Danh từ) [giống đực] thuê bao » : le genre sort de la glose et
        // rejoint la catégorie. Le lexique ne l'écrit qu'au premier d'une
        // suite de sens du même genre : les suivants le reprennent.
        var last: (category: String, gender: Text.Gender?)?
        return entry.explains.map { sense -> Part in
            if !sense.isOwn, let mark = Text.foreignMark(sense.explain) {
                return Part(own: false, language: mark.language, sense: sense, explain: mark.explain)
            }
            var part = Part(own: sense.isOwn, language: home, sense: sense, explain: sense.explain)
            if hasThird, let third = sense.en, !third.isEmpty { part.also = third }
            guard part.own, let (raw, rest) = Text.leadingGroup(part.explain) else {
                last = nil
                return part
            }
            if let (gender, gloss) = Text.leadingGender(rest) {
                part.explain = "(\(raw)) \(gloss)"
                part.gender = gender
            } else if let last, last.category == raw {
                part.gender = last.gender
            }
            last = (raw, part.gender)
            return part
        }
    }

    /// Les sens d'un mot dans une langue, et rien d'une autre : ceux de
    /// reindoo avant ceux du Wiktionnaire.
    static func senses(of entry: Entry, in language: Language, edition: Edition, copy: Copy) -> [SenseState] {
        // Sous l'onglet VI, « abonnement » est un « danh từ giống đực » ; sous
        // EN, un « masculine noun » : la page ne parle qu'une langue.
        let grammar = Copy.grammar(in: language, otherwise: copy)
        let isThird = language == edition.third(of: entry.language)
        let all = parts(of: entry, edition: edition)
        var lastCategory: String?
        var out: [SenseState] = []
        for part in all.filter(\.own) + all.filter({ !$0.own }) {
            // Un sens reindoo porte ses deux langues ; on en lit une.
            let fromThird = part.own && isThird
            guard fromThird ? part.also != nil : part.language == language else { continue }
            // « (Danh từ) Échelle. » : la catégorie sort du sens et se pose
            // au-dessus, une fois par suite de sens de même catégorie.
            var explain = part.explain
            var category: String?
            if let (raw, rest) = Text.leadingGroup(part.explain), let label = grammar.partOfSpeech(raw, part.gender) {
                explain = rest
                category = label != lastCategory ? label : nil
                lastCategory = label
            } else {
                lastCategory = nil
            }
            if fromThird, let also = part.also {
                explain = (Text.leadingMarks(explain).compactMap(grammar.register).map { "[\($0)]" } + [also]).joined(separator: " ")
            }
            out.append(SenseState(
                index: out.count, number: out.count + 1, category: category, explain: explain,
                // La note est écrite dans la première langue : elle y reste.
                note: fromThird ? nil : part.sense.note,
                examples: part.sense.exampleSentences.map { $0.translated(inThird: fromThird) },
                synonymsTitle: copy.synonyms, synonyms: part.sense.synonyms,
                antonymsTitle: copy.antonyms, antonyms: part.sense.antonyms
            ))
        }
        return out
    }

    /// La ligne courte d'une langue. Dans la langue du dictionnaire, c'est
    /// `translated`, s'il en a un sens ; sinon `translated` a été tiré de
    /// l'anglais. Ailleurs : la troisième langue des sens reindoo d'abord,
    /// sinon les premières gloses du Wiktionnaire.
    private static func topLine(of entry: Entry, in language: Language, edition: Edition) -> String? {
        let parts = Self.parts(of: entry, edition: edition)
        if language == edition.home(of: entry.language) {
            guard parts.contains(where: { $0.language == language }) else { return nil }
            let line = Text.withoutAsides(entry.translated)
            return line.isEmpty ? nil : line
        }
        var lines: [String] = []
        let own = parts.filter(\.own).compactMap(\.also)
        let wiki = parts.filter { !$0.own && $0.language == language }.map { part in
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
            // Un renvoi mène à un autre mot, que la phrase n'a pas. Une
            // proposition, faute d'entrée, est le mot qu'on y a lu.
            open(word, state.language, state.status == .notFound ? draft : nil)
        case .openElsewhere(let language):
            // On rouvre ce qui a été tapé : la note « est une forme de » suit.
            guard state.elsewhere.contains(where: { $0.language == language }) else { return }
            open(typed, language, draft)
        case .showTab(let language):
            guard language != state.tab, state.pages.contains(where: { $0.language == language }) else { return }
            state.tab = language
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
            guard let page = state.pages.first(where: { $0.language == state.tab }), page.senseGroups.indices.contains(id) else { return }
            unfolded[page.language, default: []].insert(id)
            group()
        case .hideMemo:
            state.isMemoShown = false
        case .editSentence:
            guard state.status == .found, edition == .reindoo else { return }
            state.editor = SentenceEditor(
                title: copy.sentenceTitle, prompt: copy.sentencePrompt, text: state.sentence?.text ?? "",
                saveLabel: copy.save, cancelLabel: copy.cancel
            )
        case .writeSentence(let text):
            guard state.editor != nil else { return }
            state.editor?.text = text
        case .saveSentence:
            guard let editor = state.editor else { return }
            let key = WordKey(state.language, state.word)
            let text = SentenceText.clean(editor.text)
            do {
                if text.isEmpty {
                    try user.removeSentence(key)
                } else {
                    let form = SentenceText.form(of: key.word, in: text, key.language, lexicon: lexicon)
                    try user.setSentence(key, text, form: form, corrects: true)
                }
            } catch {
                // Rien n'est écrit : la phrase reste à l'écran, à réessayer.
                return
            }
            state.editor = nil
            readSentence()
        case .closeEditor:
            state.editor = nil
        }
    }

    private func readSentence() {
        guard edition == .reindoo else { return }
        let seen = (try? user.sentence(WordKey(state.language, state.word))) ?? nil
        state.sentence = seen.map { SentenceState($0, now: user.currentTime(), copy: copy) }
        state.addSentenceLabel = seen == nil ? copy.addSentence : nil
    }

    // MARK: Introspection

    public var nodeName: String { "entry" }
    public func nodeState() throws -> Data { try Input.encode(state) }
    public var childNode: (any Introspectable)? { nil }
    public var nodeActions: [(name: String, input: String)] { [("open", "{word}"), ("openElsewhere", "{name: \(names)}"), ("showTab", "{name: \(names)}"), ("like", ""), ("showMemo", ""), ("hideMemo", ""), ("toggleConjugation", ""), ("showAllSenses", "{id}"), ("editSentence", ""), ("writeSentence", "{text}"), ("saveSentence", ""), ("closeEditor", "")] }

    private var names: String { languages.map(\.rawValue).joined(separator: "|") }

    public func perform(_ action: String, input: Data?) throws -> Bool {
        switch action {
        case "open": send(.open(try Input.decode(Input.Word.self, input, action: action, expected: "{word}").word))
        case "openElsewhere", "showTab":
            let name = try Input.decode(Input.Name.self, input, action: action, expected: "{name}").name
            guard let language = Language(rawValue: name), languages.contains(language) else {
                throw IntrospectionError.badInput(action: action, expected: "{name: \(names)}")
            }
            send(action == "showTab" ? .showTab(language) : .openElsewhere(language))
        case "like": send(.like)
        case "showMemo": send(.showMemo)
        case "hideMemo": send(.hideMemo)
        case "toggleConjugation": send(.toggleConjugation)
        case "showAllSenses": send(.showAllSenses(try Input.decode(Input.Number.self, input, action: action, expected: "{id}").id))
        case "editSentence": send(.editSentence)
        case "writeSentence": send(.writeSentence(try Input.decode(Input.Text.self, input, action: action, expected: "{text}").text))
        case "saveSentence": send(.saveSentence)
        case "closeEditor": send(.closeEditor)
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
