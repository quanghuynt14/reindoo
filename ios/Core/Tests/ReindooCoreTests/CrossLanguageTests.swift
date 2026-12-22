import Foundation
import Testing
@testable import ReindooCore

/// « cet » ouvrait « CET », l'heure d'Europe centrale : une vedette d'une
/// langue cachait la forme d'une autre. Les deux corpus n'ont pas la même
/// taille ; seules les parts se comparent.
@MainActor
@Suite struct CrossLanguageJourneys {
    private static func word(_ word: String, _ language: String, _ gloss: String, _ rank: Int) -> String {
        #"{"_collection":"dictionary","word":"\#(word)","sourceLanguage":"\#(language)","translated":"\#(gloss)","rank":\#(rank),"explains":[]}"#
    }

    private static func form(_ form: String, of lemma: String, _ language: String, _ rank: String = "") -> String {
        #"{"_collection":"dictionary_forms","form":"\#(form)","sourceLanguage":"\#(language)","lemmas":["\#(lemma)"]\#(rank)}"#
    }

    private static let lines = [
        word("ce", "french", "này", 900),
        word("là", "french", "đó", 300),
        form("la", of: "ce", "french", #","rank":400"#),
        word("chat", "french", "mèo", 99),
        word("lover", "french", "cuộn", 1),
        form("cet", of: "ce", "french", #","rank":500"#),
        form("love", of: "lover", "french", #","rank":1"#),
        form("the", of: "ce", "french"),
        word("the", "english", "cái", 700_000),
        word("love", "english", "yêu", 290_000),
        word("chat", "english", "tán gẫu", 10_000),
        word("CET", "english", "Giờ Trung Âu", 0),
        word("chất", "vietnamese", "matière", 100),
        form("chat", of: "chất", "vietnamese", #","rank":50"#),
    ]

    private func session() throws -> Session {
        let path = FileManager.default.temporaryDirectory.appendingPathComponent("reindoo-cross-\(UUID().uuidString).sqlite").path
        _ = try LexiconBuilder.build(ndjson: [Self.lines.joined(separator: "\n")], to: path)
        return Session(app: AppModel(lexicon: try Lexicon(path: path), user: try UserStore(path: ":memory:"), copy: Harness.copy))
    }

    private func search(_ text: String, in session: Session) throws -> [String: Any] {
        try session.perform("setQuery", input: #"{"text":"\#(text)"}"#)
        try session.perform("submit", input: nil)
        return try state(session)
    }

    private func state(_ session: Session) throws -> [String: Any] {
        try #require(try session.ls()["state"] as? [String: Any])
    }

    private func others(_ state: [String: Any]) -> [String] {
        (state["elsewhere"] as? [[String: Any]] ?? []).compactMap { other in
            (other["language"] as? String).flatMap { language in (other["word"] as? String).map { "\(language):\($0)" } }
        }
    }

    @Test func aCommonFormBeatsARareHeadwordOfAnotherLanguage() throws {
        let session = try session()
        var entry = try search("cet", in: session)
        #expect(entry["language"] as? String == "french")
        #expect(entry["word"] as? String == "ce")
        #expect(entry["matchedNote"] as? String == Harness.copy.matchedForm("cet", "ce"))
        #expect(others(entry) == ["english:CET"])

        // L'autre langue est à un geste, et ramène ici de la même façon.
        try session.perform("openElsewhere", input: #"{"name":"english"}"#)
        entry = try state(session)
        #expect(entry["word"] as? String == "CET")
        #expect(others(entry) == ["french:ce"])
        try session.perform("openElsewhere", input: #"{"name":"french"}"#)
        #expect(try state(session)["word"] as? String == "ce")
    }

    @Test func aCommonHeadwordKeepsItsPlaceBeforeARareForm() throws {
        let entry = try search("love", in: session())
        #expect(entry["language"] as? String == "english")
        #expect(others(entry) == ["french:lover"])
    }

    @Test func aFormWrittenAsTypedComesBeforeAnAccentedHeadword() throws {
        let entry = try search("la", in: session())
        #expect(entry["word"] as? String == "ce")
        #expect(entry["matchedNote"] as? String == Harness.copy.matchedForm("la", "ce"))
        #expect(entry["alsoFrom"] as? [String] == ["là"], "l'autre reste à un geste")
    }

    @Test func aFormOfUnknownFrequencyNeverTakesOver() throws {
        let entry = try search("the", in: session())
        #expect(entry["language"] as? String == "english")
        #expect(others(entry) == ["french:ce"])
    }

    @Test func twoHeadwordsFollowTheSettingAndBareVietnameseIsNotOffered() throws {
        // « chat » se dit en français et en anglais : l'ordre du réglage
        // décide. « chất » s'écrit autrement : on n'en dit rien.
        let entry = try search("chat", in: session())
        #expect(entry["language"] as? String == "french")
        #expect(others(entry) == ["english:chat"])
    }

    @Test func aLanguageLeftOutOfTheSearchIsNotOffered() throws {
        let session = try session()
        try session.perform("setLanguage", input: #"{"name":"french"}"#)
        #expect(others(try search("cet", in: session)) == [])
    }
}
