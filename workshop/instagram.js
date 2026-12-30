// Workshop of the Instagram posts: the photo leads and the words go with it. Drawn with
// the measures of the real styles (common.js and styles.js, shared with the other
// workshops, and PostCanvas.swift). The photos are Ale's, and aren't in the repo.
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
const SHAPES = {
  vertical: ["Vertical", "media/instagram/vertical.jpg", 4 / 3],
  square: ["Cuadrada", "media/instagram/cuadrada.jpg", 1],
  wide: ["Horizontal", "media/instagram/horizontal.jpg", 3 / 4],
};
const PLANE = "media/instagram/avion.jpg", FACE = "media/instagram/cara.jpg", USER = "ejemplo.uno";
const MIDDLE = "Salí a por pan y volví dos horas después, sin pan y con esta foto. Ha sido el mejor rato de la semana.";
const TAGS = "#domingo #barrio #paseo #fotodeldia #luznatural #sinfiltros #calle #primavera #sinprisa";
const CAPTIONS = {
  middle: ["Medio", MIDDLE],
  short: ["Corto", "Domingo, sin planes."],
  tags: ["Con hashtags al final", `${MIDDLE}\n\n${TAGS}`],
  long: ["Largo", "Salí a por pan. Solo eso: bajar, comprar una barra y volver antes de que se enfriara el café.\n\nPero la panadería estaba cerrada, y la de la otra calle también, y cuando quise darme cuenta llevaba una hora andando por sitios de mi propio barrio que no había visto nunca. Un patio con limoneros. Una escalera que no lleva a ninguna parte. Una señora que regaba la acera y me dio los buenos días como si me conociera de toda la vida.\n\nVolví dos horas después, sin pan y con esta foto. El café estaba helado y me lo tomé igual.\n\nHa sido el mejor rato de la semana, y no lo había planeado nadie."],
  none: ["Sin pie", ""],
};
const ORDERS = {
  photo: ["La foto, y debajo el pie", "Como en Instagram. La foto manda y el pie la acompaña, más pequeño."],
  words: ["El pie, y debajo la foto", "Como hoy con X: las palabras primero y más grandes."],
  only: ["Solo la foto", "Con el autor. El pie se guarda, pero no sale en la imagen."],
};
const LONGS = {
  photo: ["La foto cede sitio", "Se encoge hasta que el pie se lee bien, y nunca baja de un tercio."],
  words: ["El pie se encoge", "La foto se queda igual. Con un pie muy largo, la letra sale diminuta."],
};
const ENDS = {
  keep: ["Se quedan", "El post sale entero, como los de X."],
  drop: ["Se quitan los del final", "Solo el bloque suelto del final. Los que van dentro de una frase se quedan."],
};
const USERS = {
  plain: ["Sin arroba", "Como lo escribe Instagram encima de cada foto."],
  at: ["Con arroba", "Igual que los posts de X. En el muro, todos firman igual."],
};
const CONTROLS = [
  { key: "photo", label: "Alto de la foto, como mucho (parte del espacio)", min: .4, max: .9, step: .02 },
  { key: "caption", label: "Letra del pie (× la de un post de X)", min: .4, max: 1, step: .05 },
  { key: "gap", label: "Aire entre foto y pie (u)", min: 2, max: 10, step: .5 },
  { key: "bleed", label: "La foto sale del margen (u)", min: 0, max: 10, step: .5 },
  { key: "radius", label: "Esquinas de la foto (u)", min: 0, max: 6, step: .5 },
  { key: "align", label: "Si la foto no llena el ancho", options: { left: "A la izquierda", center: "Centrada" } },
  { key: "sample", label: "Pie de ejemplo", options: Object.fromEntries(Object.entries(CAPTIONS).map(([k, v]) => [k, v[0]])) },
  { key: "shape", label: "Foto de ejemplo", options: Object.fromEntries(Object.entries(SHAPES).map(([k, v]) => [k, v[0]])) },
  { key: "page", label: "Formato de la imagen", options: { portrait: "Vertical 4:5", square: "Cuadrado", story: "Historia 9:16" } },
  { key: "mode", label: "Modo", options: { light: "Claro", dark: "Oscuro" } },
  { key: "view", label: "Tamaño de las pantallas (%)", min: 50, max: 100, step: 5 },
];
const state = { order: "photo", long: "photo", tags: "keep", user: "plain", photo: .7, caption: .65, gap: 5, bleed: 0, radius: 2, align: "left", sample: "middle", shape: "vertical", page: "portrait", mode: "light", view: 80 };
const PAGES = { portrait: 125, square: 100, story: 1920 / 10.8 };

