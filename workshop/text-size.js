// Workshop of the size of the text: how big it starts, which posts change and where it's
// chosen. Drawn with the measures of the real styles (common.js, shared with the other
// workshops, and PostCanvas.swift). The photo is Ale's, and isn't in the repo.
"use strict";
{
const $ = (id) => document.getElementById(id);
const NAMES = { classic: "Clásico", poster: "Póster", mono: "Mono" };
/// Margin, biggest letter, and how each one writes: PostStyle.swift.
const TYPE = {
  classic: { margin: 10, max: 6.4, weight: 400, tracking: 0, leading: .5, family: "system-ui,-apple-system" },
  poster: { margin: 9, max: 12, weight: 600, tracking: -.025, leading: .4, family: "Inter" },
  mono: { margin: 9, max: 6, weight: 400, tracking: 0, leading: .62, family: "'JetBrains Mono'" },
};
/// The smallest letter that isn't hard to read, in u: WordFitter.swift.
const READABLE = 3.2, SCREEN = 402;
const ONE = { name: "Nombre de ejemplo", handle: "ejemplo1", face: "faces/perla.jpg" };
const TWO = { name: "Otra cuenta", handle: "ejemplo2", face: "faces/gogh.jpg" };
const THREE = { name: "Otra persona", handle: "ejemplo3", face: "faces/liebre.jpg" };
const PHOTO = { handle: "ejemplo.uno", face: "media/instagram/cara.jpg", photo: "media/instagram/vertical.jpg", ratio: 4 / 3 };
const SAMPLES = {
  short: ["Corto", { ...ONE, text: "Perder el tren y que no importe." }],
  middle: ["Medio", { ...ONE, text: "El pan está mejor los martes y nadie en el pueblo sabe decirte por qué. Yo tengo una teoría, pero la panadera me ha pedido que no la cuente." }],
  long: ["Largo", { ...ONE, text: "Tres cosas que aprendí ordenando la mesa:\n\n1. El cajón de los cables no se ordena, se acepta.\n2. Todo bolígrafo perdido vuelve en primavera.\n3. Lo que guardas «por si acaso» nunca es el caso.\n\nMi abuela lo decía mejor, pero ella no tenía cables. Tenía botones, y los tenía en una lata de galletas que nunca tuvo galletas." }],
  photo: ["De Instagram", { ...PHOTO, text: "Salí a por pan y volví dos horas después, sin pan y con esta foto." }],
};
/// The palette of Settings, as it's drawn on white and on black: Ink.swift.
const INKS = [["#D42560", "#FF2D78"], ["#0088CC", "#00B4FF"], ["#1DAF00", "#30E612"], ["#9500CC", "#BF00FF"], ["#B88700", "#FFCC00"], ["#D45500", "#FF6600"], ["#008877", "#00E6D6"], ["#CC0033", "#FF0040"], ["#6E9E00", "#B8E600"], ["#CC00CC", "#FF00FF"], ["#CC3600", "#FF4500"], ["#CC8500", "#FFAA00"]];
const SIZES = [1, .9, .8, .7];
const REACHES = {
  cap: ["Solo la letra grande", "Bajan los cortos. Los largos, que ya salen más pequeños, se quedan como están."],
  all: ["Todos", "Bajan también los largos, hasta donde aún se leen bien. Queda más hueco."],
};
const PLACES = {
  settings: ["En Ajustes, para todos", "Junto a la fuente y el color. Se elige una vez y cambia todo el muro."],
  share: ["En Compartir, post a post", "Junto a «Claro» y «Oscuro». Cada post guarda el suyo."],
  pinch: ["Pellizcando, post a post", "Sin nada nuevo en la pantalla, pero hay que descubrirlo."],
};
const CONTROLS = [
  { key: "size", label: "Mediana, la de partida (× la de hoy)", min: .5, max: 1, step: .05 },
  { key: "small", label: "Pequeña (× la de hoy)", min: .4, max: .9, step: .05 },
  { key: "large", label: "Grande (× la de hoy)", min: .8, max: 1.3, step: .05 },
  { key: "control", label: "Cómo se elige", options: { steps: "Tres pasos", slider: "Deslizador" } },
  { key: "sample", label: "Post de ejemplo", options: Object.fromEntries(Object.entries(SAMPLES).map(([k, v]) => [k, v[0]])) },
  { key: "mode", label: "Modo", options: { light: "Claro", dark: "Oscuro" } },
  { key: "view", label: "Tamaño de las pantallas (%)", min: 50, max: 100, step: 5 },
];
// `now` is the one touched in the iPhones. It isn't in the line.
const state = { size: .8, small: .65, large: 1, reach: "cap", place: "settings", control: "steps", sample: "short", mode: "light", view: 80, now: .8 };

// ---------- The image ----------
const dark = () => state.mode === "dark";

/// One post in one style, with its letters `scale` times today's.
function image(style, post, scale, reach = state.reach) {
  const f = TYPE[style], p = palette(dark()), H = 125, isPhoto = Boolean(post.photo);
  const width = 100 - 2 * f.margin, foot = style === "poster" ? 7 : .73 * 2.6;
  const space = H - 2 * f.margin - (style === "classic" ? 15 : 8 + foot);
  const user = (isPhoto ? "" : "@") + post.handle, name = isPhoto ? user : post.name;
  const line = (text, css) => `<div class="one cut" style="${css}">${esc(text)}</div>`;
  const who = {
    classic: () => `<div class="who" style="gap:${cq(2.6)};height:${cq(9)};margin-bottom:${cq(6)}">${avatar({ avatar_file: post.face }, 9)}<div style="display:grid;gap:${cq(1.5)}">${line(name, `font-weight:700;font-size:${cq(3.4)}`)}${isPhoto ? "" : line(user, `font-size:${cq(3.1)};color:${p.muted}`)}</div></div>`,
    poster: () => `<div class="who" style="gap:${cq(2.2)};height:${cq(7)}">${avatar({ avatar_file: post.face }, 7)}${line(user, `font-size:${cq(2.8)};font-weight:500`)}</div>`,
    mono: () => `<div class="who" style="height:${cq(foot)}">${line(user, `font-size:${cq(2.6)};color:${p.muted}`)}</div>`,
  }[style]();
  // From the workshop of Instagram: photo=0.7 caption=0.65 gap=5 radius=2
  const tall = isPhoto ? Math.min(width * post.ratio, space * .7) : 0, room = isPhoto ? space - tall - 5 : space;
  const max = f.max * (isPhoto ? .65 : 1);
  const picture = isPhoto ? `<img class="pic left" src="${post.photo}" alt="" decoding="sync" style="height:${cq(tall)};width:${cq(tall / post.ratio)};border-radius:${cq(2)};margin-bottom:${cq(5)}">` : "";
  const middle = picture + content({ text: post.text, media: [] }, f, width, room, max, { fill: Math.min(1, .62 * space / room) });
  return `<div class="page" data-scale="${scale}" data-reach="${reach}" style="aspect-ratio:100/${H};background:${p.paper};color:${p.ink};font-family:${f.family},Inter,sans-serif">
    <div class="in ${style === "classic" ? "classic" : "signed"}" style="inset:${cq(f.margin)}">${style === "classic" ? who + middle : middle + who}</div></div>`;
}

/// The words with the biggest letter they're allowed, in u.
function fitUpTo(words, max) {
  words.dataset.max = max;
  // fitWords leaves each paragraph as narrow as it can: undone, to measure again.
  for (const p of words.children) p.style.width = "";
  fitWords(words);
  return parseFloat(words.style.fontSize) / (words.closest(".page").clientWidth / 100);
}

/// The size asked for. Never so small that it's hard to read, unless it was already.
function settle(page) {
  const words = page.querySelector(".words"), scale = Number(page.dataset.scale);
  const max = Number(words.dataset.whole ??= words.dataset.max);
  if (page.dataset.reach === "cap") return fitUpTo(words, Math.max(READABLE, max * scale));
  const today = fitUpTo(words, max);
  if (scale !== 1) fitUpTo(words, Math.max(Math.min(today, READABLE), today * scale));
}

// ---------- The page ----------
const say = (n) => n.toLocaleString("es", { maximumFractionDigits: 2 });
/// Of a short post in Classic, on the iPhone.
const points = (scale) => Math.round(TYPE.classic.max * scale * SCREEN / 100);
const choiceOf = (key, value, [title, note]) => `<figcaption><button data-key="${key}" data-value="${value}" aria-pressed="${String(state[key]) === String(value)}">${title}</button><p>${note}</p></figcaption>`;
const styles = (post, scale) => Object.keys(NAMES).map((s) => image(s, post, scale)).join("");
const phone = (inside, ground, under) => `<figure style="width:${SCREEN * state.view / 100}px"><div class="phone ${dark() ? "dark" : ""}" style="--pt:${state.view / 100}px;--wall:${ground}">${inside}</div>${under}</figure>`;
const still = (title, note) => `<figcaption><span class="still">${title}</span><p>${note}</p></figcaption>`;

/// What the person touches: with words in Settings, and with letters in Share.
function chooser(isShort) {
  if (state.control === "slider") return `<div class="slide-size"><span class="a1">A</span><input type="range" data-now aria-label="Tamaño del texto" min="${state.small}" max="${state.large}" step="0.01" value="${state.now}"><span class="a3">A</span></div>`;
  const all = [["small", "Pequeño", "a1"], ["size", "Mediano", "a2"], ["large", "Grande", "a3"]];
  return `<div class="steps ${isShort ? "letters" : ""}">${all.map(([key, name, letter]) => `<button data-step="${key}" aria-label="${name}" aria-pressed="${Math.abs(state.now - state[key]) < .005}">${isShort ? `<span class="${letter}">A</span>` : name}</button>`).join("")}</div>`;
}
const opened = (post, scale) => `<div class="top"><button disabled aria-label="Volver"><svg viewBox="0 0 24 24" aria-hidden="true"><path d="M15 5l-7 7 7 7"/></svg></button></div>
  <div class="swipe" tabindex="0" aria-label="Desliza para cambiar de estilo">${Object.keys(NAMES).map((k) => `<div class="slide">${image(k, post, scale)}</div>`).join("")}</div>
  <div class="bottom"><button class="go" disabled>Compartir</button></div>`;
const wall = (scale) => {
  const own = (sample) => image("classic", SAMPLES[sample][1], scale);
  const other = (who, text, style = "classic") => image(style, { ...who, text }, scale);
  const columns = [
    [own("short"), other(TWO, "Volver andando a casa y llegar antes."), own("long")],
    [own("middle"), own("photo"), other(THREE, "De noche el barrio se oye mejor.", "poster")],
  ];
  return `<div class="scroller" tabindex="0" aria-label="El muro"><div class="wall">${columns.map((c) => `<div>${c.join("")}</div>`).join("")}</div></div>`;
};
const gray = () => dark() ? "#0f0f0f" : "#f0f0f0";

function settings() {
  const names = [["Original", "system-ui"], ["San Francisco", "system-ui"], ["Inter", "Inter"], ["New York", "ui-serif,serif"], ["SF Rounded", "ui-rounded,system-ui"]];
  const sentence = `Perder el tren y que no importe. <span style="color:#00b4ff">#viernes</span> con <span style="color:#00b4ff">@ejemplo</span>`;
  return `${wall(state.now)}<div class="sheet settings">
    <p class="say" style="font-size:calc(${TYPE.classic.max * state.now * SCREEN / 100} * var(--pt))">${sentence}</p>
    <div><p class="label">Fuente</p><div class="names">${names.map(([n, f]) => `<span style="font-family:${f}">${n}</span>`).join("")}</div><p class="note">Mono conserva su fuente.</p></div>
    <div><p class="label">Tamaño del texto</p>${chooser(false)}</div>
    <div><p class="label">Color de hashtags y menciones</p><div class="inks">${INKS.map(([light, black]) => `<i style="background:${dark() ? black : light}"></i>`).join("")}</div></div>
  </div>`;
}
function share() {
  const post = SAMPLES[state.sample][1];
  const files = [["Vertical", "1080 × 1350", "4/5"], ["Cuadrado", "1080 × 1080", "1"], ["Historia", "1080 × 1920", "9/16"], ["Para imprimir", "A4", "210/297"]];
  return `${opened(post, state.now)}<div class="sheet share">
    <div class="small">${Object.entries(NAMES).map(([k, n]) => `<div>${image(k, post, state.now)}${n}</div>`).join("")}</div>
    <div class="line"><div>${dark() ? "<span style='margin:0'>Claro</span><b style='margin-left:calc(20 * var(--pt))'>Oscuro</b>" : "<b>Claro</b><span>Oscuro</span>"}</div>${chooser(true)}</div>
    ${files.map(([n, d, r]) => `<div class="file"><i style="--r:${r}"></i>${n}<small>${d}</small></div>`).join("")}
  </div>`;
}
const pinch = () => `${opened(SAMPLES[state.sample][1], state.now)}<div class="finger" style="left:34%;top:58%"></div><div class="finger" style="left:54%;top:47%"></div><div class="pinch">${chooserForPinch()}</div>`;
/// A mouse can't pinch: here, and only here, a slider does it.
const chooserForPinch = () => `<div class="slide-size" style="width:60%"><input type="range" data-now aria-label="Pellizco, de ejemplo" min="${state.small}" max="${state.large}" step="0.01" value="${state.now}"></div>`;

function settleAll(inside) { inside.querySelectorAll(".page").forEach(settle); }
/// Only the iPhones: while a finger is on their slider, it can't be redrawn.
function drawPhones() {
  const places = [...$("places").querySelectorAll(".swipe, .scroller")].map((e) => [e.scrollLeft, e.scrollTop]);
  const left = $("places").scrollLeft, paper = palette(dark()).paper;
  $("places").innerHTML = phone(settings(), gray(), choiceOf("place", "settings", PLACES.settings))
    + phone(share(), paper, choiceOf("place", "share", PLACES.share))
    + phone(pinch(), paper, choiceOf("place", "pinch", PLACES.pinch));
  settleAll($("places"));
  $("places").scrollLeft = left;
  $("places").querySelectorAll(".swipe, .scroller").forEach((e, i) => { if (places[i]) [e.scrollLeft, e.scrollTop] = places[i]; });
}
function draw() {
  const post = SAMPLES[state.sample][1], chosen = state.size;
  $("sizes").innerHTML = SIZES.map((n) => `<figure><div class="three">${styles(post, n)}</div>${choiceOf("size", n, [n === 1 ? "Como hoy" : `× ${say(n)}`, `Un post corto en Clásico: ${points(n)} puntos en el iPhone.`])}</figure>`).join("");
  $("reaches").innerHTML = Object.entries(REACHES).map(([k, v]) => `<figure><div class="pairs">${["short", "middle", "long"].map((s) => `<div>${image("classic", SAMPLES[s][1], chosen, k)}<p>${SAMPLES[s][0]}</p></div>`).join("")}</div>${choiceOf("reach", k, v)}</figure>`).join("");
  const left = $("walls").scrollLeft;
  $("walls").innerHTML = phone(wall(1), gray(), still("Hoy", "Los cortos salen mucho más grandes que los largos.")) + phone(wall(chosen), gray(), still(`Con × ${say(chosen)}`, "El widget y las tiras para imprimir siguen con su propio tamaño."));
  for (const id of ["sizes", "reaches", "walls"]) settleAll($(id));
  $("walls").scrollLeft = left;
  drawPhones();
  $("line").textContent = `text size=${state.size} small=${state.small} large=${state.large} reach=${state.reach} place=${state.place} control=${state.control}`;
  save();
}
/// Once per frame, however fast a slider moves.
let waiting = 0;
const redraw = () => { cancelAnimationFrame(waiting); waiting = requestAnimationFrame(draw); };

// ---------- Buttons and controls ----------
document.addEventListener("click", (e) => {
  const step = e.target.closest("[data-step]"), option = e.target.closest("[data-key]");
  if (step) {
    const isShort = Boolean(step.closest(".letters")), key = step.dataset.step;
    state.now = state[key];
    drawPhones();
    save();
    return document.querySelector(`.steps${isShort ? ".letters" : ":not(.letters)"} [data-step=${key}]`)?.focus({ preventScroll: true });
  }
  if (!option) return;
  const { key, value } = option.dataset;
  state[key] = key === "size" ? Number(value) : value;
  if (key === "size") state.now = state.size;
  drawControls();
  draw();
  document.querySelector(`[data-key=${key}][data-value="${value}"]`)?.focus({ preventScroll: true });
});
document.addEventListener("input", (e) => {
  if (!e.target.matches("[data-now]")) return;
  // Its iPhone redraws around it: the images and the sentence, not the slider.
  state.now = Number(e.target.value);
  const box = e.target.closest(".phone"), say = box.querySelector(".say");
  if (say) say.style.fontSize = `calc(${TYPE.classic.max * state.now * SCREEN / 100} * var(--pt))`;
  for (const page of box.querySelectorAll(".page")) {
    page.dataset.scale = state.now;
    settle(page);
  }
});
document.addEventListener("change", (e) => { if (e.target.matches("[data-now]")) { drawPhones(); save(); } });
$("copy").addEventListener("click", async () => {
  try { await navigator.clipboard.writeText($("line").textContent); $("copied").textContent = "Copiada"; }
  catch (error) { console.error("Copying the line failed", error); $("copied").textContent = "Selecciona la línea y cópiala"; }
  setTimeout(() => { $("copied").textContent = ""; }, 2500);
});

const KEY = "taller-tamano-1";
function save() {
  try { localStorage.setItem(KEY, JSON.stringify(state)); } catch (error) { console.error("The settings weren't remembered", error); }
}
function drawControls() {
  $("controls").innerHTML = CONTROLS.map((c) => {
    const id = `c-${c.key}`;
    if (c.options) return `<label for="${id}">${c.label}<select id="${id}">${Object.entries(c.options).map(([v, n]) => `<option value="${v}" ${state[c.key] === v ? "selected" : ""}>${n}</option>`).join("")}</select></label>`;
    return `<label for="${id}"><span>${c.label} <output id="${id}-o">${say(state[c.key])}</output></span><input id="${id}" type="range" min="${c.min}" max="${c.max}" step="${c.step}" value="${state[c.key]}"></label>`;
  }).join("");
  for (const c of CONTROLS) $(`c-${c.key}`).addEventListener("input", (e) => {
    state[c.key] = c.options ? e.target.value : Number(e.target.value);
    if (!c.options) $(`c-${c.key}-o`).textContent = say(state[c.key]);
    // The iPhones show the one that's being moved.
    if (["size", "small", "large"].includes(c.key)) state.now = state[c.key];
    redraw();
  });
}
function start(kept) {
  let saved = {};
  try { saved = JSON.parse(localStorage.getItem(KEY)) || {}; } catch (error) { console.error("The remembered settings couldn't be read", error); }
  Object.assign(state, saved, kept);
  drawControls();
  draw();
  document.fonts.ready.then(draw);
  addEventListener("resize", redraw);
}
const hot = window.claude?.hot;
hot?.snapshot?.(() => state);
if (hot?.ready) hot.ready((d) => start(d || {})); else start(hot?.data ?? {});
}
