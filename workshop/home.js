// Workshop of the front page: the first time, the wall, the button and what opens.
// The images use the same measures as the real styles (common.js and styles.js).
"use strict";
{
const $ = (id) => document.getElementById(id);
const still = () => matchMedia("(prefers-reduced-motion: reduce)").matches;
const scene = "data:image/svg+xml," + encodeURIComponent(`<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 1200 800"><defs><linearGradient id="a" x2="0" y2="1"><stop stop-color="#33506e"/><stop offset=".62" stop-color="#e9b48a"/></linearGradient></defs><rect width="1200" height="800" fill="url(#a)"/><circle cx="815" cy="452" r="58" fill="#fff0d2"/><path d="M0 520Q260 400 560 500T1200 440V800H0Z" fill="#6b6470"/><path d="M0 610Q320 520 700 620T1200 560V800H0Z" fill="#3c3a47"/><path d="M0 720Q420 640 820 720T1200 700V800H0Z" fill="#1d1d26"/></svg>`);
// Invented accounts. The pictures are in the public domain (Vermeer, Van Gogh, Dürer).
const PEOPLE = [["Nombre de ejemplo", "ejemplo1", "faces/perla.jpg"], ["Otra persona", "ejemplo2", "faces/gogh.jpg"], ["Alguien más", "ejemplo3", "faces/liebre.jpg"]];
const post = (text, who = 0, media = []) => { const [name, handle, avatar_file] = PEOPLE[who]; return { text, name, handle, avatar_file, media }; };
const NEW = post("El pan está mejor los martes y nadie en el pueblo sabe decirte por qué.");
const LATER = post("Mi vecina riega las plantas de plástico. Dice que por si acaso.", 2);
const POSTS = [
  post("Perder el tren y que no importe.", 1),
  post("Las seis y media, desde la cocina.", 2, [{ file: scene, width: 1200, height: 800 }]),
  post("Mi abuela nunca decía «te quiero». Decía «¿has comido?».", 1),
  post("Hoy he salido a andar sin el móvil. He tardado veinte minutos en dejar de buscarlo en el bolsillo."),
  post("Llevo tres horas ordenando la mesa para no tener que sentarme en ella.", 2),
  post("Bajar la basura y volver con un gato.", 1),
  post("La lista de la compra decía «algo rico». La escribí yo."),
];

const FIRSTS = {
  auto: ["Se limpia sola", "Una captura pierde lo que sobra delante de ti. Es lo mismo que hará con las tuyas. Tócala para repetir."],
  finger: ["La limpias tú", "Pasas el dedo y la mitad ya está limpia. Muy dinámica, pero la app de verdad no funciona así."],
  wall: ["Cuatro que se vuelven muro", "Enseña también dónde acaban. Más pequeñas y menos calma."],
  today: ["Como hoy", "Las instrucciones, convertidas en imagen. Hay que leerlas para entender la app."],
};
const WALLS = {
  next: ["Tu última captura, la primera", "Si hay un post en ella, espera arriba y con un toque se limpia ahí mismo. Solo si diste permiso a Fotos."],
  latest: ["El último, en grande", "El post más nuevo manda y el resto va debajo."],
  today: ["Como hoy", "Todos iguales, en dos columnas."],
};
const ADDS = {
  label: ["Con su nombre", "Se entiende sin probar. La búsqueda se queda en una lupa."],
  wide: ["Ancho, en el centro", "El que más llama. Tapa más muro."],
  plus: ["Solo +", "Como hoy. Deja sitio al campo de buscar."],
};
const OPENS = {
  wall: ["El muro", "Siempre empieza en la portada."],
  post: ["El último post", "Como hoy: el más nuevo, a pantalla completa. La portada queda un paso atrás."],
};
const PHRASES = {
  hello: ["Hola. Elige una captura…", "Hola. Elige la captura de un post y mira cómo queda."],
  plain: ["Convierte la captura…", "Convierte la captura de un post en una imagen limpia."],
  short: ["Tus capturas, limpias.", "Tus capturas, limpias."],
  mine: ["La mía", ""],
};
const MAINS = { pick: "Elegir una captura", find: "Buscar posts en mis capturas" };
const names = (o) => Object.fromEntries(Object.entries(o).map(([k, v]) => [k, Array.isArray(v) ? v[0] : v]));
const CONTROLS = [
  { key: "phrase", label: "Frase de bienvenida", options: names(PHRASES) },
  { key: "mine", label: "Tu frase", type: "text" },
  { key: "main", label: "Botón principal, la primera vez", options: MAINS },
  { key: "pace", label: "Lo que tarda en limpiarse (s)", min: .3, max: 1.6, step: .05 },
  { key: "mode", label: "Modo", options: { light: "Claro", dark: "Oscuro" } },
  { key: "view", label: "Tamaño de las pantallas (%)", min: 50, max: 100, step: 5 },
];
const state = { first: "auto", wall: "next", add: "label", open: "wall", phrase: "hello", mine: "", main: "pick", pace: .55, mode: "light", view: 75 };
/// Where the phone on top is: first, cleaning, post or wall. The others don't move.
let stage = "first";

// ---------- The image, and the same one as a screenshot ----------
const dark = () => state.mode === "dark";
const look = () => { const p = palette(dark()); return `--pt:${state.view / 100}px;--pace:${state.pace}s;--paper:${p.paper};--on:${p.ink};--off:${p.paper};`; };
function image(t, over = "", H = 125) {
  const p = palette(dark()), k = Object.fromEntries(STYLES.classic.tokens.map((tok) => [tok.key, tok.def]));
  return `<div class="page" style="aspect-ratio:100/${H};background:${p.paper};color:${p.ink};font-family:system-ui,-apple-system,Inter,sans-serif">${STYLES.classic.render(t, k, { p, H })}${over}</div>`;
}
const EXTRA = `<div class="extra" aria-hidden="true"><div class="clock"><span>9:41</span><span>82 %</span></div><div class="title">Post</div><div class="follow">Seguir</div>
  <div class="date">10:24 · 26 dic 2026 · 1.204 visualizaciones</div><div class="icons"><b></b><b></b><b></b><b></b></div>
  <div class="reply"><i></i><b></b><b></b><b></b></div></div>`;
const shot = (t, n = 0, H = 125) => `<div class="raw" style="--n:${n}">${image(t, EXTRA, H)}</div>`;
/// What goes away sits around the real words, wherever they ended up.
function place(extra) {
  const page = extra.parentElement, box = page.getBoundingClientRect(), u = box.width / 100;
  const at = (el, edge) => (el.getBoundingClientRect()[edge] - box.top) / u;
  const face = page.querySelector(".av"), under = at(page.querySelector(".words"), "bottom") + 6;
  const put = (name, y) => { extra.querySelector(name).style.top = `${y}cqw`; };
  put(".follow", (at(face, "top") + at(face, "bottom")) / 2);
  put(".date", under); put(".icons", under + 9); put(".reply", under + 20);
}

// ---------- Pieces of the screens ----------
const svg = (d) => `<svg viewBox="0 0 24 24" aria-hidden="true">${d}</svg>`;
const ICONS = {
  gear: svg(`<circle cx="12" cy="12" r="3.2"/><circle cx="12" cy="12" r="7.6"/><path d="M12 2v2.4M12 19.6V22M2 12h2.4M19.6 12H22M4.9 4.9l1.7 1.7M17.4 17.4l1.7 1.7M19.1 4.9l-1.7 1.7M6.6 17.4l-1.7 1.7"/>`),
  search: svg(`<circle cx="10.5" cy="10.5" r="6.5"/><path d="M15.5 15.5L21 21"/>`),
  plus: svg(`<path d="M12 4v16M4 12h16"/>`),
  back: svg(`<path d="M15 5l-7 7 7 7"/>`),
};
const phrase = () => (state.phrase === "mine" ? state.mine.trim() || "Escribe tu frase en Ajustes." : PHRASES[state.phrase][1]);
const demo = {
  auto: () => `<button class="demo" data-act="again" aria-label="Repetir la limpieza">${shot(NEW)}</button>`,
  finger: () => `<div class="demo"><div class="raw finger" style="--x:46%">${image(NEW, EXTRA)}<input type="range" min="0" max="100" value="46" aria-label="Pasa el dedo para limpiar la captura"></div></div>`,
  wall: () => `<button class="demo grid" data-act="again" aria-label="Repetir la limpieza">${[NEW, POSTS[0], POSTS[2], POSTS[5]].map((t, i) => shot(t, i)).join("")}</button>`,
};
const HOWTO = { ...post("Haz una captura de un post que te guste.\n\nAñádela con + y quedará así."), name: "Un ejemplo", handle: "ejemplo" };
const first = (kind) => {
  if (kind === "today") return `<div class="today">${image(HOWTO)}<button class="plain" data-act="find">${MAINS.find}</button></div>${bar("plus", false)}`;
  const other = state.main === "pick" ? "find" : "pick";
  return `<button class="gear" aria-label="Ajustes">${ICONS.gear}</button><div class="first"><h3>${esc(phrase())}</h3>${demo[kind]()}
    <div class="buttons"><button class="solid" data-act="${state.main}">${MAINS[state.main]}</button><button class="plain" data-act="${other}">${MAINS[other]}</button></div></div>`;
};
function bar(kind, search = true) {
  const gear = `<button class="glass" aria-label="Ajustes">${ICONS.gear}</button>`, find = `<button class="glass" aria-label="Buscar">${ICONS.search}</button>`;
  const add = (cls) => `<button class="solid ${cls}" data-act="pick">Añadir captura</button>`;
  return `<div class="bar">${{
    plus: `${gear}${search ? `<button class="glass field">${ICONS.search}Buscar</button>` : ""}<button class="glass push" data-act="pick" aria-label="Añadir una captura">${ICONS.plus}</button>`,
    label: gear + find + add("push"),
    wide: gear + add("grow") + find,
  }[kind]}</div>`;
}
const tile = (t, i, cls = "") => `<button class="tile ${cls}" data-act="open" data-post="${i}" aria-label="${esc(t.text)}">${image(t)}</button>`;
const columns = (tiles) => `<div class="wall">${[0, 1].map((c) => `<div>${tiles.filter((_, i) => i % 2 === c).join("")}</div>`).join("")}</div>`;
const wall = (kind, posts = POSTS, next = NEW) => {
  const tiles = posts.map((t) => tile(t, POSTS.indexOf(t)));
  const waiting = `<button class="tile" data-act="here" data-post="${next === NEW ? "new" : "later"}" aria-label="Limpiar tu última captura">${shot(next)}<span class="do">Limpiar</span></button>`;
  return `<div class="scroller" tabindex="0">${kind === "latest" ? tile(posts[0], POSTS.indexOf(posts[0]), "big") + columns(tiles.slice(1)) : columns(kind === "next" ? [waiting, ...tiles] : tiles)}</div>`;
};
const opened = (t) => `<div class="open"><div class="top"><button data-act="back" aria-label="Volver">${ICONS.back}</button></div>${image(t)}<div class="bottom"><button class="go">Compartir</button></div></div>`;
const phone = (inside, { gray = false, cut = false } = {}) => {
  const p = palette(dark()), ground = gray ? (dark() ? "#0f0f0f" : "#f0f0f0") : p.paper;
  return `<div class="phone ${dark() ? "dark" : ""} ${cut ? "cut" : ""}" style="${look()}--wall:${ground}"><div class="inside">${inside}</div></div>`;
};
const figure = (inside, key, value, [title, note]) => `<figure style="width:${402 * state.view / 100}px">${inside}<figcaption><button data-key="${key}" data-value="${value}" aria-pressed="${state[key] === value}">${title}</button><p>${note}</p></figcaption></figure>`;
const row = (id, key, options, inside) => { $(id).innerHTML = Object.entries(options).map(([k, v]) => figure(inside(k), key, k, v)).join(""); };

// ---------- Drawing ----------
const isGray = (kind) => kind !== "today";
function screen() {
  if (stage === "first") return phone(first(state.first), { gray: isGray(state.first) });
  if (stage === "cleaning") return phone(`<div class="open full-raw">${shot(NEW, 0, 217)}</div>`);
  const home = wall(state.wall, [NEW, ...POSTS], LATER) + bar(state.add);
  return phone(home + (stage === "post" ? opened(NEW) : ""), { gray: true });
}
const SAYS = {
  first: "Es la primera vez que alguien abre la app. Pulsa el botón de abajo.",
  cleaning: "La captura, a pantalla completa, pierde lo que sobra.",
  post: "El post ya está limpio. Vuelve atrás para ver la portada.",
  wall: "La portada con posts. Baja, abre uno, limpia la captura que espera o añade otra.",
};
const WHY = [
  ["Se limpia sola.", "La función principal se entiende en dos segundos, sin leer."],
  ["Tu última captura, la primera.", "La portada cambia con lo que haces y no suma ningún botón."],
  ["Añadir captura, con su nombre.", "Lo principal deja de ser un símbolo en una esquina."],
  ["Abre en el muro.", "Si no, la portada nueva casi no se vería. Cambia lo que decidiste antes."],
];
function drawFlow() {
  $("flow").innerHTML = `${screen()}<div class="say"><p role="status">${SAYS[stage]}</p><button class="strong" data-act="restart">Empezar de nuevo</button>
    <h3>Lo que recomiendo</h3><ul>${WHY.map(([a, b]) => `<li><b>${a}</b> ${b}</li>`).join("")}</ul></div>`;
  settle($("together"));
}
/// Words get their size, what goes away gets its place, and the ones that clean
/// themselves start when they can be seen.
function settle(root) {
  root.querySelectorAll(".words").forEach(fitWords);
  root.querySelectorAll(".extra").forEach(place);
  root.querySelectorAll("button.demo").forEach((d) => seen.observe(d));
}
const seen = new IntersectionObserver((all) => all.forEach((e) => { if (e.isIntersecting) { seen.unobserve(e.target); again(e.target); } }), { threshold: .6 });
function again(el) {
  clearTimeout(el.later);
  el.classList.remove("wiped");
  el.later = setTimeout(() => el.classList.add("wiped"), 1100);
}
function draw() {
  drawFlow();
  row("firsts", "first", FIRSTS, (k) => phone(first(k), { gray: isGray(k) }));
  row("walls", "wall", WALLS, (k) => phone(wall(k) + bar(state.add), { gray: true }));
  row("adds", "add", ADDS, (k) => phone(wall("today", POSTS.slice(0, 6)) + bar(k), { gray: true, cut: true }));
  row("opens", "open", OPENS, (k) => phone(k === "post" ? opened(POSTS[0]) : wall(state.wall) + bar(state.add), { gray: true }));
  ["firsts", "walls", "adds", "opens"].forEach((id) => settle($(id)));
  $("line").textContent = `home first=${state.first} phrase=${state.phrase === "mine" ? `"${state.mine.trim()}"` : state.phrase} main=${state.main} wall=${state.wall} add=${state.add} open=${state.open} pace=${state.pace}`;
  const mine = $("c-mine")?.closest("label");
  if (mine) mine.hidden = state.phrase !== "mine";
  save();
}

// ---------- Taps ----------
let walking;
function go(to) { stage = to; drawFlow(); }
function clean() {
  clearTimeout(walking);
  go("cleaning");
  const wait = still() ? 0 : 900;
  walking = setTimeout(() => {
    $("flow").querySelector(".full-raw")?.classList.add("wiped");
    walking = setTimeout(() => go("post"), still() ? 600 : state.pace * 1000 + 400);
  }, wait);
}
document.addEventListener("click", (e) => {
  const act = e.target.closest("[data-act]"), choice = e.target.closest("[data-key]");
  if (choice) {
    const { key, value } = choice.dataset;
    state[key] = value;
    if (key === "first") stage = "first";
    if (key === "wall" || key === "add") stage = "wall";
    clearTimeout(walking);
    draw();
    return document.querySelector(`[data-key=${key}][data-value=${value}]`)?.focus({ preventScroll: true });
  }
  if (!act) return;
  const inFlow = Boolean(act.closest("#flow")), inside = act.closest(".inside");
  const does = {
    again: () => again(act),
    restart: () => { clearTimeout(walking); go("first"); },
    pick: () => inFlow && clean(),
    find: () => inFlow && go("wall"),
    here: () => { if (act.querySelector(".wiped")) return; act.querySelector(".raw").classList.add("wiped"); act.dataset.act = "open"; },
    open: () => { inside.insertAdjacentHTML("beforeend", opened({ new: NEW, "-1": NEW, later: LATER }[act.dataset.post] || POSTS[act.dataset.post])); settle(inside.lastElementChild); },
    back: () => { if (inFlow && stage === "post") go("wall"); else act.closest(".open").remove(); },
  };
  does[act.dataset.act]();
});
document.addEventListener("input", (e) => {
  const finger = e.target.closest(".finger");
  if (!finger) return;
  finger.style.setProperty("--x", `${e.target.value}%`);
  finger.style.setProperty("--edge", e.target.value > 98 ? 0 : 1);
});
$("copy").addEventListener("click", async () => {
  try { await navigator.clipboard.writeText($("line").textContent); $("copied").textContent = "Copiada"; }
  catch { $("copied").textContent = "Selecciona la línea y cópiala"; }
  setTimeout(() => { $("copied").textContent = ""; }, 2500);
});

// ---------- Controls ----------
const KEY = "taller-portada-1";
function save() { try { localStorage.setItem(KEY, JSON.stringify(state)); } catch { /* private mode: nothing to remember */ } }
const say = (n) => n.toLocaleString("es", { maximumFractionDigits: 2 });
function drawControls() {
  $("controls").innerHTML = CONTROLS.map((c) => {
    const id = `c-${c.key}`;
    if (c.options) return `<label for="${id}">${c.label}<select id="${id}">${Object.entries(c.options).map(([v, n]) => `<option value="${v}" ${state[c.key] === v ? "selected" : ""}>${n}</option>`).join("")}</select></label>`;
    if (c.type === "text") return `<label for="${id}">${c.label}<input id="${id}" type="text" maxlength="90" value="${esc(state[c.key])}"></label>`;
    return `<label for="${id}"><span>${c.label} <output id="${id}-o">${say(state[c.key])}</output></span><input id="${id}" type="range" min="${c.min}" max="${c.max}" step="${c.step}" value="${state[c.key]}"></label>`;
  }).join("");
  for (const c of CONTROLS) $(`c-${c.key}`).addEventListener("input", (e) => {
    const number = !c.options && c.type !== "text";
    state[c.key] = number ? Number(e.target.value) : e.target.value;
    if (number) $(`c-${c.key}-o`).textContent = say(state[c.key]);
    draw();
  });
}
function start(kept) {
  let saved = {};
  try { saved = JSON.parse(localStorage.getItem(KEY)) || {}; } catch { /* first visit */ }
  Object.assign(state, saved, kept);
  drawControls(); draw();
  document.fonts.ready.then(draw);
}
const hot = window.claude?.hot;
hot?.snapshot?.(() => state);
if (hot?.ready) hot.ready((d) => start(d || {})); else start(hot?.data ?? {});
}