// ---------- The image ----------
const dark = () => state.mode === "dark";
const withoutTags = (text) => text.replace(/(?:\s*#[\p{L}\p{N}_]+)+\s*$/u, "");

/// One image. `now` changes some settings only for it.
function image(style, now = {}) {
  const s = { ...state, ...now }, f = TYPE[style], p = palette(dark()), H = PAGES[s.page];
  const [, file, ratio] = s.picture || SHAPES[s.shape];
  const whole = CAPTIONS[s.sample][1], text = s.order === "only" ? "" : s.tags === "drop" ? withoutTags(whole) : whole;
  const my = marginY(f.margin, H), width = 100 - 2 * f.margin;
  const foot = style === "poster" ? 7 : .73 * 2.6, space = H - 2 * my - (style === "classic" ? 15 : 8 + foot);
  const user = (s.user === "at" ? "@" : "") + (s.name || USER), face = s.face || FACE;
  const who = {
    classic: () => `<div class="who" style="gap:${cq(2.6)};height:${cq(9)};margin-bottom:${cq(6)}">${avatar({ avatar_file: face }, 9)}<div class="one cut" style="font-weight:700;font-size:${cq(3.4)}">${esc(user)}</div></div>`,
    poster: () => `<div class="who" style="gap:${cq(2.2)};height:${cq(7)};font-size:${cq(2.8)};font-weight:500">${avatar({ avatar_file: face }, 7)}<div class="one cut">${esc(user)}</div></div>`,
    mono: () => `<div class="who" style="height:${cq(foot)};font-size:${cq(2.6)};color:${p.muted}"><div class="one cut">${esc(user)}</div></div>`,
  }[style]();
  const wide = width + 2 * Math.min(s.bleed, f.margin);
  const pic = `<img class="pic ${s.align}" src="${file}" alt="" decoding="sync" data-ratio="${ratio}" data-wide="${wide}" data-inside="${width}" style="border-radius:${cq(s.radius)}">`;
  // Today's letter for the words on top, and the smaller one under a photo.
  const words = text ? content({ text, media: [] }, f, width, space, f.max * (s.order === "photo" ? s.caption : 1)) : "";
  const air = text ? `<div style="flex:none;height:${cq(s.gap)}"></div>` : "";
  const middle = s.order === "words" ? words + air + pic : pic + air + words;
  return `<div class="page" data-space="${space}" data-share="${s.order === "words" ? .6 : s.photo}" data-gap="${s.gap}" data-long="${s.order === "words" ? "words" : s.long}" style="aspect-ratio:100/${H};background:${p.paper};color:${p.ink};font-family:${f.family},Inter,sans-serif">
    <div class="in ${style === "classic" ? "classic" : "signed"}" style="inset:${cq(my)} ${cq(f.margin)}">${style === "classic" ? who + middle : middle + who}</div></div>`;
}

/// The photo as tall as it may be, and the words in what's left. If they come out too
/// small to read and the photo gives way, a bit less photo each time.
function settle(page) {
  const pic = page.querySelector(".pic"), words = page.querySelector(".words"), u = page.clientWidth / 100;
  const [space, share, gap] = ["space", "share", "gap"].map((k) => Number(page.dataset[k]));
  const [ratio, wide, inside] = ["ratio", "wide", "inside"].map((k) => Number(pic.dataset[k]));
  let tall = Math.min(wide * ratio, words ? space * share : space);
  const place = () => {
    pic.style.height = cq(tall);
    pic.style.width = cq(tall / ratio);
    // Out of the margin on the side it's aligned to, or on both.
    const out = (wide - inside) / 2;
    if (pic.classList.contains("left")) pic.style.marginLeft = cq(-out);
    else pic.style.marginInline = cq(-out);
  };
  place();
  if (!words) return;
  const fit = () => {
    const room = space - tall - gap;
    words.dataset.room = room;
    words.dataset.height = Math.min(room, space * .62);
    // fitWords leaves each paragraph as narrow as it can: undone, to measure again.
    for (const p of words.children) p.style.width = "";
    fitWords(words);
    return parseFloat(words.style.fontSize) / u;
  };
  let size = fit();
  const least = space / 3;
  while (page.dataset.long === "photo" && size < 3.15 && tall > least) {
    tall = Math.max(least, tall - 3);
    place();
    size = fit();
  }
}

/// A post of X, as it is today.
function fromX(name, handle, text, avatar_file) {
  const p = palette(dark()), k = Object.fromEntries(STYLES.classic.tokens.map((t) => [t.key, t.def]));
  return `<div class="page" style="aspect-ratio:100/125;background:${p.paper};color:${p.ink};font-family:system-ui,-apple-system,Inter,sans-serif">${STYLES.classic.render({ name, handle, text, avatar_file, media: [] }, k, { p, H: 125 })}</div>`;
}

// ---------- The page ----------
const look = () => `--pt:${state.view / 100}px`;
const say = (n) => n.toLocaleString("es", { maximumFractionDigits: 2 });
const option = (key, value, [title, note]) => `<figcaption><button data-key="${key}" data-value="${value}" aria-pressed="${state[key] === value}">${title}</button><p>${note}</p></figcaption>`;
const cards = (id, key, options, now = {}) => {
  $(id).innerHTML = Object.entries(options).map(([k, v]) => `<figure><div class="three">${Object.keys(NAMES).map((s) => image(s, { ...now, [key]: k })).join("")}</div>${option(key, k, v)}</figure>`).join("");
};
const phone = (inside, ground, [title, note]) => `<figure style="width:${402 * state.view / 100}px"><div class="phone ${dark() ? "dark" : ""}" style="${look()};--wall:${ground}">${inside}</div><figcaption><span class="still">${title}</span><p>${note}</p></figcaption></figure>`;
const opened = () => `<div class="top"><button disabled aria-label="Volver"><svg viewBox="0 0 24 24" aria-hidden="true"><path d="M15 5l-7 7 7 7"/></svg></button></div>
  <div class="dots">${Object.keys(NAMES).map((k, i) => `<button data-go="${i}" aria-label="${NAMES[k]}" aria-pressed="${i === 0}"></button>`).join("")}</div>
  <div class="swipe" tabindex="0" aria-label="Desliza para cambiar de estilo">${Object.keys(NAMES).map((k) => `<div class="slide">${image(k)}</div>`).join("")}</div>
  <div class="bottom"><button class="go" disabled>Compartir</button></div>`;
const wall = () => {
  const own = (picture, sample, extra = {}) => image("classic", { page: "portrait", picture, sample, ...extra });
  const columns = [
    [own(SHAPES.vertical, "middle"), fromX("Nombre de ejemplo", "ejemplo1", "El pan está mejor los martes y nadie en el pueblo sabe decirte por qué.", "faces/perla.jpg"), own(SHAPES.wide, "short", { name: "otro.ejemplo", face: "faces/liebre.jpg" })],
    [fromX("Otra cuenta", "ejemplo2", "Perder el tren y que no importe.", "faces/gogh.jpg"), own(SHAPES.square, "middle", { name: "cafes_inventados", face: "faces/perla.jpg" }), own(["", PLANE, 5 / 4], "none")],
  ];
  return `<div class="scroller" tabindex="0" aria-label="El muro"><div class="wall">${columns.map((c) => `<div>${c.join("")}</div>`).join("")}</div></div>`;
};

function draw() {
  // Redrawn whole, so what's scrolled goes back to where it was.
  const places = [...document.querySelectorAll(".swipe, .scroller, #phones")].map((e) => [e.scrollLeft, e.scrollTop]);
  cards("orders", "order", ORDERS);
  $("shapes").innerHTML = Object.entries(SHAPES).map(([k, v]) => `<figure>${image("classic", { shape: k })}<figcaption><span class="still">${v[0]}</span></figcaption></figure>`).join("");
  cards("longs", "long", LONGS, { sample: "long", order: "photo" });
  cards("tags", "tags", ENDS, { sample: "tags", order: state.order === "only" ? "photo" : state.order });
  cards("users", "user", USERS);
  $("phones").innerHTML = phone(opened(), palette(dark()).paper, ["El post abierto", "Desliza para ver los tres estilos."])
    + phone(wall(), dark() ? "#0f0f0f" : "#f0f0f0", ["El muro", "Los de Instagram y los de X, juntos."]);
  for (const page of document.querySelectorAll(".page")) {
    if (page.dataset.space) settle(page); else page.querySelectorAll(".words").forEach(fitWords);
  }
  document.querySelectorAll(".swipe, .scroller, #phones").forEach((e, i) => { if (places[i]) [e.scrollLeft, e.scrollTop] = places[i]; });
  document.querySelectorAll(".swipe").forEach((s) => s.addEventListener("scroll", () => {
    const now = Math.round(s.scrollLeft / s.clientWidth);
    s.closest(".phone").querySelectorAll("[data-go]").forEach((b) => b.setAttribute("aria-pressed", Number(b.dataset.go) === now));
  }, { passive: true }));
  $("line").textContent = `instagram order=${state.order} long=${state.long} tags=${state.tags} user=${state.user} photo=${state.photo} caption=${state.caption} gap=${state.gap} bleed=${state.bleed} radius=${state.radius} align=${state.align}`;
  save();
}
/// Once per frame, however fast a slider moves.
let waiting = 0;
const redraw = () => { cancelAnimationFrame(waiting); waiting = requestAnimationFrame(draw); };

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
  draw();
  document.querySelector(`[data-key=${key}][data-value=${value}]`)?.focus({ preventScroll: true });
});
$("copy").addEventListener("click", async () => {
  try { await navigator.clipboard.writeText($("line").textContent); $("copied").textContent = "Copiada"; }
  catch (error) { console.error("Copying the line failed", error); $("copied").textContent = "Selecciona la línea y cópiala"; }
  setTimeout(() => { $("copied").textContent = ""; }, 2500);
});

const KEY = "taller-instagram-1";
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
