import Foundation

/// La langue de l'interface. Les gloses, elles, restent en vietnamien : c'est
/// ce que le lexique contient.
public enum UILanguage: String, Codable, Sendable, CaseIterable {
    case english = "en"
    case french = "fr"
    case vietnamese = "vi"

    /// `fr-FR`, `vi_VN`, `en` : seul le début compte. L'anglais par défaut.
    public init(code: String?) {
        let prefix = (code ?? "").lowercased().prefix(2)
        self = UILanguage(rawValue: String(prefix)) ?? .english
    }

    /// La langue au lancement. Reindoo s'adresse aux Vietnamiens qui apprennent
    /// le français : leur téléphone est souvent en français ou en anglais, et
    /// l'app parle vietnamien quand même. Une langue choisie pour l'app dans
    /// Réglages l'emporte. Reindoo Hán Việt suit le système.
    public init(edition: Edition, chosen: [String]?, system: String?) {
        if edition == .reindoo {
            self = chosen?.first.map { UILanguage(code: $0) } ?? .vietnamese
        } else {
            self.init(code: system)
        }
    }
}

/// Le texte que l'app affiche, dans la langue de l'interface. Core le pose
/// dans l'état de chaque écran : la vue n'écrit aucun mot elle-même.
public struct Copy: Equatable, Sendable {
    public let ui: UILanguage

    public init(_ ui: UILanguage) {
        self.ui = ui
    }

    private func pick(_ english: String, _ french: String, _ vietnamese: String) -> String {
        switch ui {
        case .english: english
        case .french: french
        case .vietnamese: vietnamese
        }
    }

    // MARK: Langues du dictionnaire

    public func languageShort(_ language: Language) -> String {
        switch language {
        case .french: pick("French", "Français", "Pháp")
        case .english: pick("English", "Anglais", "Anh")
        case .vietnamese: pick("Vietnamese", "Vietnamien", "Việt")
        case .chinese: pick("Chinese", "Chinois", "Trung")
        }
    }

    /// Le nom tel qu'il s'insère dans une phrase.
    private func languageInline(_ language: Language) -> String {
        switch language {
        case .french: pick("French", "français", "tiếng Pháp")
        case .english: pick("English", "anglais", "tiếng Anh")
        case .vietnamese: pick("Vietnamese", "vietnamien", "tiếng Việt")
        case .chinese: pick("Chinese", "chinois", "tiếng Trung")
        }
    }

    public var allLanguages: String { pick("All languages", "Toutes les langues", "Mọi ngôn ngữ") }

    // MARK: Onglets

    public var tabSearch: String { pick("Dictionary", "Dictionnaire", "Từ điển") }
    public var tabReview: String { "Reels" }
    public var tabHistory: String { pick("History", "Historique", "Lịch sử") }
    public var tabDialogue: String { pick("Stories", "Dialogues", "Trò chuyện") }

    // MARK: Trò chuyện

    public var dialogueStories: String { pick("All stories", "Toutes les histoires", "Tất cả truyện") }
    public var dialogueNextLine: String { pick("Next line", "Réplique suivante", "Câu tiếp theo") }
    public var dialogueRecap: String { pick("What you just heard", "Ce que vous venez d'entendre", "Các cụm bạn vừa gặp") }
    public var dialogueList: String { pick("Phrases in this story", "Les tournures de l'histoire", "Các cụm trong truyện") }
    public var dialogueExample: String { pick("Example", "Exemple", "Ví dụ") }
    public var dialogueShowGloss: String { pick("Show the translation", "Montrer la traduction", "Hiện bản dịch") }
    public var dialogueHideGloss: String { pick("Hide the translation", "Cacher la traduction", "Ẩn bản dịch") }

    // MARK: Chercher

    public func searchPrompt(_ language: Language) -> String {
        let name = languageInline(language)
        return pick("Look up a \(name) word", "Chercher un mot \(name)", "Tra từ \(name)")
    }

