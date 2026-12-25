import Foundation

/// La forme d'une entrée dans le fichier du lexique.
///
/// Une entrée médiane pesait 344 octets, dont une bonne moitié de redite :
/// le mot et la langue, déjà en colonnes ; l'adresse du Wiktionnaire, qui se
/// déduit du mot ; des listes vides ; des noms de clés longs. On ne garde que
/// ce qui ne se retrouve pas ailleurs.
struct Packed: Codable {
    var t: String          // translated
    var s: [PackedSense]?  // explains
    var i: [String]?       // ipa
    var a: String?         // audio
    var w: String?         // wiki, seulement quand il ne se déduit pas
    var n: Bool?           // vrai : pas de page Wiktionnaire
    var d: [String]?       // derived
    var m: Memo?           // la note pour retenir, rare
    var h: [String]?       // lecture Hán Việt, chinois seulement
    var c: String?         // graphie traditionnelle, chinois seulement

    init(_ entry: Entry) {
        t = entry.translated
        s = entry.explains.isEmpty ? nil : entry.explains.map(PackedSense.init)
        i = entry.ipa.isEmpty ? nil : entry.ipa
        a = entry.audio
        d = entry.derived.isEmpty ? nil : entry.derived
        m = entry.memo
        h = entry.hanViet.isEmpty ? nil : entry.hanViet
        c = entry.traditional
        if let wiki = entry.wiki {
            w = wiki == Self.wiki(for: entry.word, in: entry.language) ? nil : wiki
        } else {
            n = true
        }
    }

    func entry(word: String, language: Language) -> Entry {
        Entry(
            word: word, language: language, translated: t,
            explains: (s ?? []).map(\.sense), ipa: i ?? [], audio: a,
            wiki: n == true ? nil : (w ?? Self.wiki(for: word, in: language)),
            derived: d ?? [], memo: m, hanViet: h ?? [], traditional: c
        )
    }

    /// L'adresse de la page, telle que `dictionnaire` l'écrit.
    static func wiki(for word: String, in language: Language) -> String {
        let title = word.replacingOccurrences(of: " ", with: "_")
            .addingPercentEncoding(withAllowedCharacters: unreserved) ?? word
        // Le français et l'anglais viennent du Wiktionnaire vietnamien ; le
        // vietnamien, du français d'abord. Une entrée que seul le Wiktionnaire
        // anglais connaît garde son adresse en entier, dans `w`.
        let (host, section) = switch language {
        case .french: ("vi", "Ti%E1%BA%BFng_Ph%C3%A1p")
        case .english: ("vi", "Ti%E1%BA%BFng_Anh")
        case .vietnamese: ("fr", "Vietnamien")
        // Le chinois : la section « Chinese » du Wiktionnaire anglais, d'où
        // viennent 95 % des mots. Les 7 000 du vietnamien (« Tiếng Quan
        // Thoại », « Tiếng Trung Quốc ») gardent leur adresse en entier.
        case .chinese: ("en", "Chinese")
        }
        return "https://\(host).wiktionary.org/wiki/\(title)#\(section)"
    }

    private static let unreserved = CharacterSet(
        charactersIn: "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789-._~"
    )
}

struct PackedSense: Codable {
    var e: String        // explain
    var y: [String]?     // synonyms
    var n: [String]?     // antonyms
    var x: [[String]]?   // exemples : [phrase, traduction], puis le pinyin (vide s'il manque), puis l'anglais
    var o: String?       // note
    var r: Bool?         // vrai : entrée reindoo
    var g: String?       // le même sens en anglais (entrées reindoo)

    init(_ sense: Sense) {
        e = sense.explain
        y = sense.synonyms.isEmpty ? nil : sense.synonyms
        n = sense.antonyms.isEmpty ? nil : sense.antonyms
        x = sense.exampleSentences.isEmpty ? nil : sense.exampleSentences.map(Self.pack)
        o = sense.note?.isEmpty == false ? sense.note : nil
        r = sense.isOwn ? true : nil
        g = sense.en?.isEmpty == false ? sense.en : nil
    }

    private static func pack(_ example: Example) -> [String] {
        let pair = [example.sourceSentence, example.targetTranslation]
        if let also = example.also { return pair + [example.pinyin ?? "", also] }
        return pair + (example.pinyin.map { [$0] } ?? [])
    }

    var sense: Sense {
        Sense(
            explain: e, synonyms: y ?? [], antonyms: n ?? [],
            exampleSentences: (x ?? []).compactMap { pair in
                pair.count >= 2 ? Example(
                    sourceSentence: pair[0], targetTranslation: pair[1],
                    pinyin: pair.count > 2 ? pair[2] : nil, also: pair.count > 3 ? pair[3] : nil
                ) : nil
            },
            note: o, source: r == true ? Sense.own : nil, en: g
        )
    }
}
