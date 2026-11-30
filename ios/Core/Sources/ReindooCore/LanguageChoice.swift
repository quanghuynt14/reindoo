import Foundation

/// Trois langues rangées, chacune cochée ou non. Le haut passe devant :
/// dans les complétions, pour chercher ; dans l'entrée, pour lire les sens.
/// Une langue au moins reste cochée — sans elle, la page n'aurait rien à dire.
struct LanguageChoice: Equatable {
    var order: [Language]
    var checked: Set<Language>

    /// Les cochées, dans l'ordre.
    var chosen: [Language] { order.filter(checked.contains) }

    /// « english,french,-vietnamese » : l'ordre, et un moins devant celles
    /// qu'on a décochées. Ce qui manque suit, coché, dans l'ordre par défaut.
    init(_ raw: String?, defaults: [Language]) {
        var order: [Language] = []
        var checked = Set<Language>()
        for item in (raw ?? "").split(separator: ",") {
            let off = item.hasPrefix("-")
            guard let language = Language(rawValue: String(off ? item.dropFirst() : item)),
                  !order.contains(language) else { continue }
            order.append(language)
            if !off { checked.insert(language) }
        }
        for language in defaults where !order.contains(language) {
            order.append(language)
            checked.insert(language)
        }
        if checked.isEmpty { checked = Set(order) }
        self.order = order
        self.checked = checked
    }

    var raw: String {
        order.map { (checked.contains($0) ? "" : "-") + $0.rawValue }.joined(separator: ",")
    }

    /// Cocher ou décocher. La dernière cochée ne se décoche pas.
    mutating func toggle(_ language: Language) {
        if checked.contains(language) {
            if checked.count > 1 { checked.remove(language) }
        } else {
            checked.insert(language)
        }
    }

    /// Le geste de `onMove` : `destination` est la place, dans la liste
    /// d'avant, devant laquelle la ligne se pose.
    mutating func move(from source: Int, to destination: Int) {
        guard order.indices.contains(source), (0...order.count).contains(destination) else { return }
        let language = order.remove(at: source)
        order.insert(language, at: destination > source ? destination - 1 : destination)
    }

    /// Une seule cochée ; nil : toutes. Elle passe devant si `first`.
    mutating func only(_ language: Language?, first: Bool) {
        guard let language else {
            checked = Set(order)
            return
        }
        checked = [language]
        if first { order = [language] + order.filter { $0 != language } }
    }
}

@MainActor
extension LanguageChoice {
    static let searchKey = "search.languages"
    static let meaningsKey = "meanings.languages"

    static func search(_ user: UserStore) -> LanguageChoice {
        LanguageChoice((try? user.setting(searchKey)) ?? nil, defaults: Language.allCases)
    }

    /// Les sens. Sans réglage neuf, on reprend l'ancien : l'ordre de
    /// `meanings.order`, et la langue lue seule de `meanings.view`.
    static func meanings(_ user: UserStore) -> LanguageChoice {
        if let raw = (try? user.setting(meaningsKey)) ?? nil {
            return LanguageChoice(raw, defaults: menuDefaults)
        }
        let old = ((try? user.setting("meanings.order")) ?? nil) ?? ""
        var choice = LanguageChoice(old, defaults: menuDefaults)
        if let view = ((try? user.setting("meanings.view")) ?? nil).flatMap({ Language(rawValue: $0) }) {
            choice.only(view, first: false)
        }
        return choice
    }

    /// Le vietnamien d'abord : c'est la langue de Huy.
    static let menuDefaults: [Language] = [.vietnamese, .french, .english]

    func save(_ key: String, _ user: UserStore) {
        try? user.setSetting(key, raw)
    }
}
