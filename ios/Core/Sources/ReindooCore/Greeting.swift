import Foundation

/// Ce que dit le renne quand le champ est vide. Une ligne au hasard, courte,
/// jamais deux fois la même de suite.
struct Greeting: Equatable, Sendable {
    enum Moment: Sendable, CaseIterable {
        case morning, noon, afternoon, evening, night

        init(hour: Int) {
            self = switch hour {
            case 5..<11: .morning
            case 11..<14: .noon
            case 14..<18: .afternoon
            case 18..<23: .evening
            default: .night
            }
        }
    }

    let english: String
    let french: String
    let vietnamese: String

    init(_ english: String, _ french: String, _ vietnamese: String) {
        self.english = english
        self.french = french
        self.vietnamese = vietnamese
    }

    func text(_ ui: UILanguage) -> String {
        switch ui {
        case .english: english
        case .french: french
        case .vietnamese: vietnamese
        }
    }

    /// Les lignes du moment, plus celles de toujours. Les jeux entre l'anglais
    /// et le français ne vont qu'à l'édition qui a ces langues.
    static func pool(_ moment: Moment, edition: Edition) -> [Greeting] {
        timed(moment) + always + (edition == .reindoo ? betweenLanguages : [])
    }

    static func timed(_ moment: Moment) -> [Greeting] {
        switch moment {
        case .morning: [
            Greeting("Good morning. Coffee first, or a new word?", "Bonjour. Le café d'abord, ou un mot nouveau ?", "Chào buổi sáng. Cà phê trước hay từ mới trước?"),
            Greeting("The reindeer is up. Are you?", "Le renne est levé. Et vous ?", "Nai dậy rồi. Bạn dậy chưa?"),
            Greeting("Lovely morning. Just a guess, there's no window in here.", "Beau temps ce matin. Je devine : ici, pas de fenêtre.", "Sáng nay trời đẹp. Nai đoán thôi, trong này không có cửa sổ."),
        ]
        case .noon: [
            Greeting("Had lunch? You can't eat a dictionary.", "Déjà mangé ? Un dictionnaire, ça ne nourrit pas.", "Ăn trưa chưa? Từ điển không ăn được đâu."),
            Greeting("A ten-minute nap, or one word?", "Une sieste de dix minutes, ou un mot ?", "Ngủ trưa mười phút, hay tra một từ?"),
        ]
        case .afternoon: [
            Greeting("Afternoon. The reindeer is sleepy too.", "C'est l'après-midi. Le renne aussi a sommeil.", "Chiều rồi. Nai cũng buồn ngủ."),
            Greeting("I'm free this afternoon. Which word do you need?", "Je suis libre cet après-midi. Il vous faut quel mot ?", "Chiều nay nai rảnh. Bạn cần từ nào?"),
        ]
        case .evening: [
            Greeting("It's evening. Let's look things up quietly.", "C'est le soir. Cherchons tout bas.", "Tối rồi, mình tra khẽ thôi."),
            Greeting("Meet any strange words today?", "Un mot bizarre, aujourd'hui ?", "Hôm nay bạn có gặp từ nào lạ không?"),
        ]
        case .night: [
            Greeting("It's late. One last word.", "Il est tard. Un dernier mot.", "Khuya rồi. Một từ nữa thôi nhé."),
            Greeting("Everyone's asleep. Just you and the reindeer.", "Tout le monde dort. Sauf vous et le renne.", "Cả nhà ngủ rồi. Còn mỗi bạn với nai."),
            Greeting("Tired of counting sheep? Count words.", "Assez compté les moutons ? Comptez les mots.", "Đếm cừu chán rồi thì đếm từ."),
        ]
        }
    }

    static let always: [Greeting] = [
        Greeting("Which word is giving you trouble?", "Quel mot vous embête ?", "Từ nào đang làm khó bạn?"),
        Greeting("Go ahead and forget. I'll remember.", "Oubliez tranquille. Je retiens.", "Bạn cứ quên đi, để nai nhớ hộ."),
        Greeting("Ask away. I won't laugh.", "Demandez. Je ne rirai pas.", "Cứ hỏi đi. Nai không cười đâu."),
        Greeting("My nose is red from too much reading.", "J'ai le nez rouge à force de lire.", "Mũi nai đỏ vì đọc nhiều quá."),
        Greeting("These antlers are for hanging new words.", "Ces bois, c'est pour accrocher les mots nouveaux.", "Cặp gạc này để treo từ mới."),
        Greeting("I just ran from A to Z. Phew.", "Je viens de courir de A à Z. Ouf.", "Nai vừa chạy một vòng từ A đến Z. Mệt ghê."),
        Greeting("Long time no see. Or was it just now?", "Ça fait longtemps. Ou c'était tout à l'heure ?", "Lâu quá không gặp. Hay là vừa gặp nhỉ?"),
        Greeting("A word on the tip of your tongue? Type it.", "Un mot sur le bout de la langue ? Tapez-le.", "Có từ nào ở đầu lưỡi thì gõ ra đây."),
    ]

    static let betweenLanguages: [Greeting] = [
        Greeting("In English, « pain » hurts. In French, it's bread.", "En anglais, « pain » fait mal. En français, ça se mange.", "« Pain » tiếng Anh thì đau, tiếng Pháp thì ăn được."),
        Greeting("An English « chat » talks. A French one meows.", "En anglais, un « chat » bavarde. En français, il miaule.", "« Chat » tiếng Anh thì tán gẫu, tiếng Pháp thì kêu meo meo."),
        Greeting("A French « coin » buys nothing. It's a corner.", "En anglais, un « coin » tient dans la poche.", "« Coin » tiếng Pháp không tiêu được. Nó là cái góc."),
        Greeting("A « library » lends books. A « librairie » sells them.", "La « library » prête les livres. La librairie les vend.", "« Library » cho mượn sách. « Librairie » thì bán."),
        Greeting("English stands you up. French leaves you a rabbit.", "En français, on vous pose un lapin. En vietnamien, on vous fait grimper à l'arbre.", "Người Việt cho nhau leo cây. Người Pháp thì đặt một con thỏ."),
        Greeting("English rains cats and dogs. French rains ropes.", "En français, il pleut des cordes. En anglais, des chats et des chiens.", "Mưa to, tiếng Anh rơi chó mèo, tiếng Pháp rơi dây thừng."),
        Greeting("Easy as cake. In Vietnamese, easy as candy.", "C'est du gâteau. En vietnamien, c'est du bonbon.", "Dễ như ăn kẹo. Người Anh, người Pháp thì bảo là bánh ngọt."),
        Greeting("In French, eighty is four twenties. Don't ask me.", "Quatre-vingts : quatre fois vingt. Le renne n'y est pour rien.", "Tiếng Pháp đếm 80 là bốn lần hai mươi. Nai cũng chịu."),
    ]
}
