//
//  Pretend.swift
//
//  What the robot knows about Postprint. The invented screenshots have the same
//  names and words as in the app's Sandbox folder (`SandboxCaptures.swift`).
//

import XCTest

enum Pretend {
    /// The language the checks run in, unless they ask for another.
    static let language = "es"
    /// The one the app's texts are written in, in its code.
    static let sourceLanguage = "en"

    struct Capture {
        let id: String, name: String, handle: String
        var text = ""
        var hasPhoto = false
        /// As the app calls them: blue, business or government.
        var badge: String?
    }

    private static let first = ("Nombre de ejemplo", "ejemplo1"), second = ("Otra persona", "ejemplo2")
    private static let third = ("Ángela Muñoz", "ejemplo3"), camera = ("Alguien con cámara", "ejemplo4")
    private static let abroad = ("Alguien de fuera", "_ejemplo_5")

    private static func one(_ id: String, _ author: (String, String), _ text: String = "", photo: Bool = false, badge: String? = nil) -> Capture {
        Capture(id: id, name: author.0, handle: author.1, text: text, hasPhoto: photo, badge: badge)
    }

    static let short = one("corto", first, "Perder el tren y que no importe.")
    static let long = one("largo", second, """
        Tres cosas que aprendí ordenando la mesa: 1. El cajón de los cables no se ordena, se acepta. 2. Todo bolígrafo perdido vuelve en primavera. \
        3. Lo que guardas por si acaso nunca es el caso. Mi abuela lo decía mejor, pero ella no tenía cables. \
        Tenía botones, y los tenía en una lata de galletas que nunca tuvo galletas. Guardad los botones.
        """)
    static let photo = one("foto", second, "Las seis y media, desde la cocina", photo: true)
    static let several = one("varias", third, "Cuatro esquinas del mismo barrio", photo: true)
    static let onlyPhotoA = one("solofoto-a", camera, photo: true), onlyPhotoB = one("solofoto-b", camera, photo: true)
    /// Without the emoji, that can't be read.
    static let emoji = one("emojis", first, "Hoy pan de pueblo 🥖 y café ☕ en la plaza")
    static let hours = one("horas", second, "Mañana en la plaza: • 10:00 Apertura • 11:30 Taller de pan • 18:00 Concierto Entrada libre.")
    static let quoting = one("citado", third, "Esto es justo lo que decía mi abuela.")
    static let verified = one("verificada", third, "Volver andando a casa y llegar antes.", badge: "blue")
    static let dark = one("oscuro", first, "De noche el barrio se oye mejor.", badge: "government")
    static let timeline = one("timeline", second, "El pan está mejor los martes y nadie en el pueblo sabe decirte por qué.", badge: "business")
    static let german = one("aleman", first, "Dienstags schmeckt das Brot besser und niemand im Dorf weiß, warum das so ist.")
    static let japanese = one("japones", second, "火曜日のパンはいつもよりおいしいのに、その理由を知っている人は村に一人もいません。")
    /// With a hashtag and a mention. The newest one of a wall that starts full.
    static let colors = one("colores", third, "Mi abuela decía «¿has comido?» y ya estaba todo dicho. #SantCugat con @ejemplo1")

    /// Between quotes, that in a whole screen pass for something else. Only with `LAST=cita`.
    static let quotation = one("cita", third, "\"A veces lo que más miedo da es que salga bien, porque entonces ya no queda excusa.\" — Mi abuela")

    /// On the iPhone, once, a user like this one lost everything after the "_".
    static let lowLine = one("guion", ("かる", "ejemplo_tabun"), "火曜日のパンはいつもよりおいしい気がする。たぶん。")
    /// The number at the end can pass for a letter: «@ejemplos».
    static let mention = one("mencion", first, "Hoy ha venido @ejemplo8 a por pan y se ha llevado tres barras.")

    /// With «Mostrar traducción» over the words, and a photo that hides the date.
    static let foreign = one("traducir", abroad, "The bread is better on Tuesdays and nobody here can tell you why.")
    static let tall = one("alta", second, "Desde el faro, justo antes de la lluvia.", photo: true)

    // Instagram (`SandboxInstagram.swift`): there's a user and no name.
    private static let fair = ("", "ejemplo_fotos_"), light = ("", "ejemplo7"), night = ("", "ejemplo_noche")
    private static let fairWords = """
        La feria del barrio cumple cuarenta años y sigue oliendo igual. El primer año hubo tres puestos y una rifa. \
        Este año hay veinte, y la rifa la sigue llevando Carmen. Venid el sábado, desde las once. #feria con @ejemplo8
        """
    /// Its words are cut, so only the photo comes out. The other screenshot has them, and
    /// both of them are `igWhole`.
    static let igPhoto = one("ig-foto", fair, photo: true), igWords = one("ig-pie", fair, fairWords)
    static let igWhole = one("ig-foto + ig-pie", fair, fairWords, photo: true)
    /// Whole in one screenshot.
    static let igShort = one("ig-corta", ("", "ejemplo.pan"), "Pan de martes, recién hecho.", photo: true)
    /// Nothing of its words can be seen: only a person knows that these two are one post.
    static let igTall = one("ig-faro", light, photo: true)
    static let igTallWords = one("ig-faro-pie", light, "Subir los 217 escalones del faro tiene premio. Desde arriba se ve el pueblo entero, y los días claros la isla.")
    /// Dark, with several photos.
    static let igNight = one("ig-noche", night, photo: true)
    static let igNightWords = one("ig-noche-pie", night, "Anoche se fue la luz en toda la calle. Sacamos las sillas y nadie quiso que volviera.", photo: true)
    /// The posts among the screenshots of `instagram`, with the one of X.
    static let igFindable = 6

    /// The posts among the screenshots of `normal`: these seventeen, and two more only in iCloud.
    static let findable = 17, inCloud = 2
    /// The wall of `wall`, newest first. The first six are the wall of `six`.
    static let wall = [colors, photo, short, hours, onlyPhotoA, verified, dark, long]
}

/// The same as `SandboxWorld.Report`, in the app.
struct World: Decodable {
    struct Row: Decodable {
        let text: String, name: String, handle: String, style: String
        let hasPhoto: Bool, hasOriginal: Bool
        let dark: Bool?, phrase: String?, badge: String?
        let isInstagram: Bool
    }

    let recipe: String
    let postCount: Int, posts: [Row]
    let shelf: [String], inbox: Int
    let photoCount: Int, access: String
    let deleted: [String], downloaded: [String], opened: [String: Int]
    let copied: String
    let staysAwake: Bool, timesAwake: Int
    let settingsAsked: Int
}

/// Only the words, whatever there is between them.
func wordsOnly(_ text: String) -> [Substring] { text.split(whereSeparator: \.isWhitespace) }

extension World.Row {
    func says(_ capture: Pretend.Capture) -> Bool { wordsOnly(text) == wordsOnly(capture.text) && name == capture.name && handle == capture.handle }
    /// For the report.
    var summary: String { "\(name) @\(handle)\(hasPhoto ? ", con foto" : ""): \(wordsOnly(text).joined(separator: " "))" }
}
