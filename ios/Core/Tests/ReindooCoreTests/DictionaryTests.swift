import Foundation
import Testing
@testable import ReindooCore

@MainActor
@Suite struct DictionaryJourneys {
    @Test func typingOffersCompletionsAndSubmitOpensWhatWasTyped() throws {
        let app = try Harness()
        #expect(try app.screen == "search")
        #expect(try app.state("greeting", as: String.self) != nil)

        try app.do("setQuery", #"{"text":"all"}"#)
        #expect(try app.state("greeting", as: String.self) == nil, "les mots prennent la place du bonjour")
        #expect(try app.words("completions") == ["aller", "allumer", "allée", "allier"])

        // Valider ouvre ce qui est tapé, pas la première complétion.
        try app.do("submit")
        #expect(try app.screen == "entry")
        #expect(try app.state("status") == "notFound")

        // Toucher une complétion ouvre ce mot-là.
        try app.do("back")
        try app.do("setQuery", #"{"text":"all"}"#)
        try app.do("open", #"{"word":"allumer"}"#)
        #expect(try app.state("word") == "allumer")
    }

    @Test func comingBackFromAnEntryEmptiesTheFieldAndRaisesTheKeyboard() throws {
        let app = try Harness()
        try app.do("setQuery", #"{"text":"all"}"#)
        try app.do("setFieldActive", #"{"active":true}"#)
        try app.do("open", #"{"word":"aller"}"#)
        // L'entrée ouverte, le champ n'a plus le curseur : le clavier descend.
        try app.do("back")
        #expect(try app.screen == "search")
        #expect(try app.state("query") == "", "l'ancien mot part, sans toucher la croix")
        #expect(try app.state("isFieldActive") == true, "on tape le mot suivant tout de suite")
        #expect(try app.words("recents") == ["aller"], "le mot vu est dans les récents")

        // Deux entrées plus loin, le retour par glissement fait de même.
        try app.search("aller")
        try app.do("open", #"{"word":"venir"}"#)
        try app.do("back")
        #expect(try app.screen == "entry", "un pas en arrière : encore une entrée")
        try app.do("back")
        #expect(try app.state("query") == "")
        #expect(try app.state("isFieldActive") == true)
    }

    /// La page se vide pendant que l'entrée la couvre ; cachée par un autre
    /// onglet, elle garde le mot tapé.
    @Test func thePageEmptiesUnderTheEntry() throws {
        let app = try Harness()
        let search = app.session.app.search!
        try app.do("setQuery", #"{"text":"all"}"#)
        try app.do("covered")
        #expect(try app.state("query") == "all")
        try app.do("open", #"{"word":"aller"}"#)
        search.send(.covered)
        #expect(search.state.query == "")
        #expect(search.state.completions.isEmpty)
        #expect(search.state.recents.map(\.word) == ["aller"])
        #expect(search.state.isFieldActive == false, "pas de clavier sous l'entrée")
        try app.do("back")
        #expect(try app.state("isFieldActive") == true)
        // Le mot suivant n'est pas effacé par le retour d'avant.
        try app.do("setQuery", #"{"text":"ven"}"#)
        try app.do("covered")
        #expect(try app.state("query") == "ven")
    }

    @Test func theKeyboardRisesBeforeTheReturnIsOver() throws {
        let app = try Harness()
        let search = app.session.app.search!
        try app.do("returning")
        #expect(try app.state("isFieldActive") == false, "sans mot ouvert, rien ne revient")
        try app.do("open", #"{"word":"aller"}"#)
        search.send(.covered)
        search.send(.returning)
        #expect(search.state.isFieldActive)
        try app.do("back")
        #expect(try app.state("isFieldActive") == true)
        try app.do("setFieldActive", #"{"active":false}"#)
        try app.do("returning")
        #expect(try app.state("isFieldActive") == false, "le retour est fini")
    }

    @Test func theRowsFollowTheChosenMeaningsWhileTyping() throws {
        let app = try Harness()
        try app.do("setQuery", #"{"text":"all"}"#)
        try app.do("showLanguages", #"{"name":"vietnamese"}"#)
        let vietnamese: String? = try app.state("completions.0.meanings.0.text")
        #expect(vietnamese != nil)
        try app.do("showLanguages", #"{"name":"english"}"#)
        let english: String? = try app.state("completions.0.meanings.0.text")
        try app.do("setQuery", #"{"text":"al"}"#)
        try app.do("setQuery", #"{"text":"all"}"#)
        #expect(try app.state("completions.0.meanings.0.text") == english, "la mémoire des lignes suit le réglage")
        try app.do("showLanguages", #"{"name":"vietnamese"}"#)
        #expect(try app.state("completions.0.meanings.0.text") == vietnamese)
    }

    @Test func switchingTabsKeepsTheQuery() throws {
        let app = try Harness(.returning)
        try app.do("setQuery", #"{"text":"all"}"#)
        try app.do("selectTab", #"{"name":"review"}"#)
        try app.do("open")
        try app.do("selectTab", #"{"name":"search"}"#)
        #expect(try app.state("query") == "all", "seul le retour d'une entrée vide le champ")
    }

    @Test func foundEntryShowsEverythingTheLexiconKnows() throws {
        let app = try Harness()
        try app.search("aller")

        #expect(try app.screen == "entry")
        #expect(try app.state("status") == "found")
        #expect(try app.state("word") == "aller")
        #expect(try app.state("translated") == "đi")
        #expect(try app.state("ipa") == "/a.le/")
        #expect(try app.state("senses.0.explain") == "Đi, di chuyển từ nơi này đến nơi khác.")
        #expect(try app.state("senses.0.examples.0.sourceSentence") == "Je vais à l'école.")
        #expect(try app.state("senses.1.number") == 2)
        #expect(try app.state("derived") == ["allée", "s'en aller"])
        #expect(try app.state("senses.0.synonymsTitle") == Harness.copy.synonyms)
    }

    @Test func aFrenchWordHasAVietnameseTabThenAnEnglishOne() throws {
        let app = try Harness()
        try app.search("aller")
        #expect(try app.tabs == ["VI", "EN"])
        #expect(try app.state("tab") == "vietnamese")
        #expect(try app.state("translated") == "đi")
        #expect((try app.state("senses", as: [Any].self))?.count == 2, "rien de l'anglais ici")

        // Glisser vers la gauche, ou toucher EN.
        try app.do("showTab", #"{"name":"english"}"#)
        #expect(try app.state("tab") == "english")
        #expect(try app.state("translated") == "to go / to be")
        #expect(try app.state("senses.0.explain") == "to go; to move")
        #expect(try app.state("senses.0.number") == 1)
        #expect(try app.state("senses.0.examples.0.targetTranslation") == "I'm going to Paris.")
        // Un mot français n'a pas d'onglet français.
        try app.do("showTab", #"{"name":"french"}"#)
        #expect(try app.state("tab") == "english")
    }

    @Test func aMarkIsReadOnlyRightAfterTheCategory() {
        #expect(Text.foreignMark("(Nom) [EN] debt")?.explain == "(Nom) debt")
        #expect(Text.foreignMark("[FR] maison")?.language == .french)
        #expect(Text.foreignMark("(Adjectif) [familier] bon")?.explain == nil)
        #expect(Text.foreignMark("une [EN] au milieu")?.explain == nil)
    }

    @Test func inflectedFormResolvesToTheMostFrequentLemma() throws {
        let app = try Harness()
        try app.search("allions")

        #expect(try app.state("word") == "aller")
        #expect(try app.state("matchedNote") == Harness.copy.matchedForm("allions", "aller"))
        // L'autre verbe vient avec son sens et ses lectures, pas en simple renvoi.
        #expect(try app.words("alsoForms") == ["allier"])
        #expect(try app.state("alsoFrom") == [String]())

        // Suivre l'autre vedette empile une entrée ; revenir la dépile.
        try app.do("open", #"{"word":"allier"}"#)
        #expect(try app.state("word") == "allier")
        #expect(try app.appState("depth") == 2)
        try app.do("back")
        #expect(try app.state("word") == "aller")
    }

    @Test func aHeadwordThatIsAlsoAFormNamesItsLemma() throws {
        let app = try Harness()
        try app.do("setLanguage", #"{"name":"english"}"#)
        try app.search("went")

        // « went » a sa propre entrée, qui n'est qu'un renvoi : on nomme « go ».
        #expect(try app.state("word") == "went")
        #expect(try app.state("matchedNote", as: String.self) == nil)
        // Le mot de base vient avec son sens : pas besoin de l'ouvrir.
        #expect(try app.words("roots") == ["go"])
        #expect(try app.state("roots.0.meanings.0.text") == "đi")
        #expect(try app.state("rootsTitle") == Harness.copy.formOf("went"))
        #expect(try app.state("alsoFrom") == [String](), "il n'est pas répété en simple renvoi")
        // Son seul sens redit la ligne du haut : il ne se lit pas deux fois.
        #expect(try app.state("translated") == "quá khứ của go")
        #expect((try app.state("senses", as: [Any].self))?.isEmpty == true)
        #expect((try app.state("senseGroups", as: [Any].self))?.isEmpty == true)

        // Toucher la ligne ouvre le mot de base.
        try app.do("open", #"{"word":"go"}"#)
        #expect(try app.state("word") == "go")
        #expect(try app.words("roots") == [String]())
    }

    @Test func aWordThatIsAlsoAFormShowsBothMeanings() throws {
        let app = try Harness()
        // « élève » : un nom à lui, et une forme de « élever ».
        try app.search("élève")
        #expect(try app.state("translated") == "học sinh")
        #expect(try app.words("roots") == ["élever"])
        #expect(try app.state("roots.0.meanings.0.text") == "nuôi, nâng lên")
    }

    @Test func vietnameseHasNoBaseWords() throws {
        let app = try Harness()
        try app.do("setLanguage", #"{"name":"vietnamese"}"#)
        // « hoà » mène à « hòa » : une graphie, pas une flexion.
        try app.search("hoà")
        #expect(try app.state("word") == "hòa")
        #expect(try app.words("roots") == [String]())
    }

    @Test func aPhoneKeyboardIsForgiven() throws {
        let app = try Harness()

        try app.search("Aller")  // majuscule automatique
        #expect(try app.state("word") == "aller")
        try app.do("back")

        try app.search("eleve")  // accents oubliés
        #expect(try app.state("word") == "élève")
        try app.do("back")

        try app.search("  venir \n")  // espaces autour
        #expect(try app.state("word") == "venir")
        try app.do("back")

        // La casse exacte gagne quand elle existe : Paris n'est pas pari.
        try app.search("Paris")
        #expect(try app.state("word") == "Paris")
        try app.do("back")
        try app.search("pari")
        #expect(try app.state("word") == "pari")
    }

    @Test func completionsIgnoreAccentsAndPutTheExactWordFirst() throws {
        let app = try Harness()
        try app.do("setQuery", #"{"text":"ele"}"#)
        #expect(try app.words("completions") == ["élève", "élever"])
        try app.do("setQuery", #"{"text":"allier"}"#)
        #expect(try app.words("completions") == ["allier"])
        try app.do("clear")
        #expect(try app.words("completions") == [String]())
    }

    @Test func languagesDoNotLeakIntoEachOther() throws {
        let app = try Harness()
        try app.search("go")
        #expect(try app.state("status") == "notFound")
        try app.do("back")

        try app.do("setLanguage", #"{"name":"english"}"#)
        #expect(try app.state("prompt") == Harness.copy.searchPrompt(.english))
        try app.search("go")
        #expect(try app.state("word") == "go")
        #expect(try app.state("ipa") == "/ɡəʊ/ · /ɡoʊ/")
    }
}

@MainActor
@Suite struct NotFound {
    @Test func aMissingWordIsSaidMissingWithSuggestions() throws {
        let app = try Harness()
        try app.search("alller")

        #expect(try app.screen == "entry")
        #expect(try app.state("status") == "notFound")
        #expect(try app.state("title") == Harness.copy.notFound("alller"))
        #expect(try app.state("hint") == Harness.copy.notFoundHint)
        let suggestions: [String] = try #require(try app.state("suggestions"))
        #expect(suggestions.first == "aller")
        #expect(suggestions.contains("allier"))

        try app.do("open", #"{"word":"aller"}"#)
        #expect(try app.state("word") == "aller")
    }

    @Test func aMissingWordLeavesNoTrace() throws {
        let app = try Harness()
        try app.search("zzzz")
        #expect(try app.state("hint") == Harness.copy.notFoundNoHint)
        #expect(try app.state("suggestions") == [String]())
        #expect(try app.state("elsewhere") == [Any]() as NSArray)

        // Pas d'historique pour un mot qui n'existe pas.
        try app.do("back")
        #expect(try app.appState("pendingChanges") == 0)
        try app.do("selectTab", #"{"name":"history"}"#)
        #expect(try app.words("items") == [String]())
    }

    @Test func aWordFromTheOtherDictionaryIsOfferedNotInvented() throws {
        let app = try Harness()
        try app.search("goes")

        #expect(try app.state("status") == "notFound")
        #expect(try app.state("elsewhere.0.language") == "english")
        #expect(try app.state("elsewhere.0.title") == Harness.copy.foundElsewhere(.english))
        #expect(try app.state("elsewhere.0.word") == "go")

        try app.do("openElsewhere", #"{"name":"english"}"#)
        #expect(try app.state("status") == "found")
        #expect(try app.state("language") == "english")
        #expect(try app.state("word") == "go")
        #expect(try app.state("matchedNote") == Harness.copy.matchedForm("goes", "go"))

        // Une langue qui ne l'a pas ne s'ouvre pas.
        try app.do("back")
        try app.do("openElsewhere", #"{"name":"french"}"#)
        #expect(try app.state("status") == "notFound")
    }

    @Test func anEmptyQueryGoesNowhere() throws {
        let app = try Harness()
        try app.do("setQuery", #"{"text":"   "}"#)
        try app.do("submit")
        #expect(try app.screen == "search")
        #expect(try app.appState("depth") == 0)
    }
}

@MainActor
@Suite struct History {
    @Test func searchesAreRememberedNewestFirstWithoutDuplicates() throws {
        let app = try Harness()
        for word in ["aller", "venir", "aller"] {
            try app.search(word)
            try app.do("back")
        }
        #expect(try app.words("recents") == ["aller", "venir"])
        #expect(try app.state("greeting", as: String.self) == nil, "les mots vus prennent la place du bonjour")
        try app.do("selectTab", #"{"name":"history"}"#)
        #expect(try app.words("items") == ["aller", "venir"])

        // Les récents suivent la langue choisie.
        try app.do("selectTab", #"{"name":"search"}"#)
        try app.do("setLanguage", #"{"name":"english"}"#)
        #expect(try app.words("recents") == [String]())
        #expect(try app.state("greeting", as: String.self) != nil)
    }

    @Test func recentsStopAtTwelveInEveryLanguageTogether() throws {
        let app = try Harness(searchIn: "all")
        try app.search("aller")
        try app.do("back")
        try app.search("went")
        try app.do("back")
        #expect(try app.words("recents").sorted() == ["aller", "went"])
        #expect(try app.state("recents.0.tag", as: String.self) != nil)
        try app.do("setLanguage", #"{"name":"french"}"#)
        #expect(try app.words("recents") == ["aller"])
        #expect(try app.state("recents.0.tag", as: String.self) == nil)

        for number in 0..<20 { try app.app.user.remember(WordKey(.french, "mot\(number)")) }
        try app.do("appear")
        #expect(try app.words("recents").count == 12)
    }

    @Test func historyListsEveryWordAndForgetsOnRequest() throws {
        let app = try Harness()
        try app.do("selectTab", #"{"name":"history"}"#)
        #expect(try app.screen == "history")
        #expect(try app.state("emptyMessage") == Harness.copy.historyEmpty)

        try app.do("selectTab", #"{"name":"search"}"#)
        try app.search("élève")
        try app.do("selectTab", #"{"name":"history"}"#)
        #expect(try app.state("items.0.word") == "élève")
        #expect(try app.state("items.0.gloss") == "học sinh")
        #expect(try app.state("items.0.languageLabel") == "Pháp")
        #expect(try app.state("items.0.languageTag") == "FR")
        #expect(try app.state("items.0.meanings.0.text") == "học sinh")
        #expect(try app.state("emptyMessage", as: String.self) == nil)

        try app.do("remove", #"{"word":"élève","language":"french"}"#)
        #expect(try app.state("emptyMessage") == Harness.copy.historyEmpty)
    }

    @Test func aReturningUserFindsTheirWords() throws {
        let app = try Harness(.returning)
        try app.do("selectTab", #"{"name":"history"}"#)
        #expect(try app.state("items.0.word") == "aller")
        #expect(try app.state("items.1.word") == "go")
        #expect(try app.state("items.2.word") == "venir")
        #expect(try app.state("items.3.word") == "élève")

        // Ouvrir depuis l'historique empile sur cet onglet, dans la bonne
        // langue ; le mot revu garde sa place, et rien ne part au serveur.
        let queued = try app.app.user.pendingCount()
        try app.do("open", #"{"word":"go","language":"english"}"#)
        #expect(try app.screen == "entry")
        #expect(try app.state("translated") == "đi")
        try app.do("open", #"{"word":"aller"}"#)
        try app.do("back")
        try app.do("back")
        #expect(try app.state("items.0.word") == "aller")
        #expect(try app.state("items.1.word") == "go", "revoir un mot ne le fait pas remonter")
        #expect(try app.app.user.pendingCount() == queued)

        // Le chercher, si : il remonte en tête.
        try app.do("selectTab", #"{"name":"search"}"#)
        try app.do("setLanguage", #"{"name":"english"}"#)
        try app.search("go")
        try app.do("selectTab", #"{"name":"history"}"#)
        #expect(try app.state("items.0.word") == "go")
    }

    /// Le geste de retour et le bouton passent tous deux par `popTo` : c'est
    /// la vue qui l'envoie, pas le CLI. Il avait échappé aux tests, et il
    /// plantait.
    @Test func theBackGestureShortensTheStack() throws {
        let app = try Harness(.returning)
        try app.search("allions")
        try app.do("open", #"{"word":"allier"}"#)
        try app.do("open", #"{"word":"aller"}"#)
        #expect(try app.appState("depth") == 3)

        app.app.send(.popTo(2))
        #expect(try app.state("word") == "allier")
        app.app.send(.popTo(0))
        #expect(try app.screen == "search")

        // Une profondeur qui ne raccourcit rien est ignorée.
        app.app.send(.popTo(0))
        app.app.send(.popTo(5))
        app.app.send(.popTo(-1))
        #expect(try app.appState("depth") == 0)
    }

    @Test func eachTabKeepsItsOwnStackAndRetappingPopsToRoot() throws {
        let app = try Harness(.returning)
        try app.search("aller")
        try app.do("open", #"{"word":"allée"}"#)
        #expect(try app.appState("depth") == 2)

        try app.do("selectTab", #"{"name":"history"}"#)
        #expect(try app.screen == "history")
        try app.do("selectTab", #"{"name":"search"}"#)
        #expect(try app.state("word") == "allée", "la pile de l'onglet survit au changement d'onglet")

        try app.do("selectTab", #"{"name":"search"}"#)
        #expect(try app.screen == "search")
    }
}

@MainActor
@Suite struct Review {
    private func cards(_ app: Harness) throws -> [[String: Any]] {
        try #require(try app.state("cards"))
    }

    private func words(_ app: Harness) throws -> [String] {
        try cards(app).compactMap { $0["word"] as? String }
    }

    private func ids(_ app: Harness) throws -> [String] {
        try cards(app).compactMap { $0["id"] as? String }
    }

    /// Fait défiler jusqu'à la carte `index`, une carte à la fois, comme un doigt.
    private func scroll(_ app: Harness, to index: Int) throws {
        let from: Int = try #require(try app.state("position"))
        guard index > from else { return }
        for step in (from + 1)...index { try app.do("setPosition", #"{"index":\#(step)}"#) }
    }

    @Test func nothingLookedUpNothingToReview() throws {
        let app = try Harness()
        try app.do("selectTab", #"{"name":"review"}"#)
        #expect(try app.screen == "review")
        #expect(try app.state("emptyMessage") == Harness.copy.reviewEmpty)
        #expect(try cards(app).isEmpty)

        // Sans carte, il n'y a rien à montrer ni à ouvrir.
        try app.do("reveal")
        try app.do("open")
        #expect(try app.screen == "review")
    }

    @Test func theMeaningIsHiddenUntilAsked() throws {
        let app = try Harness(.returning)
        try app.do("selectTab", #"{"name":"review"}"#)

        #expect(try words(app) == ["aller", "élève", "go", "venir"], "le hasard de la fixture")
        #expect(try app.state("cards.0.isRevealed") == false)
        #expect(try app.state("cards.0.gloss") == "đi")
        #expect(try app.state("cards.0.example.sourceSentence") == "Je vais à l'école.")
        #expect(try app.state("revealHint") == Harness.copy.revealHint)

        // Sans identifiant, c'est la carte à l'écran.
        try app.do("reveal")
        #expect(try app.state("cards.0.isRevealed") == true)
        #expect(try app.state("cards.1.isRevealed") == false)

        try app.do("setPosition", #"{"index":2}"#)
        try app.do("reveal")
        #expect(try app.state("cards.2.isRevealed") == true)
        try app.do("reveal", #"{"id":"english/go"}"#)
        #expect(try app.state("cards.2.isRevealed") == true, "retoucher ne recache pas")
        #expect(try app.state("cards.2.wasRevealed") == true)
        #expect(try app.state("cards.1.wasRevealed") == false)

        try app.do("setPosition", #"{"index":99}"#)
        #expect(try app.state("position") == 2, "une position hors du reel est ignorée")

        // La carte se montre seule après un temps : cela ne recache jamais.
        try app.do("unveil")
        try app.do("unveil")
        #expect(try app.state("cards.2.isRevealed") == true)
    }

    @Test func theMeaningCanComeFirst() throws {
        let app = try Harness(.returning)
        try app.do("selectTab", #"{"name":"review"}"#)
        #expect(try app.state("direction") == "wordFirst")
        #expect(try app.state("directionLabel") == Harness.copy.meaningFirst)

        // La première carte est déjà vue ; la deuxième pas encore.
        try app.do("reveal")
        try app.do("setPosition", #"{"index":1}"#)
        try app.do("flipDirection")
        #expect(try app.state("direction") == "meaningFirst")
        #expect(try app.state("directionLabel") == Harness.copy.wordFirst)
        #expect(try app.state("revealHint") == Harness.copy.revealWordHint)
        // Une carte passée garde ce qu'on y a vu ; celles qui viennent repartent cachées.
        #expect(try app.state("cards.0.isRevealed") == true)
        #expect(try app.state("cards.1.isRevealed") == false)
        #expect(try app.state("cards.1.wasRevealed") == false)

        // Le même geste montre la moitié cachée : ici, le mot.
        try app.do("unveil")
        #expect(try app.state("cards.1.isRevealed") == true)

        // Changer encore recache la carte à l'écran, dans l'autre sens.
        try app.do("flipDirection")
        #expect(try app.state("direction") == "wordFirst")
        #expect(try app.state("revealHint") == Harness.copy.revealHint)
        #expect(try app.state("cards.1.isRevealed") == false)
        #expect(try app.state("cards.0.isRevealed") == true)
    }

    @Test func aQuestionKeepsItsAnswerWhenTheDirectionChanges() throws {
        let app = try Harness(.returning)
        try app.do("selectTab", #"{"name":"review"}"#)
        try scroll(app, to: 24)
        // La sixième carte est une question (voir `surprisesBreakTheRoutine`).
        #expect(try app.state("cards.5.kind") == "quiz")
        try app.do("setPosition", #"{"index":5}"#)
        try app.do("choose", #"{"index":0}"#)
        try app.do("flipDirection")
        #expect(try app.state("cards.5.isRevealed") == true, "une réponse donnée ne se recache pas")
        #expect(try app.state("cards.6.isRevealed") == false)
    }

    @Test func aWordWithAStoryHasANoteToRememberIt() throws {
        let app = try Harness(.returning)
        try app.search("élève")
        #expect(try app.screen == "entry")
        #expect(try app.state("memo.title") == "élève")
        #expect(try app.state("memoLabel") == Harness.copy.memo)
        // Les parties vides tombent ; les autres gardent leur ordre et leur mise en forme.
        let parts: [[String: Any]] = try #require(try app.state("memo.parts"))
        #expect(parts.compactMap { $0["name"] as? String } == ["origin", "tip"])
        #expect(try app.state("memo.parts.0.title") == Harness.copy.memoOrigin)
        #expect(try app.state("memo.parts.0.text") == "Từ động từ *élever*, **nâng lên, nuôi dạy**.")

        #expect(try app.state("isMemoShown") == false)
        try app.do("showMemo")
        #expect(try app.state("isMemoShown") == true)
        try app.do("hideMemo")
        #expect(try app.state("isMemoShown") == false)
    }

    @Test func aPlainWordHasNoNote() throws {
        let app = try Harness(.returning)
        try app.search("aller")
        #expect(try app.state("memo", as: [String: Any].self) == nil)
        // Sans note, le bouton n'existe pas et l'action ne fait rien.
        try app.do("showMemo")
        #expect(try app.state("isMemoShown") == false)
    }

    @Test func theReelOpensTheSameNote() throws {
        let app = try Harness(.returning)
        try app.do("selectTab", #"{"name":"review"}"#)
        #expect(try words(app) == ["aller", "élève", "go", "venir"], "le hasard de la fixture")
        #expect(try app.state("cards.0.memo", as: [String: Any].self) == nil)
        #expect(try app.state("cards.1.memo.parts.1.text") == "Người được nâng lên.")

        try app.do("showMemo")
        #expect(try app.state("memoCard", as: String.self) == nil, "aller n'a pas de note")
        try app.do("setPosition", #"{"index":1}"#)
        try app.do("showMemo")
        #expect(try app.state("memoCard") == "french/élève")
        try app.do("hideMemo")
        #expect(try app.state("memoCard", as: String.self) == nil)

        // Le sens d'abord : la note porterait le mot, elle attend qu'il paraisse.
        try app.do("flipDirection")
        try app.do("showMemo")
        #expect(try app.state("memoCard", as: String.self) == nil)
        try app.do("unveil")
        try app.do("showMemo")
        #expect(try app.state("memoCard") == "french/élève")
    }

    @Test func orderAndLanguageAreTheUsersChoice() throws {
        let app = try Harness(.returning)
        try app.do("selectTab", #"{"name":"review"}"#)
        #expect(try app.state("sort") == "random")
        #expect(try app.state("sortLabel") == Harness.copy.sortRandom)

        try app.do("reveal")
        try app.do("cycleSort")
        #expect(try app.state("sort") == "newest")
        #expect(try words(app) == ["aller", "go", "venir", "élève"])
        #expect(try app.state("cards.0.isRevealed") == false, "un paquet neuf est caché")

        try app.do("cycleSort")
        #expect(try words(app) == ["élève", "venir", "go", "aller"])
        try app.do("cycleSort")
        #expect(try app.state("sort") == "random")

        try app.do("setFilter", #"{"name":"english"}"#)
        #expect(Set(try words(app)) == ["go"])
        #expect(try app.state("filters.2.isSelected") == true)

        try app.do("setSort", #"{"name":"oldest"}"#)
        #expect(try app.state("sorts.2.isSelected") == true)
        #expect(try app.state("sortLabel") == Harness.copy.sortOldest)
        try app.do("setSort", #"{"name":"random"}"#)

        try app.do("setFilter", #"{"name":"all"}"#)
        #expect(try words(app).count == 4)
        #expect(throws: IntrospectionError.badInput(action: "setSort", expected: "{name: random|newest|oldest}")) {
            try app.do("setSort", #"{"name":"alphabetical"}"#)
        }
        #expect(throws: IntrospectionError.badInput(action: "setFilter", expected: "{name: all|french|english|vietnamese}")) {
            try app.do("setFilter", #"{"name":"german"}"#)
        }
    }

    @Test func aLanguageWithNoWordsSaysSo() throws {
        let app = try Harness()
        try app.search("aller")
        try app.do("selectTab", #"{"name":"review"}"#)
        try app.do("setFilter", #"{"name":"english"}"#)
        #expect(try app.state("emptyMessage") == Harness.copy.reviewEmptyFiltered)
    }

    @Test func reviewingAWordDoesNotCountAsLookingItUp() throws {
        let app = try Harness(.returning)
        let before = try app.app.user.history()
        let queued = try app.app.user.pendingCount()

        try app.do("selectTab", #"{"name":"review"}"#)
        try app.do("setPosition", #"{"index":3}"#)
        try app.do("reveal")
        try app.do("open")
        #expect(try app.screen == "entry")
        #expect(try app.state("word") == "venir")
        // Un renvoi suivi depuis là ne compte pas non plus.
        try app.do("open", #"{"word":"aller"}"#)
        #expect(try app.app.user.history() == before)
        #expect(try app.app.user.pendingCount() == queued)

        // Au retour, le paquet n'a pas bougé : même carte, toujours montrée.
        try app.do("back")
        try app.do("back")
        #expect(try app.state("position") == 3)
        #expect(try app.state("cards.3.isRevealed") == true)
    }

    @Test func theEntryOpensOverTheReelAndClosesBackToTheSameCard() throws {
        let app = try Harness(.returning)
        try app.do("selectTab", #"{"name":"review"}"#)
        try app.do("setPosition", #"{"index":1}"#)
        try app.do("open")
        #expect(try app.screen == "entry")
        #expect(try app.state("word") == "élève")
        #expect(try app.appState("depth") == 0, "par-dessus le reel, pas dans la pile")

        // Un renvoi remplace l'entrée ; un seul geste referme tout.
        try app.do("open", #"{"word":"venir"}"#)
        #expect(try app.state("word") == "venir")
        try app.do("like")
        try app.do("closeEntry")
        #expect(try app.screen == "review")
        #expect(try app.state("position") == 1)
        let liked = try cards(app).filter { $0["word"] as? String == "venir" }.allSatisfy { $0["isLiked"] as? Bool == true }
        #expect(liked, "le cœur posé dans l'entrée se voit sur les cartes")
    }

    @Test func aJunkWordLeavesTheReelButNotTheHistory() throws {
        let app = try Harness(.returning)
        try app.do("selectTab", #"{"name":"review"}"#)
        #expect(try app.state("cards.1.word") == "élève")
        #expect(try app.state("cards.1.removeTitle") == Harness.copy.removeTitle("élève"))

        try app.do("setPosition", #"{"index":1}"#)
        try app.do("remove")
        // La carte suivante prend sa place ; celles déjà vues restent.
        #expect(try app.state("position") == 1)
        #expect(try app.state("cards.0.word") == "aller")
        #expect(try app.state("cards.1.word") == "go")
        #expect(try app.app.user.history().map(\.key.word) == ["aller", "go", "venir", "élève"])
        let sent = try app.app.user.pendingChanges().filter { $0.key.word == "élève" }.map(\.kind)
        #expect(!sent.contains(.historyDelete), "l'historique n'a rien perdu : rien à effacer au serveur")

        // Il ne revient dans aucun tour.
        try scroll(app, to: 20)
        let later = try cards(app).dropFirst(1).filter { $0["kind"] as? String != "streak" }.compactMap { $0["word"] as? String }
        #expect(!later.contains("élève"), "ni carte, ni question, ni « mot nouveau »")

        // Le relire depuis l'historique ne le ramène pas.
        try app.do("selectTab", #"{"name":"history"}"#)
        try app.do("open", #"{"word":"élève","language":"french"}"#)
        try app.do("selectTab", #"{"name":"review"}"#)
        #expect(try !words(app).contains("élève"))

        // Le chercher à nouveau le rend.
        try app.do("selectTab", #"{"name":"search"}"#)
        try app.search("élève")
        try app.do("selectTab", #"{"name":"review"}"#)
        #expect(try words(app).contains("élève"))
    }

    @Test func onlyAWordFromTheHistoryCanBeRemoved() throws {
        let app = try Harness(.returning)
        try app.do("selectTab", #"{"name":"review"}"#)
        try scroll(app, to: 6)
        let kinds = try cards(app).map { ($0["kind"] as? String ?? "", $0["removeTitle"] as? String) }
        #expect(kinds.allSatisfy { ($0.0 == "word") == ($0.1 != nil) }, "ni question, ni série, ni découverte")
    }

    @Test func removingTheLastWordEmptiesTheReel() throws {
        let app = try Harness(.returning)
        try app.do("selectTab", #"{"name":"review"}"#)
        try app.do("setFilter", #"{"name":"english"}"#)
        #expect(try app.state("cards.0.word") == "go")
        try app.do("remove")
        #expect(try app.state("emptyMessage") == Harness.copy.reviewEmptyFiltered)
        #expect(try cards(app).isEmpty)
    }

    @Test func aFormCarriesItsBaseWordOnTheCard() throws {
        let app = try Harness(.returning)
        try app.do("setLanguage", #"{"name":"english"}"#)
        try app.search("went")
        try app.do("selectTab", #"{"name":"review"}"#)
        try app.do("setFilter", #"{"name":"english"}"#)
        let went = try #require(try cards(app).first { $0["word"] as? String == "went" })
        #expect(went["root"] as? String == "go · đi")
        let go = try #require(try cards(app).first { $0["word"] as? String == "go" })
        #expect(go["root"] == nil)
    }

    @Test func aNewLookupDealsAFreshDeck() throws {
        let app = try Harness(.returning)
        try app.do("selectTab", #"{"name":"review"}"#)
        try app.do("reveal")

        try app.do("selectTab", #"{"name":"search"}"#)
        try app.search("allumer")
        try app.do("selectTab", #"{"name":"review"}"#)
        #expect(Array(try words(app).prefix(5)) == ["aller", "allumer", "élève", "go", "venir"])
        #expect(try app.state("cards.0.isRevealed") == false)
    }

    @Test func theReelNeverEnds() throws {
        let app = try Harness(.returning)
        try app.do("selectTab", #"{"name":"review"}"#)
        #expect(try cards(app).count == 4, "un tour d'avance suffit au départ")

        // Bien au-delà du nombre de mots : il reste toujours des cartes devant.
        try scroll(app, to: 30)
        #expect(try app.state("position") == 30)
        #expect(try cards(app).count >= 34)
        #expect(Set(try ids(app)).count == (try ids(app)).count, "chaque carte a son identifiant")
        #expect(try app.state("cards.4.id") == "french/aller#2", "le mot revient, sous un autre numéro")

        // Jamais deux fois le même mot de suite.
        let words = try cards(app).filter { $0["kind"] as? String == "word" }.compactMap { $0["word"] as? String }
        #expect(!zip(words, words.dropFirst()).contains { $0 == $1 })

        // Rebattre repart du début.
        try app.do("restart")
        #expect(try app.state("position") == 0)
        #expect(try cards(app).count == 4)
    }

    @Test func aLikedWordComesBackMoreOften() throws {
        let app = try Harness(.returning)
        let queued = try app.app.user.pendingCount()
        try app.do("selectTab", #"{"name":"review"}"#)

        try app.do("like", #"{"id":"french/élève"}"#)
        #expect(try app.state("cards.1.isLiked") == true)
        #expect(try app.app.user.liked() == [WordKey(.french, "élève")])
        #expect(try app.app.user.pendingCount() == queued + 1, "le cœur attend d'être envoyé")

        try scroll(app, to: 12)
        let lap = Array(try words(app)[6...9])
        #expect(lap == ["élève", "go", "élève", "venir"], "deux fois dans le tour, jamais de suite")
        #expect(try app.state("cards.6.isLiked") == true, "toutes ses cartes portent le cœur")

        // Le cœur se retire comme il s'est posé, et le mot reprend son rang.
        try app.do("like", #"{"id":"french/élève#2"}"#)
        #expect(try app.state("cards.1.isLiked") == false)
        #expect(try app.app.user.liked().isEmpty)
        try app.do("restart")
        try scroll(app, to: 4)
        #expect(Array(try words(app).prefix(4)) == ["aller", "élève", "go", "venir"])
    }

    @Test func theEntryLikesItsWordForTheReel() throws {
        let app = try Harness(.returning)
        try app.do("selectTab", #"{"name":"review"}"#)
        try app.do("open", #"{"id":"french/élève"}"#)
        #expect(try app.screen == "entry")
        #expect(try app.state("isLiked") == false)
        #expect(try app.state("likeLabel") == Harness.copy.like)
        #expect(try app.state("likedNotice") == Harness.copy.likedNotice)
        #expect(try app.state("unlikedNotice") == Harness.copy.unlikedNotice)
        #expect(try app.state("listenLabel") == Harness.copy.listen)

        try app.do("like")
        #expect(try app.state("isLiked") == true)
        #expect(try app.app.user.liked() == [WordKey(.french, "élève")])

        // De retour au reel, la carte porte le cœur posé dans le détail.
        try app.do("back")
        #expect(try app.state("cards.1.isLiked") == true)

        // Et le détail rouvert le montre, puis le retire.
        try app.do("open", #"{"id":"french/élève"}"#)
        #expect(try app.state("isLiked") == true)
        try app.do("like")
        #expect(try app.app.user.liked().isEmpty)
        try app.do("back")
        #expect(try app.state("cards.1.isLiked") == false)
    }

    @Test func aWordNotFoundCannotBeLiked() throws {
        let app = try Harness(.returning)
        try app.search("zzzz")
        #expect(try app.screen == "entry")
        #expect(try app.state("status") == "notFound")
        try app.do("like")
        #expect(try app.state("isLiked") == false)
        #expect(try app.app.user.liked().isEmpty)
    }

    @Test func surprisesBreakTheRoutine() throws {
        let app = try Harness(.returning)
        try app.do("selectTab", #"{"name":"review"}"#)
        try scroll(app, to: 24)
        let kinds = try cards(app).compactMap { $0["kind"] as? String }
        #expect(kinds.prefix(5).allSatisfy { $0 == "word" }, "d'abord cinq mots")

        // Une question sur un mot vu il y a peu. Un seul sens est le bon.
        #expect(kinds[5] == "quiz")
        #expect(try app.state("cards.5.word") == "venir")
        #expect(try app.state("cards.5.badge") == Harness.copy.quizPrompt)
        let choices: [[String: Any]] = try #require(try app.state("cards.5.choices"))
        #expect(choices.count == 4)
        #expect(choices.filter { $0["isCorrect"] as? Bool == true }.compactMap { $0["label"] as? String } == ["đến"])
        #expect(Set(choices.compactMap { $0["label"] as? String }).count == 4)

        // On ne répond qu'une fois.
        try app.do("setPosition", #"{"index":5}"#)
        try app.do("choose", #"{"index":0}"#)
        try app.do("choose", #"{"index":2}"#)
        #expect(try app.state("cards.5.picked") == 0)
        // Répondre ailleurs que sur une question ne fait rien.
        try app.do("setPosition", #"{"index":6}"#)
        try app.do("choose", #"{"index":0}"#)
        #expect(try app.state("cards.6.picked", as: Int.self) == nil)

        // Un mot courant, jamais cherché.
        let discovery = try #require(kinds.firstIndex(of: "discovery"))
        #expect(try app.state("cards.\(discovery).word") == "élever")
        #expect(try app.state("cards.\(discovery).badge") == Harness.copy.newWord)
        #expect(try app.state("cards.\(discovery).isRevealed") == false)

        // Le compte de la série n'a ni sens à montrer ni entrée à ouvrir.
        let streak = try #require(kinds.firstIndex(of: "streak"))
        #expect(try app.state("cards.\(streak).badge") == Harness.copy.streak(20))
        try app.do("setPosition", #"{"index":\#(streak)}"#)
        try app.do("open")
        try app.do("like")
        #expect(try app.screen == "review")
        #expect(try app.app.user.liked().isEmpty)

        // L'écart entre deux surprises varie.
        let at = kinds.indices.filter { kinds[$0] != "word" }
        #expect(Set(zip(at, at.dropFirst()).map { $1 - $0 }).count > 1)
    }

    @Test func aWordKeepsItsColour() throws {
        let app = try Harness(.returning)
        try app.do("selectTab", #"{"name":"review"}"#)
        try scroll(app, to: 4)
        let first: Double = try #require(try app.state("cards.0.hue"))
        #expect(try app.state("cards.4.hue") == first, "aller, au second tour")
        #expect(try app.state("cards.1.hue") != first)
        #expect((0..<1).contains(first))
    }

    @Test func eachWordKeepsItsOwnScene() throws {
        let app = try Harness(.returning)
        try app.do("selectTab", #"{"name":"review"}"#)
        #expect(try app.state("scene") == "word")
        try scroll(app, to: 4)
        let first: String = try #require(try app.state("cards.0.scene"))
        #expect(try app.state("cards.4.scene") == first, "aller, au second tour")
        let theme = try #require(SceneTheme.named(first))
        #expect(try app.state("cards.0.isLight") == (theme.window == .light))
        // Assez de mots tirent plus d'un décor.
        let scenes = Set(try cards(app).compactMap { $0["scene"] as? String })
        #expect(scenes.count > 1)
    }

    @Test func aChosenSceneDressesEveryCard() throws {
        let app = try Harness(.returning)
        try app.do("selectTab", #"{"name":"review"}"#)
        try app.do("setScene", #"{"name":"snow-pines"}"#)
        #expect(try cards(app).allSatisfy { $0["scene"] as? String == "snow-pines" && $0["isLight"] as? Bool == false })
        #expect(try app.state("scenes.0.label") == Harness.copy.scenePerWord)
        let picked = try #require(try app.state("scenes", as: [[String: Any]].self)).filter { $0["isSelected"] as? Bool == true }
        #expect(picked.compactMap { $0["name"] as? String } == ["snow-pines"])

        // Les cartes tirées ensuite le portent aussi.
        try scroll(app, to: 8)
        #expect(try cards(app).allSatisfy { $0["scene"] as? String == "snow-pines" })

        try app.do("setScene", #"{"name":"koi-mosaic"}"#)
        #expect(try app.state("cards.0.isLight") == true, "un décor clair")

        // Les couleurs seules : plus de décor, la teinte reste.
        try app.do("setScene", #"{"name":"colours"}"#)
        #expect(try cards(app).allSatisfy { $0["scene"] == nil })
        #expect(throws: (any Error).self) { try app.do("setScene", #"{"name":"lava-lamp"}"#) }
        #expect(try app.state("scene") == "colours")
    }
}

@MainActor
@Suite struct Interface {
    @Test(arguments: UILanguage.allCases)
    func everyScreenSpeaksTheChosenLanguage(ui: UILanguage) throws {
        let copy = Copy(ui)
        let app = try Harness(.returning, ui: ui)

        let tabs: [[String: Any]] = try #require(try app.appState("tabs"))
        #expect(tabs.compactMap { $0["label"] as? String } == [copy.tabSearch, copy.tabReview, copy.tabDialogue, copy.tabHistory])
        #expect(try app.state("prompt") == copy.searchPrompt(.french))
        let greeting: String = try #require(try Harness(ui: ui).state("greeting"))
        #expect(Greeting.pool(.morning, edition: .reindoo).map { $0.text(ui) }.contains(greeting))

        try app.search("alller")
        #expect(try app.state("title") == copy.notFound("alller"))
        #expect(try app.state("hint") == copy.notFoundHint)
        try app.do("back")

        try app.search("allions")
        #expect(try app.state("matchedNote") == copy.matchedForm("allions", "aller"))
        #expect(try app.state("alsoFromTitle") == copy.alsoFrom)
        // La glose reste celle du lexique.
        #expect(try app.state("translated") == "đi")

        try app.do("selectTab", #"{"name":"review"}"#)
        #expect(try app.state("revealHint") == copy.revealHint)
        #expect(try app.state("filters.0.label") == copy.allLanguages)

        try app.do("selectTab", #"{"name":"history"}"#)
        #expect(try app.state("title") == copy.tabHistory)
        #expect(try app.state("items.0.languageLabel") == copy.languageShort(.french))
    }

    @Test func theThreeLanguagesSayDifferentThings() {
        let labels = UILanguage.allCases.map { Copy($0).tabReview }
        #expect(labels == ["Reels", "Reels", "Reels"])
        #expect(Copy(.french).searchPrompt(.english) == "Chercher un mot anglais")
        #expect(Copy(.english).pending(1) == "1 change waiting to sync")
        #expect(Copy(.vietnamese).pending(0) == nil)
    }

    @Test func anUnknownLocaleFallsBackToEnglish() {
        #expect(UILanguage(code: "fr-FR") == .french)
        #expect(UILanguage(code: "vi_VN") == .vietnamese)
        #expect(UILanguage(code: "de") == .english)
        #expect(UILanguage(code: nil) == .english)
        // Reindoo parle vietnamien, quel que soit le téléphone.
        #expect(UILanguage(edition: .reindoo, chosen: nil, system: "fr") == .vietnamese)
        #expect(UILanguage(edition: .reindoo, chosen: [], system: "en") == .vietnamese)
        #expect(UILanguage(edition: .reindoo, chosen: ["fr-FR", "en"], system: "fr") == .french)
        #expect(UILanguage(edition: .han, chosen: nil, system: "en") == .english)
    }
}

@MainActor
@Suite struct Protocol {
    @Test func unknownActionsAreRefusedAndTheAvailableOnesListed() throws {
        let app = try Harness()
        #expect(throws: IntrospectionError.unknownAction("toggleStar", available: ["appear", "setQuery", "toggleSearch", "moveSearch", "toggleMeaning", "moveMeaning", "setLanguage", "showLanguages", "submit", "open", "clear", "covered", "returning", "returned", "setFieldActive", "explain", "closeExplanation", "openPoint", "paste", "closePassage", "openWord", "selectTab", "back"])) {
            try app.do("toggleStar")
        }
        #expect(throws: IntrospectionError.badInput(action: "setQuery", expected: "{text}")) {
            try app.do("setQuery", #"{"word":"x"}"#)
        }
        #expect(throws: IntrospectionError.badInput(action: "setLanguage", expected: "{name: all|french|english|vietnamese}")) {
            try app.do("setLanguage", #"{"name":"german"}"#)
        }
    }

    @Test func lsNamesTheFocusedScreenAndItsPath() throws {
        let app = try Harness()
        try app.search("aller")
        let ls = try app.session.ls()
        #expect(ls["path"] as? [String] == ["app", "entry"])
        #expect((ls["actions"] as? [String])?.contains("back") == true)
    }
}

/// Chercher sans choisir de langue : le départ de l'app.
@MainActor
@Suite struct SearchEverywhere {
    @Test func theAppStartsWithAllLanguagesAndEachWordSaysItsOwn() throws {
        let app = try Harness(searchIn: "all")
        let options = try app.state("searchLanguages", as: [[String: Any]].self) ?? []
        #expect(options.allSatisfy { $0["isSelected"] as? Bool == true })
        #expect(options.compactMap { $0["label"] as? String } == ["Tiếng Pháp", "Tiếng Anh", "Tiếng Việt"])
        #expect(try app.state("prompt") == Harness.copy.searchPromptEverywhere)
        try app.do("setQuery", #"{"text":"an"}"#)
        // « an » : le vietnamien « an », « ăn », « án »… chacun étiqueté.
        let words = try app.words("completions")
        #expect(words.contains("ăn") && words.contains("án"))
        #expect(try app.state("completions.0.word") == "an")
        #expect(try app.state("completions.0.tag") == "VI")
        #expect(try app.state("completions.0.meanings.0.text") == "En paix, paisible, tranquille, calme")
    }

    @Test func wordsFromSeveralLanguagesMix() throws {
        let app = try Harness(searchIn: "all")
        try app.do("setQuery", #"{"text":"g"}"#)
        let rows: [[String: Any]] = try #require(try app.state("completions"))
        #expect(Set(rows.compactMap { $0["tag"] as? String }) == ["EN"])
        try app.do("setQuery", #"{"text":"a"}"#)
        let tags = Set(((try app.state("completions", as: [[String: Any]].self)) ?? []).compactMap { $0["tag"] as? String })
        #expect(tags == ["FR", "VI"])
    }

    @Test func submittingOpensTheLanguageThatKnowsTheWordOrItsForm() throws {
        let app = try Harness(searchIn: "all")
        try app.search("went")
        #expect(try app.state("language") == "english")
        #expect(try app.state("status") == "found")
        try app.do("back")
        try app.search("allions")
        #expect(try app.state("language") == "french")
        #expect(try app.state("word") == "aller")
        try app.do("back")
        try app.search("tham nhung")
        #expect(try app.state("language") == "vietnamese")
        #expect(try app.state("word") == "tham nhũng")
    }

    @Test func tappingARowOpensItInItsLanguage() throws {
        let app = try Harness(searchIn: "all")
        try app.do("setQuery", #"{"text":"go"}"#)
        try app.do("open", #"{"word":"go"}"#)
        #expect(try app.state("language") == "english")
        #expect(try app.state("word") == "go")
    }

    @Test(arguments: [(4, .night), (5, .morning), (12, .noon), (17, .afternoon), (18, .evening), (23, .night)] as [(Int, Greeting.Moment)])
    func theHourPicksTheMoment(hour: Int, moment: Greeting.Moment) {
        #expect(Greeting.Moment(hour: hour) == moment)
    }

    @Test func everyGreetingIsShortUniqueAndInThreeLanguages() {
        let lines = Greeting.Moment.allCases.flatMap(Greeting.timed) + Greeting.always + Greeting.redNose + Greeting.betweenLanguages
        #expect(lines.count == 100)
        for ui in UILanguage.allCases {
            let texts = lines.map { $0.text(ui) }
            #expect(Set(texts).count == texts.count)
            #expect(texts.allSatisfy { !$0.isEmpty && $0.count <= 85 })
        }
        // L'édition Hán n'a ni anglais ni français : pas de jeux entre les deux.
        #expect(!Greeting.pool(.morning, edition: .han).contains(Greeting.betweenLanguages[0]))
    }

    @Test func everyFactHasItsExplanationInThreeLanguages() {
        let lines = Greeting.Moment.allCases.flatMap(Greeting.timed) + Greeting.always + Greeting.redNose + Greeting.betweenLanguages
        #expect(Greeting.betweenLanguages.allSatisfy { $0.note != nil })
        #expect(Set(lines.compactMap(\.note)) == Set(GreetingNote.all.map(\.id)), "aucune note perdue, aucune en trop")
        #expect(lines.compactMap(\.note).count == GreetingNote.all.count)
        for note in GreetingNote.all {
            #expect(!note.points.isEmpty)
            for ui in UILanguage.allCases {
                #expect(!note.story.text(ui).isEmpty)
                #expect(note.points.allSatisfy { !$0.meaning.text(ui).isEmpty })
            }
        }
    }

    @Test func touchingAFactExplainsItAndOpensItsWords() throws {
        // Le tirage tombe sur une ligne qui s'explique.
        let pool = Greeting.pool(.morning, edition: .reindoo)
        let index = try #require(pool.firstIndex { $0.note == "you" })
        let directory = FileManager.default.temporaryDirectory.appendingPathComponent("reindoo-note-\(UUID().uuidString).sqlite")
        _ = try LexiconBuilder.build(ndjson: [Edition.reindoo.sampleNDJSON], verbs: Edition.reindoo.sampleVerbs, to: directory.path)
        let app = AppModel(
            lexicon: try Lexicon(path: directory.path), user: try UserStore(path: ":memory:"), copy: Harness.copy,
            chance: { min(index, max($0 - 1, 0)) }, hour: { 9 }
        )
        #expect(app.search.state.canExplain)
        app.search.send(.explain)
        let explanation = try #require(app.search.state.explanation)
        #expect(explanation.title == app.search.state.greeting)
        #expect(explanation.points.map(\.tag) == ["EN", "VI", "FR"])
        // Un mot que le lexique n'a pas se lit, mais n'ouvre rien.
        if let missing = explanation.points.first(where: { $0.word == nil }) {
            app.search.send(.openPoint(missing.id))
            #expect(app.stack.isEmpty)
        }
        app.search.send(.closeExplanation)
        #expect(app.search.state.explanation == nil)
        app.search.send(.setQuery("all"))
        #expect(!app.search.state.canExplain)
    }

    @Test func theGreetingChangesOnTheWayBackAndNotUnderTheEyes() throws {
        let app = try Harness()
        let first: String = try #require(try app.state("greeting"))
        try app.do("setFieldActive", #"{"active":true}"#)
        try app.do("setQuery", #"{"text":"all"}"#)
        #expect(try app.state("greeting", as: String.self) == nil, "les mots prennent sa place")
        try app.do("clear")
        #expect(try app.state("greeting") == first)
        try app.do("selectTab", #"{"name":"history"}"#)
        try app.do("selectTab", #"{"name":"search"}"#)
        #expect(try app.state("greeting") == first)
        // Un mot introuvable n'entre pas dans les récents : le bonjour reste.
        try app.search("zzzz")
        try app.do("back")
        let second: String = try #require(try app.state("greeting"))
        #expect(second != first)
    }
}

/// Choisir les langues de sens : les deux, ou une seule. Le choix se fait
/// dans le menu de la page Dictionnaire, et vaut pour chaque mot.
@MainActor
@Suite struct MeaningLanguages {
    @Test func everyLanguageShowsByDefaultVietnameseFirst() throws {
        let app = try Harness()
        let meanings = try app.state("meaningLanguages", as: [[String: Any]].self) ?? []
        #expect(meanings.compactMap { $0["language"] as? String } == ["vietnamese", "french", "english"])
        #expect(meanings.allSatisfy { $0["isSelected"] as? Bool == true })
        #expect(try app.state("meaningsTitle") == Harness.copy.meaningsIn)
        try app.search("aller")
        #expect(try app.tabs == ["VI", "EN"])
    }

    @Test func thePanelSaysWhichTabsAWordWillOpen() throws {
        let app = try Harness(searchIn: "all")
        #expect(try app.state("searchHint") == Harness.copy.searchHint(only: nil))
        #expect(try app.state("routes.0.from") == "FR")
        #expect(try app.state("routes.0.to") == ["VI", "EN"])
        #expect(try app.state("routes.1.to") == ["VI", "FR"])
        #expect(try app.state("routes.2.to") == ["FR", "EN"])
        // Qui n'apprend que l'anglais : anglais ⇄ vietnamien, un onglet chacun.
        try app.do("toggleSearch", #"{"name":"french"}"#)
        try app.do("toggleMeaning", #"{"name":"french"}"#)
        #expect((try app.state("routes", as: [Any].self))?.count == 2)
        #expect(try app.state("routes.0.to") == ["VI"])
        #expect(try app.state("routes.1.to") == ["EN"])
        try app.do("setLanguage", #"{"name":"english"}"#)
        #expect(try app.state("searchHint") == Harness.copy.searchHint(only: .english))
    }

    @Test func oneLanguageAloneHoldsForEveryWord() throws {
        let app = try Harness()
        try app.do("showLanguages", #"{"name":"english"}"#)
        #expect(try app.state("meaningLanguages.0.language") == "english")
        #expect(try app.state("meaningLanguages.1.isSelected") == false)
        try app.search("aller")
        #expect(try app.state("translated") == "to go / to be")
        #expect(try app.tabs == ["EN"])

        // Un mot vietnamien suit : son sens reindoo se lit en anglais.
        try app.do("back")
        try app.do("setLanguage", #"{"name":"vietnamese"}"#)
        try app.search("đẹp")
        #expect(try app.state("senses.0.explain") == "beautiful, pretty")
        #expect(try app.state("senses.0.note", as: String.self) == nil)
    }

    @Test func untickingALanguageHidesItAndTheLastStays() throws {
        let app = try Harness()
        try app.do("toggleMeaning", #"{"name":"english"}"#)
        try app.search("aller")
        #expect(try app.tabs == ["VI"])
        try app.do("back")
        try app.do("toggleMeaning", #"{"name":"vietnamese"}"#)
        try app.do("toggleMeaning", #"{"name":"french"}"#)
        // La dernière cochée ne se décoche pas.
        #expect(try app.state("meaningLanguages.1.isSelected") == true)
        #expect(try app.state("meaningLanguages.0.isSelected") == false)
    }

    @Test func draggingALanguageUpReadsItFirst() throws {
        let app = try Harness()
        // L'anglais, troisième, posé devant le premier.
        try app.do("moveMeaning", #"{"from":2,"to":0}"#)
        #expect(try app.state("meaningLanguages.0.language") == "english")
        try app.search("aller")
        #expect(try app.tabs == ["EN", "VI"])
        #expect(try app.state("tab") == "english")

        // Un mot vietnamien : l'onglet anglais d'abord, puis le français, où
        // se lit la note, écrite en français.
        try app.do("back")
        try app.do("setLanguage", #"{"name":"vietnamese"}"#)
        try app.search("đẹp")
        #expect(try app.state("senses.0.explain") == "beautiful, pretty")
        #expect(try app.state("senses.0.note", as: String.self) == nil)
        try app.do("showTab", #"{"name":"french"}"#)
        #expect(try app.state("senses.0.note", as: String.self) != nil)
    }

    @Test func aLanguageTheWordLacksFallsBackToBoth() throws {
        let app = try Harness()
        try app.do("showLanguages", #"{"name":"french"}"#)
        try app.do("setLanguage", #"{"name":"french"}"#)
        try app.search("aller")
        #expect(try app.tabs == ["VI", "EN"])
    }

    @Test func theCategoryStandsAboveTheSenseInTheLanguageOfTheTab() throws {
        let app = try Harness()
        try app.search("aller")
        try app.do("showTab", #"{"name":"english"}"#)
        #expect(try app.state("senses.0.category") == "Verb")
        #expect(try app.state("senses.0.explain") == "to go; to move")
        // La suivante, même catégorie : pas répétée.
        #expect(try app.state("senses.1.category", as: String.self) == nil)
        #expect(Copy(.french).partOfSpeech("Danh từ") == "Nom")
        #expect(Copy(.english).partOfSpeech("Nom commun") == "Noun")
        #expect(Copy(.french).partOfSpeech("familier") == nil)
    }

    @Test func theTopLineDropsNestedAsides() {
        #expect(Text.withoutAsides("Thang ((nghĩa đen) & (nghĩa bóng))") == "Thang")
        #expect(Text.withoutAsides("Échelle / Escalader (un bâtiment)") == "Échelle / Escalader")
        #expect(Text.withoutAsides("(vieux)") == "(vieux)")
    }
}

extension SearchEverywhere {
    @Test func onlyTheTickedLanguagesAreSearchedInTheirOrder() throws {
        let app = try Harness(searchIn: "all")
        try app.do("toggleSearch", #"{"name":"french"}"#)
        try app.do("setQuery", #"{"text":"a"}"#)
        let tags = Set(((try app.state("completions", as: [[String: Any]].self)) ?? []).compactMap { $0["tag"] as? String })
        #expect(tags == ["VI"])
        // Le vietnamien glissé en tête reste en tête, même après relance.
        try app.do("moveSearch", #"{"from":2,"to":0}"#)
        #expect(try app.state("searchLanguages.0.language") == "vietnamese")
        #expect(try app.state("searchLanguages.2.isSelected") == true)
        #expect(try app.state("searchLanguages.1.isSelected") == false)
        // Une seule langue cochée : plus d'étiquette.
        try app.do("toggleSearch", #"{"name":"english"}"#)
        #expect(try app.state("language") == "vietnamese")
        #expect(try app.state("completions.0.tag", as: String.self) == nil)
    }

    @Test func eachRowReadsInTheTickedMeaningLanguagesInTheirOrder() throws {
        let app = try Harness()
        try app.do("setQuery", #"{"text":"aller"}"#)
        #expect(try app.state("completions.0.meanings.0.tag") == "VI")
        #expect(try app.state("completions.0.meanings.1.text") == "to go / to be")
        try app.do("moveMeaning", #"{"from":2,"to":0}"#)
        #expect(try app.state("completions.0.meanings.0.tag") == "EN")
        try app.do("toggleMeaning", #"{"name":"vietnamese"}"#)
        let meanings = try app.state("completions.0.meanings", as: [Any].self) ?? []
        #expect(meanings.count == 1)
        #expect(try app.state("completions.0.meanings.0.text") == "to go / to be")
    }

    @Test func aTieGoesToTheLanguageAbove() throws {
        let app = try Harness(searchIn: "all")
        try app.do("setQuery", #"{"text":"a"}"#)
        #expect(try app.state("completions.0.tag") == "FR")
        try app.do("moveSearch", #"{"from":2,"to":0}"#)
        #expect(try app.state("completions.0.tag") == "VI")
    }

    @Test func openingAWordWithNoRowFindsItsLanguage() throws {
        let app = try Harness(searchIn: "all")
        try app.do("open", #"{"word":"tham nhũng"}"#)
        #expect(try app.state("language") == "vietnamese")
    }
}
