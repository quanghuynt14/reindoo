import Foundation
import Testing
@testable import ReindooCore

/// La phrase où l'on a vu un mot : collée, gardée, revue dans le reel.
@MainActor
struct SentenceTests {
    private func paste(_ app: Harness, _ text: String) throws {
        try app.do("paste", String(decoding: try JSONEncoder().encode(["text": text]), as: UTF8.self))
    }

    private func touch(_ app: Harness, _ word: String) throws {
        let pieces = try app.state("passage.pieces", as: [[String: Any]].self) ?? []
        let piece = try #require(pieces.first { $0["text"] as? String == word && $0["isWord"] as? Bool == true })
        let id = try #require(piece["id"] as? Int)
        try app.do("openWord", #"{"id":\#(id)}"#)
    }

    private func sentence(_ app: Harness) throws -> String? {
        guard let before: String = try app.state("sentence.before"), let word: String = try app.state("sentence.word"),
              let after: String = try app.state("sentence.after") else { return nil }
        return "\(before)[\(word)]\(after)"
    }

    @Test func aWordTouchedInAPastedSentenceKeepsIt() throws {
        let app = try Harness(searchIn: "all")
        try paste(app, "  Yesterday we went\nhome, then go again. ")
        try touch(app, "went")
        #expect(try app.screen == "entry")
        #expect(try app.state("word") == "went")
        #expect(try sentence(app) == "Yesterday we [went] home, then go again.")
        #expect(try app.state("sentence.date") == Harness.copy.day(app.clock.now, now: app.clock.now))
        #expect(try app.state("addSentenceLabel", as: String.self) == nil)

        try app.do("back")
        #expect(try app.state("passage", as: [String: Any].self) == nil, "la phrase s'est refermée")

        try app.do("selectTab", #"{"name":"review"}"#)
        #expect(try app.state("cards.0.word") == "went")
        #expect(try app.state("cards.0.sentence.word") == "went")
    }

    @Test func aFormKeepsTheSentenceOnItsHeadword() throws {
        let app = try Harness()
        try paste(app, "Demain, je vais à Paris.")
        try touch(app, "vais")
        #expect(try app.state("word") == "aller")
        #expect(try sentence(app) == "Demain, je [vais] à Paris.")
    }

    @Test func aSingleWordGoesToTheField() throws {
        let app = try Harness()
        try paste(app, " « aller » ")
        #expect(try app.screen == "search")
        #expect(try app.state("query") == "aller")
        #expect(try app.state("passage", as: [String: Any].self) == nil)
        // Une entrée en plusieurs mots n'est pas une phrase non plus.
        let all = try Harness(searchIn: "all")
        try paste(all, "tham nhũng")
        #expect(try all.state("query") == "tham nhũng")
    }

    @Test func aSentenceIsWrittenCorrectedAndRemovedByHand() throws {
        let app = try Harness()
        try app.search("aller")
        #expect(try app.state("addSentenceLabel") == Harness.copy.addSentence)
        try app.do("editSentence")
        try app.do("writeSentence", #"{"text":"Nous allions au lac. Je vais bien."}"#)
        try app.do("saveSentence")
        #expect(try app.state("editor", as: [String: Any].self) == nil)
        #expect(try app.state("sentence.word", as: String.self)?.isEmpty == false, "une forme du mot se reconnaît")

        let key = WordKey(.french, "aller")
        let first = try #require(try app.app.user.sentence(key))
        try app.do("editSentence")
        #expect(try app.state("editor.text") == first.text)
        try app.do("writeSentence", #"{"text":"Il faut aller au lac."}"#)
        try app.do("saveSentence")
        let second = try #require(try app.app.user.sentence(key))
        #expect(second.text == "Il faut aller au lac.")
        #expect(second.form == "aller")
        #expect(second.at == first.at, "corriger garde la date")

        try app.do("editSentence")
        try app.do("writeSentence", #"{"text":"  "}"#)
        try app.do("saveSentence")
        #expect(try app.app.user.sentence(key) == nil)
        #expect(try app.state("addSentenceLabel") == Harness.copy.addSentence)
    }

    @Test func theReelSeesASentenceAddedFromItsOwnEntry() throws {
        let app = try Harness()
        try app.search("aller")
        try app.do("back")
        try app.do("selectTab", #"{"name":"review"}"#)
        #expect(try app.state("cards.0.sentence", as: [String: Any].self) == nil)
        try app.do("open")
        try app.do("editSentence")
        try app.do("writeSentence", #"{"text":"Il faut aller au lac."}"#)
        try app.do("saveSentence")
        try app.do("closeEntry")
        #expect(try app.state("cards.0.sentence.word") == "aller")
    }

    @Test func forgettingAWordForgetsItsSentenceAndNothingIsSent() throws {
        let app = try Harness()
        try paste(app, "Demain, je vais à Paris.")
        let before = try app.app.user.pendingCount()
        try touch(app, "vais")
        // Le mot part au serveur, comme toujours ; la phrase, non.
        #expect(try app.app.user.pendingCount() == before + 1)
        let key = WordKey(.french, "aller")
        #expect(try app.app.user.sentence(key) != nil)
        try app.app.user.forget(key)
        #expect(try app.app.user.sentence(key) == nil)
    }

    @Test func theHanEditionKeepsNoSentence() throws {
        let app = try Harness(edition: .han)
        try paste(app, "one two three")
        #expect(try app.state("canPaste") == false)
        #expect(try app.state("passage", as: [String: Any].self) == nil)
    }

    @Test func wordsAreCutFromWhatSurroundsThem() {
        func words(_ text: String) -> [String] { SentenceText.pieces(text).filter(\.isWord).map(\.text) }
        #expect(words("\"stronger not smaller\" is") == ["stronger", "not", "smaller", "is"])
        #expect(words("L’anorexie, c'est aujourd'hui") == ["anorexie", "est", "aujourd'hui"])
        #expect(words("Women's well-known #anorexia, don't") == ["Women", "well-known", "anorexia", "don't"])
        #expect(words("@huy see https://x.com/a/1 in 2027") == ["see", "in"])
        let text = "Oh, l'école (2 fois) — @a, women's!"
        #expect(SentenceText.pieces(text).map(\.text).joined() == text, "rien ne se perd")
    }

    @Test func aLongTextKeepsTheSentenceAroundTheWord() throws {
        let filler = String(repeating: "Nothing to see here. ", count: 20)
        let pieces = SentenceText.pieces(filler + "Here is the target word. " + filler)
        let id = try #require(pieces.first { $0.text == "target" }?.id)
        #expect(SentenceText.excerpt(pieces, around: id) == "Here is the target word.")

        let endless = String(repeating: "and ", count: 200)
        let run = SentenceText.pieces(endless + "target " + endless)
        let cut = SentenceText.excerpt(run, around: try #require(run.first { $0.text == "target" }?.id))
        #expect(cut.hasPrefix("… and ") && cut.hasSuffix(" and …"))
        #expect(cut.contains(" target "))
        #expect(cut.count <= SentenceText.keepLimit + 20)
    }

    @Test func onlyAWholeWordIsFound() {
        #expect(SentenceText.range(of: "art", in: "A party") == nil)
        let text = "A party of Art"
        #expect(SentenceText.range(of: "art", in: text).map { String(text[$0]) } == "Art")
    }

    @Test func theDateSaysItsYearOnlyWhenItIsAnother() throws {
        let calendar = Calendar.current
        let day = try #require(calendar.date(from: DateComponents(year: 2027, month: 1, day: 15, hour: 12)))
        let later = try #require(calendar.date(from: DateComponents(year: 2028, month: 3, day: 1, hour: 12)))
        #expect(Copy(.vietnamese).day(day, now: day) == "15 tháng 1")
        #expect(Copy(.french).day(day, now: day) == "15 janvier")
        #expect(Copy(.english).day(day, now: later) == "15 January 2027")
    }
}
