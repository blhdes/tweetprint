# Pruebas

Todo lo que hay que probar antes de publicar Postprint, en un solo sitio. Cada casilla dice quién la hace:

- 🤖 El robot, en una app de pruebas con capturas inventadas (`scripts/device-test/device-test.sh`).
- 📸 El robot hace la foto y Claude la mira.
- 🤖✋ A medias: el robot prueba la app, y tú lo que necesita la app real o capturas reales.
- ✋ Tú, con la app real.
- 📋 Claude, en el Mac.

Además:

- **★** = imprescindible. Si tienes poco tiempo, haz solo esas.
- Basta con decir el número y qué ha pasado: «4 bien, 7 sale cortado». Claude marca las casillas.
- Si una captura sale mal, pásala por AirDrop a `samples/fallos/`, en el Mac. Esa carpeta no va a GitHub. Claude la lee con `ios/check/run.sh read samples/fallos/*`.
- Si la app se cierra sola, apunta el número y copia las últimas líneas de la consola de Xcode.

## En el Mac

- [x] 📋 **M1 ★ Lector, guardado y buscador.** Las siete dicen `OK`. La primera lectura de cada una puede tardar de 1 a 3 minutos.
  ```sh
  for t in test wall keep whole find badges screens; do echo "## $t"; ios/check/run.sh $t; done
  ```
- [x] 📋 **M2 Dibujos.** Nada cortado en las imágenes, las hojas A4 y los widgets. Los vídeos duran de 5 a 11 segundos.
  ```sh
  ios/check/run.sh render samples/render; ios/check/run.sh video samples/video
  ```
- [x] 📋 **M3 ★ Compila para iPhone**, sin avisos.
  ```sh
  xcodebuild -project ios/Postprint.xcodeproj -scheme Postprint -configuration Release -destination 'generic/platform=iOS' -derivedDataPath target/ios CODE_SIGNING_ALLOWED=NO build
  ```
- [x] 📋 **M4 Versión de consola.** 16 pruebas bien: `cargo test`
- [x] 📋 **M5 Requisitos de la App Store.** `audit.sh`, de la skill `app-store-release`. Solo puede quedar el ❌ de «File timestamps», que es una falsa alarma.

## En el iPhone

### Antes de empezar

- [ ] ✋ iPhone con iOS 26.2 o posterior, conectado al Mac. Mejor el más antiguo que tengas: ahí se nota si algo va lento.
- [ ] ✋ Si la app ya está instalada, bórrala. La prueba 1 solo vale recién instalada.
- [ ] ✋ Capturas de posts reales: corto, muy largo, con foto, con varias fotos, dos de solo foto del mismo autor, con emojis, con horas o una lista de números, con un post citado, de una cuenta verificada, en modo oscuro, del timeline y en otro idioma.
- [ ] ✋ En Xcode, abre `ios/Postprint.xcodeproj` y pon `Product → Scheme → Edit Scheme… → Run → Build Configuration` en `Release`. Con la otra, cada lectura tarda más del doble.
- [ ] ✋ Elige tu iPhone arriba y pulsa ▶. La primera vez, Xcode registra en tu cuenta de Apple la app, sus dos extensiones y el grupo `group.agu.postprint`.

### Recién instalada

- [ ] **1 ★** 🤖✋ Nada más abrirla, toca **+** y elige una captura. Se ve al momento, atenuada, y se enciende al estar leída. Cuenta los segundos hasta que salga limpia. Si tarda más de 4 o 5, aparece «Preparando la lectura…». Segundos: `___`
- [x] **2 ★** 🤖 Mientras esperas, toca **+** otra vez y elige otra. Salen las dos, una detrás de otra, y las dos quedan en el muro.
- [x] **3** 🤖 Añade una tercera. Ahora tiene que ir mucho más rápido. Segundos: `2,4`
- [x] **4** 🤖 Cierra la app del todo y ábrela. Sale tu último post a pantalla completa, y la flecha de arriba lleva al muro.
- [x] **48** 🤖 Mientras se lee una captura, tócala: vuelves al muro y puedes usarlo. Cuando está leída, sale limpia igual.
- [x] **49** 📸 Con la captura en pantalla, arriba solo está su reloj. El del iPhone vuelve con la imagen limpia.

