#if APP_SANDBOX
import Foundation

/// The words of the App Store screenshots: posts as people write them, in each
/// language of the listing. Nobody wrote them, and the usernames were free on X
/// on 28 December 2026. The same fourteen in all of them, by what they are.
nonisolated struct SandboxStorePost: Sendable {
    enum Role: String, Sendable, CaseIterable {
        case selfie, focus, cat, group, coffee, friday, toast, long, cats, worries, plans, sky, hardware, accordion
    }

    let role: Role
    /// Which of `people`, from 0. The same one has the same picture in every language.
    let author: Int
    let text: String

    struct Voice: Sendable {
        let people: [(name: String, handle: String)]
        let posts: [SandboxStorePost]
        /// The sentence of the long one that's kept.
        let phrase: String
        /// Around the post in X: the title, and what goes after the date.
        let title: String, date: String
        /// What else goes around the first post in the before and after: X's button to follow,
        /// its box to answer, and what `people` 6 and 7 answered.
        let follow: String, answer: String, replies: [String]
    }

    private init(_ role: Role, _ author: Int, _ text: String) { (self.role, self.author, self.text) = (role, author, text) }

    static func voice(_ language: String) -> Voice {
        guard let found = voices[language] else { fatalError("[sandbox] there are no posts in «\(language)»") }
        return found
    }

    private static let voices: [String: Voice] = [
        "en": Voice(
            people: [
                ("nora", "noranotnow_7"), ("dev", "devnotthejob"), ("theo", "theok_offline"), ("june", "junebyaccident"), ("Sam Whitlock", "samwhitlock_88"), ("Mira", "mira_eatssoup"),
                ("callum", "callumprobably"), ("Ana", "anapostslate"), ("the group chat", "groupchat_ofc"), ("ollie 🌱", "olliewithplants"),
            ],
            posts: [
                .init(.selfie, 3, "opened the camera to take a picture of my lunch and it was in selfie mode"),
                .init(.focus, 0, "put my phone in the other room so I could focus. anyway, I live in the other room now"),
                .init(.cat, 9, "he doesn’t live here. he just has meetings on this wall"),
                .init(.group, 8, "we’ve been planning this dinner since october. there are 214 messages and no restaurant"),
                .init(.coffee, 5, "First coffee of the day without looking at my email. I feel like a king."),
                .init(.friday, 1, "me checking if it’s friday yet"),
                .init(.toast, 6, "the second slice of toast is better because by then you know what you’re doing"),
                .init(.long, 4, """
                    My grandfather fixed radios for forty years. I once asked him what the trick was.

                    He said there wasn’t one. Half of them came in with nothing wrong: someone had turned a knob too far, got nervous and put the thing in a closet.

                    He’d turn it back, leave it playing all afternoon to be sure, and charge them for the afternoon.

                    Most things aren’t broken, somebody just got scared and stopped touching them.

                    I’m 38 and I think about that every time I open a settings menu.
                    """),
                .init(.cats, 6, "my aunt: “I only have a couple of cats”"),
                .init(.worries, 3, "sent “no worries!” with several worries"),
                .init(.plans, 2, "when I say “we should hang out soon” and they ask which day"),
                .init(.sky, 7, "The sky did this and not one person at the bus stop looked up."),
                .init(.hardware, 1, "The guy at the hardware store asked what I was building and I said “confidence”. He sold me the wrong screws."),
                .init(.accordion, 5, "day 3 of learning the accordion. the neighbors would like me to have other hobbies #accordion"),
            ],
            phrase: "Most things aren’t broken, somebody just got scared and stopped touching them.",
            title: "Post", date: "6:42 PM · Dec 23, 2026 · 48.2K Views",
            follow: "Follow", answer: "Post your reply", replies: ["mine does it every single time", "this is me on every video call"]
        ),
        "es": Voice(
            people: [
                ("nuria", "nuriaahorano"), ("dani", "danielotro_"), ("teo", "teo_sinwifi"), ("paula", "pauladesiesta"), ("Samu Ortuño", "samuortunyo"), ("Mireia", "mireiaconsopa"),
                ("carlos", "carlitosigual"), ("Ana", "anallegatarde"), ("el grupo de clase", "grupodeclase_3"), ("oli 🌱", "oliconplantas"),
            ],
            posts: [
                .init(.selfie, 3, "abro la cámara para hacerle una foto a la comida y estaba en modo selfi"),
                .init(.focus, 0, "he dejado el móvil en la otra habitación para concentrarme. total, que ahora vivo en la otra habitación"),
                .init(.cat, 9, "no vive aquí. solo tiene reuniones en este muro"),
                .init(.group, 8, "llevamos desde octubre organizando esta cena. hay 214 mensajes y ningún restaurante"),
                .init(.coffee, 5, "Primer café del día sin mirar el correo. Me siento un rey."),
                .init(.friday, 1, "yo asomándome a ver si ya es viernes"),
                .init(.toast, 6, "la segunda tostada siempre sale mejor porque ya sabes lo que haces"),
                .init(.long, 4, """
                    Mi abuelo arregló radios durante cuarenta años. Una vez le pregunté cuál era el truco.

                    Me dijo que no había. La mitad llegaban sin nada roto: alguien había girado un botón de más, se había asustado y la había metido en un armario.

                    Él lo giraba de vuelta, la dejaba sonando toda la tarde para asegurarse y cobraba la tarde.

                    Casi nada está roto, es que alguien se asustó y dejó de tocarlo.

                    Tengo 38 años y me acuerdo cada vez que abro un menú de ajustes.
                    """),
                .init(.cats, 6, "mi tía: “solo tengo un par de gatos”"),
                .init(.worries, 3, "he puesto “sin problema!!” con bastantes problemas"),
                .init(.plans, 2, "cuando digo “a ver si quedamos” y me preguntan qué día"),
                .init(.sky, 7, "El cielo haciendo esto y en la parada del bus nadie ha levantado la cabeza."),
                .init(.hardware, 1, "El de la ferretería me ha preguntado qué estaba montando y le he dicho que una vida. Me ha dado los tornillos que no eran."),
                .init(.accordion, 5, "día 3 aprendiendo a tocar el acordeón. los vecinos me animan a tener otras aficiones #acordeón"),
            ],
            phrase: "Casi nada está roto, es que alguien se asustó y dejó de tocarlo.",
            title: "Post", date: "18:42 · 23 dic 2026 · 48,2 mil visualizaciones",
            follow: "Seguir", answer: "Postea tu respuesta", replies: ["la mía lo hace siempre, es a propósito", "yo en todas las videollamadas"]
        ),
        "de": Voice(
            people: [
                ("nora", "noragradenicht"), ("jonas", "jonasderandere"), ("theo", "theo_ohnewlan"), ("Lea", "leasoungefaehr"), ("Samuel Brandt", "samuelbrandt_64"), ("Mira", "miramitsuppe"),
                ("kalle", "kallevielleicht"), ("Anna", "annakommtspaet"), ("die Klassengruppe", "klassengruppe9b"), ("oli 🌱", "olimitpflanzen"),
            ],
            posts: [
                .init(.selfie, 3, "wollte mein Essen fotografieren und die Kamera war noch im Selfie-Modus"),
                .init(.focus, 0, "hab das Handy ins andere Zimmer gelegt, um mich zu konzentrieren. jetzt wohne ich im anderen Zimmer"),
                .init(.cat, 9, "er wohnt hier nicht. er hat auf dieser Mauer nur seine Termine"),
                .init(.group, 8, "wir planen dieses Abendessen seit Oktober. 214 Nachrichten, kein Restaurant"),
                .init(.coffee, 5, "Erster Kaffee des Tages, ohne in die Mails zu schauen. Ich fühle mich wie ein König."),
                .init(.friday, 1, "ich, kurz gucken, ob schon Freitag ist"),
                .init(.toast, 6, "der zweite Toast wird immer besser, weil man dann weiß, was man tut"),
                .init(.long, 4, """
                    Mein Opa hat vierzig Jahre lang Radios repariert. Ich hab ihn mal gefragt, was der Trick ist.

                    Es gibt keinen, hat er gesagt. Bei der Hälfte war gar nichts kaputt: Jemand hatte einen Knopf zu weit gedreht, Angst bekommen und das Ding in den Schrank gestellt.

                    Er hat den Knopf zurückgedreht, das Radio zur Sicherheit den ganzen Nachmittag laufen lassen und den Nachmittag berechnet.

                    Das meiste ist nicht kaputt, es hat nur jemand Angst bekommen und es nicht mehr angefasst.

                    Ich bin 38 und denke jedes Mal daran, wenn ich irgendwo die Einstellungen öffne.
                    """),
                .init(.cats, 6, "meine Tante: „ich hab nur ein paar Katzen“"),
                .init(.worries, 3, "hab „kein Problem!“ geschrieben. es gab mehrere Probleme"),
                .init(.plans, 2, "wenn ich sage „wir müssen uns mal wieder treffen“ und die Person fragt, wann"),
                .init(.sky, 7, "Der Himmel macht so was und an der Bushaltestelle schaut kein Mensch hoch."),
                .init(.hardware, 1, "Der Mann im Baumarkt hat gefragt, was ich baue, und ich hab „Selbstvertrauen“ gesagt. Er hat mir die falschen Schrauben gegeben."),
                .init(.accordion, 5, "Tag 3 mit dem Akkordeon. die Nachbarn wünschen mir ein anderes Hobby #akkordeon"),
            ],
            phrase: "Das meiste ist nicht kaputt, es hat nur jemand Angst bekommen und es nicht mehr angefasst.",
            title: "Post", date: "18:42 · 23. Dez. 2026 · 48.200 Mal angezeigt",
            follow: "Folgen", answer: "Poste deine Antwort", replies: ["meine macht das immer, pure Absicht", "ich in jedem Videocall"]
        ),
        "fr": Voice(
            people: [
                ("nora", "norapasencore"), ("hugo", "hugolautre_"), ("théo", "theo_sanswifi"), ("Léa", "leaapeupres"), ("Samuel Besson", "samuelbesson_71"), ("Mila", "milaetsasoupe"),
                ("karim", "karimpeutetre"), ("Anna", "annaenretard_"), ("le groupe de classe", "groupedeclasse3"), ("olie 🌱", "olietsesplantes"),
            ],
            posts: [
                .init(.selfie, 3, "j’ouvre l’appareil photo pour prendre mon assiette et il était en mode selfie"),
                .init(.focus, 0, "j’ai mis mon téléphone dans l’autre pièce pour me concentrer. du coup maintenant je vis dans l’autre pièce"),
                .init(.cat, 9, "il n’habite pas ici. il a juste des réunions sur ce mur"),
                .init(.group, 8, "on organise ce dîner depuis octobre. 214 messages et toujours pas de resto"),
                .init(.coffee, 5, "Premier café de la journée sans regarder mes mails. Je me sens comme un roi."),
                .init(.friday, 1, "moi qui regarde si on est enfin vendredi"),
                .init(.toast, 6, "la deuxième tartine est toujours meilleure parce qu’on sait enfin ce qu’on fait"),
                .init(.long, 4, """
                    Mon grand-père a réparé des radios pendant quarante ans. Un jour je lui ai demandé quel était le truc.

                    Il m’a dit qu’il n’y en avait pas. La moitié arrivaient sans rien de cassé : quelqu’un avait tourné un bouton trop loin, avait pris peur et l’avait rangée dans un placard.

                    Il le remettait en place, la laissait tourner tout l’après-midi pour être sûr, et faisait payer l’après-midi.

                    Presque rien n’est cassé, c’est juste que quelqu’un a pris peur et n’y a plus touché.

                    J’ai 38 ans et j’y pense chaque fois que j’ouvre un menu de réglages.
                    """),
                .init(.cats, 6, "ma tante : « j’ai juste deux ou trois chats »"),
                .init(.worries, 3, "j’ai répondu « pas de souci ! » avec pas mal de soucis"),
                .init(.plans, 2, "quand je dis « faut qu’on se voie ! » et qu’on me demande quel jour"),
                .init(.sky, 7, "Le ciel fait ça et à l’arrêt de bus personne n’a levé la tête."),
                .init(.hardware, 1, "Le vendeur du magasin de bricolage m’a demandé ce que je construisais, j’ai dit « ma confiance en moi ». Il m’a vendu les mauvaises vis."),
                .init(.accordion, 5, "jour 3 d’accordéon. les voisins me souhaitent un autre passe-temps #accordéon"),
            ],
            phrase: "Presque rien n’est cassé, c’est juste que quelqu’un a pris peur et n’y a plus touché.",
            title: "Post", date: "18:42 · 23 déc. 2026 · 48,2 k vues",
            follow: "Suivre", answer: "Postez votre réponse", replies: ["le mien le fait à chaque fois, c’est voulu", "moi à chaque visio"]
        ),
        "it": Voice(
            people: [
                ("nora", "noraadessono"), ("luca", "lucalaltro_"), ("teo", "teo_senzawifi"), ("Giulia", "giuliapiuomeno"), ("Samuele Ferri", "samueleferri_66"), ("Mira", "miraconzuppa"),
                ("carlo", "carloforse_"), ("Anna", "annaarrivadopo"), ("il gruppo di classe", "gruppodiclasse4"), ("oli 🌱", "oliconlepiante"),
            ],
            posts: [
                .init(.selfie, 3, "apro la fotocamera per fare una foto al pranzo ed era in modalità selfie"),
                .init(.focus, 0, "ho lasciato il telefono nell’altra stanza per concentrarmi. comunque adesso vivo nell’altra stanza"),
                .init(.cat, 9, "non abita qui. su questo muro ha solo delle riunioni"),
                .init(.group, 8, "organizziamo questa cena da ottobre. 214 messaggi e nessun ristorante"),
                .init(.coffee, 5, "Primo caffè della giornata senza guardare le mail. Mi sento un re."),
                .init(.friday, 1, "io che controllo se è già venerdì"),
                .init(.toast, 6, "la seconda fetta di pane tostato viene sempre meglio perché ormai sai quello che fai"),
                .init(.long, 4, """
                    Mio nonno ha riparato radio per quarant’anni. Una volta gli ho chiesto quale fosse il trucco.

                    Mi ha detto che non c’era. Metà arrivavano senza niente di rotto: qualcuno aveva girato una manopola di troppo, si era spaventato e l’aveva chiusa in un armadio.

                    Lui la rimetteva a posto, lasciava la radio accesa tutto il pomeriggio per sicurezza e faceva pagare il pomeriggio.

                    Quasi niente è rotto, è solo che qualcuno si è spaventato e ha smesso di toccarlo.

                    Ho 38 anni e ci penso ogni volta che apro un menu delle impostazioni.
                    """),
                .init(.cats, 6, "mia zia: “ho solo un paio di gatti”"),
                .init(.worries, 3, "ho scritto “nessun problema!” con diversi problemi"),
                .init(.plans, 2, "quando dico “dobbiamo vederci!” e mi chiedono che giorno"),
                .init(.sky, 7, "Il cielo fa questa cosa e alla fermata dell’autobus nessuno ha alzato la testa."),
                .init(.hardware, 1, "Il signore della ferramenta mi ha chiesto cosa stavo costruendo e ho detto “autostima”. Mi ha dato le viti sbagliate."),
                .init(.accordion, 5, "giorno 3 con la fisarmonica. i vicini mi augurano un altro hobby #fisarmonica"),
            ],
            phrase: "Quasi niente è rotto, è solo che qualcuno si è spaventato e ha smesso di toccarlo.",
            title: "Post", date: "18:42 · 23 dic 2026 · 48.200 visualizzazioni",
            follow: "Segui", answer: "Posta la tua risposta", replies: ["la mia lo fa sempre, secondo me apposta", "io in ogni videochiamata"]
        ),
        "pt-BR": Voice(
            people: [
                ("nina", "ninaagoranao"), ("dani", "daniooutro_"), ("teo", "teo_semwifi"), ("Lara", "laramaisoumenos"), ("Samuel Prado", "samuelprado_58"), ("Mirela", "mirelacomsopa"),
                ("caio", "caiotalvez_"), ("Ana", "anachegatarde"), ("o grupo da sala", "grupodasala_3b"), ("oli 🌱", "olicomplantas"),
            ],
            posts: [
                .init(.selfie, 3, "abri a câmera pra tirar foto do almoço e tava no modo selfie"),
                .init(.focus, 0, "deixei o celular no outro quarto pra me concentrar. enfim, agora eu moro no outro quarto"),
                .init(.cat, 9, "ele não mora aqui. só tem umas reuniões nesse muro"),
                .init(.group, 8, "a gente tá organizando esse jantar desde outubro. 214 mensagens e nenhum restaurante"),
                .init(.coffee, 5, "Primeiro café do dia sem olhar o e-mail. Tô me sentindo um rei."),
                .init(.friday, 1, "eu conferindo se já é sexta"),
                .init(.toast, 6, "a segunda torrada sempre sai melhor porque aí você já sabe o que tá fazendo"),
                .init(.long, 4, """
                    Meu avô consertou rádio por quarenta anos. Uma vez perguntei qual era o segredo.

                    Ele disse que não tinha. Metade chegava sem nada quebrado: alguém tinha girado um botão demais, ficado com medo e guardado o rádio no armário.

                    Ele girava de volta, deixava tocando a tarde inteira pra ter certeza e cobrava a tarde.

                    Quase nada está quebrado, é que alguém ficou com medo e parou de mexer.

                    Tenho 38 anos e lembro disso toda vez que abro um menu de configurações.
                    """),
                .init(.cats, 6, "minha tia: “só tenho uns dois gatos”"),
                .init(.worries, 3, "respondi “sem problemas!” com vários problemas"),
                .init(.plans, 2, "quando eu falo “vamos marcar!” e a pessoa pergunta que dia"),
                .init(.sky, 7, "O céu fazendo isso e ninguém no ponto de ônibus olhou pra cima."),
                .init(.hardware, 1, "O moço da loja de ferragens perguntou o que eu tava montando e eu falei “autoestima”. Ele me vendeu o parafuso errado."),
                .init(.accordion, 5, "dia 3 aprendendo sanfona. os vizinhos me desejam outro hobby #sanfona"),
            ],
            phrase: "Quase nada está quebrado, é que alguém ficou com medo e parou de mexer.",
            title: "Post", date: "18:42 · 23 de dez de 2026 · 48,2 mil visualizações",
            follow: "Seguir", answer: "Poste sua resposta", replies: ["a minha faz isso toda vez, é de propósito", "eu em toda chamada de vídeo"]
        ),
        "ja": Voice(
            people: [
                ("のら", "nora_ima_muri"), ("だい", "dai_janaihou"), ("てお", "teo_wifi_nashi"), ("ゆい", "yui_daitai"), ("佐藤", "chiisai_sato3"), ("みら", "mira_to_soup"),
                ("かる", "karu_tabun"), ("アナ", "ana_okuremasu"), ("3年2組", "kumi_3_2_group"), ("おり🌱", "ori_shokubutsu"),
            ],
            posts: [
                .init(.selfie, 3, "昼ごはん撮ろうとしてカメラ開いたら、インカメだった"),
                .init(.focus, 0, "集中するためにスマホを隣の部屋に置いた。いま隣の部屋で暮らしてる"),
                .init(.cat, 9, "うちの猫じゃないです。ここで会議があるだけらしい"),
                .init(.group, 8, "10月からこの飲み会の相談をしてる。メッセージ214件、店は未定"),
                .init(.coffee, 5, "メールを見ずに飲む朝いちばんのコーヒー。王様の気分。"),
                .init(.friday, 1, "もう金曜かどうか確認しに来た"),
                .init(.toast, 6, "トーストは2枚目のほうがうまく焼ける。もうコツをつかんでるから"),
                .init(.long, 4, """
                    祖父は四十年、ラジオを直していた。一度、コツを聞いたことがある。

                    そんなものはない、と言われた。半分はどこも壊れていなくて、誰かがつまみを回しすぎて、怖くなって押し入れにしまっただけだと。

                    祖父はつまみを戻して、念のため午後じゅう鳴らして、午後のぶんだけお金をもらっていた。

                    たいていのものは壊れてなくて、誰かが怖くなってさわるのをやめただけ。

                    38歳になった今も、設定画面を開くたびに思い出す。
                    """),
                .init(.cats, 6, "おば「猫は2、3匹だけ」"),
                .init(.worries, 3, "「全然大丈夫です！」と送った。全然大丈夫じゃない"),
                .init(.plans, 2, "「今度ごはん行こう」って言ったら「いつ？」って聞かれたときの顔"),
                .init(.sky, 7, "空がこんなことになってるのに、バス停で誰も顔を上げない。"),
                .init(.hardware, 1, "ホームセンターで「何を作るんですか」と聞かれて「自信です」と答えたら、違うネジを渡された。"),
                .init(.accordion, 5, "アコーディオン3日目。ご近所から別の趣味をすすめられている #アコーディオン"),
            ],
            phrase: "たいていのものは壊れてなくて、誰かが怖くなってさわるのをやめただけ。",
            title: "ポスト", date: "18:42 · 2026年12月23日 · 4.8万 件の表示",
            follow: "フォローする", answer: "返信をポスト", replies: ["うちのは毎回それ、絶対わざと", "ビデオ会議の自分これ"]
        ),
        "zh-Hans": Voice(
            people: [
                ("挪挪", "nuonuo_zaishuo"), ("大伟", "dawei_lingyige"), ("小西", "xiaoxi_nowifi"), ("小宝", "xiaobao_wushui"), ("老申", "laoshen_1962"), ("米拉", "mila_hetang"),
                ("阿凯", "akai_yexu"), ("安安", "anan_chidao"), ("三年二班", "sannian_erban"), ("阿禾🌱", "ao_he_zhiwu"),
            ],
            posts: [
                .init(.selfie, 3, "想拍一下午饭，打开相机发现是前置"),
                .init(.focus, 0, "为了专心，我把手机放到了另一个房间。总之，我现在住在另一个房间"),
                .init(.cat, 9, "它不住这儿，只是来这面墙上开会"),
                .init(.group, 8, "这顿饭从十月约到现在，214条消息，餐厅还没定"),
                .init(.coffee, 5, "今天第一杯咖啡，没看邮件。感觉自己是国王。"),
                .init(.friday, 1, "来看看是不是已经周五了"),
                .init(.toast, 6, "第二片吐司总是烤得更好，因为这时候你已经有经验了"),
                .init(.long, 4, """
                    我爷爷修了四十年收音机。有一次我问他有什么诀窍。

                    他说没有。一半送来的根本没坏：有人把旋钮拧过了头，吓了一跳，就塞进柜子里了。

                    他把旋钮拧回来，为了保险让它响一个下午，然后只收一个下午的钱。

                    大多数东西都没坏，只是有人吓了一跳，就不敢再碰了。

                    我今年38岁，每次打开设置都会想起这件事。
                    """),
                .init(.cats, 6, "我姨：我就养了两三只猫"),
                .init(.worries, 3, "回了一句“没事没事！”，其实事挺多"),
                .init(.plans, 2, "我说“改天一起吃饭”，对方问哪天"),
                .init(.sky, 7, "天都这样了，公交站没有一个人抬头。"),
                .init(.hardware, 1, "五金店老板问我要做什么，我说“做自己”。他给我拿错了螺丝。"),
                .init(.accordion, 5, "学手风琴第3天，邻居们希望我换个爱好 #手风琴"),
            ],
            phrase: "大多数东西都没坏，只是有人吓了一跳，就不敢再碰了。",
            title: "帖子", date: "18:42 · 2026年12月23日 · 4.8万 次查看",
            follow: "关注", answer: "发布你的回复", replies: ["我的每次都这样，绝对是故意的", "我每次开视频会议都这样"]
        ),
    ]
}
#endif
