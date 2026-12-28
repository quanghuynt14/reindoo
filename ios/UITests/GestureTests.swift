import XCTest

/// Les gestes qu'une capture d'écran ne prouve pas. Chaque test lance l'app
/// sur une fixture, fait le geste, et vérifie qu'elle est toujours debout.
@MainActor
final class GestureTests: XCTestCase {
    override func setUp() {
        continueAfterFailure = false
    }

    private func launch(_ arguments: String...) -> XCUIApplication {
        let app = XCUIApplication()
        app.launchArguments = arguments + ["-AppleLanguages", "(en)"]
        app.launch()
        return app
    }

    /// Le retour par glissement, du bord gauche vers la droite.
    private func swipeBack(_ app: XCUIApplication) {
        let start = app.coordinate(withNormalizedOffset: CGVector(dx: 0.0, dy: 0.5))
        let end = app.coordinate(withNormalizedOffset: CGVector(dx: 0.9, dy: 0.5))
        start.press(forDuration: 0.05, thenDragTo: end)
    }

    /// Une photo de l'écran, pour ce qu'on n'atteint qu'avec des gestes. Le
    /// simulateur écrit sur le disque de la machine : la CI ramasse le dossier.
    private func snap(_ name: String) {
        let folder = "/tmp/reindoo-shots"
        try? FileManager.default.createDirectory(atPath: folder, withIntermediateDirectories: true)
        try? XCUIScreen.main.screenshot().pngRepresentation.write(to: URL(fileURLWithPath: "\(folder)/gesture-\(name).png"))
    }

    /// Le seul élément qu'on peut toucher : le reel pose aussi les cartes voisines.
    private func onScreen(_ app: XCUIApplication, _ name: String) -> XCUIElement {
        let query = app.buttons.matching(NSPredicate(format: "identifier == %@ OR label == %@", name, name))
        _ = query.firstMatch.waitForExistence(timeout: 15)
        return query.allElementsBoundByIndex.first { $0.isHittable } ?? query.firstMatch
    }

    private func assertAlive(_ app: XCUIApplication, _ message: String) {
        // Laisse le temps à un plantage de se produire.
        _ = app.wait(for: .notRunning, timeout: 2)
        XCTAssertEqual(app.state, .runningForeground, message)
    }

    func testSwipingBackFromAnEntryOpenedAtLaunch() {
        let app = launch("-fixture", "returning", "-open", "aller")
        XCTAssertTrue(app.staticTexts["aller"].waitForExistence(timeout: 15))

        swipeBack(app)
        assertAlive(app, "l'app a planté au retour par glissement")
        XCTAssertTrue(app.textFields["search.field"].waitForExistence(timeout: 5))
    }

    /// Le détail d'un mot le lit et pose le cœur.
    func testTheEntryListensAndLikes() {
        let app = launch("-fixture", "returning", "-open", "aller", "-noticeFor", "12")
        XCTAssertTrue(app.staticTexts["aller"].waitForExistence(timeout: 15))

        app.buttons["entry.listen"].tap()
        assertAlive(app, "l'app a planté en lisant le mot")

        let like = app.buttons["entry.like"]
        XCTAssertTrue(like.waitForExistence(timeout: 5))
        XCTAssertFalse(like.isSelected)
        like.tap()
        // Le simulateur répond parfois après les 2,6 s de la phrase : on
        // l'a rallongée au lancement.
        XCTAssertTrue(app.staticTexts["like.notice"].waitForExistence(timeout: 8), "une phrase dit ce que le cœur fait")
        XCTAssertTrue(like.isSelected, "le cœur se pose")
        snap("entry-liked")
        like.tap()
        XCTAssertFalse(like.isSelected, "le cœur se retire")
    }