### Leer bien

- [ ] **5 ★** 🤖✋ Añade el resto de las capturas. El texto sale entero, con su autor y su foto, y sin nada de lo que X pone alrededor:
  - [ ] 🤖✋ corto
  - [ ] 🤖✋ muy largo
  - [ ] 🤖✋ con foto
  - [ ] 🤖✋ con varias fotos: salen juntas, como en X
  - [ ] 🤖✋ solo foto: los dos del mismo autor se quedan en el muro
  - [ ] 🤖✋ con emojis: no se leen de la imagen, se añaden a mano
  - [ ] 🤖✋ con horas o números: nada cortado
  - [ ] 🤖✋ con un post citado: sale solo el texto principal, sin la cita
  - [ ] 🤖✋ cuenta verificada: el nombre, sin la insignia
  - [ ] 🤖✋ modo oscuro
  - [ ] 🤖✋ timeline: sale el primero que se ve con su autor
  - [ ] 🤖✋ otro idioma
  - [ ] 🤖✋ con «Mostrar traducción» encima del texto: el botón no entra
  - [ ] 🤖✋ con una foto tan alta que tapa la fecha: sale entera y sin la caja de responder
- [x] **6** 🤖 Añade una captura que ya tenías. No se repite: se abre la de antes.
- [x] **7** 🤖 Toca la imagen, corrige una palabra y pulsa «Listo». Añade otra vez la misma captura: no se repite y conserva tu corrección.
- [ ] **8** ✋ Pon el modo avión y añade una captura. Funciona igual.

### Buscar posts en tus capturas

- [ ] **9 ★** 🤖✋ Toca la rueda dentada → «Buscar posts en mis capturas» y da acceso a todas las fotos. El contador avanza, el muro se llena solo y la pantalla no se apaga. Capturas: `___` Minutos: `___`
- [x] **10 ★** 🤖 Pulsa «Parar» a la mitad. Para al momento y se queda con lo encontrado.
- [x] **11 ★** 🤖 Toca los que no quieras y pulsa «Guardar». Solo después ofrece borrar las capturas.
- [x] **12** 🤖 Pulsa «Borrar», con capturas que no te importe perder. iOS pregunta: si dices que no, no se borra nada; si dices que sí, están 30 días en Eliminado.
- [x] **13** 🤖 Busca otra vez. Sigue con las que faltaban y no repite ninguna. Cuando no queda nada: «No hay posts nuevos entre tus capturas».
- [x] **14** 🤖 Con más de 100 capturas por mirar, cierra la app a media búsqueda y busca de nuevo. No empieza de cero.
- [x] **15** 🤖 Si dice que hay más solo en tu iCloud, tócalo: las descarga y las mira.
- [x] **16** 🤖 En los Ajustes del iPhone, quítale el acceso a Fotos y busca. Lo dice y te lleva a Ajustes. Con acceso solo a algunas fotos, avisa de que ha mirado solo esas.

### Menú Compartir

- [ ] **17 ★** 🤖✋ En Fotos, abre una captura → Compartir → Postprint (si no sale, está en «Más»). Se ve atenuada mientras se lee, y se limpia ahí mismo. La primera vez también se prepara. Segundos: `___`
- [ ] **18** 🤖✋ Pulsa «Copiar» y pégala en Notas. Luego «Listo», y abre la app: es el primer post.
- [ ] **19 ★** 🤖✋ Comparte otra y cierra el menú antes de que termine. Abre Postprint: la acaba de leer y la guarda.
- [ ] **20** ✋ Comparte una captura recién hecha, desde su vista previa, y otra que te haya llegado por WhatsApp.
- [ ] **21** 🤖✋ Comparte una foto normal de la cámara. No se cierra. Si no tiene letras, dice «No hay texto en esta imagen».