    public var searchPromptEverywhere: String {
        pick("Look up a word in any language", "Chercher un mot, toutes langues", "Tra từ, mọi ngôn ngữ")
    }
    /// Le nom d'une langue, seul sur sa ligne, dans la langue de
    /// l'interface : « Tiếng Pháp », « Anglais », « Vietnamese ».
    public func languageName(_ language: Language) -> String {
        let name = languageInline(language)
        return name.prefix(1).uppercased() + name.dropFirst()
    }

    /// Au-dessus d'une phrase collée, dont chaque mot se touche.
    public var passageTitle: String { pick("Tap the word to look up", "Touchez le mot à chercher", "Chạm vào từ muốn tra") }

    /// « 1 January », « 1 janvier », « 1 tháng 1 » ; l'année si ce n'est pas
    /// celle en cours.
    public func day(_ date: Date, now: Date) -> String {
        let sameYear = Calendar.current.component(.year, from: date) == Calendar.current.component(.year, from: now)
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: ui.rawValue)
        formatter.dateFormat = pick("d MMMM", "d MMMM", "d 'tháng' M") + (sameYear ? "" : pick(" yyyy", " yyyy", ", yyyy"))
        return formatter.string(from: date)
    }

    public var clearField: String { pick("Clear", "Effacer", "Xoá") }
    public var hideKeyboard: String { pick("Hide keyboard", "Baisser le clavier", "Ẩn bàn phím") }

    // MARK: Une entrée

    public var addSentence: String { pick("Add where you saw it", "Ajouter la phrase où vous l'avez vu", "Thêm câu bạn đã gặp từ này") }
    public var editSentence: String { pick("Edit the sentence", "Modifier la phrase", "Sửa câu") }
    public var sentenceTitle: String { pick("Where you saw it", "Où vous l'avez vu", "Câu bạn đã gặp") }
    public var sentencePrompt: String { pick("Type or paste the sentence", "Écrivez ou collez la phrase", "Gõ hoặc dán câu vào đây") }
    public var save: String { pick("Save", "Enregistrer", "Lưu") }

    public func notFound(_ query: String) -> String {
        pick("No entry for “\(query)”", "Aucune entrée pour « \(query) »", "Không tìm thấy từ “\(query)”")
    }

    public var notFoundHint: String {
        pick(
            "The dictionary is finite and invents nothing. Did you mean:",
            "Le dictionnaire est fini et n'invente rien. Vouliez-vous dire :",
            "Từ điển có hạn, và không bịa nghĩa. Có phải bạn muốn tìm:"
        )
    }

    public var notFoundNoHint: String {
        pick(
            "The dictionary is finite and invents nothing. Check the spelling.",
            "Le dictionnaire est fini et n'invente rien. Vérifiez l'orthographe.",
            "Từ điển có hạn, và không bịa nghĩa. Hãy kiểm tra lại chính tả."
        )
    }

    public func foundElsewhere(_ language: Language) -> String {
        let name = languageInline(language)
        return pick("In the \(name) dictionary", "Dans le dictionnaire \(name)", "Có trong từ điển \(name)")
    }

    public func matchedForm(_ form: String, _ lemma: String) -> String {
        pick("“\(form)” is a form of “\(lemma)”", "« \(form) » est une forme de « \(lemma) »", "“\(form)” là một dạng của “\(lemma)”")
    }

    /// La lecture sino-vietnamienne d'un mot chinois, sous son pinyin.
    public func hanViet(_ readings: [String]) -> String {
        pick("Sino-Vietnamese: ", "Hán Việt : ", "Hán Việt: ") + readings.joined(separator: " · ")
    }

    public func traditional(_ spelling: String) -> String {
        pick("Traditional: ", "Traditionnel : ", "Phồn thể: ") + spelling
    }

    public var alsoFrom: String { pick("Could also be", "Peut aussi être", "Cũng có thể là") }
    /// « suis » ouvre « être » ; il vient aussi de « suivre ».
    public func alsoFormOf(_ form: String) -> String {
        pick("“\(form)” is also a form of", "« \(form) » est aussi une forme de", "“\(form)” cũng là dạng của")
    }
    /// Au-dessus du mot de base d'une forme conjuguée : « went » vient de « go ».
    public func formOf(_ form: String) -> String {
        pick("“\(form)” is a form of", "« \(form) » est une forme de", "“\(form)” là dạng của")
    }
    // MARK: Conjugaison

    public var conjugation: String { pick("Conjugation", "Conjugaison", "Chia động từ") }
    public var showAllTenses: String { pick("Show all tenses", "Voir tous les temps", "Xem tất cả các thì") }
    public var showFewerTenses: String { pick("Show fewer", "Réduire", "Thu gọn") }
    /// Une case que la langue n'a pas : falloir n'a pas de « je ».
    public var noSuchForm: String { pick("doesn’t exist", "n’existe pas", "không có") }

    // Les noms de la grammaire française restent en français, quelle que soit
    // la langue de l'interface : ce sont ceux des manuels et des tableaux, et
    // ceux qu'on retrouve en classe. « Hiện tại (indicatif) » ne s'apprend nulle part.

    /// « 1ᵉʳ groupe · auxiliaire avoir ». Le groupe vient du fichier, en français.
    public func verbDetail(group: String, auxiliary: String) -> String {
        "\(group) · auxiliaire \(auxiliary)"
    }

    public func moodName(_ mood: String) -> String {
        switch mood {
        case "ind": "Indicatif"
        case "cond": "Conditionnel"
        case "subj": "Subjonctif"
        default: "Impératif"
        }
    }

    /// Le nom d'un temps dans son mode : « Présent », « Passé composé ».
    public func tenseName(_ slot: String) -> String {
        switch slot {
        case "ind.pres", "cond.pres", "subj.pres", "imper.pres": "Présent"
        case "ind.pc": "Passé composé"
        case "ind.imp", "subj.imp": "Imparfait"
        case "ind.pqp", "subj.pqp": "Plus-que-parfait"
        case "ind.ps": "Passé simple"
        case "ind.pa": "Passé antérieur"
        case "ind.fut": "Futur simple"
        case "ind.fa": "Futur antérieur"
        case "cond.passe", "subj.passe", "imper.passe": "Passé"
        case "inf": "Infinitif"
        case "part.pres": "Participe présent"
        default: "Participe passé"
        }
    }

    /// Le temps d'une forme, mode compris : « Indicatif présent ».
    public func tenseLabel(_ slot: String) -> String {
        let mood = String(slot.prefix { $0 != "." })
        guard ["ind", "cond", "subj", "imper"].contains(mood) else { return tenseName(slot) }
        return "\(moodName(mood)) \(tenseName(slot).lowercased())"
    }

    /// Toujours au moins deux : une carte ne se replie pas pour un seul sens.
    public func moreSenses(_ count: Int) -> String {
        pick("Show \(count) more meanings", "Voir \(count) autres sens", "Xem thêm \(count) nghĩa")
    }
    public var synonyms: String { pick("Synonyms", "Synonymes", "Đồng nghĩa") }
    public var antonyms: String { pick("Antonyms", "Antonymes", "Trái nghĩa") }
    public var derived: String { pick("Derived words", "Dérivés", "Từ phái sinh") }
    /// Le panneau de la page Dictionnaire : ce qu'on tape, et dans quelles
    /// langues le lire.
    public var dictionarySettings: String { pick("Languages", "Langues", "Ngôn ngữ") }
    public var searchIn: String { pick("I look up words in", "Je cherche des mots en", "Tôi tra từ") }
    public var meaningsIn: String { pick("Translate into", "Traduire en", "Dịch ra") }
    /// Sous les langues de recherche : une seule, ou l'app la reconnaît.
    public func searchHint(only language: Language?) -> String {
        guard let language else {
            return pick("Just type: the app recognizes the language.", "Tapez : l'app reconnaît la langue.", "Cứ gõ, app tự nhận ra tiếng nào.")
        }
        let name = languageInline(language)
        return pick("\(name) words only.", "Seulement des mots en \(name).", "Chỉ tra từ \(name).")
    }
    public var reorderHint: String {
        pick("The top one opens first. Hold and drag to reorder.", "Celle du haut s'ouvre en premier. Maintenez et glissez pour ranger.", "Tiếng ở trên hiện trước. Giữ và kéo để đổi thứ tự.")
    }
    public var tabsExample: String { pick("What you get", "Ce que vous verrez", "Kết quả") }

    /// La copie qui dit la grammaire dans une langue, celle de la page. Une
    /// page chinoise garde celle de l'interface, faute d'interface chinoise.
    static func grammar(in language: Language, otherwise copy: Copy) -> Copy {
        switch language {
        case .french: Copy(.french)
        case .english: Copy(.english)
        case .vietnamese: Copy(.vietnamese)
        case .chinese: copy
        }
    }

    /// La catégorie d'un sens et, pour un nom français, son genre : « Nom
    /// masculin ». Le genre ne se dit que là ; ailleurs il est ignoré.
    func partOfSpeech(_ raw: String, _ gender: Text.Gender?) -> String? {
        guard let label = partOfSpeech(raw) else { return nil }
        switch gender {
        case nil: return label
        case .masculine: return pick("Masculine \(label.lowercased())", "\(label) masculin", "\(label) giống đực")
        case .feminine: return pick("Feminine \(label.lowercased())", "\(label) féminin", "\(label) giống cái")
        case .either: return pick("Masculine or feminine \(label.lowercased())", "\(label) masculin ou féminin", "\(label) giống đực hoặc giống cái")
        }
    }

    /// Le registre ou la région d'un sens. La glose de la première langue le
    /// porte déjà ; la troisième, écrite sans, le reprend dans sa langue : une
    /// insulte doit se dire insulte sous chaque onglet.
    func register(_ raw: String) -> String? {
        switch raw {
        case "thân mật", "familier": pick("informal", "familier", "thân mật")
        case "trang trọng", "soutenu": pick("formal", "soutenu", "trang trọng")
        case "thông tục": pick("slang", "populaire", "thông tục")
        case "vulgaire": pick("vulgar", "vulgaire", "thông tục")
        case "chuyên ngành", "technique": pick("technical", "technique", "chuyên ngành")
        case "cổ", "vieilli": pick("dated", "vieilli", "cổ")
        case "xúc phạm": pick("offensive", "injurieux", "xúc phạm")
        case "Nord": pick("Northern", "Nord", "miền Bắc")
        case "Centre": pick("Central", "Centre", "miền Trung")
        case "Sud": pick("Southern", "Sud", "miền Nam")
        default: nil
        }
    }

    /// La catégorie d'un sens. Le lexique l'écrit en vietnamien (« Danh
    /// từ ») ou en français (« Nom commun »), quel que soit le mot. Une
    /// catégorie inconnue rend nil et reste dans le sens.
    public func partOfSpeech(_ raw: String) -> String? {
        let labels: [(names: Set<String>, english: String, french: String, vietnamese: String)] = [
            (["Danh từ", "Nom", "Nom commun"], "Noun", "Nom", "Danh từ"),
            (["Danh từ riêng", "Nom propre"], "Proper noun", "Nom propre", "Danh từ riêng"),
            (["Động từ", "Verbe"], "Verb", "Verbe", "Động từ"),
            (["Ngoại động từ"], "Transitive verb", "Verbe transitif", "Ngoại động từ"),
            (["Nội động từ"], "Intransitive verb", "Verbe intransitif", "Nội động từ"),
            (["Động từ phản thân"], "Reflexive verb", "Verbe pronominal", "Động từ phản thân"),
            (["Trợ động từ"], "Auxiliary verb", "Auxiliaire", "Trợ động từ"),
            (["Tính từ", "Adjectif"], "Adjective", "Adjectif", "Tính từ"),
            (["Phó từ", "Adverbe"], "Adverb", "Adverbe", "Phó từ"),
            (["Đại từ", "Pronom"], "Pronoun", "Pronom", "Đại từ"),
            (["Giới từ", "Préposition"], "Preposition", "Préposition", "Giới từ"),
            (["Liên từ", "Conjonction"], "Conjunction", "Conjonction", "Liên từ"),
            (["Thán từ", "Interjection"], "Interjection", "Interjection", "Thán từ"),
            (["Từ viết tắt"], "Abbreviation", "Abréviation", "Từ viết tắt"),
            (["Particule"], "Particle", "Particule", "Trợ từ"),
            (["Classificateur"], "Classifier", "Classificateur", "Loại từ"),
            (["Cụm từ", "Locution"], "Phrase", "Locution", "Cụm từ"),
            (["Thành ngữ"], "Idiom", "Expression", "Thành ngữ"),
            (["Tục ngữ", "Proverbe"], "Proverb", "Proverbe", "Tục ngữ"),
            (["Số từ", "Numéral"], "Numeral", "Numéral", "Số từ"),
            (["Từ hạn định", "Déterminant"], "Determiner", "Déterminant", "Từ hạn định"),
            (["Mạo từ"], "Article", "Article", "Mạo từ"),
            (["Tiền tố", "Préfixe"], "Prefix", "Préfixe", "Tiền tố"),
            (["Hậu tố", "Suffixe"], "Suffix", "Suffixe", "Hậu tố"),
        ]
        guard let label = labels.first(where: { $0.names.contains(raw) }) else { return nil }
        return pick(label.english, label.french, label.vietnamese)
    }
    /// L'étiquette courte devant une ligne de glose : « EN », « FR », « VI ».
    /// Un code, pas un mot : il se lit pareil dans les trois interfaces.
    public func languageTag(_ language: Language) -> String {
        switch language {
        case .french: "FR"
        case .english: "EN"
        case .vietnamese: "VI"
        case .chinese: "ZH"
        }
    }

    // MARK: Historique

    public var historyEmpty: String {
        pick(
            "No history yet. Words you look up will appear here.",
            "Pas encore d'historique. Les mots cherchés apparaîtront ici.",
            "Chưa có lịch sử. Các từ bạn tra sẽ nằm ở đây."
        )
    }

    public var missingEntry: String {
        pick("This word is no longer in the dictionary", "Ce mot n'est plus dans le dictionnaire", "Từ này không còn trong từ điển")
    }

    public var remove: String { pick("Delete", "Supprimer", "Xoá") }

    // MARK: Reels

    public var reviewEmpty: String {
        pick(
            "Nothing to review yet. Look up a few words, then come back.",
            "Rien à réviser pour l'instant. Cherchez quelques mots, puis revenez.",
            "Chưa có gì để ôn. Tra vài từ rồi quay lại đây."
        )
    }

    public var reviewEmptyFiltered: String {
        pick("No words match this filter.", "Aucun mot ne correspond à ce filtre.", "Không có từ nào khớp với bộ lọc.")
    }

    public var revealHint: String { pick("Tap to see the meaning", "Touchez pour voir le sens", "Chạm để xem nghĩa") }
    public var revealWordHint: String { pick("Tap to see the word", "Touchez pour voir le mot", "Chạm để xem từ") }
    public var meaningFirst: String { pick("Show the meaning first", "Le sens d'abord", "Hiện nghĩa trước") }
    public var wordFirst: String { pick("Show the word first", "Le mot d'abord", "Hiện từ trước") }
    public var openEntry: String { pick("Open the entry", "Ouvrir l'entrée", "Xem cả mục từ") }
    public var sortTitle: String { pick("Order", "Ordre", "Sắp xếp") }
    public var filterTitle: String { pick("Filter by language", "Filtrer par langue", "Lọc theo ngôn ngữ") }
    public var sortRandom: String { pick("Random", "Aléatoire", "Ngẫu nhiên") }
    public var sortNewest: String { pick("Newest first", "Récents d'abord", "Mới nhất trước") }
    public var sortOldest: String { pick("Oldest first", "Anciens d'abord", "Cũ nhất trước") }

    public var quizPrompt: String { pick("What does it mean?", "Que veut dire ce mot ?", "Từ này nghĩa là gì?") }
    public var newWord: String { pick("New word", "Nouveau mot", "Từ mới") }
    public var knewIt: String { pick("Got it", "Je sais", "Đã nhớ") }
    public var again: String { pick("Again", "À revoir", "Ôn thêm") }
    public var swipeHint: String { pick("← got it · again →", "← je sais · à revoir →", "← đã nhớ · ôn thêm →") }
    public func streak(_ count: Int) -> String {
        pick("\(count) words in a row", "\(count) mots d'affilée", "\(count) từ liên tiếp")
    }
    /// Le cœur. Il ne range pas le mot dans une liste : il le fait revenir
    /// deux fois par tour dans le reel. Le bouton et sa phrase le disent.
    public var like: String { pick("Review more often", "Revoir plus souvent", "Ôn nhiều hơn") }
    public var likedNotice: String {
        pick("You will see this word twice as often in \(tabReview).",
             "Ce mot reviendra deux fois plus souvent dans \(tabReview).",
             "Từ này sẽ quay lại nhiều gấp đôi trong \(tabReview).")
    }
    public var unlikedNotice: String {
        pick("Back to the normal pace.", "Ce mot revient au rythme normal.", "Từ này trở lại nhịp ôn bình thường.")
    }
    /// Retirer un mot du reel : l'historique le garde.
    public var removeWord: String { pick("Remove", "Retirer", "Bỏ từ") }
    public func removeTitle(_ word: String) -> String {
        pick("Stop reviewing “\(word)”?", "Ne plus revoir « \(word) » ?", "Không ôn “\(word)” nữa?")
    }
    public var cancel: String { pick("Cancel", "Annuler", "Huỷ") }
    /// Le bouton au cerveau : ce qui aide à retenir le mot.
    public var memo: String { pick("Remember it", "Pour retenir", "Mẹo nhớ") }
    public var memoOrigin: String { pick("Origin", "Origine", "Nguồn gốc") }
    public var memoRelated: String { pick("Related words", "Mots voisins", "Từ liên quan") }
    public var memoTip: String { pick("Memory tip", "Pour s'en souvenir", "Mẹo nhớ") }
    public var close: String { pick("Close", "Fermer", "Đóng") }
    public var listen: String { pick("Listen", "Écouter", "Nghe") }
    public var readAloud: String { pick("Read words aloud", "Lire les mots à voix haute", "Đọc to từng từ") }
    public var options: String { pick("Options", "Options", "Tuỳ chọn") }
    public var sceneTitle: String { pick("Scene", "Décor", "Cảnh nền") }
    public var scenePerWord: String { pick("One per word", "Un par mot", "Mỗi từ một cảnh") }
    public var sceneColours: String { pick("Plain colours", "Couleurs unies", "Màu trơn") }

    // MARK: L'app

    public var lexiconUnavailable: String {
        pick("The dictionary could not be opened", "Le dictionnaire ne s'ouvre pas", "Không mở được từ điển")
    }

    public func pending(_ count: Int) -> String? {
        guard count > 0 else { return nil }
        return pick(
            count == 1 ? "1 change waiting to sync" : "\(count) changes waiting to sync",
            count == 1 ? "1 changement à synchroniser" : "\(count) changements à synchroniser",
            "\(count) thay đổi đang chờ đồng bộ"
        )
    }
}
