# tweetprint

Guarda tweets y expórtalos listos para imprimir (PDF) o compartir (PNG/SVG).
No necesita iniciar sesión en X. Fase 1: versión de consola.

En la imagen solo hay tres cosas: las palabras, la foto (si la hay) y quién lo escribió. Sin enlaces, contadores, hora, insignias ni colores añadidos.

## Uso

```sh
cargo build --release          # compila (la primera vez tarda unos minutos)
alias tp=./target/release/tweetprint

tp add https://x.com/usuario/status/123 https://x.com/otro/status/456   # guardar
tp list                                                                    # ver la biblioteca
tp export https://x.com/usuario/status/123                                 # PNG 1080×1350, estilo classic
tp export 123 --style poster --format pdf                                  # póster A4 para imprimir
tp export 123 --style poster --paper a3                                    # PNG A3 a 300 dpi
tp export 123 --size story --theme dark -o story.png                       # historia de Instagram
tp export 123 --style poster --set author=both date=day --lang es          # con @usuario y fecha, en español
tp export 123 --style poster --set font=Chirp                              # otra fuente (ver «Fuentes solo locales»)
```

| Opción | Valores |
|---|---|
| `--style` | `classic` (se reconoce como un tweet: avatar y nombre) · `poster` (solo las palabras, en grande, para la pared) · `mono` (monoespaciada, como una hoja impresa) |
| `--format` / `-f` | `png` (por defecto) · `pdf` · `svg` |
| `--size` | `portrait` 1080×1350 · `square` 1080×1080 · `story` 1080×1920 · `ANCHOxALTO` |
| `--paper` | `a5` · `a4` · `a3` (gana a `--size`; los PDF usan A4 si no lo pones) |
| `--theme` | `light` · `dark` |
| `--lang` | `en` (por defecto) · `es` · `de` · `fr` · `it` · `ja` · `pt-BR` · `zh-Hans`: idioma de la fecha, si la pones (`--set date=day`) |
| `--set` | ajustes de diseño `clave=valor` (los nombres están arriba de cada `templates/*.typ`; el taller los escribe por ti) |
| `--refresh` | vuelve a descargar el tweet aunque ya esté guardado |
| `--library` | carpeta de la biblioteca (por defecto `~/Library/Application Support/tweetprint`, o `TWEETPRINT_HOME`) |

### Ajustes de `--set`

| Clave | Qué hace |
|---|---|
| `author` | `name` · `handle` (@usuario) · `both` |
| `date` | `off` (por defecto) · `year` · `day` |
| `size` | tamaño máximo del texto; los tweets largos bajan solos hasta que caben |
| `fill` | qué parte del alto puede ocupar el texto (`0.62`); el resto es aire |
| `margin`, `leading` | margen e interlineado |
| `position` | `top` · `center` · `bottom` (`poster` y `mono`) |
| `weight`, `tracking` | peso y espacio entre letras (`poster`) |
| `avatar`, `radius` | avatar sí/no y esquinas de la foto (`classic`) |
| `font`, `bg`, `ink` | fuente (menos en `mono`), color de fondo y de texto |

## Qué pasa con cada cosa del tweet

- **Enlaces:** los que cierran una línea se quitan. Los que van en mitad de una frase dejan solo el sitio («nasa.gov»), para que se siga entendiendo.
- **Hashtags y menciones:** se quedan, son palabras del autor, pero en el mismo color que el texto.
- **Fotos:** una sola nunca se recorta. De dos a cuatro van en un bloque, como en X.
- **Nombres muy largos:** una línea, cortados con «…».
- **Historias (1080×1920):** más margen arriba y abajo, donde Instagram pone sus botones.
- **Contadores y verificación:** no se dibujan, pero se guardan con la copia del tweet.

## Fuentes solo locales

Puedes usar otras fuentes poniendo sus archivos `.ttf` u `.otf` en `assets/fonts/local/`. Esa carpeta está en `.gitignore` y se lee al exportar, así que nunca van a git ni dentro de la app: úsalas solo si su licencia te lo permite.

- Cualquier estilo menos `mono` las usa con `--set font=<familia>` (el taller muestra un selector «Fuente»).
- El estilo `classic` usa Chirp, la tipografía de X, si está en esa carpeta; si no, Inter.

## Taller de estilos