    func testSwipingBackAfterTypingAndTappingAResult() {
        let app = launch("-fixture", "returning")
        let field = app.textFields["search.field"]
        XCTAssertTrue(field.waitForExistence(timeout: 15))
        field.tap()
        field.typeText("allu")

        // La ligne se nomme avec ses sens : on la trouve par le mot qu'elle porte.
        let row = app.buttons.containing(.staticText, identifier: "allumer").firstMatch
        XCTAssertTrue(row.waitForExistence(timeout: 5))
        row.tap()
        XCTAssertTrue(app.staticTexts["bật, thắp"].waitForExistence(timeout: 5))

        swipeBack(app)
        assertAlive(app, "l'app a planté au retour, clavier ouvert")
        XCTAssertTrue(field.waitForExistence(timeout: 5))
        // Revenu, on tape le mot suivant tout de suite : ni croix, ni champ à toucher.
        XCTAssertTrue(app.keyboards.firstMatch.waitForExistence(timeout: 5), "le clavier est levé")
        XCTAssertLessThanOrEqual(field.frame.maxY, app.keyboards.firstMatch.frame.minY, "le champ est au-dessus du clavier")
        XCTAssertNotEqual(field.value as? String, "allu", "l'ancien mot est parti")
        field.typeText("ven")
        XCTAssertTrue(app.buttons.containing(.staticText, identifier: "venir").firstMatch.waitForExistence(timeout: 5))
    }

