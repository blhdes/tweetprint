// The posts of the workshop of the wall, invented. The photos are Ale's, and aren't in the repo.
"use strict";
const POSTS = (() => {
  const one = { name: "Nombre de ejemplo", handle: "ejemplo1", face: "faces/perla.jpg" };
  const two = { name: "Otra cuenta", handle: "ejemplo2", face: "faces/gogh.jpg" };
  const three = { name: "Otra persona", handle: "ejemplo3", face: "faces/liebre.jpg" };
  const gram = { handle: "ejemplo.uno", face: "media/instagram/cara.jpg", isInstagram: true };
  const shot = (name, ratio) => ({ photo: `media/instagram/${name}.jpg`, ratio });
  const first = [
    { ...one, text: "Perder el tren y que no importe." },
    { ...gram, ...shot("vertical", 4 / 3), text: "Salí a por pan y volví dos horas después, sin pan y con esta foto." },
    { ...two, text: "El pan está mejor los martes y nadie en el pueblo sabe decirte por qué. Yo tengo una teoría, pero la panadera me ha pedido que no la cuente." },
    { ...three, text: "De noche el barrio se oye mejor.", style: "poster" },
    { ...one, text: "Tres cosas que aprendí ordenando la mesa:\n\n1. El cajón de los cables no se ordena, se acepta.\n2. Todo bolígrafo perdido vuelve en primavera.\n3. Lo que guardas «por si acaso» nunca es el caso.\n\nMi abuela lo decía mejor, pero ella no tenía cables. Tenía botones, y los tenía en una lata de galletas que nunca tuvo galletas." },
    { ...two, ...shot("horizontal", 3 / 4), text: "Las seis y media, desde la cocina." },
    { ...three, text: "He puesto un aviso en el portal: «se busca paraguas negro». Han aparecido once. Ninguno es el mío, y ahora tengo una reunión de vecinos.", style: "mono" },
    { ...one, text: "Volver andando a casa y llegar antes." },
    { ...two, text: "Nadie habla de lo bien que se está en una estación cuando no esperas a nadie.", style: "poster", dark: true },
    { ...gram, ...shot("cuadrada", 1), text: "Domingo." },
    { ...three, text: "Mi vecino riega las plantas de plástico. Le pregunté. «Es por ellas», me dijo." },
    { ...one, text: "Consejo de verano: la sombra buena siempre está en la otra acera." },
    { ...two, text: "Mañana en la plaza:\n- 10:00 Apertura\n- 11:30 Taller de pan\n- 18:00 Concierto\nEntrada libre.", style: "mono" },
    { ...three, ...shot("avion", 5 / 4), text: "Desde aquí arriba no se ve ningún problema." },
    { ...one, text: "La lista de la compra de mi padre pone «lo de siempre». Llevo veinte minutos en el pasillo de los yogures." },
    { ...two, text: "Aprender a irse pronto.", style: "poster" },
    { ...three, text: "Hoy el ascensor ha dicho «buenos días» antes que yo. Hemos empezado mal los dos." },
    { ...one, text: "He llamado al técnico porque la lavadora hacía un ruido raro. Ha venido, la ha escuchado un rato con los ojos cerrados y ha dicho: «es feliz». Me ha cobrado cuarenta euros. No puedo discutirle nada.", style: "mono", dark: true },
  ];
  const styles = ["classic", "classic", "poster", "classic", "mono"];
  const again = [5, 2, 11, 14, 0, 9, 16, 7, 10, 1, 3, 13, 4, 15, 12, 6, 8, 17].map((n, i) => ({ ...first[n], style: styles[i % 5], dark: i % 7 === 3 || undefined }));
  return [...first, ...again, ...first.slice(4, 16)].map((p) => ({ style: "classic", ...p }));
})();
