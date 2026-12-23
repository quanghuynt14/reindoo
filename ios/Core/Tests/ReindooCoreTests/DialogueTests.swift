import Foundation
import Testing
@testable import ReindooCore

/// L'onglet des conversations, par les gestes qu'il permet.
@MainActor
struct DialogueTests {
    private func open(_ ui: UILanguage = .vietnamese) throws -> Harness {
        let app = try Harness(.sample, ui: ui)
        try app.do("selectTab", #"{"name":"dialogue"}"#)
        return app
    }

    private func bubbles(_ app: Harness) throws -> [[String: Any]] { try app.state("bubbles") ?? [] }

    @Test func everyStoryIsReadableAndDrawable() {
        #expect(Dialogue.all.count == Dialogue.source.split(separator: "\n").count, "aucune ligne perdue au décodage")
        for story in Dialogue.all {
            #expect(story.species.count == 2, "\(story.id) : deux animaux que l'app sait dessiner")
            #expect(Motif(rawValue: story.place) != nil, "\(story.id) : un décor que l'app sait dessiner")
            #expect(story.lines.allSatisfy { story.cast.indices.contains($0.who) })
            let marks = story.lines.flatMap { $0.marks ?? [] }
            for phrase in story.phrases { #expect(marks.contains { $0.phrase == phrase.fr }, "\(phrase.fr) se rencontre dans l'histoire") }
            for line in story.lines {
                let segments = DialogueViewModel.segments(of: line, in: story)
                #expect(segments.map(\.text).joined() == line.fr, "couper une réplique n'en perd rien")
                #expect(segments.filter { $0.phrase != nil }.count == (line.marks ?? []).count)
            }
        }
    }

    @Test func theTabOpensOnAStoryNotOnAList() throws {
        let app = try open()
        #expect(try app.screen == "dialogue")
        #expect(try app.state("id") == Dialogue.all[0].id)
        #expect(try bubbles(app).count == 1, "la première réplique est déjà là")
        #expect(try app.state("hint") == Harness.copy.dialogueHint)
    }

    @Test func swipingUpTellsTheStoryThenItsPhrasesThenTheNextOne() throws {
        let app = try open()
        let story = Dialogue.all[0]
        for count in 2...story.lines.count {
            try app.do("advance")
            #expect(try bubbles(app).count == count)
        }
        #expect(try app.state("recap", as: [[String: Any]].self) == nil)
        try app.do("advance")
        #expect(try app.state("recap", as: [[String: Any]].self)?.count == story.phrases.count)
        try app.do("advance")
        #expect(try app.state("id") == Dialogue.all[1].id)
        #expect(try bubbles(app).count == 1)

        // Et le chemin inverse : les tournures de l'histoire d'avant.
        try app.do("rewind")
        #expect(try app.state("id") == story.id)
        #expect(try app.state("recap", as: [[String: Any]].self) != nil)
    }

    @Test func rewindingFromTheVeryStartGoesNowhere() throws {
        let app = try open()
        try app.do("rewind")
        #expect(try app.state("id") == Dialogue.all[0].id)
        #expect(try bubbles(app).count == 1)
    }

    @Test func skippingNeverHitsAWall() throws {
        let app = try open()
        try app.do("advance")
        for story in Dialogue.all.dropFirst() {
            try app.do("skip")
            #expect(try app.state("id") == story.id)
            #expect(try bubbles(app).count == 1)
        }
        try app.do("skip")
        #expect(try app.state("id") == Dialogue.all[0].id, "après la dernière, la première")
    }

    @Test func goingBackFindsTheStoryWhereItWasLeft() throws {
        let app = try open()
        try app.do("advance")
        try app.do("advance")
        try app.do("skip")
        try app.do("advance")
        try app.do("previous")
        #expect(try app.state("id") == Dialogue.all[0].id)
        #expect(try bubbles(app).count == 3, "la réplique où l'on était")
        try app.do("skip")
        #expect(try bubbles(app).count == 2, "l'autre aussi a gardé sa place")

        // Avant la première, rien : on ne saute pas à la fin.
        try app.do("previous")
        try app.do("previous")
        #expect(try app.state("id") == Dialogue.all[0].id)
        #expect(try bubbles(app).count == 3)
    }

    @Test func aFinishedStoryStartsAgainWhenItComesBackAround() throws {
        let app = try open()
        for _ in 0..<(Dialogue.all[0].lines.count + 1) { try app.do("advance") }
        #expect(try app.state("id") == Dialogue.all[1].id)
        for _ in 1..<Dialogue.all.count { try app.do("skip") }
        #expect(try app.state("id") == Dialogue.all[0].id)
        #expect(try bubbles(app).count == 1)
    }

    @Test func touchingAPhraseExplainsItWithoutLeavingTheStory() throws {
        let app = try open()
        let phrase = Dialogue.all[0].phrases[0]
        try app.do("openPhrase", #"{"id":0}"#)
        #expect(try app.state("phrase.text") == phrase.fr)
        #expect(try app.state("phrase.english") == phrase.en.joined(separator: ", "))
        #expect(try app.state("phrase.example") == phrase.example.fr)
        try app.do("appear")
        #expect(try app.state("phrase.text") == phrase.fr, "l'écran qui paraît ne referme rien")
        try app.do("closePhrase")
        #expect(try app.state("phrase", as: [String: Any].self) == nil)
        #expect(try bubbles(app).count == 1)
        try app.do("openPhrase", #"{"id":99}"#)
        #expect(try app.state("phrase", as: [String: Any].self) == nil, "une tournure inconnue n'ouvre rien")
    }

    @Test func thePhrasesOpenFromAnywhereWithoutLosingThePlace() throws {
        let app = try open()
        try app.do("advance")
        try app.do("openList")
        #expect(try app.state("isListOpen") == true)
        #expect(try app.state("phrases", as: [[String: Any]].self)?.count == Dialogue.all[0].phrases.count)
        try app.do("openPhrase", #"{"id":1}"#)
        #expect(try app.state("phrase.text") == Dialogue.all[0].phrases[1].fr)
        try app.do("closePhrase")
        #expect(try app.state("isListOpen") == true, "fermer une tournure rend la liste")
        try app.do("closeList")
        #expect(try app.state("isListOpen") == false)
        #expect(try bubbles(app).count == 2, "l'histoire n'a pas bougé")
        #expect(try app.state("recap", as: [[String: Any]].self) == nil)
    }

    @Test func theTranslationFollowsTheInterfaceAndCanBeHidden() throws {
        let line = Dialogue.all[0].lines[0]
        #expect(try open().state("bubbles.0.gloss") == line.vi)
        #expect(try open(.english).state("bubbles.0.gloss") == line.en)
        let app = try open()
        try app.do("toggleGloss")
        #expect(try app.state("showsGloss") == false)
        #expect(try app.app.user.setting(DialogueViewModel.glossSetting) == "off")
    }

    @Test func theAppReopensOnTheSameStory() throws {
        let app = try open()
        try app.do("skip")
        let again = DialogueViewModel(user: app.app.user, copy: Harness.copy)
        #expect(again.state.id == Dialogue.all[1].id)
    }
}
