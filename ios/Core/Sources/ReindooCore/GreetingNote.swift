import Foundation

/// Ce qu'une ligne d'accueil a derrière elle : les mots, leur sens, et
/// l'histoire. On la touche, l'explication s'ouvre, comme une tournure dans une
/// conversation. Chaque fait est à vérifier avant d'en ajouter un.
struct GreetingNote: Sendable {
    struct Point: Sendable {
        let language: Language
        let text: String
        /// L'entrée que la ligne ouvre, si le dictionnaire l'a.
        let word: String?
        let meaning: Greeting
    }

    let id: String
    let points: [Point]
    let story: Greeting

    private init(_ id: String, _ points: [Point], story: Greeting) {
        self.id = id
        self.points = points
        self.story = story
    }

    private static func french(_ text: String, _ word: String?, _ meaning: Greeting) -> Point {
        Point(language: .french, text: text, word: word, meaning: meaning)
    }

    private static func english(_ text: String, _ word: String?, _ meaning: Greeting) -> Point {
        Point(language: .english, text: text, word: word, meaning: meaning)
    }

    private static func vietnamese(_ text: String, _ word: String?, _ meaning: Greeting) -> Point {
        Point(language: .vietnamese, text: text, word: word, meaning: meaning)
    }

    static func of(_ id: String) -> GreetingNote? { all.first { $0.id == id } }

