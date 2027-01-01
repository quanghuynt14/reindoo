import Foundation

/// La phrase où l'utilisateur a rencontré un mot, telle qu'il l'a copiée.
/// Une par mot : la dernière rencontre remplace l'ancienne.
public struct SeenSentence: Equatable, Sendable {
    public var text: String
    /// Le mot tel que la phrase l'écrit : « women » pour « woman ». Absent
    /// quand on ne l'y retrouve pas.
    public var form: String?
    public var at: Date
}

/// Une phrase qui accompagne un mot qu'on ouvre, pas encore rangée.
struct SentenceDraft: Equatable, Sendable {
    var text: String
    var form: String
}

/// La phrase prête à lire : coupée autour du mot, qui s'y lit en gras.
public struct SentenceState: Codable, Equatable, Sendable {
    public var before: String
    /// Vide quand le mot n'est pas dans la phrase : elle est alors tout
    /// entière dans `before`.
    public var word: String
    public var after: String
    /// « 1 janvier », et l'année si ce n'est pas celle-ci.
    public var date: String

    public var text: String { before + word + after }

    init(_ seen: SeenSentence, now: Date, copy: Copy) {
        date = copy.day(seen.at, now: now)
        if let form = seen.form, let range = SentenceText.range(of: form, in: seen.text) {
            before = String(seen.text[..<range.lowerBound])
            word = String(seen.text[range])
            after = String(seen.text[range.upperBound...])
        } else {
            (before, word, after) = (seen.text, "", "")
        }
    }
}

/// Un texte collé, découpé : ses mots se touchent, le reste non.
public struct Passage: Codable, Equatable, Sendable {
    public struct Piece: Codable, Equatable, Sendable, Identifiable {
        public var id: Int
        public var text: String
        public var isWord: Bool
    }

    public var pieces: [Piece]
}

enum SentenceText {
    /// Au-delà, un texte collé n'est plus une phrase qu'on lit.
    private static let pasteLimit = 2000
    /// Au-delà, on ne garde que la phrase autour du mot.
    static let keepLimit = 280

    /// « l'anorexie » se cherche à « anorexie ».
    private static let elided: Set<String> = [
        "l", "d", "j", "qu", "n", "s", "t", "m", "c", "jusqu", "lorsqu", "puisqu", "quoiqu",
    ]

    /// Une seule ligne, sans blancs en trop.
    static func clean(_ text: String) -> String {
        String(text.prefix(pasteLimit)).split(whereSeparator: \.isWhitespace).joined(separator: " ")
    }

    static func pieces(_ text: String) -> [Passage.Piece] {
        var out: [Passage.Piece] = []
        func add(_ text: String, isWord: Bool) {
            guard !text.isEmpty else { return }
            // Deux morceaux qui ne se touchent pas n'en font qu'un.
            if !isWord, let last = out.last, !last.isWord {
                out[out.count - 1].text += text
            } else {
                out.append(Passage.Piece(id: out.count, text: text, isWord: isWord))
            }
        }
        for (index, chunk) in text.split(separator: " ", omittingEmptySubsequences: false).enumerated() {
            if index > 0 { add(" ", isWord: false) }
            // Une adresse ou un nom de compte n'est pas un mot.
            if chunk.contains("://") || chunk.hasPrefix("@") || chunk.hasPrefix("www.") {
                add(String(chunk), isWord: false)
                continue
            }
            let characters = Array(chunk)
            var word = ""
            func flush() {
                // « 2027 » n'a pas d'entrée.
                add(word, isWord: word.contains(where: \.isLetter))
                word = ""
            }
            var at = 0
            while at < characters.count {
                let character = characters[at]
                let next = at + 1 < characters.count ? characters[at + 1] : nil
                let joins = !word.isEmpty && next?.isLetter == true
                if character.isLetter || character.isNumber {
                    word.append(character)
                } else if joins, character == "-" {
                    word.append(character)
                } else if joins, character == "'" || character == "’" {
                    let afterNext = at + 2 < characters.count ? characters[at + 2] : nil
                    if elided.contains(word.lowercased()) {
                        add(word + String(character), isWord: false)
                        word = ""
                    } else if next == "s", afterNext?.isLetter != true {
                        // « women's » se cherche à « women ».
                        flush()
                        add(String(character) + "s", isWord: false)
                        at += 1
                    } else {
                        word.append(character)
                    }
                } else {
                    flush()
                    add(String(character), isWord: false)
                }
                at += 1
            }
            flush()
        }
        return out
    }

    /// Ce qu'on garde avec le mot touché. Un texte court reste entier ; d'un
    /// long, la phrase du mot, et si elle est longue aussi, ce qui l'entoure.
    static func excerpt(_ pieces: [Passage.Piece], around id: Int) -> String {
        let all = Array(pieces.map(\.text).joined())
        guard all.count > keepLimit, pieces.indices.contains(id) else { return String(all) }
        let start = pieces[..<id].reduce(0) { $0 + $1.text.count }
        let end = start + pieces[id].text.count
        let stops: Set<Character> = [".", "!", "?", "…"]

        var from = start
        while from > 0, !(all[from - 1] == " " && from > 1 && stops.contains(all[from - 2])) { from -= 1 }
        var to = end
        while to < all.count, !stops.contains(all[to]) { to += 1 }
        while to < all.count, all[to] != " " { to += 1 }
        guard to - from > keepLimit else { return String(all[from..<to]) }

        // On coupe entre deux mots, jamais dedans.
        let side = keepLimit / 2
        var (head, tail) = ("", "")
        if start - from > side {
            from = start - side
            while from < start, all[from - 1] != " " { from += 1 }
            head = "… "
        }
        if to - end > side {
            to = end + side
            while to > end, all[to] != " " { to -= 1 }
            tail = " …"
        }
        return head + String(all[from..<to]) + tail
    }

    /// Le mot entier dans la phrase, sans regarder les majuscules : « art »
    /// n'est pas dans « party ».
    static func range(of form: String, in text: String) -> Range<String.Index>? {
        guard !form.isEmpty else { return nil }
        var from = text.startIndex
        while let found = text.range(of: form, options: .caseInsensitive, range: from..<text.endIndex) {
            let opens = found.lowerBound == text.startIndex || !text[text.index(before: found.lowerBound)].isLetter
            let closes = found.upperBound == text.endIndex || !text[found.upperBound].isLetter
            if opens, closes { return found }
            from = text.index(after: found.lowerBound)
        }
        return nil
    }

    /// Comment la phrase écrit ce mot : tel quel, ou par une de ses formes.
    @MainActor
    static func form(of word: String, in text: String, _ language: Language, lexicon: Lexicon) -> String? {
        if range(of: word, in: text) != nil { return word }
        return pieces(text).first { piece in
            // `knows` d'abord : chercher un mot absent lui cherche des voisins.
            guard piece.isWord, (try? lexicon.knows(piece.text, in: language)) == true,
                  case .found(let entry, _, let alsoFrom)? = try? lexicon.lookUp(piece.text, in: language)
            else { return false }
            return entry.word == word || alsoFrom.contains(word)
        }?.text
    }
}
