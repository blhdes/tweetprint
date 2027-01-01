// Workshop of the wall: pinching it to see more columns, or one post at a time as a feed.
// The wall itself is in wall-view.js, and the posts in wall-posts.js.
"use strict";
{
const $ = (id) => document.getElementById(id);
const FEEDS = {
  natural: ["Altura justa", "Cada post ocupa lo que dice, y las fotos llegan a los bordes. Se lee de una tirada."],
  image: ["La imagen entera", "Lo mismo que compartes, sin marco. Los cortos dejan mucho hueco entre uno y otro."],
  screen: ["Uno por pantalla", "Cada post se para solo. Es más una presentación que un feed."],
};
const EFFECTS = {
  follow: ["Como en Fotos", "El muro entero crece con los dedos y se funde con el siguiente."],
  fly: ["Cada post a su sitio", "Cada uno viaja a su nuevo lugar. Con muchas columnas, se cruzan."],
  step: ["A saltos", "Nada se mueve hasta que el pellizco basta. Más sobrio, menos vivo."],
};
const MORE = {
  3: "Aún se lee lo corto.",
  4: "Se reconocen, pero ya no se leen.",
  5: "Para ver mucho de un vistazo y llegar rápido a uno antiguo.",
};
const CONTROLS = [
  { key: "air", label: "Aire encima y debajo de cada post (pt)", min: 8, max: 72, step: 2 },
  { key: "margin", label: "Margen del texto en el feed (pt)", min: 12, max: 44, step: 1 },
  { key: "line", label: "Entre post y post", options: { none: "Solo aire", hairline: "Una línea fina" } },
  { key: "photo", label: "Fotos en el feed", options: { bleed: "De borde a borde", inset: "Con el margen del texto" } },
  { key: "letters", label: "Letra de los posts largos", options: { same: "Igual que la de los cortos", image: "Pequeña, como en su imagen" } },
  { key: "tone", label: "Posts con su propio claro u oscuro", options: { own: "Lo conservan en el feed", phone: "En el feed, como el iPhone" } },
  { key: "bar", label: "Los botones de abajo, en el feed", options: { hide: "Se apartan al bajar", stay: "Siempre a la vista" } },
  { key: "top", label: "Lo que pasa bajo el reloj, en el feed", options: { soft: "Se difumina", none: "Se ve tal cual" } },
  { key: "remember", label: "Al volver a abrir la app", options: { yes: "Como lo dejaste", no: "Dos columnas" } },
  { key: "spacing", label: "Hueco en dos columnas (pt)", min: 0, max: 20, step: 1 },
  { key: "mode", label: "Modo", options: { light: "Claro", dark: "Oscuro" } },
  { key: "view", label: "Tamaño de las pantallas (%)", min: 50, max: 100, step: 5 },
];
const state = { levels: [3, 5], effect: "follow", feed: "natural", air: 28, margin: 24, line: "none", photo: "bleed", letters: "same", tone: "own", bar: "hide", top: "soft", remember: "yes", spacing: 11, mode: "light", view: 80 };
const look = (own = {}) => ({
  dark: state.mode === "dark", spacing: state.spacing, bar: state.bar, top: state.top, effect: own.effect ?? state.effect,
  feed: { shape: own.feed ?? state.feed, air: state.air, margin: state.margin, line: state.line, photo: state.photo, letters: state.letters, tone: state.tone },
});
/// From the most columns to just one: it grows as the fingers part.
const levels = () => [...state.levels].sort((a, b) => b - a).concat(2, 1);
const nameOf = (n) => n === 1 ? "De uno en uno" : `${n} columnas`;
const size = () => state.view / 100;

// ---------- The one that can be pinched ----------
/// Where it is, from which one it left, and from which one the fingers did.
let big, place = 0, base = 0, origin = 0;
function drawBig() {
  const scroll = big && !big.isMoving ? big.scroller.scrollTop / big.k : 0, all = levels();
  const level = big && all.includes(big.level) ? big.level : 2;
  $("big").innerHTML = "<div></div>";
  big = new Wall($("big").firstElementChild, { posts: POSTS, look: look(), size: size(), level, scroll, label: "El muro: pellízcalo" });
  place = all.indexOf(level);
  $("zoom").max = all.length - 1;
  listen(big);
  tell();
}
function tell() {
  $("zoom").value = place;
  $("zoom-o").textContent = nameOf(levels()[Math.round(place)]);
}
function hold(x, y) {
  cancelAnimationFrame(big.frame);
  if (big.isMoving) return;
  big.grab(x, y);
  base = place = levels().indexOf(big.level);
  if (x !== undefined) origin = base;
}
function move(to) {
  const all = levels(), last = all.length - 1;
  if (!big.isMoving) hold();
  place = clamp(to, 0, last);
  if (state.effect === "step") {
    // Halfway there, it jumps on its own, and the fingers start again from it.
    if (Math.abs(place - base) < .4) return tell();
    const next = base + Math.sign(place - base), from = base;
    base = next;
    big.settle(all[from], all[next], 0, 1, "fly", () => { place = next; tell(); });
    return;
  }
  const a = Math.min(Math.floor(place), last - 1);
  big.between(all[a], all[a + 1], place - a);
  tell();
}
function release() {
  if (!big.isMoving) return;
  const all = levels(), a = Math.min(Math.floor(place), all.length - 2);
  if (state.effect === "step") {
    if (Math.abs(place - base) < .4) { big.rest(all[base], big.held.top); place = base; tell(); }
    return;
  }
  // A third of the way is enough, in whichever direction it was going.
  const t = place - a, target = place > base ? t > .33 : t > .67;
  big.settle(all[a], all[a + 1], t, target ? 1 : 0, state.effect, () => { place = a + (target ? 1 : 0); tell(); });
}
/// How far along the levels it is, when the images grow `times`.
function reach(times) {
  const all = levels(), widths = all.map((n) => big.places(n).all[0].w), want = widths[origin] * times;
  const a = clamp(widths.findIndex((w, i) => i === widths.length - 1 || widths[i + 1] >= want), 0, widths.length - 2);
  return a + Math.log(want / widths[a]) / Math.log(widths[a + 1] / widths[a]);
}
function listen(wall) {
  const { scroller, k } = wall, at = (x, y) => { const box = scroller.getBoundingClientRect(); return [(x - box.left) / k, (y - box.top) / k]; };
  let apart = 0, times = 1, calm = 0;
  const two = (e) => Math.hypot(e.touches[0].clientX - e.touches[1].clientX, e.touches[0].clientY - e.touches[1].clientY);
  scroller.addEventListener("touchstart", (e) => {
    if (e.touches.length !== 2) return;
    e.preventDefault();
    apart = two(e);
    hold(...at((e.touches[0].clientX + e.touches[1].clientX) / 2, (e.touches[0].clientY + e.touches[1].clientY) / 2));
  }, { passive: false });
  scroller.addEventListener("touchmove", (e) => {
    if (!apart || e.touches.length < 2) return;
    e.preventDefault();
    move(reach(two(e) / apart));
  }, { passive: false });
  const end = (e) => { if (apart && e.touches.length < 2) { apart = 0; release(); } };
  scroller.addEventListener("touchend", end);
  scroller.addEventListener("touchcancel", end);
  // On a trackpad, pinching arrives as a wheel with Control, and in Safari as a gesture.
  scroller.addEventListener("wheel", (e) => {
    if (!e.ctrlKey) return;
    e.preventDefault();
    if (!calm) { times = 1; hold(...at(e.clientX, e.clientY)); }
    times *= Math.exp(-clamp(e.deltaY, -40, 40) * .012);
    move(reach(times));
    clearTimeout(calm);
    calm = setTimeout(() => { calm = 0; release(); }, 160);
  }, { passive: false });
  for (const name of ["gesturestart", "gesturechange", "gestureend"]) scroller.addEventListener(name, (e) => {
    e.preventDefault();
    if (apart || navigator.maxTouchPoints > 1) return;
    if (name === "gesturestart") hold(...at(e.clientX, e.clientY));
    if (name === "gesturechange") move(reach(e.scale));
    if (name === "gestureend") release();
  });
}

// ---------- The ones to compare ----------
const caption = (key, value, [title, note]) => `<figcaption><button data-key="${key}" data-value="${value}" aria-pressed="${state[key] === value}">${title}</button><p>${note}</p></figcaption>`;
const figure = (under) => `<figure style="width:${SCREEN * size()}px"><div></div>${under}</figure>`;
function fill(id, html, make) {
  const row = $(id), left = row.scrollLeft, scrolls = [...row.querySelectorAll(".scroller")].map((e) => e.scrollTop);
  row.innerHTML = html;
  const walls = [...row.querySelectorAll("figure > div")].map(make);
  row.scrollLeft = left;
  return [walls, scrolls];
}
function drawFeeds() {
  const names = Object.keys(FEEDS);
  const [walls, scrolls] = fill("feeds", names.map((n) => figure(caption("feed", n, FEEDS[n]))).join(""), (box, i) => new Wall(box, { posts: POSTS.slice(0, 14), look: look({ feed: names[i] }), size: size(), level: 1, label: FEEDS[names[i]][0] }));
  walls.forEach((w, i) => { if (scrolls[i]) w.scroller.scrollTop = scrolls[i]; });
}
function drawGrids() {
  const names = Object.keys(MORE).map(Number);
  fill("grids", names.map((n) => figure(`<figcaption><button data-level="${n}" aria-pressed="${state.levels.includes(n)}">${nameOf(n)}: ${state.levels.includes(n) ? "sí" : "no"}</button><p>${MORE[n]}</p></figcaption>`)).join(""), (box, i) => new Wall(box, { posts: POSTS, look: look(), size: size(), level: names[i], label: nameOf(names[i]) }));
}
let demos = [];
function drawEffects() {
  const names = Object.keys(EFFECTS);
  [demos] = fill("effects", names.map((n) => figure(caption("effect", n, EFFECTS[n]))).join(""), (box, i) => {
    const wall = new Wall(box, { posts: POSTS.slice(0, 18), look: look({ effect: names[i] }), size: size(), level: 2, scroll: 120, label: EFFECTS[names[i]][0], hasFingers: true });
    wall.grab(SCREEN / 2, TALL / 2);
    return wall;
  });
  scrub();
}
function scrub() {
  const t = Number($("scrub").value);
  for (const wall of demos) {
    wall.fingers(t);
    if (wall.look.effect !== "step") { wall.between(2, 1, t); continue; }
    const target = t >= .6 ? 1 : 0, now = wall.now ?? 0;
    if (wall.now === undefined) { wall.now = target; wall.between(2, 1, target, "fly"); }
    if (target === now || wall.now === target) continue;
    wall.now = target;
    leap(wall, now, target);
  }
}
/// The jump of the third one, which ignores how far the fingers are.
function leap(wall, from, to) {
  const began = performance.now();
  cancelAnimationFrame(wall.frame);
  const step = (now) => {
    const part = clamp((now - began) / 340, 0, 1);
    wall.between(2, 1, mix(from, to, 1 - (1 - part) ** 3), "fly");
    if (part < 1) wall.frame = requestAnimationFrame(step);
  };
  wall.frame = requestAnimationFrame(step);
}
let playing = 0;
function play() {
  cancelAnimationFrame(playing);
  const began = performance.now(), from = Number($("scrub").value), LONG = 4200;
  // To two columns, to one, a moment there, and back.
  const way = (t) => t < .1 ? mix(from, 0, t / .1) : t < .2 ? 0 : t < .5 ? (t - .2) / .3 : t < .65 ? 1 : t < .95 ? 1 - (t - .65) / .3 : 0;
  const step = (now) => {
    const part = clamp((now - began) / LONG, 0, 1), t = way(part);
    $("scrub").value = t * t * (3 - 2 * t);
    scrub();
    if (part < 1) playing = requestAnimationFrame(step);
  };
  playing = requestAnimationFrame(step);
}

// ---------- The page ----------
function draw() {
  drawBig();
  drawFeeds();
  drawEffects();
  drawGrids();
  $("line").textContent = `wall levels=${levels().reverse().join(",")} start=2 effect=${state.effect} feed=${state.feed} air=${state.air} margin=${state.margin} line=${state.line} photo=${state.photo} letters=${state.letters} tone=${state.tone} bar=${state.bar} top=${state.top} remember=${state.remember} spacing=${state.spacing}`;
  save();
}
let waiting = 0;
const redraw = () => { cancelAnimationFrame(waiting); waiting = requestAnimationFrame(draw); };

document.addEventListener("click", (e) => {
  const option = e.target.closest("[data-key]"), level = e.target.closest("[data-level]");
  if (level) {
    const n = Number(level.dataset.level);
    state.levels = state.levels.includes(n) ? state.levels.filter((m) => m !== n) : [...state.levels, n];
    draw();
    return document.querySelector(`[data-level="${n}"]`)?.focus({ preventScroll: true });
  }
  if (!option) return;
  const { key, value } = option.dataset;
  state[key] = value;
  draw();
  document.querySelector(`[data-key=${key}][data-value="${value}"]`)?.focus({ preventScroll: true });
});
$("zoom").addEventListener("input", (e) => move(Number(e.target.value)));
$("zoom").addEventListener("change", release);
$("scrub").addEventListener("input", () => { cancelAnimationFrame(playing); scrub(); });
$("play").addEventListener("click", play);
$("copy").addEventListener("click", async () => {
  try { await navigator.clipboard.writeText($("line").textContent); $("copied").textContent = "Copiada"; }
  catch (error) { console.error("Copying the line failed", error); $("copied").textContent = "Selecciona la línea y cópiala"; }
  setTimeout(() => { $("copied").textContent = ""; }, 2500);
});

const KEY = "taller-muro-1";
function save() {
  try { localStorage.setItem(KEY, JSON.stringify(state)); } catch (error) { console.error("The settings weren't remembered", error); }
}
function drawControls() {
  $("controls").innerHTML = CONTROLS.map((c) => {
    const id = `c-${c.key}`;
    if (c.options) return `<label for="${id}">${c.label}<select id="${id}">${Object.entries(c.options).map(([v, n]) => `<option value="${v}" ${state[c.key] === v ? "selected" : ""}>${n}</option>`).join("")}</select></label>`;
    return `<label for="${id}"><span>${c.label} <output id="${id}-o">${state[c.key]}</output></span><input id="${id}" type="range" min="${c.min}" max="${c.max}" step="${c.step}" value="${state[c.key]}"></label>`;
  }).join("");
  for (const c of CONTROLS) $(`c-${c.key}`).addEventListener("input", (e) => {
    state[c.key] = c.options ? e.target.value : Number(e.target.value);
    if (!c.options) $(`c-${c.key}-o`).textContent = state[c.key];
    redraw();
  });
}
function start(kept) {
  let saved = {};
  try { saved = JSON.parse(localStorage.getItem(KEY)) || {}; } catch (error) { console.error("The remembered settings couldn't be read", error); }
  Object.assign(state, saved, kept);
  drawControls();
  draw();
  document.fonts.ready.then(() => { PostView.forget(); draw(); });
}
const hot = window.claude?.hot;
hot?.snapshot?.(() => state);
if (hot?.ready) hot.ready((d) => start(d || {})); else start(hot?.data ?? {});
}
