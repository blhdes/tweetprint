// Workshop of the page to print in strips: one post under another, as wide as the sheet,
// to be cut only across. Everything in a strip is in millimetres and in real points.
// The sheet of today comes from Exporter.swift, with the styles of styles.js. The photos
// are Ale's, and aren't in the repo.
"use strict";
{
const $ = (id) => document.getElementById(id);
const NAMES = { classic: "Clásico", poster: "Póster", mono: "Mono" };
/// How each style writes (PostStyle.swift), and its letter against Classic's.
const TYPE = {
  classic: { times: 1, css: "font-weight:400;line-height:1.35;font-family:system-ui,-apple-system,Inter,sans-serif" },
  poster: { times: 1.5, css: "font-weight:600;letter-spacing:-.025em;line-height:1.15;font-family:Inter,sans-serif" },
  mono: { times: .94, css: "font-weight:400;line-height:1.45;font-family:'JetBrains Mono',monospace" },
};
const post = (name, handle, face, text, photo) => ({ name, handle, text, avatar_file: `faces/${face}.jpg`, media: photo ? [photo] : [] });
const TALL = { file: "media/instagram/vertical.jpg", width: 900, height: 1200 };
const WIDE = { file: "media/instagram/horizontal.jpg", width: 1000, height: 750 };
const POSTS = [
  post("Nombre de ejemplo", "ejemplo1", "perla", "El pan está mejor los martes y nadie en el pueblo sabe decirte por qué."),
  post("Otra persona", "ejemplo2", "gogh", "Perder el tren y que no importe."),
  post("Alguien con cámara", "ejemplo4", "liebre", "Las seis y media, desde la cocina.", WIDE),
  post("Otra persona", "ejemplo2", "gogh", "Tres cosas que aprendí ordenando la mesa:\n\n1. El cajón de los cables no se ordena, se acepta.\n2. Todo bolígrafo perdido vuelve en primavera.\n3. Lo que guardas por si acaso nunca es el caso.\n\nMi abuela lo decía mejor, pero ella no tenía cables. Tenía botones, y los tenía en una lata de galletas que nunca tuvo galletas.\n\nGuardad los botones."),
  post("Ángela Muñoz", "ejemplo3", "perla", "Mi abuela decía «¿has comido?» y ya estaba todo dicho."),
  post("Nombre de ejemplo", "ejemplo1", "perla", "De noche el barrio se oye mejor: una persiana, un perro, alguien que riega las plantas a la hora que no toca."),
  { ...post("ejemplo.uno", "ejemplo.uno", "liebre", "Salí a por pan y volví dos horas después, sin pan y con esta foto.", TALL), isInstagram: true },
  post("Otra persona", "ejemplo2", "gogh", "He preguntado en la panadería por qué el pan del martes sale mejor. Me han dicho que el lunes descansan. Creo que ahí está todo."),
];
const HEIGHTS = {
  fit: ["Cada una, lo que ocupa su texto", "Caben más y no se desperdicia papel. Todos llevan la misma letra; solo baja si un post no cabe en una hoja entera."],
  equal: ["Todas iguales", "La hoja se divide en partes iguales. Si un texto es largo, su letra baja hasta caber."],
};
const AUTHORS = {
  side: ["A la izquierda", "Aprovecha el ancho y hace líneas cómodas de leer."],
  top: ["Encima", "Como en X. Líneas más largas, y tiras más altas."],
  foot: ["Debajo", "Las palabras primero, y la firma al final."],
};
const PHOTOS = {
  side: ["Al lado del texto", "La tira se queda baja."],
  under: ["Debajo del texto", "Como en X. La foto sale más grande y la tira ocupa más."],
};
const CUTS = {
  ticks: ["Dos rayitas en los bordes", "Marcan dónde poner la regla y casi no quedan en el recorte."],
  line: ["Una línea fina", "Fácil de seguir con tijeras. Puede quedar un resto de línea."],
  dash: ["Una línea de puntos", "Se entiende enseguida que es para cortar."],
  none: ["Nada", "La hoja más limpia, pero cortas a ojo."],
};
const MENUS = {
  rows: ["Dos filas", "Se ven las dos opciones y basta un toque."],
  pick: ["Una fila con dos opciones", "El menú queda más corto, con un toque más."],
};
const CONTROLS = [
  { key: "size", label: "Letra (puntos; en Póster, la mitad más)", min: 9, max: 22, step: .5 },
  { key: "margin", label: "Margen a los lados (mm)", min: 5, max: 30, step: 1 },
  { key: "air", label: "Aire encima y debajo (mm)", min: 4, max: 20, step: 1 },
  { key: "per", label: "Tiras por hoja, si son iguales", min: 3, max: 8, step: 1 },
  { key: "share", label: "Ancho de la foto al lado (parte del total)", min: .2, max: .5, step: .02 },
  { key: "count", label: "Posts de ejemplo", min: 2, max: 8, step: 1 },
  { key: "style", label: "Estilo de ejemplo", options: NAMES },
  { key: "mode", label: "Modo", options: { light: "Claro", dark: "Oscuro" } },
];
const state = { height: "fit", author: "side", photo: "side", cut: "ticks", menu: "rows", size: 16, margin: 15, air: 9, per: 5, share: .34, count: 8, style: "classic", mode: "light" };

// ---------- A strip ----------
const dark = () => state.mode === "dark";
const ground = () => { const p = palette(dark()); return `--paper:${p.paper};--print:${p.ink};--dimmed:${p.muted}`; };

/// Never cropped: narrower if it would be too tall for its strip.
function picture({ file, width, height }, s, isUnder) {
  const ratio = width / height, column = 210 - 2 * s.margin - (isUnder && s.author === "side" ? 43 : 0);
  const room = s.height === "equal" ? (297 / s.per - 8) * (isUnder ? .55 : 1) : 297;
  const tall = Math.min(isUnder ? 60 : 70, room, (isUnder ? column : column * s.share) / ratio);
  return `<img class="shot-photo" src="${file}" alt="" style="width:calc(${tall * ratio} * var(--mm));height:calc(${tall} * var(--mm))">`;
}

function strip(t, s, pt, mark = true) {
  const type = TYPE[s.style], place = { side: "beside", top: "over", foot: "foot" }[s.author];
  const face = s.style === "mono" ? "" : `<img class="av" src="${t.avatar_file}" alt="">`;
  // Classic has the name and the user; the other two, only the user. In Instagram there is
  // only the user, without the @.
  const isClassic = s.style === "classic", user = `<span>${t.isInstagram ? "" : "@"}${esc(t.handle)}</span>`;
  const by = `<div class="by">${face}<div>${isClassic ? `<b>${esc(t.name)}</b>` : ""}${isClassic && t.isInstagram ? "" : user}</div></div>`;
  const say = `<div class="say" style="${type.css}">${esc(t.text)}</div>`, isUnder = s.photo === "under";
  const pic = t.media[0] ? picture(t.media[0], s, isUnder) : "";
  const main = `<div class="main">${s.author === "top" ? by : ""}${say}${isUnder ? pic : ""}${s.author === "foot" ? by : ""}</div>`;
  const css = `--pt:${pt * type.times};--air:${s.air};--side:${s.margin};--tall:${297 / s.per}`;
  return `<div class="strip ${s.height}" style="${css}"><div class="body ${place} ${isUnder ? "under" : "right"}">${s.author === "side" ? by : ""}${main}${isUnder ? "" : pic}</div>${mark && s.cut !== "none" ? `<div class="mark ${s.cut}"></div>` : ""}</div>`;
}

/// In millimetres, and the letter it ends up with: smaller if it doesn't fit in `room`.
function measure(t, s, room) {
  const probe = $("probe");
  let pt = s.size;
  for (;;) {
    probe.innerHTML = strip(t, s, pt, false);
    const tall = (s.height === "equal" ? probe.querySelector(".body") : probe.firstChild).getBoundingClientRect().height / 4;
    if (tall <= room || pt <= 5) return { tall, pt };
    pt -= .5;
  }
}

/// In order, and never one post in two sheets.
function sheets(posts, s) {
  const pages = [[]];
  let used = 0;
  for (const t of posts) {
    const isEqual = s.height === "equal", { tall, pt } = measure(t, s, isEqual ? 297 / s.per - 8 : 297);
    const takes = isEqual ? 297 / s.per : tall;
    if (used + takes > 297.2) { pages.push([]); used = 0; }
    pages.at(-1).push({ t, pt, tall: takes });
    used += takes;
  }
  return pages;
}

const a4 = (inside, extra = "") => `<div class="a4 ${extra}" style="${ground()}">${inside}</div>`;
/// The last strip of a full sheet ends where the paper does: nothing to cut.
const sheet = (page, s, extra) => {
  const end = page.reduce((sum, one) => sum + one.tall, 0);
  return a4(page.map((one, i) => strip(one.t, s, one.pt, i < page.length - 1 || end < 292)).join(""), extra);
};
const posts = () => POSTS.slice(0, state.count);

// ---------- Today's sheet ----------
const GRIDS = [[1, 1, 1], [2, 1, 2], [4, 2, 2], [6, 2, 3], [8, 2, 4], [12, 3, 4]];
function today() {
  const list = posts(), [, columns, rows] = GRIDS.find(([most]) => list.length <= most);
  const H = 100 * (297 / rows) / (210 / columns), style = STYLES[state.style], p = palette(dark());
  const k = Object.fromEntries(style.tokens.map((t) => [t.key, t.def]));
  const family = { classic: "system-ui,-apple-system", poster: "Inter", mono: "'JetBrains Mono'" }[state.style];
  // One of Instagram: only the user, the photo first, and smaller words under it.
  const settings = (t) => t.isInstagram ? { ...k, author: "name", size: k.size * .65 } : k;
  const pages = list.map((t) => `<div class="page ${t.isInstagram ? "photo-first" : ""}" style="background:${p.paper};color:${p.ink};font-family:${family},Inter,sans-serif">${style.render(t, settings(t), { p, H })}</div>`).join("");
  const knives = Array.from({ length: columns - 1 }, (_, i) => `<div class="knife down" style="left:${100 * (i + 1) / columns}%"></div>`).concat(Array.from({ length: rows - 1 }, (_, i) => `<div class="knife across" style="top:${100 * (i + 1) / rows}%"></div>`)).join("");
  return { html: a4(`<div class="grid" style="grid-template:repeat(${rows},1fr)/repeat(${columns},1fr)">${pages}</div>${knives}`), columns, rows };
}

// ---------- The page ----------
const say = (n) => n.toLocaleString("es", { maximumFractionDigits: 1 });
const many = (n, one, more) => `${n} ${n === 1 ? one : more}`;
const option = (key, value, [title, note], extra = "") => `<figcaption><button data-key="${key}" data-value="${value}" aria-pressed="${state[key] === value}">${title}</button><p>${note}${extra}</p></figcaption>`;
const still = ([title, note]) => `<figcaption><span class="still">${title}</span><p>${note}</p></figcaption>`;

function heads(pages, style = state.style) {
  const letters = pages.flat().map((one) => one.pt), least = Math.min(...letters);
  return ` ${many(pages.length, "hoja", "hojas")}, con ${pages.map((p) => p.length).join(" y ")} posts.${least < state.size ? ` El más largo baja a ${say(least * TYPE[style].times)} puntos.` : ""}`;
}

function phone(key) {
  const p = palette(dark()), k = Object.fromEntries(STYLES.classic.tokens.map((t) => [t.key, t.def]));
  const wall = POSTS.slice(0, 6).map((t) => `<div class="page" style="aspect-ratio:100/125;background:${p.paper};color:${p.ink};font-family:system-ui,-apple-system,Inter,sans-serif">${STYLES.classic.render(t, k, { p, H: 125 })}</div>`).join("");
  const row = (shape, name, detail, r = "210/297") => `<button disabled><i class="${shape}" style="--r:${r}"></i><span>${name}</span><small>${detail}</small></button>`;
  const print = key === "rows"
    ? row("four", "En cuadrícula, para imprimir", "A4") + row("many", "En tiras, para imprimir", "A4")
    : row("many", "Juntos, para imprimir", "A4") + `<div class="two"><button disabled>En tiras</button><button disabled>En cuadrícula</button></div>`;
  return `<figure style="width:281px"><div class="phone ${dark() ? "dark" : ""}" style="--pt:.7px;--wall:${dark() ? "#0f0f0f" : "#f0f0f0"}"><div class="behind">${wall}</div>
    <div class="sheet"><div class="modes"><button disabled aria-pressed="${!dark()}">Claro</button><button disabled aria-pressed="${dark()}">Oscuro</button></div>${row("", "Carrusel", `${state.count} × 1080 × 1350`, "4/5")}${print}</div></div>${option("menu", key, MENUS[key])}</figure>`;
}

function draw() {
  const place = $("menus").scrollLeft, list = posts(), now = sheets(list, state), old = today();
  const cuts = now.reduce((sum, p) => sum + p.length - (p.reduce((a, b) => a + b.tall, 0) < 292 ? 0 : 1), 0);
  $("both").innerHTML = `<figure>${old.html}${still(["Hoy, en cuadrícula", `${many(old.rows - 1, "corte", "cortes")} en horizontal y ${old.columns - 1} en vertical. Cada trozo mide ${say(21 / old.columns)} × ${say(29.7 / old.rows)} cm. En rojo, por dónde se corta.`])}</figure>`
    + `<figure>${now.map((p) => sheet(p, state)).join("")}${still(["En tiras", `${many(cuts, "corte", "cortes")}, todos en horizontal. Cada tira mide 21 cm de ancho.${heads(now)}`])}</figure>`;
  $("heights").innerHTML = Object.entries(HEIGHTS).map(([k, v]) => { const s = { ...state, height: k }, pages = sheets(list, s); return `<figure>${sheet(pages[0], s)}${option("height", k, v, heads(pages))}</figure>`; }).join("");
  $("authors").innerHTML = Object.entries(AUTHORS).map(([k, v]) => { const s = { ...state, author: k }, pages = sheets(list, s); return `<figure>${sheet(pages[0], s)}${option("author", k, v, heads(pages))}</figure>`; }).join("");
  $("photos").innerHTML = Object.entries(PHOTOS).map(([k, v]) => { const s = { ...state, photo: k }; return `<figure>${sheet(sheets([POSTS[2], POSTS[0]], s)[0], s, "close")}${option("photo", k, v)}</figure>`; }).join("");
  $("cuts").innerHTML = Object.entries(CUTS).map(([k, v]) => { const s = { ...state, cut: k }; return `<figure>${sheet(sheets([POSTS[0], POSTS[1], POSTS[4]], s)[0], s, "close")}${option("cut", k, v)}</figure>`; }).join("");
  $("styles").innerHTML = Object.keys(NAMES).map((k) => { const s = { ...state, style: k }, pages = sheets(list, s); return `<figure>${sheet(pages[0], s)}${still([NAMES[k], heads(pages, k)])}</figure>`; }).join("");
  $("menus").innerHTML = Object.keys(MENUS).map(phone).join("");
  $("menus").scrollLeft = place;
  $("probe").innerHTML = "";
  document.querySelectorAll(".page .words").forEach(fitWords);
  const { height, per, author, photo, share, size, margin, air, cut, menu } = state;
  $("line").textContent = `strips height=${height} per=${per} author=${author} photo=${photo} share=${share} size=${size} margin=${margin} air=${air} cut=${cut} menu=${menu}`;
  save();
}
/// Once per frame, however fast a slider moves.
let waiting = 0;
const redraw = () => { cancelAnimationFrame(waiting); waiting = requestAnimationFrame(draw); };

// ---------- Buttons and controls ----------
document.addEventListener("click", (e) => {
  const choice = e.target.closest("[data-key]");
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

const KEY = "taller-tiras-1";
function save() {
  try { localStorage.setItem(KEY, JSON.stringify(state)); } catch (error) { console.error("The settings weren't remembered", error); }
}
function drawControls() {
  $("controls").innerHTML = CONTROLS.map((c) => {
    const id = `c-${c.key}`;
    if (c.options) return `<label for="${id}">${c.label}<select id="${id}">${Object.entries(c.options).map(([v, n]) => `<option value="${v}" ${state[c.key] === v ? "selected" : ""}>${n}</option>`).join("")}</select></label>`;
    return `<label for="${id}"><span>${c.label} <output id="${id}-o">${state[c.key].toLocaleString("es")}</output></span><input id="${id}" type="range" min="${c.min}" max="${c.max}" step="${c.step}" value="${state[c.key]}"></label>`;
  }).join("");
  for (const c of CONTROLS) $(`c-${c.key}`).addEventListener("input", (e) => {
    state[c.key] = c.options ? e.target.value : Number(e.target.value);
    if (!c.options) $(`c-${c.key}-o`).textContent = state[c.key].toLocaleString("es");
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
  // The photos have their shape from the start; the letters may still change.
  addEventListener("resize", redraw);
}
const hot = window.claude?.hot;
hot?.snapshot?.(() => state);
if (hot?.ready) hot.ready((d) => start(d || {})); else start(hot?.data ?? {});
}
