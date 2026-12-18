import Foundation

/// Une case d'un temps : aucune forme (falloir n'a pas de « je »), une, ou
/// deux quand la langue admet les deux (« paie », « paye »). Dans
/// `verbs.json`, null, un texte ou une liste.
public struct Cell: Codable, Equatable, Sendable {
    public var forms: [String]

    public init(_ forms: [String]) { self.forms = forms }

    public init(from decoder: Decoder) throws {
        let c = try decoder.singleValueContainer()
        if c.decodeNil() {
            forms = []
        } else if let one = try? c.decode(String.self) {
            forms = [one]
        } else {
            forms = try c.decode([String].self)
        }
    }

    public func encode(to encoder: Encoder) throws {
        var c = encoder.singleValueContainer()
        switch forms.count {
        case 0: try c.encodeNil()
        case 1: try c.encode(forms[0])
        default: try c.encode(forms)
        }
    }
}

/// Un verbe du dépôt `conjugaison` (`data/verbs.json`) : ses huit temps
/// simples, ses participes, son auxiliaire. Les temps composés se
/// construisent ici, avec l'auxiliaire. Les noms de champs du fichier sont
/// reliés à l'app ici, et nulle part ailleurs.
public struct Verb: Codable, Equatable, Sendable {
    public var id: String
    public var infinitive: String
    /// « 1ᵉʳ groupe », tel que le fichier l'écrit.
    public var group: String
    public var auxiliary: String
    public var note: String?
    /// `ind.pres` → je, tu, il, nous, vous, ils. L'impératif : tu, nous, vous.
    public var tenses: [String: [Cell]]
    public var presentParticiple: Cell
    /// Masculin et féminin singulier, masculin et féminin pluriel.
    public var pastParticiple: [Cell]
    /// Ne s'emploie qu'avec un pronom réfléchi : « se souvenir ».
    public var isPronominal: Bool
    /// « je hurle », jamais « j'hurle ».
    public var hAspire: Bool

    private enum Keys: String, CodingKey {
        case id, note, tenses
        case infinitive = "infinitif", group = "groupe", auxiliary = "auxiliaire"
        case presentParticiple = "participe_present", pastParticiple = "participe_passe"
        case isPronominal = "pronominal", hAspire = "h_aspire"
    }

    public init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: Keys.self)
        id = try c.decode(String.self, forKey: .id)
        infinitive = try c.decode(String.self, forKey: .infinitive)
        group = try c.decode(String.self, forKey: .group)
        auxiliary = try c.decode(String.self, forKey: .auxiliary)
        note = try c.decodeIfPresent(String.self, forKey: .note)
        tenses = try c.decode([String: [Cell]].self, forKey: .tenses)
        presentParticiple = try c.decodeIfPresent(Cell.self, forKey: .presentParticiple) ?? Cell([])
        pastParticiple = try c.decodeIfPresent([Cell].self, forKey: .pastParticiple) ?? []
        isPronominal = try c.decodeIfPresent(Bool.self, forKey: .isPronominal) ?? false
        hAspire = try c.decodeIfPresent(Bool.self, forKey: .hAspire) ?? false
    }

    public func encode(to encoder: Encoder) throws {
        var c = encoder.container(keyedBy: Keys.self)
        try c.encode(id, forKey: .id)
        try c.encode(infinitive, forKey: .infinitive)
        try c.encode(group, forKey: .group)
        try c.encode(auxiliary, forKey: .auxiliary)
        try c.encodeIfPresent(note, forKey: .note)
        try c.encode(tenses, forKey: .tenses)
        try c.encode(presentParticiple, forKey: .presentParticiple)
        try c.encode(pastParticiple, forKey: .pastParticiple)
        if isPronominal { try c.encode(true, forKey: .isPronominal) }
        if hAspire { try c.encode(true, forKey: .hAspire) }
    }

    /// Toutes les formes que le verbe prend seul : celles qu'on tape. Les
    /// temps composés n'en ajoutent pas, ils empruntent l'auxiliaire.
    public var allForms: Set<String> {
        var forms: Set<String> = [infinitive]
        for cells in tenses.values { for cell in cells { forms.formUnion(cell.forms) } }
        forms.formUnion(presentParticiple.forms)
        for cell in pastParticiple { forms.formUnion(cell.forms) }
        return forms
    }

    /// Le fichier entier : `{"verbs": [...]}`.
    struct File: Decodable { var verbs: [Verb] }
}

