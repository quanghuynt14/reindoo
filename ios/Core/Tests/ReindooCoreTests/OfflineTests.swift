import Foundation
import Testing
@testable import ReindooCore

/// Un serveur de fixture : il note ce qu'il reçoit, et tombe sur commande.
actor FakeServer: SyncClient {
    var received: [Change] = []
    var failures: [SyncError?] = []
    var rejectWords: Set<String> = []

    func failNext(_ errors: SyncError?...) { failures = errors }
    func reject(_ word: String) { rejectWords.insert(word) }

    nonisolated func push(_ change: Change) async throws(SyncError) {
        try await accept(change)
    }

    private func accept(_ change: Change) throws(SyncError) {
        if !failures.isEmpty, let failure = failures.removeFirst() { throw failure }
        if rejectWords.contains(change.key.word) { throw .rejected("mot refusé") }
        // Idempotent : un identifiant déjà vu est déjà fait.
        if !received.contains(where: { $0.id == change.id }) { received.append(change) }
    }
}

@MainActor
@Suite struct Outbox {
    @Test func everyLocalWriteQueuesOneChange() throws {
        let app = try Harness()
        try app.search("aller")
        try app.do("back")
        try app.search("venir")

        let changes = try app.app.user.pendingChanges()
        #expect(changes.map(\.kind) == [.historyAdd, .historyAdd])
        #expect(changes.map(\.key.word) == ["aller", "venir"])
        #expect(try app.appState("pendingChanges") == 2)
    }