Una página para ajustar los estilos a ojo, con los 3 estilos uno al lado del otro, en claro y en oscuro, y cada formato.

```sh
tp workshop https://x.com/usuario/status/123 https://x.com/otro/status/456   # prepara los tweets de muestra
open workshop/index.html
```

Arriba eliges el tweet y el formato. Toca una vista, mueve los controles y copia la línea del final: es un comando `tweetprint export … --set …` con todos los valores. Las vistas son HTML que imita las plantillas de Typst (mismas medidas en `u`), así que el archivo final sale prácticamente igual.

## Cómo funciona

```
enlace → fetch/ (X syndication → FxTwitter de respaldo) → store.rs (copia local: JSON + imágenes)
       → render/ (plantilla Typst + datos) → PDF / PNG / SVG
```

- **`src/main.rs`**: los comandos de la consola y sus opciones. Lo que hace cada uno está en **`src/commands.rs`**.
- **`src/tweet.rs`**: qué es un tweet y cómo sacar el ID de un enlace.
- **`src/fetch/`**: descarga los datos. Primero el endpoint de los tweets incrustados de X; si falla (o es un post largo), FxTwitter. `segments.rs` separa los enlaces del texto; `token.rs` calcula el código que pide el endpoint de X.
- **`src/store.rs`**: la biblioteca local. Cada tweet queda en `tweets/<id>/` con su avatar y fotos, así sigue funcionando aunque lo borren de X.
- **`src/render/`**: monta la plantilla con Typst y exporta (`mod.rs`). `options.rs` tiene los estilos, temas y formatos; `view.rs`, los datos que recibe la plantilla; `clean.rs` quita los enlaces del texto.
- **`src/dates.rs`**: la fecha en cada idioma ("3 mar 2014"), como la escribe x.com.
- **`src/fonts.rs`**: las fuentes de la app más las de `assets/fonts/local/`. **`src/mac_fonts.rs`** añade las del Mac que haga falta (emoji, japonés, árabe…).
- **`src/canvas.rs`**: tamaños de página (píxeles para redes, papel para imprimir).
- **`src/workshop.rs`**: prepara los datos del taller (`workshop/index.html`). La página usa `common.js` (ayudas, como `common.typ`), `styles.js` (un bloque por estilo) y `app.js` (controles y la línea para pegar).
- **`templates/`**: un archivo `.typ` por estilo, con sus ajustes (`tok(...)`) arriba. `common.typ` tiene lo compartido, sobre todo cómo se ajusta el texto: el tamaño más grande que cabe y líneas equilibradas. Las medidas van en `u` (1 % del ancho de página), así un estilo se ve igual en un PNG y en un A3.
- **`assets/fonts/`**: Inter 4.1 y JetBrains Mono 2.304 (licencia OFL, de sus repos oficiales). Los emojis salen de la fuente del Mac. X usa su propia tipografía, Chirp, que no tiene licencia pública: la app no la incluye (ver «Fuentes solo locales»).

## Tests

La lista completa, con la app y el iPhone, está en [TESTS.md](TESTS.md). Solo la versión de consola:

```sh
cargo test
```

## Límites conocidos

- Cuentas privadas y tweets borrados: no se pueden descargar (los ya guardados siguen funcionando).
- Tweets citados (quote tweets): aún no se dibujan.
- Vídeos: se usa el fotograma de portada.
- El endpoint de X responde «403 Forbidden» (visto el 23/12/2026; el 29/11 funcionaba): ahora todos los tweets llegan por FxTwitter, un servicio de terceros.

## Licencia

El código es [MIT](LICENSE): puedes usarlo, cambiarlo y repartirlo, también en algo de pago, si mantienes el aviso de autoría.

Lo que no es mío sigue con sus propias condiciones, y la MIT no lo cubre:

- **Fuentes Inter y JetBrains Mono:** OFL, junto a sus archivos.
- **Datos de los emojis** (`ios/App/Emojis.txt`): licencia de Unicode, junto al archivo.
- **Insignias de verificado de X** (`ios/App/Badges/`, `workshop/badges/`): son marcas de X Corp.
- **Posts de ejemplo del taller** (`workshop/samples.js`, `workshop/media/`): sus textos y fotos son de quienes los publicaron.

Postprint no está afiliada a X.