/// La conjugaison d'un verbe, et l'inverse : d'une forme, retrouver le
/// verbe, la personne et le temps. Portée de `scripts/build_xml.py` du dépôt
/// `conjugaison`, qui fait la même chose pour Dictionary.app.
public enum Conjugation {
    public enum Kind: Sendable { case simple, compound }

    public struct Tense: Sendable {
        /// `ind.pres`, `ind.pc`… Un temps composé emprunte l'auxiliaire au temps `source`.
        public var slot: String
        public var kind: Kind
        public var source: String
    }

    /// Les modes, puis leurs temps, dans l'ordre d'un Bescherelle.
    public static let plan: [(mood: String, tenses: [Tense])] = [
        ("ind", [
            Tense(slot: "ind.pres", kind: .simple, source: "ind.pres"),
            Tense(slot: "ind.pc", kind: .compound, source: "ind.pres"),
            Tense(slot: "ind.imp", kind: .simple, source: "ind.imp"),
            Tense(slot: "ind.pqp", kind: .compound, source: "ind.imp"),
            Tense(slot: "ind.ps", kind: .simple, source: "ind.ps"),
            Tense(slot: "ind.pa", kind: .compound, source: "ind.ps"),
            Tense(slot: "ind.fut", kind: .simple, source: "ind.fut"),
            Tense(slot: "ind.fa", kind: .compound, source: "ind.fut"),
        ]),
        ("cond", [
            Tense(slot: "cond.pres", kind: .simple, source: "cond.pres"),
            Tense(slot: "cond.passe", kind: .compound, source: "cond.pres"),
        ]),
        ("subj", [
            Tense(slot: "subj.pres", kind: .simple, source: "subj.pres"),
            Tense(slot: "subj.passe", kind: .compound, source: "subj.pres"),
            Tense(slot: "subj.imp", kind: .simple, source: "subj.imp"),
            Tense(slot: "subj.pqp", kind: .compound, source: "subj.imp"),
        ]),
        ("imper", [
            Tense(slot: "imper.pres", kind: .simple, source: "imper.pres"),
            Tense(slot: "imper.passe", kind: .compound, source: "imper.pres"),
        ]),
    ]

    /// Les formes non conjuguées, après les temps.
    public static let nonfinite = ["inf", "part.pres", "part.passe"]

    // MARK: Sujets et élision

    static let subjects = ["je", "tu", "il", "nous", "vous", "ils"]
    static let vowels = Set("aeiouàâäéèêëîïôöùûüy")
    static let elidable: Set = ["je", "que", "me", "te", "se"]
    /// Le pronom réfléchi passe derrière à l'impératif, et change : « souviens-toi ».
    static let pronouns = ["me", "te", "se", "nous", "vous", "se"]
    static let imperativePronouns = ["toi", "nous", "vous"]

    /// « que » + « il » → « qu’il ». Le h aspiré l'interdit : « je hurle ».
    static func elide(_ left: String, _ right: String, aspire: Bool = false) -> String {
        let head = right.split(separator: " ", maxSplits: 1).first.map { $0.lowercased() } ?? ""
        if aspire, head.first == "h" { return left + " " + right }
        if elidable.contains(left), let first = head.first, vowels.contains(first) || first == "h" {
            return String(left.dropLast()) + "’" + right
        }
        return left + " " + right
    }

