import Foundation

enum Text {
    /// La clé de recherche : sans casse ni accents. « Élève » et « eleve » se
    /// rejoignent, ce qui compte sur un clavier de téléphone.
    ///
    /// « đ » n'est pas un d accentué pour Unicode, mais une lettre à part :
    /// le repli de Foundation le laisse. Un Vietnamien sans clavier tape
    /// pourtant « dep » pour « đẹp ».
    static func fold(_ text: String) -> String {
        text.folding(options: [.diacriticInsensitive, .caseInsensitive], locale: nil)
            .replacingOccurrences(of: "đ", with: "d")
    }

    /// Vrai quand le texte n'a ni accent ni « đ » : tapé sans clavier.
    static func isBare(_ text: String) -> Bool {
        fold(text) == text.lowercased()
    }

    /// La clé d'une lecture pinyin : « nǐ hǎo », « ni3 hao3 », « Ni hao » et
    /// « nihao » donnent tous « nihao ». Le ü se tape v ou u : les deux
    /// rendent u. Rien pour un texte qui n'est pas du pinyin, des caractères
    /// par exemple : ils ont leur propre recherche.
    static func pinyinKey(_ text: String) -> String? {
        var key = ""
        for scalar in fold(text).unicodeScalars {
            switch scalar {
            case "a"..."z": key.unicodeScalars.append(scalar == "v" ? "u" : scalar)
            case " ", "'", "’", "-", "·", "1"..."5": continue
            default: return nil
            }
        }
        return key.isEmpty ? nil : key
    }

    /// La même clé, tons gardés : « shí » rend « shí », qui mène à 十 avant
    /// 是. Rien quand le texte n'a pas de ton : sa clé sans tons suffit.
    static func toneKey(_ text: String) -> String? {
        var key = ""
        for scalar in text.precomposedStringWithCanonicalMapping.lowercased().unicodeScalars {
            if " '’-·".unicodeScalars.contains(scalar) { continue }
            guard scalar.properties.isAlphabetic, !scalar.properties.isIdeographic else { return nil }
            key.unicodeScalars.append(scalar)
        }
        guard !key.isEmpty, key != pinyinKey(text) else { return nil }
        return key
    }

    /// Vrai quand le texte contient un caractère chinois : tapé en hanzi, pas
    /// en pinyin.
    static func hasHanzi(_ text: String) -> Bool {
        text.unicodeScalars.contains { $0.properties.isIdeographic }
    }

    /// Un modèle du wiki que l'extraction n'a pas déplié, comme `{{rfdef}}`.
    /// Ce n'est pas un sens : c'est la page qui en réclame un.
    static func isWikiResidue(_ text: String) -> Bool {
        text.contains("{{") || text.contains("}}")
    }

    /// Le résumé d'une entrée joint ses sens par « / ». On garde les lisibles.
    static func cleanGloss(_ gloss: String) -> String {
        gloss.components(separatedBy: " / ")
            .filter { !isWikiResidue($0) && !$0.trimmingCharacters(in: .whitespaces).isEmpty }
            .joined(separator: " / ")
    }

    /// La première parenthèse d'un sens, et ce qui suit : « (Danh từ)
    /// Échelle. » rend (« Danh từ », « Échelle. »).
    static func leadingGroup(_ explain: String) -> (String, String)? {
        guard explain.hasPrefix("("), let close = explain.firstIndex(of: ")") else { return nil }
        let inside = String(explain[explain.index(after: explain.startIndex)..<close])
        let rest = explain[explain.index(after: close)...].trimmingCharacters(in: .whitespaces)
        return rest.isEmpty ? nil : (inside, rest)
    }

    enum Gender: Sendable { case masculine, feminine, either }

    /// Le genre en tête d'une glose, et ce qui suit : « [giống đực] thuê
    /// bao » rend (masculin, « thuê bao »).
    static func leadingGender(_ gloss: String) -> (Gender, String)? {
        let marks: [(String, Gender)] = [
            ("[giống đực]", .masculine), ("[giống cái]", .feminine), ("[giống đực hoặc giống cái]", .either),
        ]
        guard let (mark, gender) = marks.first(where: { gloss.hasPrefix($0.0) }) else { return nil }
        return (gender, gloss.dropFirst(mark.count).trimmingCharacters(in: .whitespaces))
    }

    /// Les marques en tête d'une glose : « [familier] [Sud] bon » rend
    /// [« familier », « Sud »].
    static func leadingMarks(_ gloss: String) -> [String] {
        var rest = Substring(gloss).drop { $0 == " " }
        var marks: [String] = []
        while rest.first == "[", let close = rest.firstIndex(of: "]") {
            marks.append(String(rest[rest.index(after: rest.startIndex)..<close]))
            rest = rest[rest.index(after: close)...].drop { $0 == " " }
        }
        return marks
    }