### Limpiar la última captura

- [ ] **22 ★** 🤖✋ Añade el botón al Centro de control y tócalo. Se abre la app con tu última captura ya limpia.
- [ ] **23** ✋ Lo mismo desde la pantalla bloqueada, la app Atajos y el botón de acción, si tu iPhone lo tiene.
- [ ] **24** ✋ Dile a Siri «Limpia la última captura con Postprint».
- [x] **25** 🤖 Úsalo dos veces con la misma captura. La segunda abre el post que ya tenías.

### Ver, buscar y cambiar

- [x] **26** 🤖 Desliza un post hacia los lados: Clásico, Póster y Mono. Al volver a entrar, sigue el que dejaste.
- [x] **27** 📸 En los ajustes de la app, cambia la fuente y el color. Cambian los hashtags y las menciones, y «Sin color» los deja como el resto. Mono conserva su fuente.
- [x] **28** 📸 Pasa el iPhone a modo oscuro. La app cambia con él.
- [x] **29** 🤖 Con 7 posts o más aparece el buscador. Busca una palabra sin tildes y un autor.
- [ ] **30** 🤖✋ Con el muro lleno, sube y baja deprisa. No se atasca. Posts: `___`
- [x] **45** 🤖 En un post largo, abajo a la izquierda sale «Frase» (en uno corto, no). Toca una frase → «Listo»: queda solo ella, más grande. «Post entero» lo devuelve como estaba.
- [x] **46** 🤖 Ahí mismo, pasa el dedo por varias palabras: se quedan esas. Al corregir el texto sale el post entero, y la frase sigue.
- [x] **47** 📸 En Póster, la foto de perfil sale al pie, junto al usuario. En Mono no sale.

### Sacar las imágenes

- [ ] **31 ★** 🤖✋ Abre un post → «Compartir» → Vertical, Cuadrado e Historia, y guárdalas en Fotos. Salen enteras y nítidas.
- [x] **32** 🤖 «Para imprimir» da una hoja A4.
- [x] **33** 📸 «Vídeo, de la captura a la imagen» dura de 5 a 11 segundos y acaba con el post entero.
- [x] **34** 🤖 Elige «Oscuro» en ese menú y comparte. La imagen sale oscura.
- [x] **35** 🤖 En el muro, mantén pulsado un post → «Seleccionar varios», elige tres y compártelos. «Carrusel» da tres imágenes en orden. «Juntos, para imprimir», una hoja A4 con las tres.

### Widget

- [ ] **36** 🤖✋ Añade «Tu muro» en pequeño, mediano, grande y en la pantalla bloqueada. Sale un post entero. Los que llevan foto no salen.
- [ ] **37** ✋ Tócalo. Se abre ese post.
- [ ] **38 ★** 🤖✋ En el muro, mantén pulsado ese post → «Borrar». Desaparece del muro y del widget.
- [ ] **39** ✋ Unas 4 horas después, muestra otro.

### Letra grande, VoiceOver e idiomas

- [x] **40 ★** 📸 Letra al máximo (Accesibilidad → Pantalla y tamaño del texto → Texto más grande). En «Compartir» no se corta nada y se puede deslizar. Mira también los ajustes de la app, la búsqueda en tus capturas y «Frase» en un post largo.
- [x] **41 ★** 🤖 VoiceOver. En el muro lee el texto, el autor y «Con una foto». Si solo hay foto, dice «Foto». Al abrir un post dice también el estilo.
- [ ] **42** ✋ «Reducir movimiento». La captura pasa a la imagen limpia sin la animación larga.
- [x] **43** 📸 Pon la app en alemán y en japonés (Ajustes → Apps → Postprint → Idioma; si no sale, añade otro idioma en General → Idioma y región). No hay textos cortados ni en inglés.

### Actualizar

- [ ] **44 ★** ✋ Vuelve a instalarla desde Xcode, sin borrarla. Tus posts siguen ahí.

