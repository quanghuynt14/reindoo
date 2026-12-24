import Foundation

/// Ce que dit l'app quand le champ est vide. Une ligne au hasard, courte,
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
    /// L'explication à ouvrir d'un toucher, pour les lignes qui apprennent un fait.
    let note: String?

    init(_ english: String, _ french: String, _ vietnamese: String, note: String? = nil) {
        self.english = english
        self.french = french
        self.vietnamese = vietnamese
        self.note = note
    }

    func text(_ ui: UILanguage) -> String {
        let line = switch ui {
        case .english: english
        case .french: french
        case .vietnamese: vietnamese
        }
        // Un guillemet ou un « ? » ne passe pas seul à la ligne.
        return ["« ", " »", " ?", " :", " ;"].reduce(line) { text, pair in
            text.replacingOccurrences(of: pair, with: pair.replacingOccurrences(of: " ", with: "\u{00A0}"))
        }
    }

    /// Les lignes du moment, plus celles de toujours. Les jeux entre l'anglais
    /// et le français ne vont qu'à l'édition qui a ces langues.
    static func pool(_ moment: Moment, edition: Edition) -> [Greeting] {
        timed(moment) + always + (edition == .reindoo ? redNose + betweenLanguages : [])
    }

    static func timed(_ moment: Moment) -> [Greeting] {
        switch moment {
        case .morning: [
            Greeting("Lovely morning, I'm guessing. There are no windows in here.", "Belle matinée, je suppose. Il n'y a pas de fenêtre ici.", "Sáng nay trời đẹp. Đoán thế thôi, trong này không có cửa sổ."),
            Greeting("I got up a little before you, to have time to look awake.", "Je me suis levé un peu avant vous, le temps d'avoir l'air réveillé.", "Tôi dậy trước bạn một chút, cho kịp làm ra vẻ tỉnh táo."),
            Greeting("All the words are up. Only « drowsy » asked for five more minutes.", "Tous les mots sont levés. Seul « somnolent » demande cinq minutes de plus.", "Các từ đã dậy cả. Riêng « ngái ngủ » xin thêm năm phút."),
            Greeting("In the morning, anything over four syllables seems a bit much to me.", "Le matin, au-delà de quatre syllabes, je trouve qu'un mot exagère.", "Buổi sáng mà gặp từ quá bốn âm tiết thì hơi quá đáng."),
            Greeting("I've just finished dusting the letter A. I should reach Z by afternoon.", "Je viens d'épousseter la lettre A. Je serai à Z dans l'après-midi.", "Vần A vừa phủi bụi xong. Đến vần Z chắc là chiều."),
            Greeting("I can't make coffee. Looking up « coffee », that I can do.", "Je ne sais pas faire le café. Chercher « café », ça, je sais.", "Tôi không biết pha cà phê. Tra « cà phê » thì tôi làm được."),
            Greeting("I meant to do my morning exercises. I got as far as looking up « stretch ».", "Je voulais faire ma gymnastique du matin. J'en suis resté à la définition.", "Định tập thể dục buổi sáng. Tra xong chữ « tập » thì thôi."),
            Greeting("Today is still nearly new. Help yourself.", "La journée est encore presque neuve. Servez-vous.", "Ngày hôm nay còn mới lắm. Bạn cứ dùng thoải mái."),
            Greeting("Last night I thought of a wonderful greeting. By morning it was gone.", "Hier soir, j'avais trouvé un très beau bonjour. Ce matin, plus rien.", "Tối qua tôi nghĩ ra một câu chào rất hay. Sáng ra quên mất."),
        ]
        case .noon: [
            Greeting("It's lunchtime. The entry for « noodle » is getting crowded.", "C'est l'heure du déjeuner. Il y a foule à la page du mot « nouille ».", "Trưa rồi. Trang có chữ « bún » đang đông khách."),
            Greeting("French « déjeuner », lunch, first meant to stop fasting. Sounds reasonable.", "« Déjeuner », à l'origine, c'est cesser de jeûner. Cela me paraît raisonnable.", "« Déjeuner », bữa trưa, gốc là thôi nhịn đói. Rất hợp lý.", note: "dejeuner"),
            Greeting("Have your lunch first. A dictionary is just as good cold.", "Déjeunez d'abord. Un dictionnaire, c'est aussi bon froid.", "Bạn ăn trưa trước đi. Từ điển để nguội vẫn ngon."),
            Greeting("Around noon even shadows curl up for a rest.", "Vers midi, même les ombres se font petites pour la sieste.", "Buổi trưa, đến cái bóng cũng co lại tìm chỗ nghỉ."),
            Greeting("What to have for lunch? No dictionary has ever solved that one.", "Que manger ce midi ? Aucun dictionnaire n'a jamais su répondre.", "Trưa nay ăn gì, câu đó từ điển nào cũng chịu."),
            Greeting("Softly, please, it's midday. The long words are lying down.", "Parlez doucement, c'est l'heure de la sieste. Les mots longs sont allongés.", "Buổi trưa xin nói khẽ. Mấy từ dài đang ngả lưng."),
            Greeting("Full belly, heavy eyelids. One last word, then a nap.", "Ventre plein, paupières lourdes. Encore un mot, et puis la sieste.", "Căng da bụng, chùng da mắt. Tra nốt từ này rồi ngả lưng."),
        ]
        case .afternoon: [
            Greeting("It's so quiet this afternoon that I heard a full stop drop.", "L'après-midi est si calme que j'ai entendu tomber un point.", "Chiều nay yên đến mức nghe được một dấu chấm rơi."),
            Greeting("I promised to tidy the letter T this afternoon. I now promise tomorrow.", "J'avais promis de ranger la lettre T cet après-midi. Je promets demain.", "Tôi hẹn chiều nay xếp lại vần T. Chiều đến, tôi hẹn mai."),
            Greeting("By afternoon every letter wants to lie down. The tilde already has.", "L'après-midi, toutes les lettres veulent s'allonger. Le tilde l'a déjà fait.", "Tầm chiều, chữ nào cũng muốn nằm. Dấu ngã nằm trước rồi."),
            Greeting("Afternoons suit words in no hurry, like « meander ».", "L'après-midi va bien aux mots sans hâte, comme « flâner ».", "Chiều là giờ của mấy từ không vội, như « thong thả », « la cà »."),
            Greeting("If I had a balcony, I'd spend this afternoon on it, looking thoughtful.", "Si j'avais un balcon, j'y passerais l'après-midi, l'air pensif.", "Chiều thế này mà có cái ban công để đứng nghĩ ngợi thì hay."),
            Greeting("In Vietnamese, « chiều » is afternoon and also to indulge. Ask away.", "En vietnamien, « chiều » veut dire après-midi, et aussi gâter. Demandez donc.", "« Chiều » cũng là chiều chuộng. Bạn muốn tra gì cũng được chiều.", note: "chieu"),
            Greeting("Mornings I'm sharp, evenings I'm deep. Afternoons I'm here.", "Le matin je suis vif, le soir je suis profond. L'après-midi, je suis là.", "Sáng thì tôi sắc sảo, tối thì tôi sâu sắc. Chiều thì tôi ở đây."),
        ]
        case .evening: [
            Greeting("In the evening I leave a light on at the letter Y, in case you drop by.", "Le soir, je laisse une lampe à la lettre V, au cas où vous passeriez.", "Tối đến, đèn ở vần B vẫn để sáng, phòng khi bạn ghé."),
            Greeting("I speak lower in the evening. Even the heavy accents go down gently.", "Le soir, je parle plus bas. Même les accents graves, je les pose doucement.", "Buổi tối nên nói nhỏ. Dấu nặng cũng đặt xuống thật khẽ."),
            Greeting("I've been in alphabetical order all day. Now I'd like to be a bit untidy.", "Toute la journée, j'ai suivi l'ordre alphabétique. Ce soir, je me décoiffe.", "Cả ngày đứng đúng thứ tự chữ cái. Tối rồi, cho lộn xộn một tí."),
            Greeting("One new word remembered today is already a profit. Time to rest.", "Un mot nouveau retenu aujourd'hui, c'est déjà ça de gagné. Repos.", "Cả ngày nhớ được một từ mới là lãi rồi. Nghỉ thôi."),
            Greeting("I was going to tell you about my day. Mostly I stood still.", "Je voulais vous raconter ma journée. Je suis surtout resté debout.", "Tôi định kể bạn nghe chuyện hôm nay. Mà cả ngày tôi đứng yên."),
            Greeting("In the evening every word sounds deeper. Even « colander ».", "Le soir, tous les mots semblent plus profonds. Même « passoire ».", "Buổi tối, từ nào nghe cũng sâu xa hơn. Kể cả « cái rổ »."),
            Greeting("It's evening. Leave the hard words for tomorrow. They won't run away.", "C'est le soir. Les mots difficiles attendront demain, ils ne fuiront pas.", "Tối rồi. Từ nào khó quá thì để mai, nó không chạy đâu."),
            Greeting("The three languages are telling jokes tonight. I translate, and nobody laughs.", "Les trois langues se racontent des blagues ce soir. Je traduis. Silence.", "Tối nay ba thứ tiếng kể chuyện cười. Dịch xong thì hết cười."),
            Greeting("Did you hear a word today and not get the chance to ask?", "Un mot entendu aujourd'hui, et pas eu le temps de demander ?", "Hôm nay có từ nào nghe được mà chưa kịp hỏi không?"),
        ]
        case .night: [
            Greeting("When you're tired of counting sheep, there are always words.", "Quand on est las de compter les moutons, il reste les mots.", "Đếm cừu chán rồi thì đếm từ."),
            Greeting("At this time of night, only the dictionary is still open.", "À cette heure de la nuit, il n'y a plus que le dictionnaire d'ouvert.", "Đêm thế này, chỉ còn từ điển là mở cửa."),
            Greeting("A sleepless night is a white night, in French and in Vietnamese.", "Une nuit blanche est blanche en vietnamien aussi.", "Thức trắng đêm, người Pháp cũng gọi là đêm trắng.", note: "blanche"),
            Greeting("At this hour it's just you, me and a question mark that can't sleep.", "À cette heure, il n'y a plus que vous, moi et un point d'interrogation.", "Giờ này chỉ còn bạn, tôi và một dấu hỏi chưa ngủ."),
            Greeting("Nobody needs a reason to look up a word at night. I won't ask.", "Un mot cherché la nuit se passe d'explication. Je ne demande rien.", "Tra từ giữa đêm thì không cần lý do. Không ai hỏi đâu."),
            Greeting("On a night this quiet, even turning a page calls for tiptoes.", "Par une nuit si calme, on tourne les pages sur la pointe des pieds.", "Đêm yên thế này, lật trang cũng phải rón rén."),
            Greeting("Owls stay up because they're owls. I'm just in the middle of a page.", "Le hibou veille parce qu'il est hibou. Moi, je finis ma page.", "Cú thức vì nó là cú. Tôi thức vì đang đọc dở."),
            Greeting("Can't sleep? Try a grammar book. Nobody makes it past page two.", "Pour dormir, essayez la grammaire. Personne ne dépasse la page deux.", "Khó ngủ thì đọc ngữ pháp. Chưa ai qua nổi trang hai."),
        ]
        }
    }

    static let always: [Greeting] = [
        Greeting("Go ahead and forget. I'll remember it for you.", "Oubliez tranquillement, je m'en souviens pour vous.", "Bạn cứ quên đi, để tôi nhớ hộ."),
        Greeting("My antlers are for hanging new words on. Coats are fine too.", "Mes bois servent à accrocher les mots nouveaux. Les manteaux aussi.", "Cặp gạc của tôi để treo từ mới. Treo áo khoác cũng được."),
        Greeting("A small typo is fine. I'm used to guessing.", "Une petite faute, ce n'est rien. J'ai l'habitude de deviner.", "Gõ sai một chút cũng được. Tôi đoán quen rồi."),
        Greeting("No connection? I'm still here. I don't go out much.", "Sans réseau, je suis là quand même. Je sors peu.", "Không có mạng tôi vẫn ở đây. Tôi vốn ít đi đâu."),
        Greeting("Leave the accents out if you like. I pick them up as I go.", "Laissez tomber les accents. Je passe derrière et je ramasse.", "Bạn cứ gõ không dấu. Dấu rơi ở đâu, có người nhặt ở đó."),
        Greeting("I know a lot of words. I'm still bad at small talk.", "Je connais beaucoup de mots. Pour engager la conversation, c'est autre chose.", "Tôi biết nhiều từ, nhưng khoản bắt chuyện thì vẫn kém."),
        Greeting("I'm fond of the word « glimmer ». It lights up as you say it.", "J'aime bien le mot « scintiller ». Il s'allume quand on le dit.", "Chữ « lấp lánh » đọc lên đã thấy sáng rồi."),
        Greeting("I argued with a thesaurus. It kept saying what I'd said, differently.", "Je me suis disputé avec un dictionnaire des synonymes. Il reformulait tout.", "Tôi vừa cãi nhau với từ điển đồng nghĩa. Nó toàn nói lại ý tôi."),
        Greeting("Some words I can define but still can't do. « Relax », for one.", "Je sais définir des mots que je ne sais pas faire. « Se détendre », par exemple.", "Có những từ hiểu nghĩa rồi mà vẫn chưa làm được. Như « kệ »."),
        Greeting("« Et cetera » is what I say when I run out of ideas. Et cetera.", "« Et cetera », c'est ce que je dis quand je n'ai plus d'idées. Et cetera.", "« Vân vân » là từ để dùng khi hết ý. Vân vân."),
        Greeting("This dictionary reads like a novel. Rather a lot of characters, though.", "Ce dictionnaire se lit comme un roman. Il y a juste beaucoup de personnages.", "Từ điển này đọc như tiểu thuyết. Chỉ có nhân vật hơi đông."),
        Greeting("I came in here to do something. You wouldn't happen to know what?", "J'étais venu ici pour faire quelque chose. Vous ne sauriez pas quoi ?", "Tôi vào đây định làm gì ấy nhỉ. Bạn có nhớ không?"),
        Greeting("I haven't broken anything so far today. You've come at a good time.", "Je n'ai encore rien cassé aujourd'hui. Vous tombez bien.", "Hôm nay tôi chưa làm hỏng gì. Bạn đến đúng lúc."),
        Greeting("Commas are where I stop for a glass of water.", "La virgule, c'est là que je m'arrête boire un verre d'eau.", "Dấu phẩy là chỗ để dừng lại uống nước."),
        Greeting("The words you've seen are all in History. I make no comment.", "Les mots que vous avez vus sont dans l'Historique. Je ne commente pas.", "Từ nào bạn xem rồi đều nằm trong Lịch sử. Tôi không bình luận."),
        Greeting("If I go quiet, I'm only choosing my words.", "Si je me tais, c'est que je cherche mes mots.", "Thấy tôi im thì cứ hiểu là tôi đang lựa lời."),
        Greeting("I hear there are things out there in no alphabetical order. How odd.", "Il paraît que dehors, les choses ne sont pas par ordre alphabétique.", "Nghe nói ngoài kia có những thứ không xếp theo vần. Lạ thật."),
        Greeting("I'm learning to whistle. So far all I get is the letter « u ».", "J'apprends à siffler. Pour l'instant, il ne sort que la lettre « u ».", "Tôi đang tập huýt sáo. Đến giờ mới ra được chữ « u »."),
        Greeting("I've adopted a semicolon. Nobody else seemed to want it.", "J'ai adopté un point-virgule. Personne n'en voulait plus.", "Tôi nuôi một dấu chấm phẩy. Bỏ ngoài kia thì tội nó."),
        Greeting("I have a lot to say about the word « okay ». But okay.", "J'aurais beaucoup à dire sur le mot « bon ». Mais bon.", "Tôi có nhiều ý kiến về chữ « ừ ». Nhưng thôi, ừ."),
        Greeting("Learn a new word, and the next day it turns up everywhere.", "On apprend un mot, et le lendemain on le croise partout.", "Vừa học một từ mới, hôm sau đi đâu cũng gặp nó."),
        Greeting("You look for one word and wander off to three others. It happens here.", "On cherche un mot, on se perd dans trois autres. C'est courant, ici.", "Tìm một từ, lạc sang ba từ khác. Chuyện thường ở đây."),
        Greeting("I put the word « keys » somewhere safe. Now I can't find it.", "J'ai si bien rangé le mot « clés » que je ne le retrouve plus.", "Chữ « chìa khóa » cất kỹ quá, giờ tìm chưa ra."),
        Greeting("You look it up, forget it, look it up again. That's how it sticks.", "On cherche, on oublie, on cherche encore. C'est ainsi qu'on retient.", "Tra xong lại quên, quên xong lại tra. Thế rồi cũng thuộc."),
        Greeting("The words nobody looks up have done nothing wrong. Visit one some day.", "Les mots que personne ne cherche n'ont rien fait de mal. Passez les voir.", "Mấy từ ít người tra có làm gì sai đâu. Ghé chúng một lần đi."),
        Greeting("I once said « sofa » when I meant « couch ». I got away with it.", "Un jour, j'ai dit « chocolatine » par erreur. Il paraît que ça se dit.", "Có lần tôi gọi nhầm « thìa » là « muỗng ». Hóa ra cũng đúng."),
    ]

    /// Le nez est rouge sur ce logo-ci, à l'encre sur celui de l'édition Hán.
    static let redNose: [Greeting] = [
        Greeting("My nose is red from too much reading.", "J'ai le nez rouge à force de lire.", "Mũi tôi đỏ vì đọc nhiều quá."),
        Greeting("You can ask me any word. I don't blush, it's only my nose.", "Demandez-moi n'importe quel mot. Je ne rougis pas, c'est mon nez.", "Từ nào bạn cũng hỏi được. Tôi không đỏ mặt, chỉ đỏ mũi."),
    ]

    /// Chaque ligne dit une chose vraie : la vérifier avant d'en ajouter une.
    static let betweenLanguages: [Greeting] = [
        Greeting("« Pain » hurts in English. In French you can eat it.", "« Pain » fait mal en anglais. En français, il se mange.", "« Pain » tiếng Anh thì đau, tiếng Pháp thì ăn được.", note: "pain"),
        Greeting("Stood up? In Vietnam you've been sent up a tree. In France, left a rabbit.", "En France, on vous pose un lapin. Au Vietnam, on vous envoie dans un arbre.", "Người Việt cho nhau leo cây. Người Pháp thì đặt một con thỏ.", note: "lapin"),
        Greeting("In heavy rain, English drops cats and dogs. French drops ropes.", "Quand il pleut fort, l'anglais lâche chiens et chats, le français des cordes.", "Mưa to, trời Anh rơi chó mèo, trời Pháp rơi dây thừng.", note: "pluie"),
        Greeting("To say 97, the French go four times twenty, plus seventeen.", "Pour dire 97, en France, on compte quatre fois vingt, plus dix-sept.", "Để nói 97, người Pháp lấy bốn lần hai mươi cộng mười bảy.", note: "97"),
        Greeting("An English « library » lends you books. A French « librairie » sells them.", "La « library » anglaise prête des livres. La « librairie » préfère les vendre.", "« Library » Anh cho mượn sách, « librairie » Pháp thì bán.", note: "library"),
        Greeting("English waits for pigs to fly, French for hens to grow teeth. Any day now.", "Jamais ? En français, les poules ont des dents. En anglais, les cochons volent.", "Ta đợi chạch đẻ ngọn đa, người Pháp đợi gà mọc răng. Còn lâu.", note: "poules"),
        Greeting("« Oiseau », the French bird, has swallowed a, e, i, o and u.", "L'« oiseau » a avalé cinq voyelles : a, e, i, o, u. Il vole quand même.", "« Oiseau » là con chim nuốt đủ năm nguyên âm a, e, i, o, u.", note: "oiseau"),
        Greeting("« Queue » sounds just like the letter Q. The other four are waiting in line.", "L'anglais « queue » se dit comme la lettre Q. Les quatre autres font la queue.", "Tiếng Anh đọc « queue » y như chữ Q. Bốn chữ sau đứng xếp hàng.", note: "queue"),
        Greeting("« Le livre » is a book. « La livre » is a pound. Mind your articles.", "« Le livre » se lit, « la livre » se pèse. Tout tient à l'article.", "Đổi « le » thành « la », quyển « livre » hóa thành nửa cân.", note: "livre"),
        Greeting("English « attend » means you're there. French « attendre », you're waiting.", "« Attend » en anglais, on y est. « Attendre » en français, pas encore.", "« Attend » Anh là đến dự, « attendre » Pháp là chờ. Dễ lỡ hẹn.", note: "attend"),
        Greeting("French ducks say « coin coin », English ones « quack ». They seem to manage.", "Le canard anglais dit « quack », le français « coin coin ». Ils s'arrangent.", "Vịt Việt kêu cạp cạp, vịt Pháp « coin coin ». Chắc vẫn hiểu nhau.", note: "canard"),
        Greeting("In French, « avocat » is an avocado or a lawyer. Order carefully.", "« Avocat » : l'un plaide, l'autre se mange. Commandez avec soin.", "Ở Pháp, quả bơ và luật sư cùng tên « avocat ». Gọi món cho kỹ.", note: "avocat"),
        Greeting("The French call a potato an apple of the earth. Best not to bite one.", "« Pomme de terre » : le vietnamien n'y voit aucune pomme, et l'anglais non plus.", "Khoai tây, người Pháp gọi là táo của đất. Đừng cắn thử.", note: "patate"),
        Greeting("« Beefsteak » became French « bifteck », then « bít tết ». Still tender.", "« Beefsteak », puis « bifteck », puis « bít tết » au Vietnam. Toujours tendre.", "« Bít tết » từ Anh ghé Pháp rồi mới sang ta. Đi xa mà vẫn mềm.", note: "bifteck"),
        Greeting("« Dandelion » comes from « dent de lion », lion's tooth. Such a gentle flower.", "L'anglais « dandelion » vient de « dent de lion ». Une fleur si douce, pourtant.", "Bồ công anh, « dandelion », gốc là răng sư tử. Hoa hiền thế mà.", note: "dandelion"),
        Greeting("In Vietnamese, sky and leaves are both « xanh ». English makes you choose.", "En vietnamien, le ciel et les feuilles sont « xanh ». Bleu ou vert, on devine.", "Trời xanh, lá xanh. Tiếng Anh cứ bắt chọn « blue » hay « green ».", note: "xanh"),
        Greeting("English says « you » to everyone. Vietnamese needs to know your age first.", "L'anglais dit « you » à tous. Le vietnamien demande d'abord votre âge.", "Tiếng Anh gọi ai cũng « you ». Tiếng Việt phải hỏi tuổi trước đã.", note: "you"),
        Greeting("The hat in « forêt » keeps the place of a lost s. English « forest » kept it.", "Le chapeau de « forêt » garde la place d'un s parti. L'anglais l'a gardé.", "« Forêt » đội mũ để nhớ chữ s đã mất. « Forest » thì vẫn còn.", note: "foret"),
        Greeting("In French, to overcomplicate is to look for noon at two in the afternoon.", "« Chercher midi à quatorze heures » : à treize heures, c'était encore permis.", "Ai hay làm rắc rối, người Pháp bảo là tìm buổi trưa lúc 14 giờ.", note: "midi"),
        Greeting("When baffled, the English say it's Greek. The French say it's Chinese.", "Quand on n'y comprend rien, c'est du chinois. Pour les Anglais, c'est du grec.", "Không hiểu gì, Anh đổ cho tiếng Hy Lạp, Pháp đổ cho tiếng Trung.", note: "grec"),
        Greeting("Easy things are a piece of cake in English. In Vietnamese, they're candy.", "Quand c'est facile, c'est du gâteau. En vietnamien, c'est un bonbon.", "Việc dễ, người Việt ví như ăn kẹo, người Anh ví như ăn bánh.", note: "gateau"),
        Greeting("Slipping away unseen is « French leave » in English. The French say English.", "On file à l'anglaise. Les Anglais, eux, appellent cela « French leave ».", "Lẻn về không chào: Anh bảo kiểu Pháp, Pháp bảo kiểu Anh.", note: "anglaise"),
        Greeting("Vietnamese has « lúa », « thóc », « gạo », « cơm ». English says « rice ».", "« Lúa », « thóc », « gạo », « cơm ». En français, tout cela, c'est du riz.", "Lúa, thóc, gạo, cơm. Tiếng Anh gọi hết là « rice ».", note: "riz"),
        Greeting("« Window » began as « wind eye ». Whoever named it was having a good day.", "L'anglais « window » vient de « l'œil du vent ». Bien trouvé.", "« Window » gốc là « mắt của gió ». Ai đặt tên mà khéo thế.", note: "window"),
        Greeting("The French for « walkie-talkie » is « talkie-walkie ». It still works.", "L'anglais dit « walkie-talkie », le français « talkie-walkie ». On s'entend.", "Bộ đàm, Anh gọi « walkie-talkie », Pháp gọi « talkie-walkie ».", note: "talkie"),
        Greeting("The French call two weeks fifteen days. I've counted again.", "Deux semaines, en français, font « quinze jours ». J'ai recompté.", "Người Pháp gọi hai tuần là mười lăm ngày. Tôi đếm lại rồi.", note: "quinze"),
        Greeting("« Poisson » is French for fish. Lose one s and it's « poison ».", "« Poisson », « poison » : au restaurant, vérifiez bien les deux s.", "« Poisson » tiếng Pháp là cá. Rơi một chữ s là thành thuốc độc.", note: "poisson"),
        Greeting("« Chauve-souris », French for bat, reads as « bald mouse ». No complaints yet.", "La « chauve-souris » n'est ni chauve ni souris. Elle ne s'est jamais plainte.", "Con dơi, người Pháp gọi là chuột hói. Nó chưa thấy phàn nàn.", note: "chauve"),
        Greeting("The perfect reply, once you've left. The French call it staircase wit.", "« L'esprit de l'escalier » : ma meilleure repartie m'attend toujours en bas.", "Ra về mới nghĩ ra câu đáp, Pháp gọi là « trí khôn cầu thang ».", note: "escalier"),
        Greeting("Ask for a « crayon ». In English you get wax, in French a pencil.", "Demandez un « crayon » : un Anglais tend de la cire, un Français une mine.", "Mượn « crayon », người Anh đưa bút sáp, người Pháp đưa bút chì.", note: "crayon"),
        Greeting("There's a Latin seven hiding in « September », the ninth month. I don't ask.", "Il y a « sept » dans « septembre », le neuvième mois. Je n'ai rien dit.", "« September » gốc là số bảy, mà lại là tháng chín. Tôi chịu.", note: "sept"),
        Greeting("The word « short » is longer than the word « long ». In French too.", "Le mot « court » est plus long que le mot « long ». En anglais aussi.", "Chữ « ngắn » dài hơn chữ « dài ». Tiếng Anh, tiếng Pháp cũng vậy.", note: "court"),
    ]
}