    /// Un texte sans ce qui est entre parenthèses, même imbriqué ou resté
    /// ouvert : « China (a country in Asia; capital Beijing) » rend « China ».
    static func asideless(_ text: String) -> String {
        var depth = 0
        var kept = ""
        for character in text {
            if character == "(" { depth += 1 } else if character == ")" { depth = max(depth - 1, 0) } else if depth == 0 { kept.append(character) }
        }
        return kept.split(separator: " ", omittingEmptySubsequences: true).joined(separator: " ")
            .trimmingCharacters(in: CharacterSet(charactersIn: " ,;:."))
    }

    /// Une ligne de tête sans ses précisions entre parenthèses, même
    /// imbriquées : « Thang ((nghĩa đen) & (nghĩa bóng)) » rend « Thang ».
    /// Une partie qui n'était qu'une parenthèse reste telle quelle.
    static func withoutAsides(_ line: String) -> String {
        var out: [String] = []
        for part in line.components(separatedBy: " / ") {
            let kept = asideless(part)
            let item = kept.isEmpty ? part.trimmingCharacters(in: .whitespaces) : kept
            if !item.isEmpty, !out.contains(where: { $0.caseInsensitiveCompare(item) == .orderedSame }) { out.append(item) }
        }
        return out.joined(separator: " / ")
    }

    /// Ce qu'un sens dit une fois ôtées ses étiquettes : « (Danh từ) Sao
    /// chổi. » rend « Sao chổi ». « (Danh từ) . » ne dit rien.
    static func bareSense(_ explain: String) -> String {
        var text = Substring(explain).drop { $0 == " " }
        while text.first == "(", let close = text.firstIndex(of: ")") {
            text = text[text.index(after: close)...].drop { $0 == " " }
        }
        return text.trimmingCharacters(in: CharacterSet(charactersIn: " .;:,"))
    }

    /// La langue d'un sens du Wiktionnaire, quand ce n'est pas celle du
    /// dictionnaire : « (Verbe) [EN] to owe » est anglais et se lit
    /// « (Verbe) to owe ». La marque suit la catégorie, jamais ailleurs :
    /// un [familier] au même endroit reste une étiquette.
    static func foreignMark(_ explain: String) -> (language: Language, explain: String)? {
        var rest = Substring(explain)
        var head = ""
        while rest.first == "(", let close = rest.firstIndex(of: ")") {
            let after = rest.index(after: close)
            head += String(rest[..<after]) + " "
            rest = rest[after...].drop { $0 == " " }
        }
        let marks: [(String, Language)] = [("[EN]", .english), ("[FR]", .french)]
        guard let (mark, language) = marks.first(where: { rest.hasPrefix($0.0) }) else { return nil }
        let gloss = rest.dropFirst(mark.count).drop { $0 == " " }
        return (language, head + String(gloss))
    }

    /// Un résumé tiré du premier sens lisible, quand la source n'en donne pas.
    static func summary(from senses: [Sense]) -> String {
        guard let bare = senses.lazy.map({ bareSense($0.explain) }).first(where: { !$0.isEmpty }) else { return "" }
        return bare.prefix(1).uppercased() + bare.dropFirst()
    }

    /// Le mot vers lequel un résumé renvoie, s'il ne fait que ça :
    /// « Số nhiều của that » rend « that ». Un vrai sens peut aussi finir
    /// par « của » (« Vợ của vua ») : c'est le lexique qui tranche, en
    /// vérifiant que le mot visé est une de ses vedettes.
    static func pointer(in gloss: String) -> String? {
        guard let range = gloss.range(of: " của ", options: .backwards) else { return nil }
        let head = gloss[..<range.lowerBound]
        var tail = gloss[range.upperBound...].trimmingCharacters(in: .whitespaces)
        if tail.hasSuffix(".") { tail.removeLast() }
        guard !tail.isEmpty, !tail.contains(" "), head.count <= 60, !head.contains(" / ") else { return nil }
        return tail
    }

    /// Distance de Levenshtein bornée : au-delà de `max`, on rend `max + 1`.
    /// Portée telle quelle de `searchWord.usecase.ts`.
    static func editDistance(_ a: String, _ b: String, max: Int) -> Int {
        let a = Array(a), b = Array(b)
        if abs(a.count - b.count) > max { return max + 1 }
        if a.isEmpty { return b.count }

        var previous = Array(0...b.count)
        for i in 1...a.count {
            var current = [i]
            var best = i
            for j in stride(from: 1, through: b.count, by: 1) {
                let cost = a[i - 1] == b[j - 1] ? 0 : 1
                let value = min(current[j - 1] + 1, previous[j] + 1, previous[j - 1] + cost)
                current.append(value)
                if value < best { best = value }
            }
            if best > max { return max + 1 }
            previous = current
        }
        return previous[b.count]
    }
}