    static let all: [GreetingNote] = [
        GreetingNote("dejeuner", [
            french("déjeuner", "déjeuner", Greeting("to have lunch, lunch", "le repas de midi", "ăn trưa, bữa trưa")),
            french("jeûner", "jeûner", Greeting("to fast", "se priver de manger", "nhịn ăn")),
        ], story: Greeting(
            "« Dé- » undoes, « jeûner » is to fast. It used to be the morning meal, which is why breakfast is now « petit déjeuner ». English did the same: « break » and « fast ».",
            "« Dé- » marque la fin, « jeûner », c'est se priver de manger. C'était autrefois le repas du matin, d'où le « petit déjeuner ». L'anglais a fait pareil : « break », rompre, et « fast », le jeûne.",
            "« Dé- » là thôi, « jeûner » là nhịn ăn. Ngày xưa « déjeuner » là bữa sáng, nên bữa sáng bây giờ gọi là « petit déjeuner ». Tiếng Anh cũng thế: « breakfast » là « break », phá, và « fast », nhịn ăn."
        )),
        GreetingNote("blanche", [
            french("une nuit blanche", "nuit", Greeting("a sleepless night", "une nuit sans dormir", "đêm không ngủ")),
            vietnamese("thức trắng đêm", "thức", Greeting("to stay up all night", "ne pas dormir de la nuit", "không ngủ cả đêm")),
        ], story: Greeting(
            "French says « passer une nuit blanche », to spend a white night. Both languages picked white.",
            "On dit « passer une nuit blanche ». Le vietnamien « thức trắng đêm » veut dire veiller une nuit en blanc : la même couleur.",
            "Tiếng Pháp nói « passer une nuit blanche », nghĩa đen là qua một đêm trắng. Hai thứ tiếng cùng chọn màu trắng."
        )),
        GreetingNote("chieu", [
            vietnamese("buổi chiều", "chiều", Greeting("afternoon", "l'après-midi", "khoảng thời gian từ trưa đến tối")),
            vietnamese("chiều, chiều chuộng", "chiều", Greeting("to indulge, to pamper", "gâter, céder aux envies de quelqu'un", "làm theo ý thích của ai")),
        ], story: Greeting(
            "The two are written and said exactly alike. Only the sentence tells you which one it is.",
            "Les deux s'écrivent et se prononcent pareil. Seule la phrase dit duquel il s'agit.",
            "Hai chữ « chiều » viết và đọc giống hệt nhau. Phải xem cả câu mới biết là chữ nào."
        )),
        GreetingNote("pain", [
            english("pain", "pain", Greeting("what hurts", "la douleur", "cơn đau, nỗi đau")),
            french("pain", "pain", Greeting("bread", "ce qu'on achète à la boulangerie", "bánh mì")),
        ], story: Greeting(
            "Same spelling, different roots. The English word goes back to Latin « poena », punishment. The French one comes from « panis », bread.",
            "Même orthographe, racines différentes. Le mot anglais remonte au latin « poena », le châtiment. Le mot français vient de « panis », le pain.",
            "Hai từ viết giống nhau nhưng khác gốc. Từ tiếng Anh đến từ « poena », tiếng Latin là hình phạt. Từ tiếng Pháp đến từ « panis », bánh mì."
        )),
        GreetingNote("lapin", [
            vietnamese("cho leo cây", "cây", Greeting("literally: to make someone climb a tree", "littéralement : faire grimper quelqu'un à un arbre", "hẹn mà không đến")),
            french("poser un lapin", "lapin", Greeting("literally: to put down a rabbit", "ne pas venir au rendez-vous", "nghĩa đen: đặt một con thỏ")),
            english("to stand someone up", "stand", Greeting("to not turn up for a date", "littéralement : laisser quelqu'un debout", "nghĩa đen: để ai đứng đó")),
        ], story: Greeting(
            "All three are about a date where the other person never shows up. « Il m'a posé un lapin » means he stood me up.",
            "Les trois parlent d'un rendez-vous où l'autre ne vient pas. En français : « Il m'a posé un lapin. »",
            "Cả ba đều nói về một cuộc hẹn mà người kia không đến. « Il m'a posé un lapin » nghĩa là anh ấy cho tôi leo cây."
        )),
        GreetingNote("pluie", [
            english("it's raining cats and dogs", "rain", Greeting("it's raining very hard", "littéralement : il pleut des chats et des chiens", "nghĩa đen: mưa ra mèo và chó")),
            french("il pleut des cordes", "corde", Greeting("literally: it's raining ropes", "il pleut très fort", "nghĩa đen: mưa ra dây thừng")),
            vietnamese("mưa như trút nước", "mưa", Greeting("literally: rain like water being poured out", "littéralement : une pluie comme de l'eau qu'on déverse", "mưa rất to")),
        ], story: Greeting(
            "The English one sounds a little old-fashioned now: people mostly say « it's pouring ». Nobody knows for sure where the cats and dogs came from.",
            "L'expression anglaise fait un peu ancienne : on dit plutôt « it's pouring ». Personne ne sait au juste d'où viennent ces chats et ces chiens.",
            "Câu tiếng Anh bây giờ nghe hơi cổ, người ta hay nói « it's pouring ». Không ai biết chắc chó mèo từ đâu ra."
        )),
        GreetingNote("97", [
            french("quatre-vingt-dix-sept", "quatre", Greeting("97, that is 4 × 20 + 10 + 7", "97, soit 4 × 20 + 10 + 7", "97, tức là 4 × 20 + 10 + 7")),
            french("nonante-sept", nil, Greeting("97 in Belgium and Switzerland", "97 en Belgique et en Suisse", "97 ở Bỉ và Thụy Sĩ")),
        ], story: Greeting(
            "80 is « quatre-vingts », four twenties. From 90 to 99, the French add 10 to 19.",
            "80, c'est quatre fois vingt. De 90 à 99, on y ajoute de 10 à 19.",
            "80 là « quatre-vingts », bốn lần hai mươi. Từ 90 đến 99, người Pháp cộng thêm từ 10 đến 19."
        )),
        GreetingNote("library", [
            english("library", "library", Greeting("where you borrow books", "la bibliothèque", "thư viện")),
            french("librairie", "librairie", Greeting("bookshop", "le magasin où l'on achète des livres", "hiệu sách")),
            french("bibliothèque", "bibliothèque", Greeting("library", "là où l'on emprunte des livres", "thư viện")),
        ], story: Greeting(
            "Both go back to Latin « liber », book, then went their own ways. Pairs like this are called false friends.",
            "Les deux remontent au latin « liber », le livre, puis chacun a suivi sa route. On appelle cela des faux amis.",
            "Hai từ cùng gốc Latin « liber », quyển sách, rồi mỗi thứ tiếng đi một ngả. Người ta gọi những cặp như vậy là « bạn giả »."
        )),
        GreetingNote("poules", [
            vietnamese("chạch đẻ ngọn đa", nil, Greeting("literally: when loaches lay eggs atop the banyan", "littéralement : quand la loche pondra en haut du banian", "chuyện không bao giờ xảy ra")),
            french("quand les poules auront des dents", "poule", Greeting("literally: when hens have teeth", "jamais", "nghĩa đen: khi nào gà mọc răng")),
            english("when pigs fly", "pig", Greeting("never", "littéralement : quand les cochons voleront", "nghĩa đen: khi nào lợn biết bay")),
        ], story: Greeting(
            "All three mean never. The loach is a fish that lives in the mud, so the top of a tree is a long way off.",
            "Les trois veulent dire jamais. La loche est un poisson qui vit dans la vase : le haut d'un arbre, ce n'est pas pour demain.",
            "Cả ba đều có nghĩa là không bao giờ. Con chạch sống dưới bùn, nên chuyện nó đẻ trên ngọn cây thì còn lâu."
        )),
        GreetingNote("oiseau", [
            french("oiseau", "oiseau", Greeting("bird", "l'animal qui a des plumes", "con chim")),
        ], story: Greeting(
            "Six letters, and all five vowels are in there. The sound gives nothing away: roughly « wah-zoh ».",
            "Six lettres, et les cinq voyelles a, e, i, o, u y sont. À l'oreille, on ne s'en douterait pas : « wazo ».",
            "Sáu chữ cái mà đủ cả năm nguyên âm a, e, i, o, u. Đọc lên lại chẳng giống mặt chữ: gần như « oa-zô »."
        )),
        GreetingNote("queue", [
            english("queue", "queue", Greeting("a line of people waiting", "la file d'attente", "hàng người, xếp hàng")),
            french("queue", "queue", Greeting("tail, line of people", "ce que le chat remue, et la file d'attente", "cái đuôi, hàng người")),
        ], story: Greeting(
            "English took the word from French, where it is first of all a tail. In English the letter Q and « queue » are both /kjuː/.",
            "L'anglais a pris ce mot au français. En anglais, la lettre Q et « queue » se disent pareil : /kjuː/.",
            "Tiếng Anh mượn từ này của tiếng Pháp, nơi nó trước hết là cái đuôi. Trong tiếng Anh, chữ Q và « queue » đọc như nhau: /kjuː/."
        )),
        GreetingNote("livre", [
            french("le livre", "livre", Greeting("book", "ce qu'on lit", "quyển sách")),
            french("la livre", "livre", Greeting("a pound, 500 grams in France", "un demi-kilo", "nửa cân, 500 gam")),
        ], story: Greeting(
            "Two separate words that happen to look alike. « Le livre » is from Latin « liber », book. « La livre » is from « libra », scales, and is also the pound sterling.",
            "Deux mots distincts qui se ressemblent par hasard. « Le livre » vient du latin « liber », « la livre » de « libra », la balance. C'est aussi la monnaie britannique.",
            "Hai từ khác nhau, tình cờ viết giống nhau. « Le livre » từ tiếng Latin « liber », sách. « La livre » từ « libra », cái cân, và cũng là tên đồng bảng Anh."
        )),
        GreetingNote("attend", [
            english("attend", "attend", Greeting("to be present at", "assister à", "đến dự, tham dự")),
            french("attendre", "attendre", Greeting("to wait", "rester jusqu'à ce que quelqu'un vienne", "chờ, đợi")),
        ], story: Greeting(
            "Both come from Latin « attendere », to turn towards. To attend something, in French, is « assister à ».",
            "Les deux viennent du latin « attendere », tendre vers. L'anglais « attend », c'est « assister à » en français.",
            "Hai từ cùng gốc Latin « attendere », hướng về. Muốn nói đến dự bằng tiếng Pháp thì dùng « assister à »."
        )),
        GreetingNote("canard", [
            vietnamese("cạp cạp", nil, Greeting("what a Vietnamese duck says", "le cri du canard en vietnamien", "tiếng vịt kêu")),
            french("coin coin", nil, Greeting("what a French duck says", "le cri du canard", "tiếng vịt kêu")),
            english("quack", "quack", Greeting("what an English duck says", "le cri du canard en anglais", "tiếng vịt kêu")),
        ], story: Greeting(
            "The ducks all sound the same. It's the listeners who differ. On its own, French « coin » is a corner.",
            "Les canards parlent tous pareil, ce sont les oreilles qui changent. En anglais, « coin » est une pièce de monnaie.",
            "Con vịt nào cũng kêu như nhau, chỉ tai người nghe khác. « Coin » đứng một mình trong tiếng Pháp là cái góc."
        )),
        GreetingNote("avocat", [
            french("avocat", "avocat", Greeting("lawyer", "celui qui défend au tribunal", "luật sư")),
            french("avocat", "avocat", Greeting("avocado", "le fruit vert à gros noyau", "quả bơ")),
        ], story: Greeting(
            "The lawyer is from Latin « advocatus », one called in to help. The fruit is from « ahuacatl », a Nahuatl word from Mexico that came through Spanish.",
            "L'avocat du tribunal vient du latin « advocatus », celui qu'on appelle à l'aide. Le fruit vient de « ahuacatl », un mot nahuatl du Mexique, passé par l'espagnol.",
            "Luật sư thì từ tiếng Latin « advocatus », người được gọi đến giúp. Quả bơ thì từ « ahuacatl », tiếng Nahuatl ở Mexico, đi qua tiếng Tây Ban Nha."
        )),
        GreetingNote("patate", [
            french("pomme de terre", "pomme", Greeting("potato", "le légume des frites", "khoai tây")),
            french("pomme", "pomme", Greeting("apple", "le fruit", "quả táo")),
            french("terre", "terre", Greeting("earth, soil", "le sol", "đất")),
        ], story: Greeting(
            "In everyday talk the French often just say « patate ».",
            "Le vietnamien dit « khoai tây » : le tubercule venu de l'Ouest. Entre amis, on dit souvent « patate ».",
            "Khi nói chuyện thân mật, người Pháp hay gọi khoai tây là « patate »."
        )),
        GreetingNote("bifteck", [
            english("beefsteak", "steak", Greeting("a slice of beef for grilling or frying", "« beef », le bœuf, et « steak », la tranche", "« beef » là thịt bò, « steak » là miếng thịt")),
            french("bifteck", nil, Greeting("steak", "la tranche de bœuf à griller", "miếng thịt bò để rán hay nướng")),
            vietnamese("bít tết", nil, Greeting("steak", "le bifteck au Vietnam", "miếng thịt bò rán")),
        ], story: Greeting(
            "The French heard « beefsteak » and wrote it their way. The Vietnamese heard « bifteck » and did the same.",
            "Les Français ont écrit « beefsteak » comme ils l'entendaient. Les Vietnamiens ont fait pareil avec « bifteck ».",
            "Người Pháp nghe « beefsteak » rồi viết lại theo tai mình. Người Việt nghe « bifteck » cũng làm y như vậy."
        )),
        GreetingNote("dandelion", [
            english("dandelion", nil, Greeting("the yellow flower whose seeds you blow away", "le pissenlit", "hoa bồ công anh")),
            french("dent de lion", "dent", Greeting("lion's tooth", "un autre nom du pissenlit, plus rare", "răng sư tử")),
            french("pissenlit", nil, Greeting("dandelion, the usual name today", "le nom courant aujourd'hui", "bồ công anh, tên hay dùng bây giờ")),
        ], story: Greeting(
            "The name is about the leaves, jagged like teeth, not the flower.",
            "Le nom vient des feuilles, dentées comme une mâchoire, pas de la fleur.",
            "Có tên này là vì mép lá nhọn như hàm răng, không phải vì bông hoa."
        )),
        GreetingNote("xanh", [
            vietnamese("xanh", "xanh", Greeting("blue or green", "bleu ou vert", "màu của trời và của lá")),
            english("blue", "blue", Greeting("the sky", "bleu", "xanh da trời, xanh dương")),
            english("green", "green", Greeting("the leaves", "vert", "xanh lá cây")),
        ], story: Greeting(
            "When it matters, Vietnamese adds a word: « xanh da trời » is sky xanh, « xanh lá cây » is leaf xanh.",
            "Quand il faut préciser, le vietnamien ajoute un mot : « xanh da trời », xanh du ciel, « xanh lá cây », xanh des feuilles.",
            "Khi cần nói rõ, tiếng Việt thêm vài chữ: xanh da trời, xanh lá cây."
        )),
        GreetingNote("you", [
            english("you", "you", Greeting("anyone at all", "tu ou vous", "gọi ai cũng được")),
            vietnamese("anh, chị, em, bác, cô…", "anh", Greeting("chosen by age and relationship", "selon l'âge et le lien", "chọn theo tuổi và quan hệ")),
            french("tu, vous", "tu", Greeting("« tu » for people close to you, « vous » for strangers or a group", "selon qu'on se connaît ou non", "« tu » cho người thân, « vous » cho người lạ hoặc nhiều người")),
        ], story: Greeting(
            "That is why Vietnamese people often ask your age when you meet. They aren't being nosy, they need to know what to call you.",
            "C'est pourquoi un Vietnamien demande souvent votre âge dès la rencontre. Ce n'est pas de la curiosité : il cherche comment vous appeler.",
            "Vì vậy người Việt mới gặp hay hỏi tuổi nhau. Không phải tò mò, chỉ là để biết gọi thế nào."
        )),
        GreetingNote("foret", [
            french("forêt", "forêt", Greeting("forest", "un grand bois", "rừng")),
            english("forest", "forest", Greeting("a large wood", "la forêt", "rừng")),
        ], story: Greeting(
            "Old French wrote « forest ». The s went silent, and the hat took its place. « Hôpital » and « hospital » tell the same story.",
            "L'ancien français écrivait « forest ». Le s s'est tu, l'accent l'a remplacé. Même histoire pour « hôpital » et « hospital ».",
            "Tiếng Pháp ngày xưa viết « forest ». Chữ s dần không đọc nữa, và dấu mũ thế chỗ nó. « Hôpital » và « hospital » cũng vậy."
        )),
        GreetingNote("midi", [
            french("chercher midi à quatorze heures", "midi", Greeting("to make a simple thing complicated", "compliquer ce qui est simple", "làm rắc rối chuyện đơn giản")),
        ], story: Greeting(
            "« Midi » is twelve noon. Look for it two hours later and of course it's gone. Often used as advice: « Ne cherche pas midi à quatorze heures. »",
            "On s'en sert surtout pour conseiller : « Ne cherche pas midi à quatorze heures », la réponse est toute simple.",
            "« Midi » là 12 giờ trưa. Hai tiếng sau mới đi tìm thì tất nhiên không thấy. Hay dùng để khuyên: « Ne cherche pas midi à quatorze heures. »"
        )),
        GreetingNote("grec", [
            english("it's all Greek to me", "Greek", Greeting("I don't understand any of it", "littéralement : pour moi, tout ça, c'est du grec", "nghĩa đen: với tôi toàn là tiếng Hy Lạp")),
            french("c'est du chinois", "chinois", Greeting("literally: it's Chinese", "on n'y comprend rien", "nghĩa đen: đấy là tiếng Trung")),
        ], story: Greeting(
            "Both mean you don't understand a thing. The English one owes its fame to Shakespeare's « Julius Caesar ».",
            "Les deux disent qu'on n'y comprend rien. L'expression anglaise doit sa célébrité à Shakespeare, dans « Jules César ».",
            "Cả hai đều có nghĩa là không hiểu chút nào. Câu tiếng Anh nổi tiếng nhờ Shakespeare, trong vở « Julius Caesar »."
        )),
        GreetingNote("gateau", [
            vietnamese("dễ như ăn kẹo", "kẹo", Greeting("literally: as easy as eating candy", "littéralement : facile comme manger un bonbon", "rất dễ")),
            english("a piece of cake", "cake", Greeting("something very easy", "littéralement : une part de gâteau", "nghĩa đen: một miếng bánh ngọt")),
            french("c'est du gâteau", "gâteau", Greeting("literally: it's cake", "c'est très facile", "nghĩa đen: đấy là bánh ngọt")),
        ], story: Greeting(
            "Three languages, and all of them reach for something sweet. The French and English ones are both informal.",
            "Trois langues, et toutes pensent à du sucré. Les expressions française et anglaise sont familières.",
            "Ba thứ tiếng đều lấy đồ ngọt để nói về việc dễ. Câu tiếng Pháp và tiếng Anh đều là cách nói thân mật."
        )),
        GreetingNote("anglaise", [
            english("to take French leave", "leave", Greeting("to leave without saying goodbye or asking", "littéralement : prendre congé à la française", "đi mà không chào, nghỉ mà không xin phép")),
            french("filer à l'anglaise", "filer", Greeting("literally: to slip off the English way", "partir sans dire au revoir", "lẻn về không chào ai")),
        ], story: Greeting(
            "Each side blames the other. The French one is still common, the English one is rarer today.",
            "Chacun accuse l'autre. L'expression française est toujours courante, l'anglaise se fait plus rare.",
            "Mỗi bên đổ cho bên kia. Câu tiếng Pháp vẫn hay dùng, câu tiếng Anh thì giờ ít gặp hơn."
        )),
        GreetingNote("riz", [
            vietnamese("lúa", "lúa", Greeting("the plant in the field", "la plante, au champ", "cây ngoài đồng")),
            vietnamese("thóc", "thóc", Greeting("the grain in its husk", "le grain dans son enveloppe", "hạt còn vỏ")),
            vietnamese("gạo", "gạo", Greeting("the husked grain, uncooked", "le grain décortiqué, cru", "hạt đã bỏ vỏ, chưa nấu")),
            vietnamese("cơm", "cơm", Greeting("cooked rice", "le riz cuit", "gạo đã nấu chín")),
            english("rice", "rice", Greeting("all four of these", "les quatre à la fois", "cả bốn thứ trên")),
        ], story: Greeting(
            "French has just one word too, « riz ». To be clear about cơm you have to add something: « cooked rice », « riz cuit ».",
            "Au Vietnam, « ăn cơm », manger du riz, veut dire aussi prendre son repas.",
            "Tiếng Pháp cũng chỉ có một từ, « riz ». Muốn nói cơm cho rõ thì phải thêm chữ: « cooked rice », « riz cuit »."
        )),
        GreetingNote("window", [
            english("window", "window", Greeting("an opening with glass in it", "la fenêtre", "cửa sổ")),
            english("wind", "wind", Greeting("moving air", "le vent", "gió")),
            english("eye", "eye", Greeting("what you see with", "l'œil", "mắt")),
        ], story: Greeting(
            "It comes from Old Norse « vindauga »: « vindr », wind, and « auga », eye. A window back then was an open hole, with no glass.",
            "Le mot vient du vieux norrois « vindauga » : « vindr », le vent, et « auga », l'œil. La fenêtre d'alors était un simple trou, sans vitre.",
            "Từ này đến từ « vindauga », tiếng Bắc Âu cổ: « vindr » là gió, « auga » là mắt. Cửa sổ hồi đó là một lỗ hở, chưa có kính."
        )),
        GreetingNote("talkie", [
            english("walkie-talkie", nil, Greeting("a two-way radio you carry", "le talkie-walkie", "bộ đàm")),
            french("talkie-walkie", nil, Greeting("walkie-talkie", "la radio portative pour se parler", "bộ đàm")),
        ], story: Greeting(
            "You walk and you talk. French borrowed the word and swapped the two halves.",
            "« Walk », marcher, « talk », parler : on parle en marchant. Le français a emprunté le mot et retourné ses deux moitiés.",
            "« Walk » là đi, « talk » là nói: máy để vừa đi vừa nói. Tiếng Pháp mượn từ này rồi đảo hai nửa."
        )),
        GreetingNote("quinze", [
            french("quinze jours", "quinze", Greeting("two weeks, literally fifteen days", "deux semaines", "hai tuần, nghĩa đen là 15 ngày")),
            french("huit jours", "huit", Greeting("a week, literally eight days", "une semaine", "một tuần, nghĩa đen là 8 ngày")),
            english("fortnight", "fortnight", Greeting("two weeks, from « fourteen nights »", "deux semaines, de « quatorze nuits »", "hai tuần, gốc là 14 đêm")),
        ], story: Greeting(
            "Nobody is sure why. One explanation is that you count both the first day and the last: Monday to the next Monday makes eight, and one more week makes fifteen.",
            "On ne sait pas au juste pourquoi. Une explication : on compterait le premier jour et le dernier. De lundi à lundi, cela fait huit, et une semaine de plus, quinze.",
            "Không ai chắc vì sao. Có người giải thích là đếm cả ngày đầu lẫn ngày cuối: từ thứ Hai đến thứ Hai tuần sau là tám ngày, thêm một tuần nữa là mười lăm."
        )),
        GreetingNote("poisson", [
            french("poisson", "poisson", Greeting("fish", "l'animal qui nage", "con cá")),
            french("poison", "poison", Greeting("poison", "ce qui empoisonne", "thuốc độc")),
        ], story: Greeting(
            "The ear can tell them apart: a double s is /s/, a single s between two vowels is /z/.",
            "À l'oreille, pas de doute : deux s se disent /s/, un seul entre deux voyelles se dit /z/.",
            "Nghe thì phân biệt được: hai chữ s đọc là /s/, một chữ s đứng giữa hai nguyên âm đọc là /z/."
        )),
        GreetingNote("chauve", [
            french("chauve-souris", "chauve-souris", Greeting("bat", "le petit animal volant de la nuit", "con dơi")),
            french("chauve", "chauve", Greeting("bald", "sans cheveux", "hói")),
            french("souris", "souris", Greeting("mouse", "le petit rongeur", "con chuột")),
        ], story: Greeting(
            "The name is over a thousand years old and its origin is still debated. It probably does mean « bald mouse », though some think it began with an old word for an owl.",
            "Le nom a plus de mille ans et son origine reste discutée. C'est sans doute bien « chauve », mais certains y voient un vieux mot pour la chouette.",
            "Tên này đã có từ hơn nghìn năm, gốc vẫn còn bàn cãi. Có lẽ đúng là « chuột hói », nhưng có người cho rằng ban đầu là một từ cổ chỉ con cú."
        )),
        GreetingNote("escalier", [
            french("l'esprit de l'escalier", "esprit", Greeting("thinking of the perfect reply too late", "trouver la bonne réponse trop tard", "nghĩ ra câu đáp hay khi đã quá muộn")),
            french("esprit", "esprit", Greeting("mind, wit", "l'intelligence, l'humour", "trí óc, sự hóm hỉnh")),
            french("escalier", "escalier", Greeting("stairs", "ce qui mène à l'étage", "cầu thang")),
        ], story: Greeting(
            "The idea is from the writer Diderot, in the 18th century: caught out by a remark, he only found his answer at the bottom of the stairs.",
            "L'idée vient de Diderot, au XVIIIe siècle : pris de court, il ne retrouvait ses moyens qu'au bas de l'escalier.",
            "Ý này là của nhà văn Diderot, thế kỷ 18: bị người ta nói một câu đến cứng họng, ông chỉ hoàn hồn khi đã xuống đến chân cầu thang."
        )),
        GreetingNote("crayon", [
            english("crayon", "crayon", Greeting("a stick of coloured wax", "le crayon de cire", "bút sáp màu")),
            french("crayon", "crayon", Greeting("pencil", "ce qui écrit et s'efface", "bút chì")),
            english("pencil", "pencil", Greeting("what the French call a « crayon »", "le crayon à papier", "bút chì")),
        ], story: Greeting(
            "English borrowed the word from French. Its root is « craie », chalk.",
            "L'anglais a emprunté le mot au français. Il vient de « craie ».",
            "Tiếng Anh mượn từ này của tiếng Pháp. Gốc của nó là « craie », viên phấn."
        )),
        GreetingNote("sept", [
            english("September", "September", Greeting("the ninth month", "septembre", "tháng Chín")),
            french("sept", "sept", Greeting("seven", "le chiffre 7", "số bảy")),
        ], story: Greeting(
            "The early Roman calendar began in March, so this was month seven. « October », « November » and « December » are eight, nine and ten.",
            "Le vieux calendrier romain commençait en mars : c'était donc le septième mois. Octobre, novembre et décembre disent huit, neuf et dix.",
            "Lịch La Mã thời xưa bắt đầu từ tháng Ba, nên tháng này đứng thứ bảy. « October », « November », « December » cũng vậy: tám, chín, mười."
        )),
        GreetingNote("court", [
            vietnamese("ngắn, dài", "ngắn", Greeting("« ngắn », short, has four letters, « dài », long, has three", "« ngắn », court, a quatre lettres, « dài », long, en a trois", "bốn chữ cái, ba chữ cái")),
            english("short, long", "short", Greeting("five letters, four letters", "cinq lettres, quatre lettres", "năm chữ cái, bốn chữ cái")),
            french("court, long", "court", Greeting("five letters, four letters", "cinq lettres, quatre lettres", "năm chữ cái, bốn chữ cái")),
        ], story: Greeting(
            "Pure chance, but it happens in all three.",
            "C'est un hasard, mais les trois langues y ont droit.",
            "Chỉ là tình cờ, nhưng cả ba thứ tiếng đều bị."
        )),
    ]
}
