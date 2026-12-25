import Foundation
import Testing
@testable import ReindooCore

/// Việt–Pháp : un mot vietnamien, expliqué en français. Les lignes du
/// lexique de test sont celles du vrai, abrégées.
@MainActor
@Suite struct VietnameseLookups {
    private func vietnamese() throws -> Harness {
        let app = try Harness()
        try app.do("setLanguage", #"{"name":"vietnamese"}"#)
        return app
    }

    @Test func theSearchOffersVietnameseAsAThirdLanguage() throws {
        let app = try vietnamese()
        #expect(try app.state("searchLanguages.2.label") == "Tiếng Việt")
        #expect(try app.state("searchLanguages.2.isSelected") == true)
        #expect(try app.state("prompt") == Harness.copy.searchPrompt(.vietnamese))
    }

    @Test func aWordTypedWithoutAccentsOpensTheMostFrequentReading() throws {
        let app = try vietnamese()
        // « an » existe tel quel, mais « ăn » est bien plus courant.
        try app.search("an")
        #expect(try app.state("word") == "ăn")
        #expect(try app.state("translated") == "Manger / Bénéficier / Valoir")
        #expect(try app.state("alsoFrom") == ["an", "án"])
        #expect(try app.state("matchedNote", as: String.self) == nil, "sans accents, ce n'est pas « une forme de »")

        // Taper l'accent, c'est choisir.
        try app.do("back")
        try app.search("án")
        #expect(try app.state("word") == "án")
    }

    @Test func reindooSensesComeFirstAndWiktionaryFollowsInTheSameLanguage() throws {
        let app = try vietnamese()
        try app.search("đẹp")
        #expect(try app.state("translated") == "beau, joli / bon")
        #expect(try app.state("senses.0.heading") == Harness.copy.sensesHeading(.french))
        #expect(try app.state("senses.0.number") == 1)
        #expect(try app.state("senses.0.note") == "Pour un homme, on dit plutôt « đẹp trai ».")
        #expect(try app.state("senses.0.examples.0.targetTranslation") == "Elle est très belle.")
        #expect(try app.state("senses.1.heading", as: String.self) == nil)
        #expect(try app.state("senses.1.explain") == "[familier] bon, réussi")
        // Le Wiktionnaire suit, tel quel, sans titre : même langue, mêmes numéros.
        #expect(try app.state("senses.2.heading", as: String.self) == nil)
        #expect(try app.state("senses.2.number") == 3)
        #expect(try app.state("senses.2.explain") == "Beau.")
        #expect(try app.state("senses.2.note", as: String.self) == nil)
    }

    @Test func anEntryInOneLanguageHasNoTitles() throws {
        let app = try vietnamese()
        try app.search("ăn")
        #expect(try app.state("senses.0.heading", as: String.self) == nil)
        #expect(try app.state("senses.2.number") == 3)
        #expect(try app.state("alsoTranslated", as: String.self) == nil)
        // Même seule, la ligne du haut dit sa langue.
        #expect(try app.state("translatedTag") == "FR")
    }

    @Test func aReindooSenseCarriesItsEnglishAndTheTopShowsBothLanguages() throws {
        let app = try vietnamese()
        try app.search("đẹp")
        #expect(try app.state("senses.0.also") == "beautiful, pretty")
        #expect(try app.state("senses.0.alsoTag") == "EN")
        #expect(try app.state("senses.1.english", as: String.self) == nil)
        #expect(try app.state("translatedTag") == "FR")
        // L'anglais des sens reindoo passe avant celui du Wiktionnaire.
        #expect(try app.state("alsoTranslated") == "beautiful, pretty")
        #expect(try app.state("alsoTranslatedTag") == "EN")
        // Les deux sens anglais du Wiktionnaire ferment la marche, sous leur titre.
        #expect(try app.state("senses.3.heading") == Harness.copy.sensesHeading(.english))
        #expect(try app.state("senses.3.language") == "english")
    }

    @Test func anExampleCarriesItsEnglishUnderTheFrench() throws {
        let app = try vietnamese()
        try app.search("đẹp")
        #expect(try app.state("senses.0.examples.0.targetTranslation") == "Elle est très belle.")
        #expect(try app.state("senses.0.examples.0.also") == "She is very pretty.")
    }

    @Test func anExampleFollowsTheLanguagesShown() {
        let example = Example(sourceSentence: "Cô ấy đẹp lắm.", targetTranslation: "Elle est très belle.", also: "She is very pretty.")
        // L'anglais devant, puis seul ; le français seul.
        let first = example.arranged(alsoFirst: true, both: true)
        #expect(first.targetTranslation == "She is very pretty." && first.also == "Elle est très belle.")
        let alone = example.arranged(alsoFirst: true, both: false)
        #expect(alone.targetTranslation == "She is very pretty." && alone.also == nil)
        let french = example.arranged(alsoFirst: false, both: false)
        #expect(french.targetTranslation == "Elle est très belle." && french.also == nil)
        // Pas encore d'anglais : la phrase garde son français.
        let bare = Example(sourceSentence: "Đẹp!", targetTranslation: "C'est beau !")
        #expect(bare.arranged(alsoFirst: true, both: false) == bare)
    }

    @Test func aPackedExampleKeepsItsEnglishAndItsPinyin() {
        let examples = [
            Example(sourceSentence: "a", targetTranslation: "b"),
            Example(sourceSentence: "a", targetTranslation: "b", pinyin: "c"),
            Example(sourceSentence: "a", targetTranslation: "b", also: "d"),
        ]
        #expect(PackedSense(Sense(explain: "x", exampleSentences: examples)).sense.exampleSentences == examples)
    }

    @Test func anEnglishOnlyWordHasOneLineAndNoTags() throws {
        let app = try vietnamese()
        try app.search("nợ")
        #expect(try app.state("senses.0.explain") == "debt")
        #expect(try app.state("senses.0.heading", as: String.self) == nil)
        #expect(try app.state("alsoTranslated", as: String.self) == nil)
    }

    @Test func dIsFoldedLikeAnAccent() throws {
        let app = try vietnamese()
        try app.search("dep")
        #expect(try app.state("word") == "đẹp")
        #expect(Text.fold("Đẹp") == "dep")
        #expect(Text.isBare("dep") && !Text.isBare("đep"))
    }

    @Test func theOtherToneSpellingLeadsToTheSameWord() throws {
        let app = try vietnamese()
        try app.search("hoà")
        #expect(try app.state("word") == "hòa")
        #expect(try app.state("matchedNote", as: String.self) == nil)
    }

    @Test func aTypedAccentIsNeverDroppedToFindSomethingElse() throws {
        let app = try vietnamese()
        // « ẳn » n'existe pas. Le repli sans accents mènerait à « ăn » — un
        // autre mot. On propose, on ne remplace pas.
        try app.search("ẳn")
        #expect(try app.state("status") == "notFound")
        let suggestions: [String] = try #require(try app.state("suggestions"))
        #expect(suggestions.contains("ăn"))
    }

    @Test func frenchComesFirstAndEnglishIsMarked() throws {
        let app = try vietnamese()
        try app.search("tham nhung")
        #expect(try app.state("word") == "tham nhũng")
        #expect(try app.state("translated") == "Tracassier et cupide")
        #expect(try app.state("senses.0.explain") == "Tracassier et cupide.")
        // La marque [EN] devient une langue, et un titre au-dessus de la partie.
        #expect(try app.state("senses.1.explain") == "to be corrupt, to engage in corrupt practices")
        #expect(try app.state("senses.1.language") == "english")
        #expect(try app.state("senses.1.heading") == Harness.copy.sensesHeading(.english))
        #expect(try app.state("senses.1.number") == 1)
        #expect(try app.state("alsoTranslated") == "to be corrupt, to engage in corrupt practices / corruption")
        #expect(try app.state("senses.2.examples.0.targetTranslation") == "to fight corruption")
        #expect(try app.state("wiki") == "https://fr.wiktionary.org/wiki/tham_nh%C5%A9ng#Vietnamien")
    }

    @Test func aWordOnlyEnglishWiktionaryKnowsKeepsItsAddress() throws {
        let app = try vietnamese()
        try app.search("nợ")
        #expect(try app.state("translated") == "debt / to owe")
        #expect(try app.state("wiki") == "https://en.wiktionary.org/wiki/n%E1%BB%A3#Vietnamese")
        #expect(Packed.wiki(for: "ăn", in: .vietnamese) == "https://fr.wiktionary.org/wiki/%C4%83n#Vietnamien")
    }

    @Test func aVietnameseWordTypedOnTheFrenchSideIsFoundElsewhere() throws {
        let app = try Harness()
        try app.search("tham nhũng")
        #expect(try app.state("status") == "notFound")
        #expect(try app.state("elsewhere.0.language") == "vietnamese")
        #expect(try app.state("elsewhere.0.word") == "tham nhũng")
    }

    @Test func frenchAndEnglishSearchesAreUnchanged() throws {
        // Le repli sans accents reste celui d'avant pour les autres langues :
        // « eleve » mène à « élève », sans détour par l'index des formes.
        let app = try Harness()
        try app.search("eleve")
        #expect(try app.state("word") == "élève")
    }
}
