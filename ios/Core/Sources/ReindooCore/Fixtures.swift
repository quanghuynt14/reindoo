import Foundation

/// Des mondes de départ, pour le CLI, les tests et les aperçus.
/// Aucun ne touche le réseau.
public enum Fixture: String, Sendable, CaseIterable {
    /// Un petit lexique, pas de passé.
    case sample
    /// Le même, avec un historique.
    case returning

    /// Quelques lignes au format du dépôt `dictionnaire` : assez pour couvrir
    /// la vedette, la forme fléchie ambiguë, le renvoi, et l'accent oublié.
    /// Les lignes vietnamiennes sont celles du vrai lexique, abrégées : un mot
    /// tapé sans accents (« an »), un « đ », l'autre place du ton (« hoà »),
    /// et des sens que seul le Wiktionnaire anglais donne, marqués [EN].
    public static let sampleNDJSON = #"""
    {"_collection":"dictionary","word":"aller","sourceLanguage":"french","targetLanguage":"vietnamese","translated":"đi","rank":980,"ipa":["/a.le/"],"wiki":"https://vi.wiktionary.org/wiki/aller","derived":["allée","s'en aller"],"explains":[{"explain":"Đi, di chuyển từ nơi này đến nơi khác.","synonyms":["se rendre"],"antonyms":["venir","rester"],"exampleSentences":[{"sourceSentence":"Je vais à l'école.","targetTranslation":"Tôi đi học."}]},{"explain":"Hợp, vừa.","synonyms":["convenir"],"antonyms":[],"exampleSentences":[{"sourceSentence":"Cette robe te va bien.","targetTranslation":"Cái váy này hợp với bạn."}]},{"explain":"(Động từ) [EN] to go; to move","synonyms":[],"antonyms":[],"exampleSentences":[{"sourceSentence":"Je vais à Paris.","targetTranslation":"I'm going to Paris."}]},{"explain":"(Động từ) [EN] to be (of health)","synonyms":[],"antonyms":[],"exampleSentences":[]},{"explain":"(Động từ) [EN] To go. Usage notes: rare in this sense","synonyms":[],"antonyms":[],"exampleSentences":[]}]}
    {"_collection":"dictionary","word":"allier","sourceLanguage":"french","targetLanguage":"vietnamese","translated":"kết hợp","rank":310,"ipa":["/a.lje/"],"explains":[{"explain":"Kết hợp, liên kết.","synonyms":["unir"],"antonyms":[],"exampleSentences":[]}]}
    {"_collection":"dictionary","word":"allée","sourceLanguage":"french","targetLanguage":"vietnamese","translated":"lối đi","rank":420,"ipa":["/a.le/"],"explains":[{"explain":"Lối đi, đường có hàng cây.","synonyms":[],"antonyms":[],"exampleSentences":[]}]}
    {"_collection":"dictionary","word":"allumer","sourceLanguage":"french","targetLanguage":"vietnamese","translated":"bật, thắp","rank":510,"explains":[{"explain":"Bật (đèn), thắp (lửa).","synonyms":[],"antonyms":["éteindre"],"exampleSentences":[]}]}
    {"_collection":"dictionary","word":"élève","sourceLanguage":"french","targetLanguage":"vietnamese","translated":"học sinh","rank":700,"ipa":["/e.lɛv/"],"explains":[{"explain":"Học sinh, học trò.","synonyms":["écolier"],"antonyms":[],"exampleSentences":[]}],"memo":{"origin":"Từ động từ *élever*, **nâng lên, nuôi dạy**.","tip":"Người được nâng lên.","related":"  "}}
    {"_collection":"dictionary","word":"élever","sourceLanguage":"french","targetLanguage":"vietnamese","translated":"nuôi, nâng lên","rank":640,"explains":[{"explain":"Nuôi dạy; nâng lên.","synonyms":[],"antonyms":["abaisser"],"exampleSentences":[]}]}
    {"_collection":"dictionary","word":"venir","sourceLanguage":"french","targetLanguage":"vietnamese","translated":"đến","rank":960,"explains":[{"explain":"Đến, tới.","synonyms":["arriver"],"antonyms":["aller"],"exampleSentences":[]}]}
    {"_collection":"dictionary","word":"Paris","sourceLanguage":"french","targetLanguage":"vietnamese","translated":"Paris","rank":300,"explains":[{"explain":"Thủ đô nước Pháp.","synonyms":[],"antonyms":[],"exampleSentences":[]}]}
    {"_collection":"dictionary","word":"pari","sourceLanguage":"french","targetLanguage":"vietnamese","translated":"sự đánh cuộc","rank":200,"explains":[{"explain":"Sự đánh cuộc.","synonyms":[],"antonyms":[],"exampleSentences":[]}]}
    {"_collection":"dictionary","word":"former","sourceLanguage":"french","targetLanguage":"vietnamese","translated":"tạo thành, hình thành","rank":450,"ipa":["/fɔʁ.me/"],"explains":[{"explain":"Tạo thành, hình thành.","synonyms":[],"antonyms":[],"exampleSentences":[]}]}
    {"_collection":"dictionary","word":"forme","sourceLanguage":"french","targetLanguage":"vietnamese","translated":"hình dạng","rank":460,"ipa":["/fɔʁm/"],"explains":[{"explain":"Hình dạng, hình thức.","synonyms":[],"antonyms":[],"exampleSentences":[]}]}
    {"_collection":"dictionary_forms","form":"allions","sourceLanguage":"french","lemmas":["allier","aller"]}
    {"_collection":"dictionary_forms","form":"vais","sourceLanguage":"french","lemmas":["aller"]}
    {"_collection":"dictionary_forms","form":"élève","sourceLanguage":"french","lemmas":["élever"]}
    {"_collection":"dictionary","word":"go","sourceLanguage":"english","targetLanguage":"vietnamese","translated":"đi","rank":990,"ipa":["/ɡəʊ/","/ɡoʊ/"],"explains":[{"explain":"Đi, đi đến.","synonyms":["move"],"antonyms":["come","stay"],"exampleSentences":[{"sourceSentence":"Let's go home.","targetTranslation":"Về nhà thôi."}]}]}
    {"_collection":"dictionary","word":"went","sourceLanguage":"english","targetLanguage":"vietnamese","translated":"quá khứ của go","rank":400,"explains":[{"explain":"(Động từ) quá khứ của go.","synonyms":[],"antonyms":[],"exampleSentences":[]}]}
    {"_collection":"dictionary","word":"gone","sourceLanguage":"english","targetLanguage":"vietnamese","translated":"đã đi","rank":380,"explains":[{"explain":"Đã đi, đã mất.","synonyms":[],"antonyms":[],"exampleSentences":[]}]}
    {"_collection":"dictionary_forms","form":"went","sourceLanguage":"english","lemmas":["go"]}
    {"_collection":"dictionary_forms","form":"goes","sourceLanguage":"english","lemmas":["go"]}
    {"_collection":"dictionary","word":"ăn","sourceLanguage":"vietnamese","targetLanguage":"french","translated":"Manger / Bénéficier (d’un avantage) / Valoir","explains":[{"explain":"(Verbe) Manger.","synonyms":[],"antonyms":[],"exampleSentences":[]},{"explain":"(Verbe) Consommer.","synonyms":[],"antonyms":[],"exampleSentences":[]},{"explain":"(Verbe) Absorber.","synonyms":[],"antonyms":[],"exampleSentences":[]}],"ipa":["/an˧˧/"],"wiki":"https://fr.wiktionary.org/wiki/%C4%83n#Vietnamien","rank":29738}
    {"_collection":"dictionary","word":"an","sourceLanguage":"vietnamese","targetLanguage":"french","translated":"En paix, paisible, tranquille, calme","explains":[{"explain":"(Adjectif) En paix, paisible, tranquille, calme.","synonyms":[],"antonyms":[],"exampleSentences":[]},{"explain":"(Adjectif) [EN] calm; peaceful; comfortable; at ease; safe","synonyms":[],"antonyms":[],"exampleSentences":[]}],"ipa":["/an˦/"],"wiki":"https://fr.wiktionary.org/wiki/an#Vietnamien","rank":12812}
    {"_collection":"dictionary","word":"án","sourceLanguage":"vietnamese","targetLanguage":"french","translated":"criminal case / to impede visibility by using the body of something / to camp or station troops in one place","explains":[{"explain":"(Nom) [EN] criminal case","synonyms":[],"antonyms":[],"exampleSentences":[]},{"explain":"(Nom) [EN] sentence (judicial order for punishment)","synonyms":[],"antonyms":[],"exampleSentences":[]},{"explain":"(Nom) [EN] high table with a narrow surface","synonyms":[],"antonyms":[],"exampleSentences":[]}],"ipa":["[ʔaːn˧˦]"],"wiki":"https://en.wiktionary.org/wiki/%C3%A1n#Vietnamese","rank":5997}
    {"_collection":"dictionary","word":"tham nhũng","sourceLanguage":"vietnamese","targetLanguage":"french","translated":"Tracassier et cupide","explains":[{"explain":"(Verbe) Tracassier et cupide.","synonyms":[],"antonyms":[],"exampleSentences":[{"sourceSentence":"quan tham lại nhũng","targetTranslation":"Mandarins cupides et scribes tracassiers."}]},{"explain":"(Verbe) [EN] to be corrupt, to engage in corrupt practices","synonyms":[],"antonyms":[],"exampleSentences":[{"sourceSentence":"quan chức tham nhũng","targetTranslation":"corrupt official(s)"}]},{"explain":"(Nom) [EN] corruption","synonyms":[],"antonyms":[],"exampleSentences":[{"sourceSentence":"chống tham nhũng","targetTranslation":"to fight corruption"}]}],"ipa":["/tʰam˦.ɲuŋˀ˦˧˥/"],"wiki":"https://fr.wiktionary.org/wiki/tham_nh%C5%A9ng#Vietnamien","rank":17}
    {"_collection":"dictionary","word":"nợ","sourceLanguage":"vietnamese","targetLanguage":"french","translated":"debt / to owe","explains":[{"explain":"(Nom) [EN] debt","synonyms":[],"antonyms":[],"exampleSentences":[]},{"explain":"(Verbe) [EN] to owe","synonyms":[],"antonyms":[],"exampleSentences":[]}],"ipa":["[nəː˧˨ʔ]"],"wiki":"https://en.wiktionary.org/wiki/n%E1%BB%A3#Vietnamese","rank":3020}
    {"_collection":"dictionary","word":"hòa","sourceLanguage":"vietnamese","targetLanguage":"french","translated":"in harmony, without conflict / to mix, to mingle","explains":[{"explain":"(Adjectif) [EN] in harmony, without conflict","synonyms":[],"antonyms":[],"exampleSentences":[]},{"explain":"(Adjectif) [EN] tied; deadlocked; stalemated; at a draw","synonyms":[],"antonyms":[],"exampleSentences":[]},{"explain":"(Verbe) [EN] to mix, to mingle","synonyms":[],"antonyms":[],"exampleSentences":[]}],"ipa":["[hwaː˨˩]"],"wiki":"https://en.wiktionary.org/wiki/h%C3%B2a#Vietnamese","rank":3402}
    {"_collection":"dictionary","word":"đẹp","sourceLanguage":"vietnamese","targetLanguage":"french","translated":"beau, joli / bon","explains":[{"explain":"(Adjectif) beau, joli","exampleSentences":[{"sourceSentence":"Cô ấy đẹp lắm.","targetTranslation":"Elle est très belle.","also":"She is very pretty."}],"note":"Pour un homme, on dit plutôt « đẹp trai ».","source":"reindoo","en":"beautiful, pretty"},{"explain":"(Adjectif) [familier] bon, réussi","source":"reindoo"},{"explain":"(Adjectif) Beau.","synonyms":[],"antonyms":[],"exampleSentences":[]},{"explain":"(Adjectif) [EN] beautiful","synonyms":[],"antonyms":[],"exampleSentences":[]},{"explain":"(Adjectif) [EN] beautiful","synonyms":[],"antonyms":[],"exampleSentences":[]}],"ipa":["[ʔɗɛp̚˧˨ʔ]"],"wiki":"https://fr.wiktionary.org/wiki/%C4%91%E1%BA%B9p#Vietnamien","rank":16033}
    {"_collection":"dictionary_forms","form":"hoà","sourceLanguage":"vietnamese","lemmas":["hòa"],"analysis":"dấu đặt chỗ khác"}
    """#

    /// Neuf verbes du `data/verbs.json` de `conjugaison`, tels quels : ceux du
    /// lexique, les deux auxiliaires, un pronominal (souvenir) et un
    /// défectif (falloir).
    public static let sampleVerbsJSON = #"""
    {"verbs":[
    {"id":"aller","infinitif":"aller","groupe":"3ᵉ groupe","auxiliaire":"être","tenses":{"ind.pres":["vais","vas","va","allons","allez","vont"],"ind.imp":["allais","allais","allait","allions","alliez","allaient"],"ind.ps":["allai","allas","alla","allâmes","allâtes","allèrent"],"ind.fut":["irai","iras","ira","irons","irez","iront"],"cond.pres":["irais","irais","irait","irions","iriez","iraient"],"subj.pres":["aille","ailles","aille","allions","alliez","aillent"],"subj.imp":["allasse","allasses","allât","allassions","allassiez","allassent"],"imper.pres":["va","allons","allez"]},"participe_present":"allant","participe_passe":["allé","allée","allés","allées"]},
    {"id":"allier","infinitif":"allier","groupe":"1ᵉʳ groupe","auxiliaire":"avoir","tenses":{"ind.pres":["allie","allies","allie","allions","alliez","allient"],"ind.imp":["alliais","alliais","alliait","alliions","alliiez","alliaient"],"ind.ps":["alliai","allias","allia","alliâmes","alliâtes","allièrent"],"ind.fut":["allierai","allieras","alliera","allierons","allierez","allieront"],"cond.pres":["allierais","allierais","allierait","allierions","allieriez","allieraient"],"subj.pres":["allie","allies","allie","alliions","alliiez","allient"],"subj.imp":["alliasse","alliasses","alliât","alliassions","alliassiez","alliassent"],"imper.pres":["allie","allions","alliez"]},"participe_present":"alliant","participe_passe":["allié","alliée","alliés","alliées"]},
    {"id":"élever","infinitif":"élever","groupe":"1ᵉʳ groupe","auxiliaire":"avoir","tenses":{"ind.pres":["élève","élèves","élève","élevons","élevez","élèvent"],"ind.imp":["élevais","élevais","élevait","élevions","éleviez","élevaient"],"ind.ps":["élevai","élevas","éleva","élevâmes","élevâtes","élevèrent"],"ind.fut":["élèverai","élèveras","élèvera","élèverons","élèverez","élèveront"],"cond.pres":["élèverais","élèverais","élèverait","élèverions","élèveriez","élèveraient"],"subj.pres":["élève","élèves","élève","élevions","éleviez","élèvent"],"subj.imp":["élevasse","élevasses","élevât","élevassions","élevassiez","élevassent"],"imper.pres":["élève","élevons","élevez"]},"participe_present":"élevant","participe_passe":["élevé","élevée","élevés","élevées"]},
    {"id":"venir","infinitif":"venir","groupe":"3ᵉ groupe","auxiliaire":"être","tenses":{"ind.pres":["viens","viens","vient","venons","venez","viennent"],"ind.imp":["venais","venais","venait","venions","veniez","venaient"],"ind.ps":["vins","vins","vint","vînmes","vîntes","vinrent"],"ind.fut":["viendrai","viendras","viendra","viendrons","viendrez","viendront"],"cond.pres":["viendrais","viendrais","viendrait","viendrions","viendriez","viendraient"],"subj.pres":["vienne","viennes","vienne","venions","veniez","viennent"],"subj.imp":["vinsse","vinsses","vînt","vinssions","vinssiez","vinssent"],"imper.pres":["viens","venons","venez"]},"participe_present":"venant","participe_passe":["venu","venue","venus","venues"]},
    {"id":"avoir","infinitif":"avoir","groupe":"3ᵉ groupe","auxiliaire":"avoir","note":"Auxiliaire. Il sert à former les temps composés de la plupart des verbes — d'où sa présence ici : sans lui, « j'ai fait » ne se conjugue pas.","tenses":{"ind.pres":["ai","as","a","avons","avez","ont"],"ind.imp":["avais","avais","avait","avions","aviez","avaient"],"ind.ps":["eus","eus","eut","eûmes","eûtes","eurent"],"ind.fut":["aurai","auras","aura","aurons","aurez","auront"],"cond.pres":["aurais","aurais","aurait","aurions","auriez","auraient"],"subj.pres":["aie","aies","ait","ayons","ayez","aient"],"subj.imp":["eusse","eusses","eût","eussions","eussiez","eussent"],"imper.pres":["aie","ayons","ayez"]},"participe_present":"ayant","participe_passe":["eu","eue","eus","eues"]},
    {"id":"être","infinitif":"être","groupe":"3ᵉ groupe","auxiliaire":"avoir","note":"L'autre auxiliaire. Il sert aux temps composés des verbes de mouvement et de tous les pronominaux, et à toute la voix passive. Son participe passé « été » est invariable : rien ne s'accorde avec lui.","tenses":{"ind.pres":["suis","es","est","sommes","êtes","sont"],"ind.imp":["étais","étais","était","étions","étiez","étaient"],"ind.ps":["fus","fus","fut","fûmes","fûtes","furent"],"ind.fut":["serai","seras","sera","serons","serez","seront"],"cond.pres":["serais","serais","serait","serions","seriez","seraient"],"subj.pres":["sois","sois","soit","soyons","soyez","soient"],"subj.imp":["fusse","fusses","fût","fussions","fussiez","fussent"],"imper.pres":["sois","soyons","soyez"]},"participe_present":"étant","participe_passe":["été",null,null,null]},
    {"id":"former","infinitif":"former","groupe":"1ᵉʳ groupe","auxiliaire":"avoir","tenses":{"ind.pres":["forme","formes","forme","formons","formez","forment"],"ind.imp":["formais","formais","formait","formions","formiez","formaient"],"ind.ps":["formai","formas","forma","formâmes","formâtes","formèrent"],"ind.fut":["formerai","formeras","formera","formerons","formerez","formeront"],"cond.pres":["formerais","formerais","formerait","formerions","formeriez","formeraient"],"subj.pres":["forme","formes","forme","formions","formiez","forment"],"subj.imp":["formasse","formasses","formât","formassions","formassiez","formassent"],"imper.pres":["forme","formons","formez"]},"participe_present":"formant","participe_passe":["formé","formée","formés","formées"]},
    {"id":"souvenir","infinitif":"souvenir","groupe":"3ᵉ groupe","auxiliaire":"être","pronominal":true,"note":"Verbe essentiellement pronominal : il ne s'emploie qu'avec un pronom réfléchi. On dit « je me souviens » ; la forme nue ne se conjugue pas. Ses temps composés prennent être.","tenses":{"ind.pres":["souviens","souviens","souvient","souvenons","souvenez","souviennent"],"ind.imp":["souvenais","souvenais","souvenait","souvenions","souveniez","souvenaient"],"ind.ps":["souvins","souvins","souvint","souvînmes","souvîntes","souvinrent"],"ind.fut":["souviendrai","souviendras","souviendra","souviendrons","souviendrez","souviendront"],"cond.pres":["souviendrais","souviendrais","souviendrait","souviendrions","souviendriez","souviendraient"],"subj.pres":["souvienne","souviennes","souvienne","souvenions","souveniez","souviennent"],"subj.imp":["souvinsse","souvinsses","souvînt","souvinssions","souvinssiez","souvinssent"],"imper.pres":["souviens","souvenons","souvenez"]},"participe_present":"souvenant","participe_passe":["souvenu","souvenue","souvenus","souvenues"]},
    {"id":"falloir","infinitif":"falloir","groupe":"3ᵉ groupe","auxiliaire":"avoir","note":"Verbe impersonnel. Il ne se conjugue qu'à la troisième personne du singulier, celle du « il » qui ne désigne personne, et il n'a ni impératif ni participe présent.","tenses":{"ind.pres":[null,null,"faut",null,null,null],"ind.imp":[null,null,"fallait",null,null,null],"ind.ps":[null,null,"fallut",null,null,null],"ind.fut":[null,null,"faudra",null,null,null],"cond.pres":[null,null,"faudrait",null,null,null],"subj.pres":[null,null,"faille",null,null,null],"subj.imp":[null,null,"fallût",null,null,null],"imper.pres":[null,null,null]},"participe_present":null,"participe_passe":["fallu",null,null,null]}
    ]}
    """#

    /// Le petit lexique de Reindoo Hán Việt, au format de `make mongo LANG=zh` et
    /// du fichier Việt–Trung. Des caractères simplifiés, leur forme
    /// traditionnelle, du pinyin écrit de plusieurs façons (le champ `ipa`,
    /// ou `pinyin`), une lecture Hán Việt, des homophones (« shi »), un ü, un
    /// sens anglais marqué [EN], une graphie traditionnelle, un exemple avec
    /// son pinyin, et trois mots vietnamiens expliqués en chinois.
    public static let hanSampleNDJSON = #"""
    {"_collection":"dictionary","word":"你好","sourceLanguage":"chinese","targetLanguage":"vietnamese","translated":"xin chào","rank":900,"ipa":["nǐ hǎo"],"hanviet":["nhĩ hảo"],"explains":[{"explain":"(Thán từ) Xin chào.","synonyms":["您好"],"antonyms":[],"exampleSentences":[{"sourceSentence":"你好，我是老师。","targetTranslation":"Xin chào, tôi là giáo viên."}]}]}
    {"_collection":"dictionary","word":"汉语","sourceLanguage":"chinese","targetLanguage":"vietnamese","translated":"tiếng Hán, tiếng Trung Quốc","rank":700,"pinyin":["hànyǔ"],"hanViet":"hán ngữ","traditional":"漢語","variants":["漢語"],"explains":[{"explain":"(Danh từ) Tiếng Hán, tiếng Trung Quốc.","synonyms":[],"antonyms":[],"exampleSentences":[]}]}
    {"_collection":"dictionary","word":"学生","sourceLanguage":"chinese","targetLanguage":"vietnamese","translated":"học sinh","rank":800,"ipa":["xuésheng"],"hanviet":["học sinh"],"traditional":"學生","explains":[{"explain":"(Danh từ) Học sinh.","synonyms":[],"antonyms":[],"exampleSentences":[{"sourceSentence":"我是学生。","targetTranslation":"Tôi là học sinh.","pinyin":"Wǒ shì xuésheng."}]}]}
    {"_collection":"dictionary","word":"是","sourceLanguage":"chinese","targetLanguage":"vietnamese","translated":"là","rank":990,"ipa":["shì"],"hanviet":["thị"],"explains":[{"explain":"(Động từ) Là.","synonyms":[],"antonyms":[],"exampleSentences":[]}]}
    {"_collection":"dictionary","word":"十","sourceLanguage":"chinese","targetLanguage":"vietnamese","translated":"mười","rank":960,"ipa":["shí"],"hanviet":["thập"],"explains":[{"explain":"(Số từ) Mười.","synonyms":[],"antonyms":[],"exampleSentences":[]}]}
    {"_collection":"dictionary","word":"事","sourceLanguage":"chinese","targetLanguage":"vietnamese","translated":"việc","rank":950,"ipa":["shì"],"hanviet":["sự"],"explains":[{"explain":"(Danh từ) Việc, sự việc.","synonyms":[],"antonyms":[],"exampleSentences":[]}]}
    {"_collection":"dictionary","word":"吃","sourceLanguage":"chinese","targetLanguage":"vietnamese","translated":"ăn","rank":970,"ipa":["chī"],"hanviet":["ngật"],"explains":[{"explain":"(Động từ) Ăn.","synonyms":[],"antonyms":[],"exampleSentences":[{"sourceSentence":"我吃米饭。","targetTranslation":"Tôi ăn cơm."}]}]}
    {"_collection":"dictionary","word":"女","sourceLanguage":"chinese","targetLanguage":"vietnamese","translated":"nữ, phụ nữ","rank":600,"ipa":["nǚ"],"hanviet":["nữ"],"explains":[{"explain":"(Danh từ) Nữ, phụ nữ.","synonyms":[],"antonyms":[],"exampleSentences":[]}]}
    {"_collection":"dictionary_forms","form":"漢語","sourceLanguage":"chinese","lemmas":["汉语"]}
    {"_collection":"dictionary_forms","form":"學生","sourceLanguage":"chinese","lemmas":["学生"]}
    {"_collection":"dictionary_forms","form":"hàn yǔ","sourceLanguage":"chinese","lemmas":["汉语"]}
    {"_collection":"dictionary","word":"ăn","sourceLanguage":"vietnamese","targetLanguage":"chinese","translated":"吃","rank":29738,"ipa":["/an˧˧/"],"explains":[{"explain":"(Động từ) 吃","synonyms":[],"antonyms":[],"exampleSentences":[{"sourceSentence":"Tôi ăn cơm.","targetTranslation":"我吃米饭。"}]}]}
    {"_collection":"dictionary","word":"an","sourceLanguage":"vietnamese","targetLanguage":"chinese","translated":"平安","rank":12812,"ipa":["/an˦/"],"explains":[{"explain":"(Tính từ) 平安","synonyms":[],"antonyms":[],"exampleSentences":[]}]}
    {"_collection":"dictionary","word":"học sinh","sourceLanguage":"vietnamese","targetLanguage":"chinese","translated":"学生","rank":5000,"explains":[{"explain":"(Danh từ) 学生","synonyms":[],"antonyms":[],"exampleSentences":[]}]}
    """#

    /// Construit le monde dans un dossier temporaire et rend l'app prête.
    @MainActor
    public func makeApp(ui: UILanguage = .vietnamese, now: (() -> Date)? = nil, edition: Edition = .reindoo) throws -> AppModel {
        // Sans horloge fournie, chaque écriture avance d'une seconde : l'ordre
        // de l'historique ne dépend pas de la vitesse de la machine.
        var clock = Date(timeIntervalSince1970: 1_800_000_000)
        let now = now ?? {
            clock += 1
            return clock
        }
        let directory = FileManager.default.temporaryDirectory
            .appendingPathComponent("reindoo-fixture-\(UUID().uuidString)")
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        let lexiconPath = directory.appendingPathComponent("lexicon.sqlite").path
        _ = try LexiconBuilder.build(ndjson: [edition.sampleNDJSON], verbs: edition.sampleVerbs, to: lexiconPath)

        var tick = 0
        let user = try UserStore(path: ":memory:", now: now, makeID: {
            tick += 1
            return "change-\(tick)"
        })
        if self == .returning, edition == .han {
            try user.remember(WordKey(.chinese, "学生"))
            try user.remember(WordKey(.vietnamese, "ăn"))
            try user.remember(WordKey(.chinese, "你好"))
        } else if self == .returning {
            try user.remember(WordKey(.french, "élève"))
            try user.remember(WordKey(.french, "venir"))
            try user.remember(WordKey(.english, "go"))
            try user.remember(WordKey(.french, "aller"))
        }
        // Un « hasard » qui se répète : l'ordre alphabétique, que ni « récents »
        // ni « anciens » ne donnent.
        // Le tirage des surprises se répète aussi : toujours le milieu.
        return AppModel(
            lexicon: try Lexicon(path: lexiconPath), user: user, copy: Copy(ui), edition: edition,
            shuffle: { words in words.sorted { Text.fold($0.key.word) < Text.fold($1.key.word) } },
            chance: { $0 / 2 },
            hour: { 9 }
        )
    }
}