    /// « aie vécu » → « que j’aie vécu ». De droite à gauche : le pronom
    /// réfléchi se colle au verbe, le sujet au tout, « que » en dernier.
    static func withSubject(_ verb: Verb, _ slot: String, _ index: Int, _ form: String) -> String {
        var form = form
        let imperative = slot.hasPrefix("imper.")
        if verb.isPronominal {
            if imperative { return "\(form)-\(imperativePronouns[index])" }
            form = elide(pronouns[index], form, aspire: verb.hAspire)
        }
        if imperative { return form }
        let cell = elide(subjects[index], form, aspire: verb.hAspire)
        return slot.hasPrefix("subj.") ? elide("que", cell) : cell
    }

    /// Le verbe tel qu'il se nomme : « vivre », mais « se souvenir ».
    public static func lemma(_ verb: Verb) -> String {
        verb.isPronominal ? elide("se", verb.infinitive, aspire: verb.hAspire) : verb.infinitive
    }

    /// Ce qu'affiche une case : « je paie ou je paye ».
    static func show(_ forms: [String]) -> String { forms.joined(separator: " ou ") }

    // MARK: Les cases

    /// Avec être, le participe s'accorde avec le sujet : « nous sommes montés ».
    /// Avec avoir, jamais dans un tableau.
    static func agreedParticiples(_ verb: Verb, _ slot: String) -> [[String]] {
        let singular = verb.pastParticiple.first?.forms ?? []
        guard verb.auxiliary == "être" else { return Array(repeating: singular, count: 6) }
        let plural = verb.pastParticiple.count > 2 && !verb.pastParticiple[2].forms.isEmpty ? verb.pastParticiple[2].forms : singular
        let plurals = slot.hasPrefix("imper.") ? [false, true, true] : [false, false, false, true, true, true]
        return plurals.map { $0 ? plural : singular }
    }

    /// Les personnes que le verbe connaît : falloir n'a que « il ». Un temps
    /// composé se construit là où le verbe se conjugue, pas là où l'auxiliaire le fait.
    static func persons(_ verb: Verb) -> Set<Int> {
        let simple = plan.flatMap(\.tenses).filter { $0.kind == .simple && !$0.slot.hasPrefix("imper.") }.map(\.source)
        return Set((0..<6).filter { index in
            simple.contains { (verb.tenses[$0]?[safe: index]?.forms.isEmpty == false) }
        })
    }

    /// Les cases composées, sans sujet : « ai vécu », « sommes montés ».
    static func compound(_ verb: Verb, aux: Verb, _ slot: String, source: String) -> [[String]] {
        let cells = verb.tenses[source] ?? []
        let possible: [Bool]
        if slot.hasPrefix("imper.") {
            // « sois-toi souvenu » ne se dit pas.
            if verb.isPronominal { return cells.map { _ in [] } }
            possible = cells.map { !$0.forms.isEmpty }
        } else {
            let known = persons(verb)
            possible = cells.indices.map(known.contains)
        }
        let participles = agreedParticiples(verb, slot)
        return cells.indices.map { index in
            guard possible[index] else { return [] }
            let auxiliaries = aux.tenses[source]?[safe: index]?.forms ?? []
            return auxiliaries.flatMap { a in participles[index].map { "\(a) \($0)" } }
        }
    }

    /// Les cases d'un temps, sujet compris. Une case vide est `[]`.
    static func cells(_ verb: Verb, aux: Verb?, _ tense: Tense) -> [[String]]? {
        let raw: [[String]]
        switch tense.kind {
        case .simple:
            guard let cells = verb.tenses[tense.source] else { return nil }
            raw = cells.map(\.forms)
        case .compound:
            guard let aux else { return nil }
            raw = compound(verb, aux: aux, tense.slot, source: tense.source)
        }
        return raw.enumerated().map { index, forms in forms.map { withSubject(verb, tense.slot, index, $0) } }
    }

    static func nonfiniteCells(_ verb: Verb, _ slot: String) -> [[String]] {
        switch slot {
        case "inf": return [[lemma(verb)]]
        case "part.pres":
            let forms = verb.presentParticiple.forms
            return [verb.isPronominal ? forms.map { elide("se", $0, aspire: verb.hAspire) } : forms]
        default: return verb.pastParticiple.map(\.forms)
        }
    }

