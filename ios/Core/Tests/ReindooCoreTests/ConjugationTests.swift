import Foundation
import Testing
@testable import ReindooCore

/// La conjugaison inverse : d'une forme, le verbe, la personne et le temps ;
/// puis le tableau du verbe, la forme surlignée. Les verbes sont ceux de
/// `conjugaison` (`data/verbs.json`), tels quels.
@MainActor
@Suite struct ReverseConjugation {
    private func verb(_ id: String) throws -> Verb {
        let verbs = try JSONDecoder().decode(Verb.File.self, from: Data(Fixture.sampleVerbsJSON.utf8)).verbs
        return try #require(verbs.first { $0.id == id })
    }

    @Test func aFormIsReadEverywhereItAppears() throws {
        // « forme » : deux personnes au présent, deux au subjonctif, et l'impératif.
        let readings = Conjugation.analyses(of: "forme", in: try verb("former"))
        #expect(readings.map(\.conjugated) == ["je forme", "il forme", "que je forme", "qu’il forme", "forme"])
        #expect(readings.map(\.slot) == ["ind.pres", "ind.pres", "subj.pres", "subj.pres", "imper.pres"])
    }

    @Test func subjectsElideAndPronounsFollow() throws {
        #expect(Conjugation.analyses(of: "allions", in: try verb("aller")).map(\.conjugated) == ["nous allions", "que nous allions"])
        #expect(Conjugation.analyses(of: "aie", in: try verb("avoir")).map(\.conjugated) == ["que j’aie", "aie"])
        // Un pronominal se dit avec son pronom, derrière à l'impératif.
        let souvenir = try verb("souvenir")
        #expect(Conjugation.lemma(souvenir) == "se souvenir")
        #expect(Conjugation.analyses(of: "souviens", in: souvenir).map(\.conjugated) == ["je me souviens", "tu te souviens", "souviens-toi"])
    }

    @Test func compoundTensesAgreeWithÊtreAndSkipMissingPersons() throws {
        let aller = try verb("aller")
        let table = Conjugation.table(of: aller, aux: try verb("être"), highlighting: nil)
        let pc = try #require(table.moods.flatMap(\.tenses).first { $0.slot == "ind.pc" })
        #expect(pc.rows.map(\.forms) == [["je suis allé"], ["tu es allé"], ["il est allé"], ["nous sommes allés"], ["vous êtes allés"], ["ils sont allés"]])

        // falloir n'a que « il », au présent comme au passé composé.
        let falloir = Conjugation.table(of: try verb("falloir"), aux: try verb("avoir"), highlighting: nil)
        let tenses = falloir.moods.flatMap(\.tenses)
        #expect(tenses.first { $0.slot == "ind.pres" }?.rows.map(\.forms) == [[], [], ["il faut"], [], [], []])
        #expect(tenses.first { $0.slot == "ind.pc" }?.rows.map(\.forms) == [[], [], ["il a fallu"], [], [], []])
    }

    @Test func typingAConjugatedFormOpensTheVerbWithTheFormHighlighted() throws {
        let app = try Harness()
        // « formons » n'a pas d'entrée, et le NDJSON ne le connaît pas : verbs.json, si.
        try app.search("formons")
        #expect(try app.state("word") == "former")
        #expect(try app.state("matchedNote") == Harness.copy.matchedForm("formons", "former"))
        #expect(try app.state("readings.0.text") == "nous formons")
        #expect(try app.state("readings.0.tense") == Harness.copy.tenseLabel("ind.pres"))
        #expect(try app.state("readings.1.text") == "formons")
        #expect(try app.state("readings.1.tense") == Harness.copy.tenseLabel("imper.pres"))

        // Replié : le présent et l'impératif, là où « formons » paraît.
        #expect(try app.state("conjugation.verb") == "former")
        #expect(try app.state("conjugation.isExpanded") == false)
        let moods: [[String: Any]] = try #require(try app.state("conjugation.moods"))
        #expect(moods.compactMap { $0["title"] as? String } == [Harness.copy.moodName("ind"), Harness.copy.moodName("imper")])
        #expect(try app.state("conjugation.moods.0.tenses.0.rows.3.text") == "nous formons")
        #expect(try app.state("conjugation.moods.0.tenses.0.rows.3.isHighlighted") == true)
        #expect(try app.state("conjugation.moods.0.tenses.0.rows.0.isHighlighted") == false)

        // Déplié : les quatre modes, seize temps, composés compris.
        try app.do("toggleConjugation")
        #expect(try app.state("conjugation.isExpanded") == true)
        #expect(try app.state("conjugation.toggleLabel") == Harness.copy.showFewerTenses)
        let all: [[String: Any]] = try #require(try app.state("conjugation.moods"))
        #expect(all.map { ($0["tenses"] as? [Any])?.count ?? 0 } == [8, 2, 4, 2])
        #expect(try app.state("conjugation.moods.0.tenses.1.rows.3.text") == "nous avons formé")
    }

