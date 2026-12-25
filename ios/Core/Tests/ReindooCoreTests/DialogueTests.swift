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
    }

    @Test func swipingUpTellsTheStoryThenItsPhrasesAndStopsThere() throws {
        let app = try open()
        let story = Dialogue.all[0]
        for count in 2...story.lines.count {
            try app.do("advance")
            #expect(try bubbles(app).count == count)
        }
        #expect(try app.state("recap", as: [[String: Any]].self) == nil)
        try app.do("advance")
        #expect(try app.state("recap", as: [[String: Any]].self)?.count == story.phrases.count)
        // Encore vers le haut : rien. On ne change d'histoire que de côté.
        try app.do("advance")
        #expect(try app.state("id") == story.id)
        #expect(try app.state("recap", as: [[String: Any]].self) != nil)
        #expect(try bubbles(app).count == story.lines.count, "tout ce qui est dit reste à relire")
    }

    /// Un geste d'un trait, puis ce qu'il demande.
    private func drag(_ drag: DialogueDrag, x: Double = 0, y: Double = 0, seconds: Double = 1, speed: Double = 0) -> (ring: Double, outcome: DialogueDrag.Outcome?) {
        var drag = drag
        for step in 1...20 {
            let part = Double(step) / 20
            drag.move(x: x * part, y: y * part, after: seconds * part)
        }
        return (drag.ring, drag.end(x: x, y: y, speedX: x == 0 ? 0 : speed, speedY: x == 0 ? speed : 0))
    }

    @Test func aNewLineComesOnlyFromTheBottom() {
        let bottom = DialogueDrag(atTop: false, atBottom: true)
        #expect(drag(bottom, y: -120).outcome == .advance)
        #expect(drag(bottom, y: -40, seconds: 0.1, speed: -600).outcome == .advance, "un coup bref suffit")
        #expect(drag(bottom, y: -30).outcome == nil)
        #expect(drag(bottom, y: 300).outcome == nil, "vers le bas, on relit")
        let middle = DialogueDrag(atTop: false, atBottom: false)
        #expect(drag(middle, y: -300, speed: -900).outcome == nil, "au milieu, on défile")
    }

    @Test func theRingTurnsOnceThenTheListOpens() {
        let top = DialogueDrag(atTop: true, atBottom: false)
        let half = drag(top, y: 90)
        #expect(half.ring > 0.3 && half.ring < 0.8)
        #expect(drag(top, y: 10, seconds: 0.1).ring > 0, "l'anneau paraît aussitôt")
        #expect(half.outcome == nil, "lâché trop tôt, rien")
        #expect(drag(top, y: 240).ring == 1)
        #expect(drag(top, y: 240).outcome == nil, "la liste est déjà là quand le doigt se lève")
        #expect(drag(top, y: 500).ring == 1, "un seul tour")
        #expect(drag(top, y: 300, seconds: 0.2, speed: 1500).ring < 1, "un coup de doigt n'ouvre pas la liste")
        let middle = DialogueDrag(atTop: false, atBottom: false)
        #expect(drag(middle, y: 400).ring == 0, "au milieu, on défile")
        #expect(drag(DialogueDrag(atTop: false, atBottom: false, onHeader: true), y: 240).ring == 1, "du titre, toujours")

        // Le doigt ramène la discussion en haut, puis continue : l'anneau part
        // de là, sans qu'il se relève.
        var reading = DialogueDrag(atTop: false, atBottom: true)
        reading.move(x: 0, y: 200, after: 0.5)
        #expect(reading.ring == 0)
        reading.move(x: 0, y: 210, after: 0.6, atTop: true)
        reading.move(x: 0, y: 220, after: 0.65, atTop: true)
        #expect(reading.ring > 0 && reading.ring < 0.1)
        reading.move(x: 0, y: 400, after: 0.7, atTop: true)
        #expect(!reading.isFull, "un élan arrivé en haut n'ouvre pas la liste")
        reading.move(x: 0, y: 400, after: 1.2, atTop: true)
        #expect(reading.isFull)

        // Plein, il le reste, et le doigt qui remonte ne demande plus rien.
        var full = DialogueDrag(atTop: true, atBottom: true)
        for y in stride(from: 10.0, through: 260, by: 10) { full.move(x: 0, y: y, after: y / 200) }
        #expect(full.isFull)
        full.move(x: 0, y: -100, after: 2)
        #expect(full.ring == 1)
        #expect(full.end(x: 0, y: -100, speedX: 0, speedY: -300) == nil)
    }

    @Test func onlyASidewaysDragChangesTheStory() {
        for place in [DialogueDrag(atTop: true, atBottom: true), DialogueDrag(atTop: false, atBottom: false)] {
            #expect(drag(place, x: -150).outcome == .skip)
            #expect(drag(place, x: 150).outcome == .previous)
            #expect(drag(place, x: 60).outcome == nil)
        }
        // Parti droit, le geste ne tourne plus l'histoire.
        var reading = DialogueDrag(atTop: false, atBottom: false)
        reading.move(x: 2, y: 20, after: 0.1)
        #expect(reading.end(x: -200, y: 30, speedX: -500, speedY: 0) == nil)
    }

    @Test func theListHoldsEveryStoryAndOpensTheOneChosen() throws {
        let app = try open()
        try app.do("advance")
        try app.do("openStories")
        #expect(try app.state("isStoryListOpen") == true)
        #expect(try app.state("stories", as: [[String: Any]].self)?.count == Dialogue.all.count)
        #expect(try app.state("stories.0.isCurrent") == true)
        #expect(try app.state("stories.5.title") == Dialogue.all[5].title)
        #expect(try app.state("stories.5.gloss") == Dialogue.all[5].vi)
        try app.do("closeStories")
        #expect(try app.state("isStoryListOpen") == false)
        #expect(try bubbles(app).count == 2, "l'histoire n'a pas bougé")

        try app.do("openStories")
        try app.do("openStory", #"{"id":5}"#)
        #expect(try app.state("isStoryListOpen") == false)
        #expect(try app.state("id") == Dialogue.all[5].id)
        #expect(try app.state("stories.5.isCurrent") == true)
        // À droite : celle qu'on vient de quitter, pas la voisine dans la liste.
        try app.do("previous")
        #expect(try app.state("id") == Dialogue.all[0].id)
        #expect(try bubbles(app).count == 2)

        // Choisir celle qu'on lit déjà referme la liste, sans rien perdre.
        try app.do("openStories")
        try app.do("openStory", #"{"id":0}"#)
        #expect(try app.state("isStoryListOpen") == false)
        #expect(try bubbles(app).count == 2)
        try app.do("openStory", #"{"id":9999}"#)
        #expect(try app.state("id") == Dialogue.all[0].id)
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
        for _ in 0..<Dialogue.all[0].lines.count { try app.do("advance") }
        try app.do("skip")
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

    @Test func aPhraseOfTheStoryThatLeavesOpensNothing() throws {
        let app = try open()
        let dialogue = try #require(app.app.dialogue)
        for _ in 0..<Dialogue.all[0].lines.count { dialogue.send(.advance) }
        dialogue.send(.skip)
        dialogue.send(.openPhrase(0, of: Dialogue.all[0].id))
        #expect(dialogue.state.phrase == nil, "touchée pendant que son histoire sort de l'écran")
        dialogue.send(.openPhrase(0, of: Dialogue.all[1].id))
        #expect(dialogue.state.phrase?.text == Dialogue.all[1].phrases[0].fr)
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
