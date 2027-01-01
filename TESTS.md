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

- [x] 📋 **M1 ★ Lector, guardado y buscador.** Las ocho dicen `OK`. La primera lectura de cada una puede tardar de 1 a 3 minutos.
  ```sh
  for t in test wall keep whole find badges emojis screens; do echo "## $t"; ios/check/run.sh $t; done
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

- [x] **1 ★** 🤖✋ Nada más abrirla, toca «Elegir una captura» y elige una. Se ve al momento, atenuada, y se enciende al estar leída. Cuenta los segundos hasta que salga limpia. Si tarda más de 4 o 5, aparece «Preparando la lectura…». Segundos: `___`
- [x] **2 ★** 🤖 Mientras esperas, toca «Añadir captura» y elige otra. Salen las dos, una detrás de otra, y las dos quedan en el muro.
- [x] **3** 🤖 Añade una tercera. Ahora tiene que ir mucho más rápido. Segundos: `2,4`
- [x] **4** 🤖 Cierra la app del todo y ábrela. Se abre en el muro, con tu último post el primero.
- [x] **48** 🤖 Mientras se lee una captura, tócala: vuelves al muro y puedes usarlo. Cuando está leída, sale limpia igual.
- [x] **49** 📸 Con la captura en pantalla, arriba solo está su reloj. El del iPhone vuelve con la imagen limpia.
- [x] **53 ★** 📸 Recién instalada, la captura de ejemplo se limpia sola, y otra vez si la tocas. Debajo están «Elegir una captura» y «Buscar posts en mis capturas». No pide ningún permiso hasta que tocas la segunda.

### Leer bien

- [x] **5 ★** 🤖✋ Añade el resto de las capturas. El texto sale entero, con su autor y su foto, y sin nada de lo que X pone alrededor:
  - [x] 🤖✋ corto
  - [x] 🤖✋ muy largo
  - [x] 🤖✋ con foto
  - [x] 🤖✋ con varias fotos: salen juntas, como en X
  - [x] 🤖✋ solo foto: los dos del mismo autor se quedan en el muro
  - [x] 🤖✋ con emojis: salen los mismos y en su sitio, también los del nombre
  - [x] 🤖✋ con horas o números: nada cortado
  - [x] 🤖✋ con un post citado: sale solo el texto principal, sin la cita
  - [x] 🤖✋ cuenta verificada: el nombre y su insignia, azul, dorada o gris
  - [x] 🤖✋ modo oscuro
  - [x] 🤖✋ timeline: sale el primero que se ve con su autor
  - [x] 🤖✋ otro idioma
  - [x] 🤖✋ con «Mostrar traducción» encima del texto: el botón no entra
  - [x] 🤖✋ con una foto tan alta que tapa la fecha: sale entera y sin la caja de responder
  - [x] 🤖✋ una cita entre comillas: salen las dos comillas, y el punto del final
  - [x] 🤖 un usuario con «_» y una mención que acaba en número: salen enteros
- [x] **6** 🤖 Añade una captura que ya tenías. No se repite: se abre la de antes.
- [x] **7** 🤖 Toca la imagen, corrige una palabra y pulsa «Listo». Añade otra vez la misma captura: no se repite y conserva tu corrección.
- [x] **50 ★** 🤖✋ La insignia de una cuenta verificada sale en los tres estilos: junto al nombre en Clásico, y junto al usuario en Póster y Mono. Azul, dorada y gris. Si cambias el nombre o el usuario, se quita.
- [x] **8** ✋ Pon el modo avión y añade una captura. Funciona igual.

### Buscar posts en tus capturas

- [x] **9 ★** 🤖✋ Toca la rueda dentada → «Buscar posts en mis capturas» y da acceso a todas las fotos. El contador avanza, el muro se llena solo y la pantalla no se apaga. Capturas: `___` Minutos: `___`
- [x] **10 ★** 🤖 Pulsa «Parar» a la mitad. Para al momento y se queda con lo encontrado.
- [x] **11 ★** 🤖 Toca los que no quieras y pulsa «Guardar». Solo después ofrece borrar las capturas.
- [x] **12** 🤖 Pulsa «Borrar», con capturas que no te importe perder. iOS pregunta: si dices que no, no se borra nada; si dices que sí, están 30 días en Eliminado.
- [x] **13** 🤖 Busca otra vez. Sigue con las que faltaban y no repite ninguna. Cuando no queda nada: «No hay posts nuevos entre tus capturas».
- [x] **14** 🤖 Con más de 100 capturas por mirar, cierra la app a media búsqueda y busca de nuevo. No empieza de cero.
- [x] **15** 🤖 Si dice que hay más solo en tu iCloud, tócalo: las descarga y las mira.
- [x] **16** 🤖 En los Ajustes del iPhone, quítale el acceso a Fotos y busca. Lo dice y te lleva a Ajustes. Con acceso solo a algunas fotos, avisa de que ha mirado solo esas.

### Menú Compartir

- [x] **17 ★** 🤖✋ En Fotos, abre una captura → Compartir → Postprint (si no sale, está en «Más»). Se ve atenuada mientras se lee, y se limpia ahí mismo. La primera vez también se prepara. Segundos: `___`
- [x] **18** 🤖✋ Pulsa «Copiar» y pégala en Notas. Luego «Listo», y abre la app: es el primer post.
- [x] **19 ★** 🤖✋ Comparte otra y cierra el menú antes de que termine. Abre Postprint: la acaba de leer y la guarda.
- [x] **20** ✋ Comparte una captura recién hecha, desde su vista previa, y otra que te haya llegado por WhatsApp.
- [x] **21** 🤖 Comparte por error una foto normal, sin letras. No se cierra: dice «No hay texto en esta imagen», y el muro queda igual.

### Limpiar la última captura

- [x] **22 ★** 🤖✋ Añade el botón al Centro de control y tócalo. Se abre la app con tu última captura ya limpia.
- [x] **23** ✋ Lo mismo desde la pantalla bloqueada, la app Atajos y el botón de acción, si tu iPhone lo tiene.
- [x] **24** ✋ Dile a Siri «Limpia la última captura con Postprint».
- [x] **25** 🤖 Úsalo dos veces con la misma captura. La segunda abre el post que ya tenías.

### Ver, buscar y cambiar

- [x] **26** 🤖 Desliza un post hacia los lados: Clásico, Póster y Mono. Al volver a entrar, sigue el que dejaste.
- [x] **27** 📸 En los ajustes de la app, cambia la fuente y el color. Cambian los hashtags y las menciones, y «Sin color» los deja como el resto. Mono conserva su fuente.
- [x] **28** 📸 Pasa el iPhone a modo oscuro. La app cambia con él.
- [x] **29** 🤖 Con 7 posts o más aparece la lupa. Tócala y busca una palabra sin tildes y un autor. La cruz devuelve los botones.
- [x] **30** 🤖✋ Con el muro lleno, sube y baja deprisa. No se atasca. Posts: `___`
- [x] **45** 🤖 En un post largo, abajo a la izquierda sale «Frase» (en uno corto, no). Toca una frase → «Listo»: queda solo ella, más grande. «Post entero» lo devuelve como estaba.
- [x] **46** 🤖 Ahí mismo, pasa el dedo por varias palabras: se quedan esas. Al corregir el texto sale el post entero, y la frase sigue.
- [x] **47** 📸 En Póster, la foto de perfil sale al pie, junto al usuario. En Mono no sale.
- [x] **54 ★** 🤖 Con acceso a todas las fotos, si tienes capturas nuevas con un post que no está en el muro, espera la última, la primera del muro. «Limpiar» la limpia ahí mismo. Al momento entra la siguiente en su sitio, y así hasta la última. Las que haces con la app abierta salen solas. Si borras una, o si la mantienes pulsada y eliges «Ocultar», no vuelve. Sin acceso no sale nada, ni lo pide.
- [x] **51** 🤖 Con un post abierto, arriba hay tres puntos: dicen en qué estilo estás, y al tocarlos cambias.
- [x] **56 ★** 🤖✋ Con el iPhone en claro, pasa un post a «Oscuro» y vuelve al muro. Entra y sal otra vez. Solo cambia ese post: el muro no parpadea en ningún momento, y el reloj se lee siempre. Al revés, igual.
- [x] **57 ★** ✋ Haz tres capturas seguidas de posts distintos y vuelve a la app enseguida, con la miniatura aún en pantalla. Al irse, sale la última. La limpias, y sale la siguiente.
- [x] **70 ★** 🤖 En los ajustes de la app, «Tamaño del texto»: Pequeño, Mediano (el de partida) y Grande (el de la 1.0). Cambian a la vez la frase de arriba y los posts cortos; los largos, que ya salen más pequeños, se quedan como estaban. Al cerrar y abrir la app sigue el que elegiste.
- [ ] **71 ★** 🤖✋ En el muro, junta o separa dos dedos: pasa por 5, 3, 2 y 1 columnas siguiendo los dedos, y el post que tocas se queda debajo. Con una sola es un feed: de lado a lado, sin marcos, y cada post con su alto. Al bajar, los botones se apartan; al subir, vuelven. Al cerrar y abrir la app sigue como lo dejaste. A mano: ¿va suave, también con el muro lleno?

### Sacar las imágenes

- [x] **31 ★** 🤖✋ Abre un post → «Compartir» → Vertical, Cuadrado e Historia, y guárdalas en Fotos. Salen enteras y nítidas.
- [x] **32** 🤖 «Para imprimir» da una hoja A4.
- [x] **33** 📸 «Vídeo, de la captura a la imagen» dura de 5 a 11 segundos y acaba con el post entero.
- [x] **34** 🤖 Elige «Oscuro» en ese menú y comparte. La imagen sale oscura.
- [x] **35** 🤖 En el muro, mantén pulsado un post → «Seleccionar varios», elige tres y compártelos. «Carrusel» da tres imágenes en orden. «En cuadrícula, para imprimir», una hoja A4 con las tres.
- [x] **52 ★** 🤖 En «Compartir» salen los tres estilos en pequeño, con tu post. Tocas uno, y cambian la imagen que sacas y el post de detrás.
- [x] **55 ★** ✋ «Compartir» → «Historia» → Instagram → historia. Se abre Instagram con la imagen puesta, sin el aviso «Content currently unavailable». No hace falta publicarla. «Guardar imagen» la deja en Fotos.
- [x] **69** 📸 Ahí mismo, con varios elegidos, «En tiras, para imprimir» da una hoja A4 con un post debajo de otro, enteros y a todo el ancho. Debajo se elige la marca para cortar: «Sin marcas» (al principio), «Línea de puntos» o «Rayitas». La que dejas sigue ahí la próxima vez.

### Widget

- [x] **36** 🤖✋ Añade «Tu muro» en pequeño, mediano y grande. En la pantalla bloqueada no se ofrece. Sale un post entero. Los que llevan foto no salen.
- [x] **37** ✋ Tócalo. Se abre ese post.
- [x] **38 ★** 🤖✋ En el muro, mantén pulsado ese post → «Borrar». Desaparece del muro y del widget.
- [ ] **39** ✋ Media hora después, muestra otro.

### Letra grande, VoiceOver e idiomas

- [x] **40 ★** 📸 Letra al máximo (Accesibilidad → Pantalla y tamaño del texto → Texto más grande). En «Compartir» no se corta nada y se puede deslizar. Mira también la bienvenida, los ajustes de la app, la búsqueda en tus capturas y «Frase» en un post largo.
- [x] **41 ★** 🤖 VoiceOver. En el muro lee el texto, el autor y «Con una foto». Si solo hay foto, dice «Foto». Al abrir un post dice también el estilo.
- [x] **42** ✋ «Reducir movimiento». La captura pasa a la imagen limpia sin la animación larga.
- [x] **43** 📸 Pon la app en alemán y en japonés (Ajustes → Apps → Postprint → Idioma; si no sale, añade otro idioma en General → Idioma y región). No hay textos cortados ni en inglés.

### Actualizar

- [x] **44 ★** ✋ Vuelve a instalarla desde Xcode, sin borrarla. Tus posts siguen ahí.
- [x] **58 ★** 🤖✋ Actualiza desde la 1.0. Siguen todos tus posts, en su orden y con su estilo, y se ven como antes.

### Instagram

Solo posts de foto y pie. Reels, historias y comentarios, más adelante.

- [x] **59 ★** 🤖 Añade una captura de un post de Instagram con el pie cortado («… más»). Sale la foto entera y el usuario debajo, sin «@» y sin el trozo de pie.
- [x] **60** 🤖 Con un pie corto, que se ve entero, basta una captura: la foto y, debajo, el pie más pequeño.
- [x] **61 ★** 🤖 Toca «más» en ese mismo post, haz otra captura y añádela. Se junta con la primera: un solo post, con la foto y el pie entero. En modo oscuro, igual.
- [x] **62** 🤖 Al revés, primero la del pie y luego la de la foto: también un solo post. Si añades otra vez cualquiera de las dos, no se repite.
- [x] **63 ★** 🤖 Si la primera captura no enseña nada del pie, la app no puede saber que van juntas. Abre el post de la foto y toca «Añadir el pie»: eliges la otra y aparece. Si eliges una que no lo tiene, lo dice y no cambia nada. En un post de X no sale ese botón.
- [x] **64** 🤖 Haz las dos capturas seguidas y vuelve a la app: esperan en el muro, una detrás de otra. Al limpiarlas queda un solo post.
- [x] **65** 🤖 «Buscar posts en mis capturas» junta las dos capturas de un post, y al borrar se lleva las dos.
- [x] **66 ★** 📸 Los tres estilos, en claro y en oscuro: primero la foto, y el pie debajo. Los posts de X siguen como antes.
- [x] **67** 📸 «Compartir» saca un post de Instagram entero en Vertical, Cuadrado, Historia y «Para imprimir».
- [x] **68** 📸 «Añadir el pie», su aviso y la pantalla de corregir, con la letra al máximo, en alemán y en japonés: nada cortado.

## Lo que no se puede probar a mano

- **Algo dañado en el menú Compartir.** Probado en el Mac el 23/12/2026: no bloquea a los demás.
- **El aviso «No se pueden abrir tus posts».** Solo compilado.
- **El bloqueo del lector de Apple.** Visto una vez en el Mac, no se sabe provocar. Si pasa, a los 5 minutos la app dice «El iPhone no responde». Apunta qué estabas haciendo.

**Límites conocidos:**

- En capturas pequeñas en japonés o chino puede fallar la última letra de una mención.
- Un emoji más nuevo que el iPhone no se reconoce, y alguno puede faltar o salir uno casi igual. Se corrige a mano.
- Los posts guardados antes de leer los emojis siguen sin ellos. Se corrigen a mano, o se borra el post y se añade otra vez la captura.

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
| 27/12/2026 | Mac | Insignia de verificado dentro de la imagen, y los tres estilos a la vista (puntos y «Compartir»): entran la 50, la 51 y la 52, y pierden la marca la 40, la 41 y la 43. Repetidas M1, M2 y M3 y las pruebas de la app en el Mac: bien. En M1, `screens` se quedó dos veces sin respuesta del lector de Apple y a la tercera pasó; `badges` avisa de una tilde perdida («Ángela» → «Angela») en 2 de 216 dibujos, que es del lector. Las 60 capturas reales, igual que antes: 43 perfectas de 50. No hay ninguna gris real entre ellas. Sin probar en el iPhone |
| 27/12/2026 | iPhone 13, iOS 27.2.1 | Con el robot: secciones 4, 8, 9 y 11, sin fallos de la app. Insignia azul, dorada y gris en su sitio, y se va al cambiar el nombre. Los puntos y las miniaturas de «Compartir», también en alemán, en japonés y con la letra al máximo. Marcadas la 40, la 41, la 43, la 51 y la 52; a la 5 y a la 50 les falta la mitad a mano. La 7 se paró por el robot, que preguntó por «Volver» mientras cambiaba la pantalla: arreglado y repetida, bien |
| 27/12/2026 | Mac | Portada nueva: la bienvenida se limpia sola, la última captura espera en el muro y la app se abre en él. Entran la 53 y la 54, y pierden la marca la 2, la 4, la 29, la 40, la 41, la 43 y la 48. Repetidas M3 y las pruebas de la app en el Mac: bien. De M1, cinco de siete OK (sin `badges` ni `screens`: el lector no ha cambiado). De M2, solo que las imágenes se dibujan todas; ni vídeos ni widgets. M4 y M5, no. Arreglado por el camino: en el muro, la captura salía estrecha y sin el post a la vista, y sobre una captura oscura no se veía el botón. Sin probar en el iPhone |
| 27/12/2026 | iPhone 13, iOS 27.2.1 | Con el robot, la portada nueva: secciones 3 y 5 a 11 y la mitad de la 7. Marcadas la 2, la 4, la 29, la 40, la 41, la 43, la 48, la 53 y la 54. Arreglado en la app: en los ajustes se transparentaba el botón de debajo, y en alemán «Añadir captura» salía con un «+» en vez de su nombre. Una vez, en alemán, los ajustes se cerraron a medio segundo: fue un toque de Ale en el iPhone, no un fallo. La app de pruebas apunta ahora quién cierra cada pantalla. El informe no contaba las pruebas que se paran a medias dentro de una función común: arreglado |
| 27/12/2026 | Mac | Del rato de Ale con la app real: todo bien menos dos cosas, ya cambiadas. Compartir a Instagram daba «Content currently unavailable»: la app hace ahora el archivo antes, y a Instagram le llega la imagen misma (entra la 55, que solo puede comprobar Ale). Y los emojis se leen, en el texto y en el nombre. Pierden la marca la 31, la 32, la 33, la 34 y la 35, porque ahora se comparte de otra manera. Repetidas M1, con una prueba más, y M3: bien. En los posts inventados salen 410 de 411 emojis. En las 63 capturas reales solo cambian los emojis. Las pruebas de la app en el Mac, bien; la búsqueda y la portada, a la segunda, porque el lector de Apple no respondía. Sin probar en el iPhone |
| 27/12/2026 | iPhone 13, iOS 27.2.1 | Con el robot, los emojis y compartir: secciones 4 y 9. Arreglado en la app: el menú «Compartir» podía abrirse demasiado bajo, con los tamaños cortados. Repetidas las cuatro pruebas afectadas, bien. Marcadas la 32, la 33, la 34 y la 35; a la 31 le falta la mitad a mano. Dos paradas que no eran de la app: un toque de Ale, sin querer, y la primera lectura tras instalar, que una vez pasó de 90 segundos (al repetir, bien) |
| 27/12/2026 | iPhone 13, a mano | Ale, con la app real instalada a las 21:34: Instagram recibe la imagen, «Guardar imagen» la deja en Fotos y los emojis de su captura salen bien. Marcadas la 5.6, la 31 y la 55. Sin probar: «Vertical» como publicación de Instagram. Encuentra dos cosas nuevas: el muro cambia de claro a oscuro un momento al entrar y salir de un post con modo propio, y las capturas nuevas no siempre salen, y de una en una |
| 28/12/2026 | Mac | Arregladas las dos: un post en oscuro ya no cambia la app entera, solo su pantalla y su reloj (entra la 56), y la app se entera de las capturas que llegan con ella abierta y las pone en cola (cambia la 54, que pierde la marca, y entra la 57). La prueba nueva del muro falla con el código de antes y pasa con este. Repetidas M3 y las pruebas de la app en el Mac: bien, menos la búsqueda, que se quedó sin respuesta del lector de Apple. M1 no: el lector no ha cambiado. Sin probar en el iPhone |
| 28/12/2026 | iPhone 13, iOS 27.2.1 | Con el robot: secciones 5 y 7, y con el código final la 4, la 8 y la 9, sin fallos pendientes. Marcada la 54; a la 56 le falta la mitad a mano. En los vídeos, el muro no parpadea al entrar y salir de un post con modo propio. Arreglado en la app: sobre un post oscuro, el menú «Compartir» seguía claro y casi no se leía, y al corregir el texto el teclado no iba a juego con la pantalla. Sin explicar: una vez, la captura en espera no salió en un minuto. En 88 intentos seguidos no se ha repetido. Después, en el Mac, `screens` y `front`: bien |
| 28/12/2026 | iPhone 13, a mano | Ale, con la app real instalada a las 11:09, dos ratos: el muro y el menú Compartir, y lo de fuera de la app (Centro de control, pantalla bloqueada, Atajos, Siri, widget y Reducir movimiento). Todo bien. Marcadas la 17, 18, 19, 20, 22, 23, 24, 36, 37, 38, 42, 44, 56 y 57. La 21 pasa a ser solo del robot. No dijo los segundos de la 17. Pide cambiar el widget cada 30 minutos, poder pasar de un post a otro en él, y quitar el de la pantalla bloqueada |
| 28/12/2026 | Mac | Widget: cambia cada 30 minutos, y sin el de la pantalla bloqueada (cambian la 36 y la 39). Los de la pantalla de inicio salen idénticos a los de antes, píxel a píxel. `screens` y M3, bien; `front` se quedó sin respuesta del lector de Apple, y no toca el widget. Sin instalar |
| 28/12/2026 | Mac, con capturas reales | La mitad a mano de la 5 y las suyas, sin el iPhone: las 60 capturas reales de Ale, que cubren todos los tipos, leídas con el código de hoy. De las 50 normales, 49 con el texto y la foto bien y 44 perfectas; la otra tiene una letra en mayúscula de más. Los nombres que fallan son los que ya fallaban. Dos cosas solo están probadas con capturas inventadas: dos posts de solo foto del mismo autor, y la insignia gris |
| 30/12/2026 | Mac | Instagram, en la rama `feat/instagram`: entran la 58 y de la 59 a la 68, sin pasar aún por el iPhone. Pantallas inventadas en los 8 idiomas: bien, después de arreglar dos cosas del lector: con Instagram en japonés o chino, un pie en español perdía las tildes, y con el pie en japonés, chino o coreano fallaba el usuario. Un muro como el de la 1.0 se abre entero. Las capturas reales de X y de Instagram, igual que antes de esos arreglos. De M1, `keep`, `find` y `test`: OK; M3, bien. Sin repetir: el resto de M1, M2, M4 y M5 |
| 30/12/2026 | iPhone 13, iOS 27.2.1 | Con el robot: secciones 4 a 9, 12 y 13, sin fallos pendientes. Arreglado en la app: en el pie de un post de Instagram, el iPhone leía «@ejemplo8» como «@ejemplos»; en el Mac no pasaba. Repetidas las tres pruebas afectadas, bien. Hoja en tiras, con las tres marcas para cortar: bien. Marcadas la 35 y de la 59 a la 69; a la 58 le falta la mitad a mano. Los posts de X, como siempre |
| 30/12/2026 | Mac | Entra la hoja en tiras (casilla 69), y la 35 cambia de nombre. Las pruebas de la app en el Mac: las 270 bien, a la segunda. Dos fallaban por la propia prueba: el muro de la 1.0 se miraba el último, detrás de otros muros, y se borraba un archivo con su nombre viejo. De M2, los 88 dibujos de siempre, iguales píxel a píxel que antes de las tiras; M3, bien. De M1, siete de ocho OK (sin `emojis`). Sin repetir: vídeo, M4 y M5 |
| 31/12/2026 | iPhone 13, a mano | Ale, con la app real instalada el 30/12 a las 23:26: no falta ningún post, y la hoja para imprimir se ve bien. Marcada la 58. No dijo nada aparte del orden ni del estilo, ni si la hoja la vio en papel o en pantalla. Sin probar en la app real: Instagram |
| 31/12/2026 | Mac | Una cita entre comillas podía salir a medias: «feliz.”» se leía «felizi». Arreglado, y entra la 5.15. En las 60 capturas reales de X solo cambia una, a mejor; las de Instagram, iguales. De M1, `test`, `keep`, `find`, `whole`, `wall` y `screens` (a la segunda): OK. M3 y las pruebas de la app que leen capturas, bien. Los pies de Instagram no llevan el arreglo |
| 31/12/2026 | iPhone 13, iOS 27.2.1 | Con el robot: la cita inventada de la 5.15, bien; falta la mitad a mano. Y en la app real, con el sí de Ale: dos capturas de un post de foto de Instagram, una con el pie abierto, se limpian y se juntan solas en un post, con la foto entera, el usuario y el pie. Los 33 posts que había siguen igual y en su orden |
| 31/12/2026 | Mac | Un usuario podía quedarse en su primer «_», y la cifra final de una mención pasar por letra. Arreglado, y entra la 5.16. Las 60 capturas reales de X y las 51 de Instagram se leen igual que antes. De M1, `test`, `keep`, `whole`, `wall` y `badges`: OK; `find` a la segunda y `screens` a la tercera. Las pruebas de la app: 261 bien y 2 mal, la búsqueda que sigue y el post compartido, porque el lector de Apple dejó de contestar con el Mac sin memoria. Repetidas solas, bien. Sin pasar: `emojis`, M2 y vídeo |
| 31/12/2026 | iPhone 13, iOS 27.2.1 | Con el robot: la sección 4 entera, sin fallos. Marcada la 5.16. Instalada en la app real a las 12:21, sin abrirla |
| 31/12/2026 | iPhone 13, a mano | Ale, con la app real instalada a las 12:21: salen todos los posts, y la cita que salía a medias, añadida otra vez, sale bien. Marcada la 5.15 |
| 01/01/2027 | Mac | Tamaño del texto, en Ajustes: entra la 70, y pierden la marca la 27, la 40 y la 43, porque esa pantalla cambia. De M2, los dibujos: con «Grande», los 9 comparados salen iguales que antes, píxel a píxel; con «Mediano» bajan los cortos y los largos se ven igual; las tiras no cambian. Sin repetir los vídeos ni los widgets. M3, sin avisos. Las pruebas de la app en el Mac (`screens`, `store`, `front`, `updating` y `sharing`), bien: dos de `screens` medían «es largo» con el tamaño nuevo, y ahora lo hacen como la app. El robot compila. Sin pasar por el iPhone |
| 01/01/2027 | iPhone 13, iOS 27.2.1 | Con el robot: secciones 8 y 11 enteras, sin fallos pendientes. Marcadas la 27, la 40, la 43 y la 70. Arreglado en la app, de cuando entraron las tiras: con la letra al máximo, «Compartir» de varios posts se salía por la derecha, porque «Línea de puntos» no podía partirse. Ahora el robot mide ese ancho, y que se llegue a los tres tamaños del texto. Repetidas las cuatro pruebas afectadas, bien: la de la letra al máximo, a la segunda, por un fallo del propio robot. Instalada en la app real a las 18:43, sin abrirla |
| 01/01/2027 | Mac | Pellizcar el muro: entra la 71, sin marcar. Prueba nueva, `pinching`: con dedos inventados, pasa por 5, 3, 2 y 1 columnas arriba, en medio y al final de un muro de 300 posts, y compara lo que se ve antes y después. Entre cuadrículas no se mueve ni un punto; en el feed, medio punto como mucho. También con el Mac cargado. Arreglado por el camino: a veces el muro acababa en otro sitio, y cada movimiento recalculaba el muro escondido (de 13 ms a 1). Empezar cuesta unos 45 ms desde 2 columnas y unos 110 desde 5. De M2, los 142 dibujos, iguales píxel a píxel que antes; sin repetir los vídeos. M3, sin avisos. `screens`, `store`, `front`, `updating` y `sharing`, bien. Sin repetir las que leen capturas. El robot compila. Sin pasar por el iPhone, y sin probar con VoiceOver |
| 01/01/2027 | iPhone 13, iOS 27.2.1 | Con el robot: secciones 3, 7, 8 y 11, sin fallos pendientes. La mitad del robot de la 71, bien: 5, 3, 2 y 1 columnas, el feed en claro y en oscuro, los botones que se apartan y vuelven, y se queda como estaba; en el vídeo, sin saltos. Arreglado: el robot ponía un dedo sobre «Añadir captura» y el muro no recibía el pellizco; de paso, el gesto es ahora el de UIKit, y se repitió la 8 entera. La 49 fallaba solo en la app de pruebas, desde el 28/12: una línea de las capturas de la tienda dejaba el reloj siempre a la vista. Instalada en la app real a las 22:32, sin abrirla. Falta la mitad a mano de la 71, y VoiceOver |

Después de esto vienen TestFlight y la tienda: [`store/RELEASE.md`](store/RELEASE.md).