## Lo que no se puede probar a mano

- **Algo dañado en el menú Compartir.** Probado en el Mac el 23/12/2026: no bloquea a los demás.
- **El aviso «No se pueden abrir tus posts».** Solo compilado.
- **El bloqueo del lector de Apple.** Visto una vez en el Mac, no se sabe provocar. Si pasa, a los 5 minutos la app dice «El iPhone no responde». Apunta qué estabas haciendo.

**Límites conocidos:**

- En capturas pequeñas en japonés o chino puede fallar la última letra de una mención.
- Algún emoji puede dejar un signo o un número suelto en el texto (⚽️, 🚀). Se quita a mano.

## Resultados

| Fecha | Dónde | Qué ha pasado |
|---|---|---|
| 24/12/2026 | Mac | Antes de esta lista: M1 y M3 bien. M2: 77 dibujos iguales, píxel a píxel, que antes de los 13 arreglos. M5: solo la falsa alarma. M4 sin lanzar |
| 24/12/2026 | Mac | Con la app de pruebas ya hecha: M1 a M5 bien, y la app de la App Store es igual que antes. Capturas inventadas: 42 bien; la de emojis los lee como letras sueltas (casilla 5). Post citado: sale solo el texto principal. El lector de Apple se bloqueó en 3 de 4 vueltas de esa prueba, y ninguna en M1. Sin explicar: se mira en la prueba 1, en el iPhone |
| 24/12/2026 | iPhone 13 | Primera pasada del robot, solo «Recién instalada»: la app se congeló al abrirse el primer post. Casillas 1 a 4 sin probar |
| 25/12/2026 | Mac | Arreglados el bloqueo y el lector. 60 capturas reales: de las 50 normales, 43 perfectas (antes 23) y 49 con texto y foto bien (antes 32). Inventadas: 17 de 17. Repetidas después de los arreglos: M1, las siete OK; M2, dibujos, vídeos y widgets iguales que antes, píxel a píxel; M3, sin avisos, y sin nada del robot dentro. Falta el iPhone |
| 25/12/2026 | iPhone 13 | Pasada entera del robot, secciones 3 a 11, con el código final: 53 casillas comprobadas y ningún fallo. Marcadas las 27 que son solo suyas; a otras 26 les falta la mitad a mano. Por el camino se arreglaron cosas de la app: la letra al máximo, los grises en oscuro, un título cortado en alemán, VoiceOver en «Frase», la animación de limpieza, la vuelta al muro y un post que salía en el estilo de otro. Lo corregido se guarda ahora al momento: antes se perdía si la app se cerraba enseguida |
| 26/12/2026 | Mac | Repetidas con ese mismo código: M1, las siete OK; M2, nada cortado, y vídeos de 5,2 a 10,7 segundos; M3, sin avisos y sin nada del robot dentro; M4, 16 bien; M5, solo la falsa alarma |
| 26/12/2026 | Mac | Sin ruedecitas y con un solo reloj: cambian la 1 y la 17, la 2 pierde la marca y entran la 48 y la 49. Repetidas M1 y M3, y las pruebas de la app en el Mac: bien. De M2, solo la duración de los vídeos; M4 y M5, no. En M1, `screens` se quedó dos veces sin respuesta del lector de Apple y a la tercera pasó, con el mismo código |
| 26/12/2026 | iPhone 13, iOS 27.2.1 | Con el robot: secciones 3, 4, 6 y 7 y la casilla 26, sin fallos. En el vídeo de la 49, con un post abierto, los dos relojes se pisaban un cuarto de segundo al entrar la captura: arreglado, y repetidas la 2, la 7, la 22, la 25, la 48 y la 49. Marcadas la 2, la 48 y la 49. En el Mac, otra vez con ese código: M3 y las pruebas de la app menos la búsqueda, bien; de M1, solo `test` |

Después de esto vienen TestFlight y la tienda: [`store/RELEASE.md`](store/RELEASE.md).