    // MARK: L'inverse

    /// Une lecture d'une forme : « je forme », Indicatif présent.
    public struct Analysis: Equatable, Sendable {
        public var slot: String
        public var conjugated: String
    }

    /// Toutes les lectures d'une forme dans ce verbe, jamais la première
    /// seulement : « dis » est le présent et le passé simple de dire. Les
    /// temps simples et les formes non conjuguées ; un temps composé ne fait
    /// que citer un participe.
    public static func analyses(of form: String, in verb: Verb) -> [Analysis] {
        var found: [Analysis] = []
        func record(_ slot: String, _ text: String) {
            let analysis = Analysis(slot: slot, conjugated: text)
            if !found.contains(analysis) { found.append(analysis) }
        }
        for tense in plan.flatMap(\.tenses) where tense.kind == .simple {
            guard let raw = verb.tenses[tense.source], let shown = cells(verb, aux: nil, tense) else { continue }
            for (index, cell) in raw.enumerated() where cell.forms.contains(form) {
                record(tense.slot, show(shown[index]))
            }
        }
        if verb.infinitive == form { record("inf", lemma(verb)) }
        if verb.presentParticiple.forms.contains(form) { record("part.pres", show(nonfiniteCells(verb, "part.pres")[0])) }
        // « pris » est masculin singulier et pluriel : une seule ligne.
        if let cell = verb.pastParticiple.first(where: { $0.forms.contains(form) }) { record("part.passe", show(cell.forms)) }
        return found
    }

    // MARK: Le tableau

    public struct Table: Equatable, Sendable {
        public struct Row: Equatable, Sendable {
            /// Vide quand le verbe n'a pas cette personne.
            public var forms: [String]
            public var isHighlighted: Bool
        }
        public struct TenseRows: Equatable, Sendable {
            public var slot: String
            public var rows: [Row]
            public var isHighlighted: Bool { rows.contains(where: \.isHighlighted) }
        }
        public var nonfinite: [TenseRows]
        public var moods: [(mood: String, tenses: [TenseRows])]

        public static func == (a: Table, b: Table) -> Bool {
            a.nonfinite == b.nonfinite && a.moods.map(\.mood) == b.moods.map(\.mood) && a.moods.map(\.tenses) == b.moods.map(\.tenses)
        }
    }

    /// Le tableau entier, la forme cherchée surlignée là où elle est seule :
    /// les temps simples et les participes. Sans auxiliaire, pas de temps composés.
    public static func table(of verb: Verb, aux: Verb?, highlighting form: String?) -> Table {
        func row(_ forms: [String], raw: [String]) -> Table.Row {
            Table.Row(forms: forms, isHighlighted: form.map(raw.contains) ?? false)
        }
        let moods = plan.map { mood, tenses in
            (mood: mood, tenses: tenses.compactMap { tense -> Table.TenseRows? in
                guard let shown = cells(verb, aux: aux, tense) else { return nil }
                let raw = tense.kind == .simple ? (verb.tenses[tense.source] ?? []).map(\.forms) : shown.map { _ in [] }
                return Table.TenseRows(slot: tense.slot, rows: shown.indices.map { row(shown[$0], raw: raw[$0]) })
            })
        }
        let nonfinite = nonfinite.map { slot in
            let shown = nonfiniteCells(verb, slot)
            let raw: [[String]] = switch slot {
            case "inf": [[verb.infinitive]]
            case "part.pres": [verb.presentParticiple.forms]
            default: verb.pastParticiple.map(\.forms)
            }
            return Table.TenseRows(slot: slot, rows: shown.indices.map { row(shown[$0], raw: raw[$0]) })
        }
        return Table(nonfinite: nonfinite, moods: moods)
    }
}

extension Array {
    subscript(safe index: Int) -> Element? { indices.contains(index) ? self[index] : nil }
}
