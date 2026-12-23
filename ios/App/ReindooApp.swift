import Foundation
import ReindooCore
import SwiftUI

@main
struct ReindooApp: App {
    @State private var launch = Launch()

    var body: some Scene {
        WindowGroup {
            switch launch.result {
            case .success(let app):
                RootView(app: app)
                    .tint(Theme.accent)
            case .failure(let error):
                // Le lexique manque ou ne s'ouvre pas : on le dit, on ne plante pas.
                ContentUnavailableView(
                    Launch.copy.lexiconUnavailable,
                    systemImage: "exclamationmark.triangle",
                    description: Text(String(describing: error))
                )
            }
        }
    }
}

/// Construit Core une fois, au lancement. C'est le seul endroit de l'app qui
/// sait où sont les fichiers.
@MainActor
struct Launch {
    let result: Result<AppModel, Error>

    /// Le vietnamien, sauf choix fait dans Réglages › Reindoo › Langue. Les
    /// trois langues sont déclarées par les dossiers `.lproj` de Resources.
    static let copy = Copy(UILanguage(
        edition: edition,
        chosen: chosenLanguages,
        system: Bundle.main.preferredLocalizations.first
    ))

    /// Réglages range le choix dans le domaine de l'app ; sans choix, la clé
    /// n'y est pas (`UserDefaults.standard` rendrait la liste du système).
    /// `-AppleLanguages "(en)"`, des tests, passe devant.
    private static var chosenLanguages: [String]? {
        let key = "AppleLanguages"
        let defaults = UserDefaults.standard
        if let asked = defaults.volatileDomain(forName: UserDefaults.argumentDomain)[key] as? [String] { return asked }
        return Bundle.main.bundleIdentifier.flatMap { defaults.persistentDomain(forName: $0)?[key] as? [String] }
    }

    /// Reindoo ou Reindoo Hán Việt : la cible Xcode le dit dans l'Info.plist
    /// (`ReindooEdition`). L'app d'origine n'a pas la clé, et reste reindoo.
    static let edition = Edition(name: Bundle.main.object(forInfoDictionaryKey: Edition.infoKey) as? String)

    init() {
        result = Result { try Self.makeApp() }
    }

    private static func makeApp() throws -> AppModel {
        let app = try makeModel()
        #if DEBUG
        // `-tab review -query all -open aller -do reveal` : un état reproductible pour les
        // captures d'écran. Compilé hors des versions publiées.
        let session = Session(app: app)
        // `-language vietnamese` : le côté du dictionnaire, avant de chercher.
        if let language = argument("-language") { try? session.perform("setLanguage", input: json(["name": language])) }
        // `-meanings english` : la langue des sens, réglée dans le menu de la
        // page Dictionnaire. Elle reste d'un lancement à l'autre.
        if let meanings = argument("-meanings") { try? session.perform("showLanguages", input: json(["name": meanings])) }
        if let tab = argument("-tab") { try? session.perform("selectTab", input: json(["name": tab])) }
        if let query = argument("-query") { try? session.perform("setQuery", input: json(["text": query])) }
        if let word = argument("-open") { try? session.perform("open", input: json(["word": word])) }
        // `-scene snow-pines` : le décor du reel, pour le photographier.
        if let scene = argument("-scene") { try? session.perform("setScene", input: json(["name": scene])) }
        // `-position 5` : fait défiler le reel carte par carte, comme un doigt.
        // `-do openElsewhere -doInput '{"name":"english"}'` : une action qui
        // prend une entrée.
        // `-do advance,advance,openList` : plusieurs actions à la suite.
        for action in (argument("-do") ?? "").split(separator: ",") { try? session.perform(String(action), input: argument("-doInput")) }
        // `-answer knew|forgot` : la réponse sur la carte à l'écran, après `-do reveal`.
        if let answer = argument("-answer") { try? session.perform("answer", input: json(["name": answer])) }
        #endif
        return app
    }

    private static func argument(_ name: String) -> String? {
        let arguments = ProcessInfo.processInfo.arguments
        guard let index = arguments.firstIndex(of: name), index + 1 < arguments.count else { return nil }
        return arguments[index + 1]
    }

    private static func json(_ value: [String: String]) -> String {
        String(decoding: (try? JSONEncoder().encode(value)) ?? Data("{}".utf8), as: UTF8.self)
    }

    private static func makeModel() throws -> AppModel {
        #if DEBUG
        // `-fixture returning` : le petit lexique de Core et un passé inventé.
        if let name = argument("-fixture"), let fixture = Fixture(rawValue: name) {
            return try fixture.makeApp(ui: copy.ui, edition: edition)
        }
        #endif

        let support = try FileManager.default.url(
            for: .applicationSupportDirectory, in: .userDomainMask, appropriateFor: nil, create: true
        )
        let user = try UserStore(path: support.appendingPathComponent("user.sqlite").path)

        // Le lexique complet est livré dans l'app. Tant qu'il n'y est pas,
        // l'échantillon de Core tient lieu de dictionnaire.
        if let path = Bundle.main.path(forResource: "lexicon", ofType: "sqlite") {
            return AppModel(lexicon: try Lexicon(path: path), user: user, copy: copy, edition: edition)
        }
        let sample = support.appendingPathComponent("sample-lexicon.sqlite").path
        _ = try LexiconBuilder.build(ndjson: [edition.sampleNDJSON], verbs: edition.sampleVerbs, to: sample)
        return AppModel(lexicon: try Lexicon(path: sample), user: user, copy: copy, edition: edition)
    }
}
