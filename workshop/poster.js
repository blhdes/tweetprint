// Workshop of the profile picture in Poster. Drawn with the same measures as the
// real style (common.js and styles.js, shared with the other workshops).
"use strict";
{
const $ = (id) => document.getElementById(id);
const svg = (box, art) => "data:image/svg+xml," + encodeURIComponent(`<svg xmlns="http://www.w3.org/2000/svg" viewBox="${box}">${art}</svg>`);
const scene = svg("0 0 1200 800", `<defs><linearGradient id="a" x2="0" y2="1"><stop stop-color="#8d99a6"/><stop offset=".7" stop-color="#d9d6cf"/></linearGradient></defs><rect width="1200" height="800" fill="url(#a)"/><circle cx="860" cy="330" r="46" fill="#f6f1e4" opacity=".8"/><path d="M0 520Q260 400 560 500T1200 440V800H0Z" fill="#a9adb0"/><path d="M0 610Q320 520 700 620T1200 560V800H0Z" fill="#7d8387"/><path d="M0 720Q420 640 820 720T1200 700V800H0Z" fill="#474c50"/>`);
// Invented accounts. The pictures are in the public domain (Vermeer, Van Gogh and
// Dürer, from Wikimedia Commons): dark, with color, and nearly white.
const PEOPLE = {
  perla: ["Nombre de ejemplo", "ejemplo1", "faces/perla.jpg", "Fondo oscuro"],
  gogh: ["Otra persona", "otra_persona", "faces/gogh.jpg", "Con color"],
  liebre: ["Alguien de fuera", "alguien_de_fuer", "faces/liebre.jpg", "Fondo claro"],
};
const TEXTS = {
  short: ["Corto", "Perder el tren y que no importe."],
  middle: ["Medio", "El pan está mejor los martes y nadie en el pueblo sabe decirte por qué. Yo he dejado de preguntar y voy los martes."],
  long: ["Largo", "Esta mañana el panadero me ha contado que lleva treinta años levantándose a las cuatro. Le he preguntado si no se cansa y se ha reído. Dice que eso es dormir poco, que cansarse es hacer algo que no le importa a nadie.\n\nLuego me ha dado mal el cambio, a mi favor, y no me he dado cuenta hasta la esquina. He vuelto. Estaba en la puerta con la barra que me había dejado en el mostrador."],
  photo: ["Con foto", "A las ocho ha salido el sol detrás de nosotros, donde nadie miraba.", true],
};
const PLACES = {
  none: ["Como hoy", "Solo el usuario, al pie."],
  beside: ["Al pie, con el usuario", "Una firma pequeña. Es como ya sale Clásico en el widget."],
  right: ["Al pie, en la otra esquina", "El usuario a un lado y la foto al otro. Más de cartel."],
  above: ["Al pie, encima del usuario", "La foto gana peso y el usuario queda como su nombre."],
  top: ["Arriba, sola", "Empiezas por la cara. Las palabras bajan y pierden sitio."],
};
const CONTROLS = [
  { key: "size", label: "Tamaño de la foto (% del ancho)", min: 4, max: 24, step: .5, when: () => state.where !== "none" },
  { key: "gap", label: "Aire entre la foto y el usuario (%)", min: 1, max: 6, step: .2, when: () => state.where === "beside" || state.where === "above" },
  { key: "shape", label: "Forma", options: { circle: "Círculo", rounded: "Esquinas suaves", square: "Cuadrada" }, when: () => state.where !== "none" },
  { key: "tone", label: "Color", options: { color: "Como es", gray: "Blanco y negro" }, when: () => state.where !== "none" },
  { key: "author", label: "Qué pone al lado", options: { handle: "El usuario", name: "El nombre", both: "Nombre y usuario" } },
  { key: "who", label: "Foto de perfil", options: Object.fromEntries(Object.entries(PEOPLE).map(([k, p]) => [k, p[3]])) },
  { key: "sample", label: "Texto", options: { ...Object.fromEntries(Object.entries(TEXTS).map(([k, t]) => [k, t[0]])), own: "El mío" } },
  { key: "own", label: "Pega aquí un post tuyo", type: "text", when: () => state.sample === "own" },
  { key: "mode", label: "Modo", options: { light: "Claro", dark: "Oscuro" } },
  { key: "view", label: "Tamaño de las pantallas (%)", min: 50, max: 100, step: 5 },
];
// Each place keeps its own size.
const state = { where: "beside", sizes: { beside: 7, right: 11, above: 11, top: 11 }, gap: 2.2, shape: "circle", tone: "color", author: "handle", who: "perla", sample: "short", own: "", mode: "light", view: 80 };
const read = (key) => key === "size" ? state.sizes[state.where] ?? 0 : state[key];
const write = (key, value) => { if (key === "size") state.sizes[state.where] = value; else state[key] = value; };

// ---------- The image ----------
const dark = () => state.mode === "dark";
function post(sample = state.sample, who = state.who) {
  const [name, handle, avatar_file] = PEOPLE[who], [, text, photo] = TEXTS[sample] || ["", state.own.trim() || "Pega un post en los ajustes."];
  return { text, name, handle, avatar_file, media: photo ? [{ file: scene, width: 1200, height: 800 }] : [] };
}
// Poster as it is (9 u around, 2.8 u for the author, 8 u over it), with the picture in `where`.
function image(t, width, where, H = 125) {
  const p = palette(dark()), my = marginY(9, H), size = state.sizes[where], letter = .73 * 2.8, { gap } = state;
  const face = where === "none" ? "" : avatar(t, size);
  const foot = { beside: Math.max(size, letter), right: Math.max(size, letter), above: size + gap + letter }[where] ?? letter;
  const head = where === "top" ? size + 6 : 0;
  const sign = signature(t, state.author, "off", p.muted);
  const inside = { beside: face + sign, above: face + sign, right: sign + face }[where] ?? sign;
  return `<div class="page" style="width:calc(${width} * var(--pt));aspect-ratio:100/${H};background:${p.paper};color:${p.ink};font-family:Inter,sans-serif">
    <div class="poster" style="inset:${cq(my)} ${cq(9)};grid-template-rows:${head ? "auto " : ""}minmax(0,1fr) auto">
      ${head ? `<div style="height:${cq(head)}">${face}</div>` : ""}
      <div>${content(t, { weight: 600, tracking: -.025, leading: .4 }, 82, H - 2 * my - 8 - foot - head, 12)}</div>
      <div class="foot at-${where}" style="font-size:${cq(2.8)};gap:${cq(gap)};margin-top:${cq(8)}">${inside}</div></div></div>`;
}
const look = () => `--pt:${state.view / 100}px`;
const how = () => `${state.shape} ${state.tone}`;
const say = (n) => n.toLocaleString("es", { maximumFractionDigits: 2 });
const figure = (inside, caption, points = 402) => `<figure style="width:${points * state.view / 100}px">${inside}<figcaption>${caption}</figcaption></figure>`;
const still = (title, note) => `<span class="still">${title}</span><p>${note}</p>`;

// ---------- Screens ----------
const phone = (inside, wall = palette(dark()).paper) => `<div class="phone ${dark() ? "dark" : ""} ${how()}" style="${look()};--wall:${wall}">${inside}</div>`;
const back = `<div class="top"><button disabled aria-label="Volver"><svg viewBox="0 0 24 24" aria-hidden="true"><path d="M15 5l-7 7 7 7"/></svg></button></div>`;
const opened = () => phone(`${back}<div class="stagebox">${image(post(), 402, state.where)}</div><div class="bottom"><button class="go" disabled>Compartir</button></div>`);
function wall(where) {
  const others = [["middle", "gogh"], ["short", "liebre"], ["photo", "perla"], ["long", "gogh"], ["short", "gogh"]];
  const tiles = [[state.sample, state.who], ...others].map(([s, w]) => image(post(s, w), 179.5, where));
  return phone(`<div class="grid">${[0, 1].map((side) => `<div>${tiles.filter((_, i) => i % 2 === side).join("")}</div>`).join("")}</div>`, dark() ? "hsl(0 0% 6%)" : "hsl(0 0% 94%)");
}

function draw() {
  const at = (x) => `<div class="${how()}" style="${look()}">${x}</div>`;
  $("places").innerHTML = Object.entries(PLACES).map(([k, [title, note]]) =>
    `<figure>${at(image(post(), 402, k))}<figcaption><button data-where="${k}" aria-pressed="${state.where === k}">${title}</button><p>${note}</p></figcaption></figure>`).join("");
  $("screens").innerHTML = figure(opened(), still("El post abierto", state.where === "none" ? "" : `La foto mide ${Math.round(state.sizes[state.where] * 4.02)} puntos.`))
    + figure(wall(state.where), still("El muro", "Aquí la foto sale a menos de la mitad.")) + figure(wall("none"), still("El muro, como hoy", ""));
  $("formats").innerHTML = [["Cuadrado", 100, 300], ["Historia", 177.78, 300], ["Hoja A4", 141.42, 300]].map(([title, H, points]) => figure(at(image(post(), points, state.where, H)), still(title, ""), points)).join("");
  document.querySelectorAll(".words").forEach(fitWords);
  const keys = state.where === "none" ? ["author"] : ["size", ...(state.where === "beside" || state.where === "above" ? ["gap"] : []), "shape", "tone", "author"];
  $("line").textContent = `poster avatar=${state.where === "none" ? "off" : state.where} ` + keys.map((k) => `${k}=${read(k)}`).join(" ");
  save();
}

// ---------- Buttons and controls ----------
document.addEventListener("click", (e) => {
  const b = e.target.closest("[data-where]");
  if (!b) return;
  state.where = b.dataset.where;
  drawControls(); draw();
  document.querySelector(`[data-where=${state.where}]`).focus();
});
$("copy").addEventListener("click", async () => {
  try { await navigator.clipboard.writeText($("line").textContent); $("copied").textContent = "Copiada"; }
  catch { $("copied").textContent = "Selecciona la línea y cópiala"; }
  setTimeout(() => { $("copied").textContent = ""; }, 2500);
});

const KEY = "taller-poster-1";
function save() { try { localStorage.setItem(KEY, JSON.stringify(state)); } catch { /* private mode: nothing to remember */ } }
function drawControls() {
  $("controls").innerHTML = CONTROLS.map((c) => {
    const id = `c-${c.key}`, hidden = c.when && !c.when() ? "hidden" : "";
    if (c.type === "text") return `<label for="${id}" ${hidden}>${c.label}<textarea id="${id}" rows="5">${esc(state[c.key])}</textarea></label>`;
    if (c.options) return `<label for="${id}" ${hidden}>${c.label}<select id="${id}">${Object.entries(c.options).map(([v, n]) => `<option value="${v}" ${state[c.key] === v ? "selected" : ""}>${n}</option>`).join("")}</select></label>`;
    return `<label for="${id}" ${hidden}><span>${c.label} <output id="${id}-o">${say(read(c.key))}</output></span><input id="${id}" type="range" min="${c.min}" max="${c.max}" step="${c.step}" value="${read(c.key)}"></label>`;
  }).join("");
  for (const c of CONTROLS) $(`c-${c.key}`).addEventListener("input", (e) => {
    write(c.key, c.min === undefined ? e.target.value : Number(e.target.value));
    if (c.min !== undefined) $(`c-${c.key}-o`).textContent = say(read(c.key));
    for (const o of CONTROLS) if (o.when) $(`c-${o.key}`).closest("label").hidden = !o.when();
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
