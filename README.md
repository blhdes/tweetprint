# tweetprint

Guarda tweets y expórtalos listos para imprimir (PDF) o compartir (PNG/SVG).
No necesita iniciar sesión en X. Fase 1: versión de consola.

## Uso

```sh
cargo build --release          # compila (la primera vez tarda unos minutos)
alias tp=./target/release/tweetprint

tp add https://x.com/usuario/status/123 https://x.com/otro/status/456   # guardar
tp list                                                                    # ver la biblioteca
tp export https://x.com/usuario/status/123                                 # PNG 1080×1350, estilo classic
tp export 123 --style poster --format pdf                                  # póster A4 para imprimir
tp export 123 --style poster --paper a3                                    # PNG A3 a 300 dpi
tp export 123 --size story --theme dark --lang es -o story.png             # historia de Instagram, en español
tp export 123 --style x --set zoom=1.5 dividers=on                         # estilo X con ajustes del taller
tp export 123 --style poster --set font=Chirp                              # otra fuente (ver «Fuentes solo locales»)
```

| Opción | Valores |
|---|---|
| `--style` | `classic` (tarjeta sobre fondo suave) · `poster` (tipografía grande, para la pared) · `x` (como la página de un post en x.com) · `editorial` (página de revista) · `mono` (monoespaciada, como una hoja impresa) |
| `--format` / `-f` | `png` (por defecto) · `pdf` · `svg` |
| `--size` | `portrait` 1080×1350 · `square` 1080×1080 · `story` 1080×1920 · `ANCHOxALTO` |
| `--paper` | `a5` · `a4` · `a3` (gana a `--size`; los PDF usan A4 si no lo pones) |
| `--theme` | `light` · `dark` |
| `--lang` | `en` (por defecto) · `es` · `de` · `fr` · `it` · `ja` · `pt-BR` · `zh-Hans`: fechas, cifras y sus palabras ("Likes", "Me gusta"…), como las escribe x.com en cada idioma |
| `--set` | ajustes de diseño `clave=valor` (los nombres están arriba de cada `templates/*.typ`; el taller los escribe por ti) |
| `--refresh` | vuelve a descargar el tweet aunque ya esté guardado |
| `--library` | carpeta de la biblioteca (por defecto `~/Library/Application Support/tweetprint`, o `TWEETPRINT_HOME`) |

## Fuentes solo locales

Puedes usar otras fuentes poniendo sus archivos `.ttf` u `.otf` en `assets/fonts/local/`. Esa carpeta está en `.gitignore` y se lee al exportar, así que nunca van a git ni dentro de la app: úsalas solo si su licencia te lo permite.

- Cualquier estilo menos `mono` las usa con `--set font=<familia>` (el taller muestra un selector «Fuente»).
- El estilo `x` usa Chirp, la tipografía de X, si está en esa carpeta; si no, Inter.

## Taller de estilos

Una página para ajustar los estilos a ojo, con los 5 estilos uno al lado del otro, tema claro u oscuro y cada formato.

```sh
tp workshop https://x.com/usuario/status/123 https://x.com/otro/status/456   # prepara los tweets de muestra
open workshop/index.html
```

Arriba eliges el tweet, el idioma, el tema y el formato. Toca un estilo, mueve los controles y copia la línea del final: es un comando `tweetprint export … --set …` con todos los valores. Las vistas son HTML que imita las plantillas de Typst (mismas medidas en `u`), así que el archivo final sale prácticamente igual.

## Cómo funciona

```
enlace → fetch/ (X syndication → FxTwitter de respaldo) → store.rs (copia local: JSON + imágenes)
       → render/ (plantilla Typst + datos) → PDF / PNG / SVG
```

- **`src/main.rs`**: los comandos de la consola y sus opciones. Lo que hace cada uno está en **`src/commands.rs`**.
- **`src/tweet.rs`**: qué es un tweet y cómo sacar el ID de un enlace.
- **`src/fetch/`**: descarga los datos. Primero el endpoint de los tweets incrustados de X; si falla (o es un post largo), FxTwitter. `segments.rs` separa enlaces, @menciones y #hashtags; `token.rs` calcula el código que pide el endpoint de X.
- **`src/store.rs`**: la biblioteca local. Cada tweet queda en `tweets/<id>/` con su avatar y fotos, así sigue funcionando aunque lo borren de X.
- **`src/render/`**: monta la plantilla con Typst y exporta (`mod.rs`). `options.rs` tiene los estilos, temas y formatos; `view.rs`, los datos que recibe la plantilla.
- **`src/labels/`**: fechas, cifras y palabras en cada idioma ("3 mar 2014", "1,8 M", "Me gusta"), copiadas de cómo las escribe x.com. `dates.rs`, `numbers.rs` y `words.rs`.
- **`src/fonts.rs`**: las fuentes de la app más las de `assets/fonts/local/`.
- **`src/canvas.rs`**: tamaños de página (píxeles para redes, papel para imprimir).
- **`src/workshop.rs`**: prepara los datos del taller (`workshop/index.html`). La página usa `common.js` (ayudas, como `common.typ`), `styles.js` (un bloque por estilo) y `app.js` (controles y la línea para pegar).
- **`templates/`**: un archivo `.typ` por estilo, con sus ajustes (`tok(...)`) arriba. `common.typ` tiene lo compartido. Las medidas van en `u` (1 % del ancho de página), así un estilo se ve igual en un PNG y en un A3.
- **`assets/fonts/`**: Inter 4.1 y JetBrains Mono 2.304 (licencia OFL, de sus repos oficiales). Los emojis salen de la fuente del Mac. X usa su propia tipografía, Chirp, que no tiene licencia pública: la app no la incluye (ver «Fuentes solo locales»).
- **`assets/badges/`**: insignias de verificación oficiales (azul, dorada, gris) de Wikimedia Commons. Ver `SOURCE.md`: solo se muestran si X dice que la cuenta está verificada.

## Tests

```sh
cargo test
```

## Límites conocidos

- Cuentas privadas y tweets borrados: no se pueden descargar (los ya guardados siguen funcionando).
- Tweets citados (quote tweets): aún no se dibujan.
- Vídeos: se usa el fotograma de portada.
- El logo de X no se dibuja: si algún estilo lo lleva, hay que usar el archivo oficial del brand toolkit de X.
- Los iconos de la barra de acciones de X (responder, repost, me gusta…) no se dibujan: el estilo `x` muestra los contadores en texto.