    /// Le doigt posé sur le titre, hors des sens, tourne la page ; sur la
    /// première, il ramène à la recherche, clavier levé.
    func testSwipingFromAnywhereTurnsThePagesThenGoesBack() throws {
        let app = launch("-fixture", "returning", "-open", "aller")
        let word = app.staticTexts["aller"].firstMatch
        XCTAssertTrue(word.waitForExistence(timeout: 15))
        let tabs = app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH 'entry.tab.'"))
        try XCTSkipIf(tabs.count < 2, "un seul onglet")
        func drag(_ dx: CGFloat) {
            let from = app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0)).withOffset(CGVector(dx: 0, dy: word.frame.midY))
            from.press(forDuration: 0.05, thenDragTo: from.withOffset(CGVector(dx: dx, dy: 0)))
        }
        drag(-170)
        XCTAssertTrue(tabs.element(boundBy: 1).isSelected, "la deuxième page")
        drag(170)
        XCTAssertTrue(tabs.element(boundBy: 0).isSelected, "la première page")
        drag(190)
        XCTAssertTrue(app.textFields["search.field"].waitForExistence(timeout: 5))
        XCTAssertTrue(app.keyboards.firstMatch.waitForExistence(timeout: 5), "le clavier est levé")
    }

    /// Champ vide : le chevron baisse le clavier. Un mot tapé : glisser le
    /// champ vers le bas le baisse aussi, et garde le mot.
    func testTheFieldItselfLowersTheKeyboard() {
        let app = launch("-fixture", "sample")
        let field = app.textFields["search.field"]
        XCTAssertTrue(field.waitForExistence(timeout: 15))
        field.tap()
        let hide = app.buttons["search.hideKeyboard"]
        XCTAssertTrue(hide.waitForExistence(timeout: 5))
        hide.tap()
        XCTAssertTrue(app.keyboards.firstMatch.waitForNonExistence(timeout: 5), "le clavier est descendu")
        XCTAssertFalse(hide.exists, "clavier baissé, plus de chevron")

        field.tap()
        field.typeText("allu")
        XCTAssertFalse(hide.exists, "un mot tapé, c'est la croix")
        let start = field.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5))
        start.press(forDuration: 0.05, thenDragTo: start.withOffset(CGVector(dx: 0, dy: 90)))
        XCTAssertTrue(app.keyboards.firstMatch.waitForNonExistence(timeout: 5), "le clavier est descendu")
        XCTAssertEqual(field.value as? String, "allu", "le mot reste")
    }

    /// Le champ est en bas ; toucher ailleurs baisse le clavier et le laisse.
    func testTappingOutsideTheFieldLowersTheKeyboard() {
        let app = launch("-fixture", "sample")
        let field = app.textFields["search.field"]
        XCTAssertTrue(field.waitForExistence(timeout: 15))
        XCTAssertGreaterThan(field.frame.midY, app.frame.midY, "le champ est dans la moitié basse")
        field.tap()
        XCTAssertTrue(app.keyboards.firstMatch.waitForExistence(timeout: 5))
        snap("search-keyboard")
        app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.3)).tap()
        XCTAssertTrue(app.keyboards.firstMatch.waitForNonExistence(timeout: 5), "le clavier est descendu")
        XCTAssertTrue(field.exists)
    }

    /// Toutes les histoires : on tire longtemps vers le bas, on choisit, on
    /// remonte la barre. Un coup de doigt, lui, ne fait que défiler.
    func testPullingDownOpensTheListOfStories() {
        let app = launch("-fixture", "sample", "-tab", "dialogue")
        let first = app.staticTexts["C'est ma lampe, ça"]
        XCTAssertTrue(first.waitForExistence(timeout: 15))
        let second = app.staticTexts.containing(NSPredicate(format: "label CONTAINS 'Dix minutes'")).firstMatch
        let row = app.buttons["dialogue.story.0"]
        let bar = app.buttons["dialogue.stories.close"]
        let from = app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.3))
        func pull(to end: Double) {
            from.press(forDuration: 0.05, thenDragTo: app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: end)), withVelocity: 250, thenHoldForDuration: 0.1)
        }

        // Les deux boutons sont en bas, celui de l'histoire suivante n'est plus.
        XCTAssertGreaterThan(app.buttons["dialogue.list"].frame.midY, app.frame.height * 0.7)
        XCTAssertGreaterThan(app.buttons["dialogue.gloss"].frame.midY, app.frame.height * 0.7)
        XCTAssertLessThan(app.buttons["dialogue.gloss"].frame.maxY, app.tabBars.firstMatch.frame.minY)
        XCTAssertFalse(app.buttons["dialogue.skip"].exists)

        app.swipeUp()
        XCTAssertTrue(second.waitForExistence(timeout: 3))
        app.swipeDown(velocity: .fast)
        XCTAssertFalse(row.waitForExistence(timeout: 1), "un coup de doigt n'ouvre pas la liste")
        XCTAssertTrue(second.exists, "et ne reprend pas ce qui est dit")
        pull(to: 0.48)
        XCTAssertFalse(row.waitForExistence(timeout: 1), "lâchée trop tôt, la liste ne descend pas")
        XCTAssertTrue(second.exists, "et l'histoire ne bouge pas")

        pull(to: 0.75)
        XCTAssertTrue(row.waitForExistence(timeout: 3), "tirer longtemps ouvre la liste")
        XCTAssertTrue(bar.isHittable)
        snap("dialogue-stories")
        let grab = bar.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5))
        grab.press(forDuration: 0.05, thenDragTo: app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.3)))
        XCTAssertTrue(row.waitForNonExistence(timeout: 3), "pousser la barre referme la liste")
        XCTAssertTrue(second.exists, "la place est gardée")

        pull(to: 0.75)
        let other = app.buttons["dialogue.story.1"]
        XCTAssertTrue(other.waitForExistence(timeout: 3))
        other.tap()
        XCTAssertTrue(app.staticTexts["Cinq minutes"].waitForExistence(timeout: 3), "l'histoire choisie")
        XCTAssertTrue(row.waitForNonExistence(timeout: 3))
        app.swipeRight()
        XCTAssertTrue(first.waitForExistence(timeout: 3), "à droite, celle qu'on vient de quitter")
        XCTAssertTrue(second.exists)
    }

    /// Ce qui est dit se relit comme une messagerie, sans rien perdre.
    func testTheLinesAlreadySaidScroll() {
        let app = launch("-fixture", "sample", "-tab", "dialogue")
        let first = app.staticTexts["C'est ma lampe, ça"]
        XCTAssertTrue(first.waitForExistence(timeout: 15))
        for _ in 0..<12 { app.swipeUp() }
        let recap = app.buttons["dialogue.recap.0"]
        XCTAssertTrue(recap.waitForExistence(timeout: 3))
        XCTAssertTrue(recap.isHittable, "la fin est à l'écran")
        app.swipeDown()
        XCTAssertFalse(recap.isHittable, "on remonte")
        XCTAssertFalse(app.buttons["dialogue.story.0"].exists, "au milieu, tirer ne fait que défiler")
        snap("dialogue-history")
        // Du titre, la liste s'ouvre sans remonter.
        first.press(forDuration: 0.05, thenDragTo: app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.6)), withVelocity: 250, thenHoldForDuration: 0.1)
        XCTAssertTrue(app.buttons["dialogue.story.0"].waitForExistence(timeout: 3))
    }

    /// Parti d'une tournure, le doigt tourne l'histoire sans ouvrir la tournure.
    func testSwipingFromAPhraseDoesNotOpenIt() {
        let app = launch("-fixture", "sample", "-tab", "dialogue")
        XCTAssertTrue(app.staticTexts["C'est ma lampe, ça"].waitForExistence(timeout: 15))
        for _ in 0..<12 { app.swipeUp() }
        let recap = app.buttons["dialogue.recap.0"]
        XCTAssertTrue(recap.waitForExistence(timeout: 3))
        recap.swipeLeft()
        XCTAssertTrue(app.staticTexts["Cinq minutes"].waitForExistence(timeout: 3))
        XCTAssertFalse(app.descendants(matching: .any)["dialogue.phrase"].waitForExistence(timeout: 2))
    }

    /// L'onglet des conversations : vers le haut on avance, à gauche on passe.
    func testTheStoriesMoveUnderTheFinger() {
        let app = launch("-fixture", "sample", "-tab", "dialogue")
        let first = app.staticTexts["C'est ma lampe, ça"]
        XCTAssertTrue(first.waitForExistence(timeout: 15), "l'onglet s'ouvre sur une histoire")
        snap("dialogue-1")
        app.swipeUp()
        XCTAssertTrue(app.staticTexts.containing(NSPredicate(format: "label CONTAINS 'Dix minutes'")).firstMatch.waitForExistence(timeout: 3), "la réplique suivante arrive")
        app.swipeUp()
        snap("dialogue-3")
        // Les tournures, sans aller au bout, et la place est gardée.
        app.buttons["dialogue.list"].tap()
        let row = app.buttons["dialogue.list.0"]
        XCTAssertTrue(row.waitForExistence(timeout: 3), "le livre ouvre les tournures")
        snap("dialogue-list")
        row.tap()
        let back = app.buttons["dialogue.list.back"]
        XCTAssertTrue(back.waitForExistence(timeout: 3))
        snap("dialogue-list-phrase")
        back.tap()
        XCTAssertTrue(row.waitForExistence(timeout: 3), "la tournure rend la liste")
        app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.2)).tap()
        XCTAssertTrue(row.waitForNonExistence(timeout: 3))
        app.swipeLeft()
        XCTAssertTrue(app.staticTexts["Cinq minutes"].waitForExistence(timeout: 3), "à gauche, l'histoire suivante")
        XCTAssertFalse(first.exists)
        snap("dialogue-skip")
        app.swipeRight()
        XCTAssertTrue(first.waitForExistence(timeout: 3), "à droite, celle d'avant")
        XCTAssertTrue(app.staticTexts.containing(NSPredicate(format: "label CONTAINS 'prends la lampe'")).firstMatch.exists, "là où on l'avait laissée")
        app.swipeLeft()
        XCTAssertTrue(app.staticTexts["Cinq minutes"].waitForExistence(timeout: 3))
        for _ in 0..<10 { app.swipeUp() }
        let recap = app.buttons["dialogue.recap.0"]
        XCTAssertTrue(recap.waitForExistence(timeout: 3), "après la dernière réplique, les tournures")
        app.swipeUp()
        XCTAssertTrue(recap.exists, "vers le haut, on ne change plus d'histoire")
        snap("dialogue-recap")
        recap.tap()
        XCTAssertTrue(app.staticTexts["Le plombier nous a encore posé un lapin ce matin."].waitForExistence(timeout: 3), "une tournure s'ouvre")
        snap("dialogue-phrase")
    }

    func testTheBackButtonAlsoReturns() {
        let app = launch("-fixture", "returning", "-open", "aller")
        XCTAssertTrue(app.staticTexts["aller"].waitForExistence(timeout: 15))

        app.navigationBars.buttons.firstMatch.tap()
        assertAlive(app, "l'app a planté au retour par le bouton")
        XCTAssertTrue(app.textFields["search.field"].waitForExistence(timeout: 5))
    }

    func testSwipingBackTwiceThroughAStack() {
        let app = launch("-fixture", "returning", "-open", "allions")
        // allier vient avec son sens : la ligne se trouve par le mot qu'elle porte.
        let allier = app.buttons.containing(.staticText, identifier: "allier").firstMatch
        XCTAssertTrue(allier.waitForExistence(timeout: 15))
        allier.tap()
        XCTAssertTrue(app.staticTexts["kết hợp"].waitForExistence(timeout: 5))

        swipeBack(app)
        assertAlive(app, "l'app a planté au premier retour")
        XCTAssertTrue(app.staticTexts["aller"].waitForExistence(timeout: 5))
        swipeBack(app)
        assertAlive(app, "l'app a planté au second retour")
    }

    func testSwipingBackFromHistory() {
        let app = launch("-fixture", "returning", "-tab", "history")
        let row = app.buttons.containing(.staticText, identifier: "venir").firstMatch
        XCTAssertTrue(row.waitForExistence(timeout: 15))
        row.tap()
        XCTAssertTrue(app.staticTexts["đến"].waitForExistence(timeout: 5))

        swipeBack(app)
        assertAlive(app, "l'app a planté au retour depuis l'historique")
    }

    func testTheReelShowsMeaningsAndNeverEnds() {
        let app = launch("-fixture", "returning", "-tab", "review")
        XCTAssertTrue(app.staticTexts["aller"].waitForExistence(timeout: 15))
        XCTAssertTrue(app.staticTexts["Tôi đi học."].waitForExistence(timeout: 8), "le sens vient seul")
        // Les boutons tiennent au bas de la page : leur hauteur dit si la
        // page est bien calée.
        let likes = app.buttons.matching(identifier: "Review more often")
        let settled = likes.firstMatch.frame.midY

        app.swipeUp()
        assertAlive(app, "l'app a planté en changeant de carte")
        XCTAssertTrue(app.staticTexts["học sinh"].waitForExistence(timeout: 8), "la carte suivante se montre à son tour")
        XCTAssertEqual(app.buttons["herd"].value as? String, "right", "une carte, un saut des rennes")
        let heights = likes.allElementsBoundByIndex.map(\.frame.midY)
        XCTAssertTrue(heights.contains { abs($0 - settled) < 2 }, "la page suivante se cale comme la première : \(heights) contre \(settled)")

        // Deux touchers posent un cœur.
        app.staticTexts["élève"].firstMatch.doubleTap()
        assertAlive(app, "l'app a planté en posant un cœur")

        snap("reel-heart")

        // Quatre mots dans l'historique, et pourtant on défile bien au-delà.
        // La sixième carte est une question.
        for _ in 0..<4 { app.swipeUp() }
        let answer = app.buttons["đến"]
        XCTAssertTrue(answer.waitForExistence(timeout: 8), "la question propose le bon sens")
        sleep(1)
        snap("reel-quiz")
        answer.tap()
        sleep(1)
        snap("reel-quiz-answered")
        assertAlive(app, "l'app a planté en répondant")

        for _ in 0..<2 { app.swipeUp() }
        assertAlive(app, "l'app a planté au bout du premier tour")
        // Huitième carte : un mot du second tour, calé comme le premier.
        XCTAssertTrue(app.staticTexts["Về nhà thôi."].waitForExistence(timeout: 8), "go, au second tour, montre son sens")
        let later = likes.allElementsBoundByIndex.map(\.frame.midY)
        XCTAssertTrue(later.contains { abs($0 - settled) < 2 }, "loin dans le reel, la page se cale encore : \(later) contre \(settled)")
        snap("reel-eighth")
    }

    /// Un geste vif ne saute pas de carte : il pose la suivante, pas celle d'après.
    func testAFastFlickMovesOneCard() {
        let app = launch("-fixture", "returning", "-tab", "review")
        XCTAssertTrue(app.staticTexts["aller"].waitForExistence(timeout: 15))
        app.swipeUp(velocity: .fast)
        sleep(2)
        assertAlive(app, "l'app a planté sur un geste vif")
        // Le mot s'affiche tout de suite ; son sens, lui, attend.
        XCTAssertTrue(app.staticTexts["élève"].firstMatch.isHittable, "un geste vif pose la carte suivante, pas celle d'après")
        XCTAssertEqual(app.buttons["herd"].value as? String, "right", "une carte, un saut des rennes")
    }

    /// Tenir le doigt arrête le trait : le sens attend qu'on lâche.
    func testHoldingPausesTheReveal() {
        // 2,2 s passent parfois avant même que le doigt se pose.
        let app = launch("-fixture", "returning", "-tab", "review", "-revealAfter", "8")
        let word = app.staticTexts["aller"]
        XCTAssertTrue(word.waitForExistence(timeout: 15))
        word.press(forDuration: 10)
        XCTAssertFalse(app.staticTexts["Tôi đi học."].exists, "tenu plus longtemps que l'attente, le sens n'est pas venu")
        XCTAssertTrue(app.staticTexts["Tôi đi học."].waitForExistence(timeout: 15), "lâché, le trait reprend et le sens vient")
    }

    /// Le sens d'abord : le mot attend la fin du trait, puis paraît à sa place.
    func testTheMeaningCanComeFirst() {
        // Une attente longue : le simulateur répond trop lentement pour 2,2 s.
        let app = launch("-fixture", "returning", "-tab", "review", "-revealAfter", "12")
        XCTAssertTrue(app.staticTexts["aller"].waitForExistence(timeout: 15))
        let flip = app.buttons["Show the meaning first"]
        XCTAssertTrue(flip.exists, "le bouton est dans la barre, hors du menu")
        flip.tap()
        assertAlive(app, "l'app a planté en changeant de sens")

        XCTAssertTrue(app.staticTexts["Tôi đi học."].waitForExistence(timeout: 2), "le sens se montre tout de suite")
        snap("reel-meaning-first")
        // Le mot caché garde sa place (opacité nulle), et XCUITest le liste
        // quand même, comme la carte suivante. La phrase source, elle, n'est
        // dessinée qu'avec le mot : c'est elle qui dit s'il est montré.
        XCTAssertFalse(app.staticTexts["Je vais à l'école."].exists, "le mot et sa phrase attendent")
        XCTAssertTrue(app.buttons["Show the word first"].exists, "le bouton dit ce qu'il fera ensuite")

        XCTAssertTrue(app.staticTexts["Je vais à l'école."].waitForExistence(timeout: 20), "au bout du trait, le mot paraît")
        snap("reel-meaning-first-revealed")
    }

    /// Le cerveau, à côté du cœur, ouvre la note ; un mot sans histoire n'en a pas.
    func testTheBrainOpensTheNote() {
        let app = launch("-fixture", "returning", "-open", "élève")
        let brain = app.buttons["Remember it"]
        XCTAssertTrue(brain.waitForExistence(timeout: 15), "élève a une note")
        brain.tap()
        XCTAssertTrue(app.staticTexts["Origin"].waitForExistence(timeout: 5), "la note s'ouvre")
        XCTAssertTrue(app.staticTexts["Memory tip"].exists)
        XCTAssertFalse(app.staticTexts["Related words"].exists, "une partie vide ne s'affiche pas")
        snap("entry-memo")
        app.buttons["Close"].tap()
        assertAlive(app, "l'app a planté en fermant la note")

        let plain = launch("-fixture", "returning", "-open", "aller")
        XCTAssertTrue(plain.buttons["Review more often"].waitForExistence(timeout: 15))
        XCTAssertFalse(plain.buttons["Remember it"].exists, "aller n'a rien à raconter : pas de cerveau")
    }

    func testTheReelOptionsChangeTheOrder() {
        let app = launch("-fixture", "returning", "-tab", "review")
        XCTAssertTrue(app.staticTexts["aller"].waitForExistence(timeout: 15))

        app.buttons["Options"].tap()
        let oldest = app.buttons["Oldest first"]
        XCTAssertTrue(oldest.waitForExistence(timeout: 5))
        oldest.tap()
        assertAlive(app, "l'app a planté en changeant l'ordre")
        XCTAssertTrue(app.staticTexts["học sinh"].waitForExistence(timeout: 8), "le plus ancien d'abord : élève")
    }

    /// Le livre ouvre l'entrée en feuille ; un glissement vers le bas rend la carte.
    func testTheReelEntrySwipesDownBackToTheCard() {
        let app = launch("-fixture", "returning", "-tab", "review", "-revealAfter", "60")
        // Les cartes voisines sont posées aussi : on touche celle de l'écran.
        let book = onScreen(app, "Open the entry")
        XCTAssertTrue(book.waitForExistence(timeout: 15))
        book.tap()
        let like = app.buttons["entry.like"]
        XCTAssertTrue(like.waitForExistence(timeout: 5), "l'entrée est ouverte")
        snap("reel-entry")

        let top = app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.12))
        let bottom = app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.95))
        top.press(forDuration: 0.05, thenDragTo: bottom)
        assertAlive(app, "l'app a planté en refermant l'entrée")
        XCTAssertTrue(like.waitForNonExistence(timeout: 5), "la feuille est partie")
        XCTAssertTrue(book.waitForExistence(timeout: 5), "le reel est là")
    }

    /// La corbeille demande avant de retirer, puis passe au mot suivant.
    func testAJunkWordLeavesTheReel() {
        let app = launch("-fixture", "returning", "-tab", "review", "-revealAfter", "60")
        let remove = onScreen(app, "reel.remove")
        XCTAssertTrue(remove.waitForExistence(timeout: 15))
        remove.tap()
        let confirm = onScreen(app, "reel.remove.confirm")
        XCTAssertTrue(confirm.waitForExistence(timeout: 5), "la confirmation est là")
        snap("reel-remove")
        confirm.tap()
        assertAlive(app, "l'app a planté en retirant un mot")
        XCTAssertTrue(app.staticTexts["élève"].waitForExistence(timeout: 8), "la carte suivante prend la place")
    }

    func testTheReindeerHopAcrossAndBack() {
        let app = launch("-fixture", "returning")
        let herd = app.buttons["herd"]
        XCTAssertTrue(herd.waitForExistence(timeout: 15))
        XCTAssertEqual(herd.value as? String, "left")

        herd.tap()
        assertAlive(app, "l'app a planté quand les rennes ont sauté")
        XCTAssertEqual(herd.value as? String, "right")

        herd.tap()
        XCTAssertEqual(herd.value as? String, "left", "un second toucher les ramène")
    }
}
