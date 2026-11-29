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
tp export 123 --size story --theme dark --lang en -o story.png             # historia de Instagram
```

| Opción | Valores |
|---|---|
| `--style` | `classic` (tarjeta tipo X) · `poster` (tipografía grande, para la pared) |
| `--format` / `-f` | `png` (por defecto) · `pdf` · `svg` |
| `--size` | `portrait` 1080×1350 · `square` 1080×1080 · `story` 1080×1920 · `ANCHOxALTO` |
| `--paper` | `a5` · `a4` · `a3` (gana a `--size`; los PDF usan A4 si no lo pones) |
| `--theme` | `light` · `dark` |
| `--lang` | `es` · `en` (fechas y "Me gusta") |
| `--refresh` | vuelve a descargar el tweet aunque ya esté guardado |
| `--library` | carpeta de la biblioteca (por defecto `~/Library/Application Support/tweetprint`, o `TWEETPRINT_HOME`) |

## Cómo funciona

```
enlace → fetch/ (X syndication → FxTwitter de respaldo) → store.rs (copia local: JSON + imágenes)
       → render.rs (plantilla Typst + datos) → PDF / PNG / SVG
```

- **`src/tweet.rs`**: qué es un tweet y cómo sacar el ID de un enlace.
- **`src/fetch/`**: descarga los datos. Primero el endpoint de los tweets incrustados de X; si falla (o es un post largo), FxTwitter. `segments.rs` separa enlaces, @menciones y #hashtags.
- **`src/store.rs`**: la biblioteca local. Cada tweet queda en `tweets/<id>/` con su avatar y fotos, así sigue funcionando aunque lo borren de X.
- **`src/render.rs`**: monta la plantilla con Typst y exporta.
- **`src/labels.rs`**: fechas y números legibles ("3 mar. 2014", "1,9 M").
- **`templates/`**: un archivo `.typ` por estilo. `common.typ` tiene lo compartido. Las medidas van en `u` (1 % del ancho de página), así un estilo se ve igual en un PNG y en un A3.
- **`assets/fonts/`**: Inter 4.1 (licencia OFL, oficial de rsms/inter). Los emojis salen de la fuente del Mac.

## Tests

```sh
cargo test
```

## Límites conocidos

- Cuentas privadas y tweets borrados: no se pueden descargar (los ya guardados siguen funcionando).
- Tweets citados (quote tweets): aún no se dibujan.
- Vídeos: se usa el fotograma de portada.
- La insignia de verificado y el logo de X no se dibujan: si algún estilo los lleva, hay que usar los archivos oficiales del brand toolkit de X.
