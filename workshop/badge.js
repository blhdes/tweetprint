// Workshop of the verified badge and of how the three styles are found. Drawn with
// the same measures as the real styles (common.js and styles.js, shared with the
// other workshops). The badges are X's official files: see badges/SOURCE.md.
"use strict";
{
const $ = (id) => document.getElementById(id);
const NAMES = { classic: "Clásico", poster: "Póster", mono: "Mono" };
// Invented accounts. The pictures are in the public domain (Vermeer, Van Gogh, Dürer).
const KINDS = {
  blue: ["Azul, una persona", "Nombre de ejemplo", "ejemplo1", "faces/perla.jpg"],
  business: ["Dorada, una empresa", "Panadería inventada", "pan_inventado", "faces/gogh.jpg"],
  government: ["Gris, un cargo público", "Alcaldía de ejemplo", "alcaldia_ejemp", "faces/liebre.jpg"],
};
const TEXTS = {
  short: ["Corto", "Perder el tren y que no importe."],
  middle: ["Medio", "El pan está mejor los martes y nadie en el pueblo sabe decirte por qué. Yo he dejado de preguntar y voy los martes."],
};
const SCOPES = {
  all: ["En los tres", "Junto al nombre en Clásico, y junto al usuario en Póster y Mono.", ["classic", "poster", "mono"]],
  faces: ["En Clásico y Póster", "Va donde va la foto de perfil. Mono sigue siendo solo letra.", ["classic", "poster"]],
  classic: ["Solo en Clásico", "Clásico es el que aún parece un post. Los otros dos quedan más limpios.", ["classic"]],
  off: ["En ninguno", "Como hoy.", []],
};
const POSTS = {
  dots: ["Tres puntos", "Lo mínimo: dicen que hay más a los lados."],
  names: ["Los tres nombres", "Se entiende sin probar, y también se tocan. Más letra en pantalla."],
  none: ["Nada", "Como hoy. Solo lo sabe quien desliza."],
};
const SHEETS = {
  styles: ["Con los tres estilos", "Eliges el estilo viendo tu post, y luego el tamaño."],
  rows: ["Solo tamaños", "Como hoy. El estilo es el que tenías en pantalla."],
};
const CONTROLS = [
  { key: "size", label: "Tamaño de la insignia (× la letra)", min: .8, max: 1.6, step: .05 },
  { key: "gap", label: "Aire antes de la insignia (× la letra)", min: .1, max: .6, step: .05 },
  { key: "kind", label: "Cuenta", options: Object.fromEntries(Object.entries(KINDS).map(([k, v]) => [k, v[0]])) },
  { key: "sample", label: "Texto", options: Object.fromEntries(Object.entries(TEXTS).map(([k, v]) => [k, v[0]])) },
  { key: "mode", label: "Modo", options: { light: "Claro", dark: "Oscuro" } },
  { key: "view", label: "Tamaño de las pantallas (%)", min: 50, max: 100, step: 5 },
];
const state = { scope: "all", post: "dots", sheet: "styles", size: 1.2, gap: .25, kind: "blue", sample: "short", mode: "light", view: 80 };

// ---------- The image ----------
const MARK = "\ue010";
const dark = () => state.mode === "dark";
function image(style, width, { scope = state.scope, kind = state.kind } = {}) {
  const p = palette(dark()), H = 125, [, name, handle, avatar_file] = KINDS[kind];
  const mark = SCOPES[scope][2].includes(style) ? MARK : "";
  const t = { text: TEXTS[state.sample][1], name: name + (style === "classic" ? mark : ""), handle: handle + (style === "classic" ? "" : mark), avatar_file, media: [] };
  const s = STYLES[style], k = Object.fromEntries(s.tokens.map((tok) => [tok.key, tok.def]));
  // Poster as it is in the app: the picture beside the user, 7 u, 2.2 u apart.
  const inside = style !== "poster" ? s.render(t, k, { p, H }) : `<div class="poster" style="inset:${cq(9)}">
      <div>${content(t, { weight: 600, tracking: -.025, leading: .4 }, 82, H - 18 - 8 - 7, 12)}</div>
      <div class="foot" style="font-size:${cq(2.8)};gap:${cq(2.2)};margin-top:${cq(8)}">${avatar(t, 7)}${signature(t, "handle", "off", p.muted)}</div></div>`;
  const family = { classic: "system-ui,-apple-system", mono: "'JetBrains Mono'" }[style] || "Inter";
  return `<div class="page" style="--b:${state.size};--g:${state.gap};width:calc(${width} * var(--pt));aspect-ratio:100/${H};background:${p.paper};color:${p.ink};font-family:${family},Inter,sans-serif">${
    inside.replaceAll(MARK, `<img class="badge" src="badges/${kind}.svg" alt="">`)}</div>`;
}
const look = () => `--pt:${state.view / 100}px`;
const say = (n) => n.toLocaleString("es", { maximumFractionDigits: 2 });
const option = (key, value, [title, note]) => `<figcaption><button data-key="${key}" data-value="${value}" aria-pressed="${state[key] === value}">${title}</button><p>${note}</p></figcaption>`;

// ---------- Screens: they swipe and answer to taps, each on its own ----------
const styles = (inside) => Object.keys(NAMES).map((k, i) => `<button data-go="${i}" aria-label="${NAMES[k]}" aria-pressed="${i === 0}">${inside(k)}</button>`).join("");
const pick = (post) => post === "none" ? "" : `<div class="pick ${post}">${styles((k) => post === "names" ? NAMES[k] : "")}</div>`;
const rows = [["Vertical", "1080 × 1350", "4/5"], ["Cuadrado", "1080 × 1080", "1"], ["Historia", "1080 × 1920", "9/16"], ["Para imprimir", "A4", "210/297"], ["Vídeo, de la captura a la imagen", "", "9/16"]];
const sheet = (kind) => !kind ? "" : `<div class="sheet">${kind === "styles" ? `<div class="styles">${styles((k) => image(k, 100) + NAMES[k])}</div>` : ""}
  <div class="modes">${[["light", "Claro"], ["dark", "Oscuro"]].map(([v, n]) => `<button data-key="mode" data-value="${v}" aria-pressed="${state.mode === v}">${n}</button>`).join("")}</div>
  ${rows.map(([n, d, r]) => `<button disabled><i style="--r:${r}"></i>${n}<small>${d}</small></button>`).join("")}</div>`;
const phone = (post, below) => `<div class="phone ${dark() ? "dark" : ""}" style="${look()};--wall:${palette(dark()).paper}">
  <div class="top"><button disabled aria-label="Volver"><svg viewBox="0 0 24 24" aria-hidden="true"><path d="M15 5l-7 7 7 7"/></svg></button></div>${pick(post)}
  <div class="swipe" tabindex="0" aria-label="Desliza para cambiar de estilo">${Object.keys(NAMES).map((k) => `<div class="slide">${image(k, 402)}</div>`).join("")}</div>
  <div class="bottom"><button class="go" disabled>Compartir</button></div>${sheet(below)}</div>`;
const figure = (inside, caption) => `<figure style="width:${402 * state.view / 100}px">${inside}${caption}</figure>`;

function draw() {
  $("scopes").innerHTML = Object.entries(SCOPES).map(([k, v]) => `<figure><div class="three" style="${look()}">${Object.keys(NAMES).map((s) => image(s, 100, { scope: k })).join("")}</div>${option("scope", k, v)}</figure>`).join("");
  const shown = SCOPES[state.scope][2].length ? state.scope : "classic";
  $("kinds").innerHTML = Object.entries(KINDS).map(([k, v]) => `<figure style="${look()}">${image("classic", 100, { scope: shown, kind: k })}<figcaption><span class="still">${v[0]}</span></figcaption></figure>`).join("");
  $("posts").innerHTML = Object.entries(POSTS).map(([k, v]) => figure(phone(k), option("post", k, v))).join("");
  $("sheets").innerHTML = Object.entries(SHEETS).map(([k, v]) => figure(phone(state.post, k), option("sheet", k, v))).join("");
  document.querySelectorAll(".words").forEach(fitWords);
  document.querySelectorAll(".phone .swipe").forEach((s) => s.addEventListener("scroll", () => mark(s), { passive: true }));
  $("line").textContent = `badge scope=${state.scope}${state.scope === "off" ? "" : ` size=${state.size} gap=${state.gap}`} · styles post=${state.post} sheet=${state.sheet}`;
  save();
}
/// The style on screen is the one marked in the dots, the names and the sheet.
function mark(swipe) {
  const now = Math.round(swipe.scrollLeft / swipe.clientWidth);
  swipe.closest(".phone").querySelectorAll("[data-go]").forEach((b) => b.setAttribute("aria-pressed", Number(b.dataset.go) === now));
}

// ---------- Buttons and controls ----------
document.addEventListener("click", (e) => {
  const go = e.target.closest("[data-go]"), choice = e.target.closest("[data-key]");
  if (go) {
    const swipe = go.closest(".phone").querySelector(".swipe"), still = matchMedia("(prefers-reduced-motion: reduce)").matches;
    return swipe.scrollTo({ left: Number(go.dataset.go) * swipe.clientWidth, behavior: still ? "auto" : "smooth" });
  }
  if (!choice) return;
  const { key, value } = choice.dataset;
  state[key] = value;
  drawControls(); draw();
  document.querySelector(`[data-key=${key}][data-value=${value}]`)?.focus({ preventScroll: true });
});
$("copy").addEventListener("click", async () => {
  try { await navigator.clipboard.writeText($("line").textContent); $("copied").textContent = "Copiada"; }
  catch { $("copied").textContent = "Selecciona la línea y cópiala"; }
  setTimeout(() => { $("copied").textContent = ""; }, 2500);
});

const KEY = "taller-insignias-1";
function save() { try { localStorage.setItem(KEY, JSON.stringify(state)); } catch { /* private mode: nothing to remember */ } }
function drawControls() {
  $("controls").innerHTML = CONTROLS.map((c) => {
    const id = `c-${c.key}`;
    if (c.options) return `<label for="${id}">${c.label}<select id="${id}">${Object.entries(c.options).map(([v, n]) => `<option value="${v}" ${state[c.key] === v ? "selected" : ""}>${n}</option>`).join("")}</select></label>`;
    return `<label for="${id}"><span>${c.label} <output id="${id}-o">${say(state[c.key])}</output></span><input id="${id}" type="range" min="${c.min}" max="${c.max}" step="${c.step}" value="${state[c.key]}"></label>`;
  }).join("");
  for (const c of CONTROLS) $(`c-${c.key}`).addEventListener("input", (e) => {
    state[c.key] = c.options ? e.target.value : Number(e.target.value);
    if (!c.options) $(`c-${c.key}-o`).textContent = say(state[c.key]);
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