    @Test func theLastWriteOnAWordReplacesTheEarlierOne() throws {
        let app = try Harness()
        try app.search("aller")
        try app.do("back")
        try app.search("aller")
        #expect(try app.app.user.pendingChanges().map(\.kind) == [.historyAdd])

        // Cherché puis oublié : seul l'oubli part.
        try app.do("selectTab", #"{"name":"history"}"#)
        try app.do("remove", #"{"word":"aller","language":"french"}"#)
        #expect(try app.app.user.pendingChanges().map(\.kind) == [.historyDelete])
        #expect(try app.appState("pendingChanges") == 1)
    }

    @Test func drainingSendsOldestFirstAndEmptiesTheQueue() async throws {
        let app = try Harness(.returning)
        let server = FakeServer()
        let syncer = Syncer(store: app.app.user, client: server)

        #expect(try await syncer.drain() == .sent(4))
        #expect(try app.app.user.pendingCount() == 0)
        #expect(await server.received.map(\.key.word) == ["élève", "venir", "go", "aller"])
        #expect(try await syncer.drain() == .upToDate)
    }

    @Test func anOutageStopsTheDrainAndNothingIsLostOrDoubled() async throws {
        let app = try Harness(.returning)
        let server = FakeServer()
        let syncer = Syncer(store: app.app.user, client: server)

        await server.failNext(nil, nil, .unavailable)
        #expect(try await syncer.drain() == .interrupted(sent: 2))
        #expect(try app.app.user.pendingCount() == 2)

        // L'app continue de marcher pendant la coupure.
        try app.search("allumer")
        #expect(try app.state("status") == "found")

        #expect(try await syncer.drain() == .sent(3))
        let words = await server.received.map(\.key.word)
        #expect(words == ["élève", "venir", "go", "aller", "allumer"])
        #expect(Set(await server.received.map(\.id)).count == 5)
    }

    @Test func aRejectedChangeIsParkedAndDoesNotBlockTheRest() async throws {
        let app = try Harness(.returning)
        let server = FakeServer()
        await server.reject("go")
        let syncer = Syncer(store: app.app.user, client: server)

        #expect(try await syncer.drain() == .sent(3))
        #expect(try app.app.user.pendingCount() == 0)
        #expect(try app.app.user.parkedCount() == 1)
        #expect(await server.received.map(\.key.word) == ["élève", "venir", "aller"])
    }
}

@MainActor
@Suite struct Storage {
    @Test func userDataSurvivesReopeningAndALexiconRebuild() throws {
        let directory = FileManager.default.temporaryDirectory.appendingPathComponent("reindoo-test-\(UUID().uuidString)")
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: directory) }
        let userPath = directory.appendingPathComponent("user.sqlite").path
        let lexiconPath = directory.appendingPathComponent("lexicon.sqlite").path

        _ = try LexiconBuilder.build(ndjson: [Fixture.sampleNDJSON], to: lexiconPath)
        do {
            let session = Session(app: AppModel(lexicon: try Lexicon(path: lexiconPath), user: try UserStore(path: userPath), copy: Harness.copy))
            try session.perform("open", input: #"{"word":"aller"}"#)
        }

        // Le lexique est remplacé en entier, sans « aller » cette fois.
        let smaller = Fixture.sampleNDJSON.split(separator: "\n").filter { !$0.contains(#""word":"aller""#) }.joined(separator: "\n")
        let report = try LexiconBuilder.build(ndjson: [smaller], to: lexiconPath)
        #expect(report.entries == 20)

        let session = Session(app: AppModel(lexicon: try Lexicon(path: lexiconPath), user: try UserStore(path: userPath), copy: Harness.copy))
        try session.perform("selectTab", input: #"{"name":"history"}"#)
        let items = (try session.ls()["state"] as? [String: Any])?["items"] as? [[String: Any]]
        #expect(items?.first?["word"] as? String == "aller")
        #expect(items?.first?["gloss"] as? String == Harness.copy.missingEntry, "l'historique survit ; le mot disparu est dit disparu")

        // La révision passe un mot qui n'a plus de sens à cacher.
        try session.perform("selectTab", input: #"{"name":"review"}"#)
        let cards = (try session.ls()["state"] as? [String: Any])?["cards"] as? [Any]
        #expect(cards?.isEmpty == true)
    }

    @Test func theChosenSceneSurvivesReopeningAndStaysOnTheDevice() throws {
        let directory = FileManager.default.temporaryDirectory.appendingPathComponent("reindoo-scene-\(UUID().uuidString)")
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: directory) }
        let userPath = directory.appendingPathComponent("user.sqlite").path
        let lexiconPath = directory.appendingPathComponent("lexicon.sqlite").path
        _ = try LexiconBuilder.build(ndjson: [Fixture.sampleNDJSON], to: lexiconPath)

        do {
            let user = try UserStore(path: userPath)
            let session = Session(app: AppModel(lexicon: try Lexicon(path: lexiconPath), user: user, copy: Harness.copy))
            try session.perform("selectTab", input: #"{"name":"review"}"#)
            try session.perform("setScene", input: #"{"name":"halftone-dusk"}"#)
            try session.perform("flipDirection", input: nil)
            // Un réglage de l'appareil : rien ne part au serveur.
            #expect(try user.pendingCount() == 0)
        }
        let session = Session(app: AppModel(lexicon: try Lexicon(path: lexiconPath), user: try UserStore(path: userPath), copy: Harness.copy))
        try session.perform("selectTab", input: #"{"name":"review"}"#)
        let state = try session.ls()["state"] as? [String: Any]
        #expect(state?["scene"] as? String == "halftone-dusk")
        #expect(state?["direction"] as? String == "meaningFirst")
    }

    @Test func aLexiconOfTheWrongSchemaIsRefusedClearly() throws {
        let path = FileManager.default.temporaryDirectory.appendingPathComponent("reindoo-bad-\(UUID().uuidString).sqlite").path
        defer { try? FileManager.default.removeItem(atPath: path) }
        try Data("pas une base".utf8).write(to: URL(fileURLWithPath: path))
        #expect(throws: DatabaseError.self) { _ = try Lexicon(path: path) }
        #expect(throws: DatabaseError.self) { _ = try Lexicon(path: path + ".absent") }
    }

    @Test func theBuilderCountsWhatItSkips() throws {
        let path = FileManager.default.temporaryDirectory.appendingPathComponent("reindoo-build-\(UUID().uuidString).sqlite").path
        defer { try? FileManager.default.removeItem(atPath: path) }
        let source = Fixture.sampleNDJSON + "\n" + #"{"_collection":"dictionary","word":"hola","sourceLanguage":"spanish"}"# + "\npas du json\n"
        let report = try LexiconBuilder.build(ndjson: [source], to: path)
        #expect(report == LexiconBuilder.Report(entries: 21, forms: 6, skipped: 2))
        #expect(try Lexicon(path: path).count(.french) == 11)

        // Les verbes de `conjugaison` se comptent à part.
        let withVerbs = try LexiconBuilder.build(ndjson: [Fixture.sampleNDJSON], verbs: Data(Fixture.sampleVerbsJSON.utf8), to: path)
        #expect(withVerbs.verbs == 9)
        #expect(try Lexicon(path: path).count(.vietnamese) == 7)
    }

    @Test func theBuilderDropsWikiTemplatesLeftInTheSource() throws {
        let path = FileManager.default.temporaryDirectory.appendingPathComponent("reindoo-wiki-\(UUID().uuidString).sqlite").path
        defer { try? FileManager.default.removeItem(atPath: path) }
        let rfdef = "{{#switch:|vi|mul=Mục từ này cần một định nghĩa. Xin hãy giúp đỡ bằng cách thêm định nghĩa cho nó, sau đó xóa văn bản {{rfdef}}.}}"
        let source = [
            #"{"_collection":"dictionary","word":"abaca","sourceLanguage":"french","translated":"Một loại chuối / \#(rfdef)","explains":[{"explain":"Một loại chuối"},{"explain":"\#(rfdef)"}]}"#,
            #"{"_collection":"dictionary","word":"vide","sourceLanguage":"french","translated":"\#(rfdef)","explains":[{"explain":"\#(rfdef)"}]}"#,
        ].joined(separator: "\n")
        _ = try LexiconBuilder.build(ndjson: [source], to: path)
        let lexicon = try Lexicon(path: path)

        let abaca = try #require(try lexicon.entry("abaca", in: .french))
        #expect(abaca.translated == "Một loại chuối")
        #expect(abaca.explains.map(\.explain) == ["Một loại chuối"])

        // Rien de lisible : le mot reste cherchable, sans sens à montrer.
        let vide = try #require(try lexicon.entry("vide", in: .french))
        #expect(vide.translated.isEmpty)
        #expect(vide.explains.isEmpty)
    }

    @Test func emptySensesGoAndAMissingSummaryComesFromTheFirstReadableSense() throws {
        let path = FileManager.default.temporaryDirectory.appendingPathComponent("reindoo-empty-\(UUID().uuidString).sqlite").path
        defer { try? FileManager.default.removeItem(atPath: path) }
        let source = [
            #"{"_collection":"dictionary","word":"comet","sourceLanguage":"english","translated":"","explains":[{"explain":"(Danh từ) ."},{"explain":"(Danh từ) Sao chổi."}]}"#,
            #"{"_collection":"dictionary","word":"triton","sourceLanguage":"french","translated":"","explains":[{"explain":"(Danh từ) (thần thoại) thần đuôi cá."}]}"#,
            #"{"_collection":"dictionary","word":"should","sourceLanguage":"english","translated":"","explains":[{"explain":"(Trợ động từ) .","exampleSentences":[{"sourceSentence":"You should go.","targetTranslation":"Bạn nên đi."}]}]}"#,
        ].joined(separator: "\n")
        _ = try LexiconBuilder.build(ndjson: [source], to: path)
        let lexicon = try Lexicon(path: path)

        let comet = try #require(try lexicon.entry("comet", in: .english))
        #expect(comet.explains.map(\.explain) == ["(Danh từ) Sao chổi."])
        #expect(comet.translated == "Sao chổi")
        #expect(try #require(try lexicon.entry("triton", in: .french)).translated == "Thần đuôi cá")
        // Un sens vide qui porte un exemple reste : l'exemple apprend quelque chose.
        let should = try #require(try lexicon.entry("should", in: .english))
        #expect(should.explains.count == 1)
        #expect(should.translated.isEmpty)
    }

    @Test func aGlossThatOnlyPointsToAnotherHeadwordIsRecognised() throws {
        let path = FileManager.default.temporaryDirectory.appendingPathComponent("reindoo-pointer-\(UUID().uuidString).sqlite").path
        defer { try? FileManager.default.removeItem(atPath: path) }
        let source = [
            #"{"_collection":"dictionary","word":"1ère","sourceLanguage":"french","translated":"Thứ nhất"}"#,
            #"{"_collection":"dictionary","word":"1ères","sourceLanguage":"french","translated":"Số nhiều của 1ère"}"#,
            #"{"_collection":"dictionary","word":"kilo","sourceLanguage":"french","translated":"Viết tắt của Kilogramme."}"#,
            #"{"_collection":"dictionary","word":"kilogramme","sourceLanguage":"french","translated":"Ki-lô-gam"}"#,
            #"{"_collection":"dictionary","word":"reine","sourceLanguage":"french","translated":"Vợ của vua"}"#,
            #"{"_collection":"dictionary","word":"orphelin","sourceLanguage":"french","translated":"Số nhiều của absent"}"#,
        ].joined(separator: "\n")
        _ = try LexiconBuilder.build(ndjson: [source], to: path)
        let lexicon = try Lexicon(path: path)
        let points = { (word: String) in lexicon.pointsElsewhere(try #require(try lexicon.entry(word, in: .french))) }

        #expect(try points("1ères"))
        #expect(try points("kilo"))
        // « vua » n'est pas une vedette française : c'est un vrai sens.
        #expect(try !points("reine"))
        // Le mot visé n'existe pas : rien ne dit que c'est un renvoi.
        #expect(try !points("orphelin"))
        #expect(try !points("1ère"))
    }
}

@Suite struct Primitives {
    @Test func aPackedEntryUnpacksToTheSameEntry() throws {
        let full = Entry(
            word: "pomme de terre", language: .french, translated: "Khoai tây",
            explains: [
                Sense(explain: "(Danh từ) Khoai tây", synonyms: ["patate"], antonyms: [],
                      exampleSentences: [Example(sourceSentence: "Une pomme de terre.", targetTranslation: "Một củ khoai tây.")]),
                Sense(explain: "Củ"),
            ],
            ipa: ["/pɔm də tɛʁ/"], audio: "https://example.org/a.mp3",
            wiki: "https://vi.wiktionary.org/wiki/pomme_de_terre#Ti%E1%BA%BFng_Ph%C3%A1p", derived: ["pomme"],
            memo: Memo(origin: "Táo của **đất**.", tip: "pomme + terre")
        )
        var bare = Entry(word: "élève", language: .french, translated: "Học sinh")
        var elsewhere = bare
        elsewhere.wiki = "https://example.org/eleve"
        bare.wiki = nil

        for entry in [full, bare, elsewhere] {
            let data = try JSONEncoder().encode(Packed(entry))
            let back = try JSONDecoder().decode(Packed.self, from: data).entry(word: entry.word, language: entry.language)
            #expect(back == entry)
        }
        // L'adresse qui se déduit du mot ne prend aucune place.
        #expect(Packed(full).w == nil)
        // Une note vide ne vaut rien : elle ne se range pas.
        #expect(Entry(word: "x", language: .french, translated: "y", memo: Memo(tip: " ")).memo == nil)
        #expect(Packed(bare).m == nil)
        #expect(Packed.wiki(for: "élève", in: .english) == "https://vi.wiktionary.org/wiki/%C3%A9l%C3%A8ve#Ti%E1%BA%BFng_Anh")
    }

    @Test func editDistanceIsBounded() {
        #expect(Text.editDistance("aller", "aller", max: 3) == 0)
        #expect(Text.editDistance("alller", "aller", max: 3) == 1)
        #expect(Text.editDistance("chat", "chien", max: 3) == 3)
        #expect(Text.editDistance("a", "abcdefgh", max: 3) == 4)
        #expect(Text.editDistance("", "ab", max: 3) == 2)
    }

    @Test func foldingDropsCaseAndAccents() {
        #expect(Text.fold("Élève") == "eleve")
        #expect(Text.fold("ÇA") == "ca")
    }
}