    @Test func aWordThatIsAlsoAFormSaysWhichPersonsAndTenses() throws {
        let app = try Harness()
        // « forme » est un nom, et une forme de « former ».
        try app.search("forme")
        #expect(try app.state("word") == "forme")
        #expect(try app.words("roots") == ["former"])
        let readings: [[String: Any]] = try #require(try app.state("roots.0.readings"))
        // Une ligne par temps : les personnes d'un même temps se suivent.
        #expect(readings.compactMap { $0["text"] as? String } == ["je forme, il forme", "que je forme, qu’il forme", "forme"])
        #expect(readings.compactMap { $0["tense"] as? String } == ["Indicatif présent", "Subjonctif présent", "Impératif présent"])
        #expect(try app.state("conjugation", as: [String: Any].self) == nil, "un nom n'a pas de tableau")
    }

    @Test func aFormOfTwoVerbsReadsInBoth() throws {
        let app = try Harness()
        // « allions » : aller, le plus fréquent, ouvert ; allier à côté, avec ses lectures.
        try app.search("allions")
        #expect(try app.state("word") == "aller")
        let mine: [[String: Any]] = try #require(try app.state("readings"))
        #expect(mine.compactMap { $0["text"] as? String } == ["nous allions", "que nous allions"])
        #expect(try app.state("alsoFormsTitle") == Harness.copy.alsoFormOf("allions"))
        #expect(try app.words("alsoForms") == ["allier"])
        let readings: [[String: Any]] = try #require(try app.state("alsoForms.0.readings"))
        #expect(readings.compactMap { $0["text"] as? String } == ["nous allions", "allions"])
        #expect(try app.state("alsoFrom") == [String](), "pas répété en simple renvoi")
    }

    @Test func theInfinitiveHasItsTableButNoReading() throws {
        let app = try Harness()
        try app.search("aller")
        #expect((try app.state("readings", as: [Any].self))?.isEmpty == true, "l'infinitif n'a rien à expliquer")
        #expect(try app.state("conjugation.detail") == Harness.copy.verbDetail(group: "3ᵉ groupe", auxiliary: "être"))
        #expect(try app.state("conjugation.nonfinite.2.text") == "allé, allée, allés, allées")
        #expect(try app.state("conjugation.note", as: String.self) == nil, "aller n’a pas de note dans verbs.json")
    }

    @Test func tenseNamesStayFrenchInEveryLanguage() {
        for language in [UILanguage.french, .english, .vietnamese] {
            let copy = Copy(language)
            #expect(copy.tenseLabel("ind.pres") == "Indicatif présent")
            #expect(copy.tenseLabel("subj.imp") == "Subjonctif imparfait")
            #expect(copy.tenseLabel("imper.pres") == "Impératif présent")
            #expect(copy.tenseLabel("part.passe") == "Participe passé")
            #expect(copy.moodName("cond") == "Conditionnel")
            #expect(copy.verbDetail(group: "2ᵉ groupe", auxiliary: "être") == "2ᵉ groupe · auxiliaire être")
        }
        // Ce qui n'est pas un nom de grammaire suit l'interface.
        #expect(Copy(.vietnamese).conjugation == "Chia động từ")
    }

    @Test func englishAndHanHaveNoConjugation() throws {
        let app = try Harness()
        try app.do("setLanguage", #"{"name":"english"}"#)
        try app.search("go")
        #expect(try app.state("conjugation", as: [String: Any].self) == nil)

        let han = try Harness(edition: .han)
        try han.search("是")
        #expect(try han.state("conjugation", as: [String: Any].self) == nil)
    }
}
