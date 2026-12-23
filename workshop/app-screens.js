// App workshop: an iPhone prototype drawn with the real export styles
// (common.js and styles.js, shared with the style workshop).
"use strict";
{
const $ = (id) => document.getElementById(id);
const scene = "data:image/svg+xml," + encodeURIComponent(`<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 1200 800"><defs><linearGradient id="a" x2="0" y2="1"><stop stop-color="#33506e"/><stop offset=".62" stop-color="#e9b48a"/></linearGradient></defs><rect width="1200" height="800" fill="url(#a)"/><circle cx="815" cy="452" r="58" fill="#fff0d2"/><path d="M0 520Q260 400 560 500T1200 440V800H0Z" fill="#6b6470"/><path d="M0 610Q320 520 700 620T1200 560V800H0Z" fill="#3c3a47"/><path d="M0 720Q420 640 820 720T1200 700V800H0Z" fill="#1d1d26"/></svg>`);
// Invented accounts, each with a drawn profile picture.
const face = (bg, art) => "data:image/svg+xml," + encodeURIComponent(`<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 100 100"><rect width="100" height="100" fill="${bg}"/>${art}</svg>`);
const PEOPLE = [
  ["Nombre de ejemplo", "ejemplo1", face("#e8b04a", `<circle cx="50" cy="42" r="17" fill="#fff3d6"/><path d="M0 70Q30 52 58 66T100 60V100H0Z" fill="#8a4b2d"/>`)],
  ["Otra persona", "ejemplo2", face("#2f5d62", `<path d="M28 78V36L40 48H60L72 36V78Z" fill="#f1e9dc"/><circle cx="42" cy="59" r="3.5"/><circle cx="58" cy="59" r="3.5"/><path d="M47 67h6l-3 4Z"/>`)],
  ["Alguien más", "ejemplo3", face("#c9d3dc", `<path d="M30 42H66V64A14 14 0 0 1 52 78H44A14 14 0 0 1 30 64Z" fill="#b5402f"/><path d="M66 48h5a8 8 0 0 1 0 16h-5" fill="none" stroke="#b5402f" stroke-width="5"/>`)],
];
const post = (text, who = 0, media = []) => { const [name, handle, avatar_file] = PEOPLE[who]; return { text, name, handle, avatar_file, day: "23 dic 2026", year: "2026", media }; };
const POSTS = [
  post("Hoy he salido a andar sin el móvil. He tardado veinte minutos en dejar de buscarlo en el bolsillo."),
  post("Perder el tren y que no importe.", 1),
  post("Las seis y media, desde la cocina.", 2, [{ file: scene, width: 1200, height: 800 }]),
  post("Mi abuela nunca decía «te quiero». Decía «¿has comido?».", 1),
  post("Llevo tres horas ordenando la mesa para no tener que sentarme en ella.", 2),
  post("El pan del martes sabe mejor que el del lunes.\n\nNadie sabe por qué."),
  post("Bajar la basura y volver con un gato.", 1),
];
const NAMES = ["classic", "poster", "mono"];
const FORMATS = {
  portrait: { name: "Vertical", w: 1080, h: 1350, size: "1080 × 1350" },
  square: { name: "Cuadrado", w: 1080, h: 1080, size: "1080 × 1080" },
  story: { name: "Historia", w: 1080, h: 1920, size: "1080 × 1920" },
  a4: { name: "Para imprimir", w: 210, h: 297, size: "A4" },
};
const cap = (s) => s[0].toUpperCase() + s.slice(1);

const CONTROLS = [
  { key: "text", label: "Prueba con tu propio texto", type: "text" },
  { key: "mode", label: "Modo del iPhone", options: { light: "Claro", dark: "Oscuro" } },
  { key: "style", label: "Estilo al abrir", options: { classic: "Classic", poster: "Poster", mono: "Mono" } },
  { key: "format", label: "Formato al abrir", options: Object.fromEntries(Object.entries(FORMATS).map(([k, f]) => [k, f.name])) },
  { key: "wall", label: "Tono del fondo (%)", min: 0, max: 16, step: 1 },
  { key: "padding", label: "Margen de la imagen (pt)", min: 0, max: 56, step: 2 },
  { key: "cornerRadius", label: "Esquinas en pantalla (pt)", min: 0, max: 32, step: 1 },
  { key: "columns", label: "Columnas del muro", min: 1, max: 3, step: 1 },
  { key: "spacing", label: "Espacio entre imágenes (pt)", min: 0, max: 28, step: 1 },
  { key: "view", label: "Tamaño de las pantallas (%)", min: 50, max: 100, step: 5 },
];
const state = { editor: "frameless", home: "wall", text: POSTS[0].text, mode: "light", style: "classic", format: "portrait", wall: 6, padding: 24, cornerRadius: 9, columns: 2, spacing: 11, view: 80, theme: null, sheet: false, wiped: false };

// ---------- The exported image ----------
const theme = () => state.theme || state.mode;
function image(t, style, format, width, look = theme()) {
  const f = FORMATS[format], p = palette(look === "dark"), s = STYLES[style];
  const k = Object.fromEntries(s.tokens.map((tok) => [tok.key, tok.def]));
  const family = style === "classic" ? "system-ui, -apple-system" : `'${s.fontFamily || "Inter"}'`;
  return `<div class="page" style="width:calc(${width} * var(--pt));aspect-ratio:${f.w}/${f.h};background:${p.paper};color:${p.ink};font-family:${family},Inter,sans-serif">${s.render(t, k, { p, H: 100 * f.h / f.w })}</div>`;
}
const current = () => ({ ...POSTS[0], text: state.text.trim() || " " });
// The biggest width that fits a box, in points.
const widthIn = (w, h) => { const f = FORMATS[state.format]; return Math.min(w, h * f.w / f.h); };
const pages = (t, box, attrs) => `<div class="swipe" tabindex="0" aria-label="Desliza para cambiar de estilo" style="${attrs}">${NAMES.map((n) => `<div class="slide"><div style="border-radius:calc(${box.radius} * var(--pt));overflow:hidden">${image(t, n, state.format, box.width)}</div></div>`).join("")}</div>`;
const inset = (top, bottom) => `left:0;right:0;top:calc(${top} * var(--pt));bottom:calc(${bottom} * var(--pt))`;

// ---------- Screens ----------
const icon = {
  back: `<svg viewBox="0 0 24 24" aria-hidden="true"><path d="M15 5l-7 7 7 7"/></svg>`,
  share: `<svg viewBox="0 0 24 24" aria-hidden="true"><path d="M12 15V4M8 7.5 12 3.5l4 4M7 11H5.5v9h13v-9H17"/></svg>`,
  half: `<svg viewBox="0 0 24 24" aria-hidden="true"><circle cx="12" cy="12" r="8"/><path d="M12 4a8 8 0 0 1 0 16Z" fill="currentColor"/></svg>`,
  shape: () => { const f = FORMATS[state.format], h = 17, w = h * f.w / f.h; return `<svg viewBox="0 0 24 24" aria-hidden="true"><rect x="${12 - w / 2}" y="3.5" width="${w}" height="${h}"/></svg>`; },
  plus: `<svg viewBox="0 0 24 24" aria-hidden="true"><path d="M12 5v14M5 12h14"/></svg>`,
};
const wallColor = (dark) => dark ? `hsl(0 0% ${state.wall}%)` : `hsl(0 0% ${100 - state.wall}%)`;

// Light or dark and the four formats: asked once, when sharing.
const sheet = () => `<div class="sheet"><div class="modes">${[["light", "Claro"], ["dark", "Oscuro"]].map(([k, n]) => `<button data-set="theme" data-value="${k}" aria-pressed="${theme() === k}">${n}</button>`).join("")}</div>${
  Object.entries(FORMATS).map(([k, f]) => `<button data-send="${k}"><i style="--r:${f.w}/${f.h}"></i>${f.name}<small>${f.size}</small></button>`).join("")}</div>`;

const EDITORS = {
  frameless: {
    name: "Sin marco",
    note: "La imagen es la pantalla. Deslizas para cambiar de estilo y el formato se elige al compartir. Lo más limpio, con menos pistas.",
    wall: () => palette(theme() === "dark").paper,
    dark: () => theme() === "dark",
    draw() {
      return `<div class="top"><button aria-label="Volver">${icon.back}</button></div>${pages(current(), { width: widthIn(402, 690), radius: 0 }, inset(96, 88))}
        <div class="bottom"><button class="go" data-toggle="sheet">Compartir</button></div>${state.sheet ? sheet() : ""}`;
    },
  },
  words: {
    name: "Palabras",
    note: "Los ajustes son palabras: tocas una y cambia. Todo a la vista, sin iconos que adivinar.",
    draw() {
      return `<div class="top"><button aria-label="Volver">${icon.back}</button></div>${pages(current(), { width: widthIn(402 - 2 * state.padding, 640), radius: state.cornerRadius }, inset(112, 112))}
        <div class="bottom"><button data-next="style"><span data-label>${cap(state.style)}</span></button><button data-next="format">${FORMATS[state.format].name}</button><button data-next="theme">${theme() === "dark" ? "Oscuro" : "Claro"}</button><button class="go">Compartir</button></div>`;
    },
  },
  glass: {
    name: "Cristal",
    note: "La barra de iconos de iOS (Liquid Glass). Lo más familiar, y lo que más compite con la imagen.",
    draw() {
      return `<div class="top"><button class="glass" aria-label="Volver">${icon.back}</button></div>${pages(current(), { width: widthIn(402 - 2 * state.padding, 640), radius: state.cornerRadius }, inset(112, 112))}
        <div class="bottom"><div class="glass group"><button data-next="style" aria-label="Estilo">Aa</button><button data-next="format" aria-label="Formato">${icon.shape()}</button><button data-next="theme" aria-label="Claro u oscuro">${icon.half}</button></div>
          <button class="glass" style="margin-left:auto" aria-label="Compartir">${icon.share}</button></div>`;
    },
  },
};

const HOMES = {
  wall: {
    name: "Muro",
    note: "Las imágenes, juntas. Reconoces cada una de un vistazo.",
    draw(t) {
      const n = state.columns, w = (402 - 2 * 16 - state.spacing * (n - 1)) / n;
      const cols = Array.from({ length: n }, (_, c) => t.filter((_, i) => i % n === c));
      return `<div class="scroller" style="--side:calc(16 * var(--pt))"><div class="wall" style="gap:calc(${state.spacing} * var(--pt))">${cols.map((col) => `<div style="gap:calc(${state.spacing} * var(--pt))">${
        col.map((p) => `<button class="tile" style="border-radius:calc(${state.cornerRadius / n} * var(--pt))">${image(p, state.style, "portrait", w)}</button>`).join("")}</div>`).join("")}</div></div>${add()}`;
    },
  },
  words: {
    name: "Solo palabras",
    note: "Una lista de frases para releer, cada una con la foto de perfil de su autor. La imagen se hace al abrirla.",
    wall: () => palette(state.mode === "dark").paper,
    draw: (t) => `<div class="scroller" style="--side:calc(24 * var(--pt))"><div class="list">${t.map((p) => `<button>${esc(p.text).replace(/\n+/g, " ")}<small><img src="${p.avatar_file}" alt="">@${p.handle}</small></button>`).join("")}</div></div>${add()}`,
  },
  single: {
    name: "Una a una",
    note: "Una por pantalla, deslizando hacia arriba, como en ville. Para mirar, no para buscar.",
    wall: () => palette(state.mode === "dark").paper,
    draw: (t) => `<div class="full" tabindex="0" aria-label="Desliza hacia arriba">${t.map((p) => `<div>${image(p, state.style, "portrait", 402)}</div>`).join("")}</div>${add()}`,
  },
};
const add = () => `<div class="bottom"><button class="go" aria-label="Añadir">${icon.plus}</button></div>`;

const FLOW = [
  {
    name: () => state.wiped ? "Volver a la captura" : "Limpiar la captura",
    action: "wiped",
    note: "Compartes la captura con la app. El iPhone lee el texto y recorta la foto de perfil, sin internet. Lo que sobra se va delante de ti.",
    wall: () => palette(state.mode === "dark").paper,
    draw() {
      const t = current();
      return `<div class="${state.wiped ? "wiped" : ""}" id="wipe"><div class="shot"><div class="who"><img class="face" src="${t.avatar_file}" alt=""><div><b>${esc(t.name)}</b><div class="junk">@${t.handle}</div></div></div>
        <div>${esc(t.text).replace(/\n/g, "<br>")} <span class="junk link">ejemplo.com/un-enlace-muy-largo…</span></div>
        <div class="junk">18:42 · 23 dic 2026 · 48 mil visualizaciones</div><div class="junk row"><span>312 respuestas</span><span>1.204 reposts</span><span>9.871 me gusta</span></div>
        <div class="junk bars"><b style="width:46%"></b><b></b><b style="width:78%"></b></div><div class="junk bars"><b style="width:38%"></b><b></b><b style="width:62%"></b></div></div>
        <div class="clean">${image(t, state.style, "portrait", 402)}</div></div>`;
    },
  },
  {
    name: () => "Corregir",
    note: "Tocas el texto y lo editas. Hace falta: el lector no ve los emojis y a veces falla una letra. Escribe aquí y cambia en todas las pantallas.",
    wall: () => palette(state.mode === "dark").paper,
    draw: () => `<div class="edit"><textarea id="editText" aria-label="Texto">${esc(state.text)}</textarea><input id="editAuthor" aria-label="Autor" value="@${POSTS[0].handle}"></div><div class="bottom"><button class="go">Listo</button></div>`,
  },
  {
    name: () => "Compartir",
    note: "El formato se decide aquí, cuando ya sabes adónde va. Después se abre el menú de compartir del iPhone.",
    wall: () => palette(theme() === "dark").paper,
    dark: () => theme() === "dark",
    draw: () => `<div style="position:absolute;${inset(96, 88)};display:grid;place-items:center">${image(current(), state.style, state.format, widthIn(402, 690))}</div>${sheet()}`,
  },
];

// ---------- Drawing ----------
function phone(v) {
  const dark = v.dark ? v.dark() : state.mode === "dark";
  return `<div class="phone ${dark ? "dark" : ""}" style="--pt:${state.view / 100}px;--wall:${v.wall ? v.wall() : wallColor(dark)}">${v.draw([current(), ...POSTS.slice(1)])}</div>`;
}
const variant = (kind, key, v) => `<figure style="width:${4.02 * state.view}px">${phone(v)}<figcaption><button data-pick="${kind}" data-value="${key}" aria-pressed="${state[kind] === key}">${v.name}</button><p>${v.note}</p></figcaption></figure>`;

// Swiping picks the style: whatever is on screen is the current one.
function settle(s) {
  const now = s.isConnected && NAMES[Math.round(s.scrollLeft / s.clientWidth)];
  if (!now || now === state.style) return;
  state.style = now;
  const label = s.parentElement.querySelector("[data-label]");
  if (label) label.textContent = cap(now);
  $("c-style").value = now;
  drawLine(); save();
}
function drawEditors() {
  $("editors").innerHTML = Object.entries(EDITORS).map(([k, v]) => variant("editor", k, v)).join("");
  $("editors").querySelectorAll(".words").forEach(fitWords);
  $("editors").querySelectorAll(".swipe").forEach((s) => {
    s.scrollLeft = NAMES.indexOf(state.style) * s.clientWidth;
    s.addEventListener("scroll", () => settle(s));
    s.addEventListener("keydown", (e) => {
      const step = { ArrowRight: 1, ArrowLeft: -1 }[e.key];
      if (!step) return;
      e.preventDefault();
      s.scrollTo({ left: s.scrollLeft + step * s.clientWidth });
    });
  });
}
function drawFlow() {
  $("flow").innerHTML = FLOW.map((v) => `<figure style="width:${4.02 * state.view}px">${phone(v)}<figcaption>${v.action ? `<button data-toggle="${v.action}" aria-pressed="true">${v.name()}</button>` : `<button disabled style="cursor:default">${v.name()}</button>`}<p>${v.note}</p></figcaption></figure>`).join("");
  $("flow").querySelectorAll(".words").forEach(fitWords);
  $("editText").addEventListener("input", (e) => { state.text = e.target.value; $("c-text").value = state.text; drawEditors(); drawHomes(); });
  $("editText").addEventListener("change", drawFlow);
}
function drawHomes() {
  $("homes").innerHTML = Object.entries(HOMES).map(([k, v]) => variant("home", k, v)).join("");
  $("homes").querySelectorAll(".words").forEach(fitWords);
}
function drawLine() {
  const keys = ["editor", "home", "style", "format", "wall", "padding", "cornerRadius", "columns", "spacing"];
  $("line").textContent = "app " + keys.map((k) => `${k}=${state[k]}`).join(" ");
}
function draw() { drawEditors(); drawFlow(); drawHomes(); drawLine(); save(); }

// ---------- Controls ----------
const KEY = "taller-app-1";
function save() { try { localStorage.setItem(KEY, JSON.stringify(state)); } catch { /* private mode: nothing to remember */ } }
try { Object.assign(state, JSON.parse(localStorage.getItem(KEY)) || {}, { sheet: false, wiped: false }); } catch { /* first visit */ }

$("controls").innerHTML = CONTROLS.map((c) => {
  const id = `c-${c.key}`;
  if (c.type === "text") return `<label for="${id}">${c.label}<textarea id="${id}" rows="4">${esc(state.text)}</textarea></label>`;
  if (c.options) return `<label for="${id}">${c.label}<select id="${id}">${Object.entries(c.options).map(([v, n]) => `<option value="${v}" ${state[c.key] === v ? "selected" : ""}>${n}</option>`).join("")}</select></label>`;
  return `<label for="${id}"><span>${c.label} <output id="${id}-o">${state[c.key]}</output></span><input id="${id}" type="range" min="${c.min}" max="${c.max}" step="${c.step}" value="${state[c.key]}"></label>`;
}).join("");
for (const c of CONTROLS) $(`c-${c.key}`).addEventListener("input", (e) => {
  state[c.key] = c.min === undefined ? e.target.value : Number(e.target.value);
  if (c.min !== undefined) $(`c-${c.key}-o`).textContent = e.target.value;
  if (c.key === "mode") state.theme = null;
  draw();
});

const cycle = (list, now) => list[(list.indexOf(now) + 1) % list.length];
document.addEventListener("click", (e) => {
  const b = e.target.closest("button");
  if (!b) return;
  const d = b.dataset, open = b.closest(".phone")?.querySelector(".swipe");
  if (open) settle(open);
  if (d.pick) { state[d.pick] = d.value; draw(); }
  if (d.set) { state[d.set] = d.value; drawEditors(); drawFlow(); }
  if (d.send) { state.format = d.send; state.sheet = false; $("c-format").value = d.send; draw(); }
  if (d.toggle === "sheet") { state.sheet = !state.sheet; drawEditors(); }
  if (d.toggle === "wiped") { state.wiped = !state.wiped; $("wipe").classList.toggle("wiped", state.wiped); b.textContent = FLOW[0].name(); }
  if (d.next === "theme") { state.theme = theme() === "dark" ? "light" : "dark"; drawEditors(); drawFlow(); }
  if (d.next === "format") { state.format = cycle(Object.keys(FORMATS), state.format); $("c-format").value = state.format; draw(); }
  if (d.next === "style") {
    open.scrollTo({ left: ((NAMES.indexOf(state.style) + 1) % NAMES.length) * open.clientWidth });
  }
});
$("copy").addEventListener("click", async () => {
  try { await navigator.clipboard.writeText($("line").textContent); $("copied").textContent = "Copiada"; }
  catch { $("copied").textContent = "Selecciona la línea y cópiala"; }
  setTimeout(() => { $("copied").textContent = ""; }, 2500);
});

draw();
document.fonts.ready.then(draw);
}
