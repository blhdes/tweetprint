// Brand workshop: the logo, and the color of hashtags and mentions, on the real export styles
// (common.js and styles.js, shared with the other two workshops).
"use strict";
{
const $ = (id) => document.getElementById(id);
const face = (bg, art) => "data:image/svg+xml," + encodeURIComponent(`<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 100 100"><rect width="100" height="100" fill="${bg}"/>${art}</svg>`);
const PEOPLE = [
  ["Nombre de ejemplo", "ejemplo1", face("#d9d9d9", `<circle cx="50" cy="42" r="17" fill="#fff"/><path d="M0 70Q30 52 58 66T100 60V100H0Z" fill="#555"/>`)],
  ["Otra persona", "ejemplo2", face("#333", `<path d="M28 78V36L40 48H60L72 36V78Z" fill="#eee"/><circle cx="42" cy="59" r="3.5"/><circle cx="58" cy="59" r="3.5"/>`)],
  ["Alguien más", "ejemplo3", face("#bbb", `<path d="M30 42H66V64A14 14 0 0 1 52 78H44A14 14 0 0 1 30 64Z" fill="#222"/><path d="M66 48h5a8 8 0 0 1 0 16h-5" fill="none" stroke="#222" stroke-width="5"/>`)],
];
const POSTS = [
  ["Hoy he salido a andar sin el móvil. He tardado veinte minutos en dejar de buscarlo. Mañana repito con @ejemplo2 #domingo", 0],
  ["Mi abuela nunca decía «te quiero». Decía «¿has comido?».", 1],
  ["Perder el tren y que no importe. #viernes", 2],
];
const post = ([text, who]) => ({ text, name: PEOPLE[who][0], handle: PEOPLE[who][1], avatar_file: PEOPLE[who][2], media: [] });
// The app's twelve inks: [chosen, on black, on white], as in App/Core/Ink.swift.
const INKS = [["#FF2D78", "#FF2D78", "#D42560"], ["#00B4FF", "#00B4FF", "#0088CC"], ["#39FF14", "#30E612", "#1DAF00"], ["#BF00FF", "#BF00FF", "#9500CC"], ["#FFE600", "#FFCC00", "#B88700"], ["#FF6600", "#FF6600", "#D45500"], ["#00FFEE", "#00E6D6", "#008877"], ["#FF0040", "#FF0040", "#CC0033"], ["#CCFF00", "#B8E600", "#6E9E00"], ["#FF00FF", "#FF00FF", "#CC00CC"], ["#FF4500", "#FF4500", "#CC3600"], ["#FFAA00", "#FFAA00", "#CC8500"]];
const state = { name: "tal cual", logo: "quotes", iconBackground: "white", iconMark: "plain", angle: 12, stroke: 17, gap: 8, size: 42, ink: "#FF4500", mode: "light", view: 80 };
const inkOn = (black) => { const k = INKS.find((i) => i[0] === state.ink.toUpperCase()); return k ? k[black ? 1 : 2] : state.ink; };

const lum = (hex) => { const c = [1, 3, 5].map((i) => parseInt(hex.slice(i, i + 2), 16) / 255).map((v) => v <= .03928 ? v / 12.92 : ((v + .055) / 1.055) ** 2.4); return .2126 * c[0] + .7152 * c[1] + .0722 * c[2]; };
const on = (hex) => lum(hex) > .179 ? "#000" : "#fff";
const dark = () => state.mode === "dark";

// ---------- Logo ----------
const slab = (x, y, w, h, fill, taper = 1) => { // a marker stroke: slanted, a bit narrower at the end
  const lean = Math.tan(state.angle * Math.PI / 180) * h / 2, n = w * taper;
  const p = [[x - w / 2 + lean, y - h / 2], [x + w / 2 + lean, y - h / 2], [x + n / 2 - lean, y + h / 2], [x - n / 2 - lean, y + h / 2]];
  return `<polygon points="${p.map((q) => q.map((v) => v.toFixed(2)).join()).join(" ")}" fill="${fill}" stroke="${fill}" stroke-width="1.6" stroke-linejoin="round"/>`;
};
const LOGOS = {
  quotes: { name: "Comillas", note: "Dos trazos que son unas comillas: las palabras de alguien, tal cual. Se entiende hasta en pequeño.",
    draw: (c) => { const d = (state.stroke + state.gap) / 2; return slab(50 - d, 50, state.stroke, state.size, c.mark, .55) + slab(50 + d, 50, state.stroke, state.size, c.mark, .55); } },
  image: { name: "La imagen", note: "Lo que hace la app, en miniatura: quién lo dice y sus palabras. Muy claro, aunque recuerda a un contacto.",
    draw: (c) => { const w = state.size * 1.3, x = 50 - w / 2, h = state.stroke * .42, r = state.stroke * .5, bar = (y, l) => `<rect x="${x}" y="${y}" width="${l}" height="${h}" rx="1" fill="${c.plain}"/>`; return `<circle cx="${x + r}" cy="${50 - state.stroke}" r="${r}" fill="${c.mark}"/>` + bar(50 - h / 2 + 2, w) + bar(50 + h / 2 + state.gap + 2, w * .66); } },
  letter: { name: "La inicial", note: "Solo la letra. La más sencilla, pero depende del nombre y dice poco de la app.",
    draw: (c) => `<text x="50" y="${50 + state.size * .5}" text-anchor="middle" font-family="Inter,sans-serif" font-weight="700" font-size="${state.size * 1.9}" fill="${c.mark}">${esc((state.name.trim() || "a")[0])}</text>` },
  crop: { name: "El recorte", note: "Las esquinas de una captura alrededor de lo que se queda. Cuenta el proceso; en pequeño se pierde algo.",
    draw: (c) => { const s = state.size * .72, l = s * .55, w = state.stroke * .38, p = (a, b) => `<path d="M${50 + a * s} ${50 + b * (s - l)}V${50 + b * s}H${50 + a * (s - l)}" fill="none" stroke="${c.plain}" stroke-width="${w}"/>`; return p(-1, -1) + p(1, 1) + p(-1, 1) + p(1, -1) + `<circle cx="50" cy="50" r="${state.stroke * .62}" fill="${c.mark}"/>`; } },
};
function colors() {
  const bg = { black: "#000", white: "#fff", ink: state.ink }[state.iconBackground];
  const plain = bg === "#000" ? "#fff" : bg === "#fff" ? "#000" : on(state.ink);
  return { bg, plain, mark: state.iconMark === "ink" && state.iconBackground !== "ink" ? state.ink : plain };
}
const icon = (k, cls = "") => { const c = colors(); return `<span class="icon ${cls}"><svg viewBox="0 0 100 100" role="img" aria-label="${LOGOS[k].name}"><rect width="100" height="100" style="fill:${c.bg}"/>${LOGOS[k].draw(c)}</svg></span>`; };
function drawLogos() {
  const home = (k, cls) => `<div class="${cls}"><div>${icon(k)}${esc(state.name)}</div><div><b></b>Otra</div><div><b></b>Otra</div><div><b></b>Otra</div></div>`;
  $("logos").innerHTML = Object.entries(LOGOS).map(([k, l]) => `<figure class="logo">${icon(k, "big")}<div class="word">${esc(state.name)}</div>
    <div class="homes">${home(k, "day")}${home(k, "night")}</div>${caption("logo", k, l)}</figure>`).join("");
}
const caption = (kind, k, v) => `<figcaption>${kind ? `<button data-pick="${kind}" data-value="${k}" aria-pressed="${state[kind] === k}">${v.name}</button>` : `<button disabled style="cursor:default;color:var(--ink)">${v.name}</button>`}<p>${v.note}</p></figcaption>`;

// ---------- The image, with its hashtags and mentions in color ----------
const paint = (s) => s.replace(/(^|[^\p{L}\p{N}_&/@#])([#@][\p{L}\p{N}_]+)/gu, '$1<span class="ink">$2</span>');
function image(p, style, width) {
  const pal = palette(dark()), s = STYLES[style], k = Object.fromEntries(s.tokens.map((t) => [t.key, t.def]));
  const family = style === "classic" ? "system-ui, -apple-system" : `'${s.fontFamily || "Inter"}'`;
  return `<div class="page" style="width:calc(${width} * var(--pt));aspect-ratio:4/5;background:${pal.paper};color:${pal.ink};font-family:${family},Inter,sans-serif">${s.render(post(p), k, { p: pal, H: 125 })}</div>`;
}
function finish(page) {
  const words = page.querySelector(".words");
  fitWords(words);
  for (const p of words.children) if (p.textContent) p.innerHTML = paint(p.innerHTML);
}
const phone = (html, wall) => `<div class="phone ${dark() ? "dark" : ""}" style="--tint:${inkOn(dark())};--pt:${state.view / 100}px;--wall:${wall || palette(dark()).paper};--sheet:${dark() ? "#1c1c1c" : "#fff"}">${html}</div>`;
const frame = (html, cap) => `<figure style="width:${4.02 * state.view}px">${html}${cap}</figure>`;
const back = `<div class="top"><button aria-label="Volver"><svg viewBox="0 0 24 24"><path d="M15 5l-7 7 7 7"/></svg></button></div>`;
const NOTES = { classic: "Con foto y nombre. Es el estilo que elegiste al abrir.", poster: "Solo las palabras, en grande.", mono: "Como una hoja impresa." };
function drawStyles() {
  $("styles").innerHTML = Object.entries(NOTES).map(([k, note]) => frame(phone(`${back}<div class="stagebox">${image(POSTS[0], k, 402)}</div><div class="bottom"><button class="go">Compartir</button></div>`), caption("", "", { name: k[0].toUpperCase() + k.slice(1), note }))).join("");
  $("styles").querySelectorAll(".page").forEach(finish);
}

// ---------- New screens ----------
const swatches = () => INKS.map(([c]) => `<button class="sw" data-ink="${c}" style="--c:${c}" aria-label="Color ${c}" aria-pressed="${state.ink.toUpperCase() === c}"><i></i></button>`).join("");
const SCREENS = [
  { name: "Rescatar", note: "La primera vez, la app busca sola los tweets que ya tienes entre tus capturas y llena el muro. Todo en el iPhone.",
    wall: () => dark() ? "#0f0f0f" : "#f0f0f0",
    draw: () => `<div class="pile">${[[-88, -9, 2], [84, 8, 1], [0, -1, 0]].map(([x, r, n]) => `<div style="transform:translateX(calc(-50% + ${x} * var(--pt))) rotate(${r}deg)"><img src="${PEOPLE[POSTS[n][1]][2]}" alt="">${paint(esc(POSTS[n][0]))}<u></u><u style="width:60%"></u></div>`).join("")}</div>
      <div class="rescue"><h3>Hay 43 tweets entre tus capturas</h3><p>Se quedan en este iPhone. Tú eliges cuáles entran.</p><button>Rescatarlos</button></div>` },
  { name: "Ajustes", note: "Ya está en la app: cuatro fuentes, más la original de cada estilo, y doce colores, el tuyo propio o ninguno. Aquí responden los colores.",
    draw: () => `<div class="set"><p class="try">${paint("Perder el tren y que no importe. #viernes con @ejemplo")}</p><p style="color:var(--dim);margin-bottom:0">Fuente</p><div class="fonts"><b>Original</b><span>San Francisco</span><span style="font-family:Inter">Inter</span><span style="font-family:ui-serif,'New York',Georgia,serif">New York</span><span style="font-family:ui-rounded,'SF Pro Rounded',system-ui">SF Rounded</span></div><p style="color:var(--dim)">Color de hashtags y menciones</p><div class="grid">${swatches()}</div><div class="r">Tu propio color<span>${state.ink}</span></div><div class="r">Sin color</div></div>` },
  { name: "Buscar", note: "Por palabra o por autor, sin carpetas que ordenar. Sale el tweet entero.",
    wall: () => dark() ? "#0f0f0f" : "#f0f0f0",
    draw: () => `<div class="scroller" style="--side:calc(16 * var(--pt))"><div class="wall" style="gap:calc(11 * var(--pt))">${[[0, 1], [2]].map((col) => `<div style="gap:calc(11 * var(--pt))">${col.map((n) => `<button class="tile" style="border-radius:calc(4.5 * var(--pt))">${image(POSTS[n], "classic", 179.5)}</button>`).join("")}</div>`).join("")}</div></div><div class="bottom"><span>abuela, @ejemplo2…</span></div>` },
];
function drawScreens() {
  $("screens").innerHTML = SCREENS.map((s) => frame(phone(s.draw(), s.wall?.()), caption("", "", s))).join("");
  $("screens").querySelectorAll(".page").forEach(finish);
}

// ---------- Controls ----------
const CONTROLS = [
  { key: "ink", label: "Tu propio color", type: "color" },
  { key: "name", label: "Nombre (provisional)", type: "text" },
  { key: "iconBackground", label: "Fondo del icono", options: { white: "Blanco", black: "Negro", ink: "Color" } },
  { key: "iconMark", label: "Color del signo", options: { plain: "Blanco o negro", ink: "Tu color" } },
  { key: "angle", label: "Inclinación (°)", min: 0, max: 30, step: 1 },
  { key: "stroke", label: "Grosor del trazo (%)", min: 8, max: 28, step: 1 },
  { key: "gap", label: "Separación (%)", min: 2, max: 20, step: 1 },
  { key: "size", label: "Tamaño del signo (%)", min: 26, max: 62, step: 1 },
  { key: "mode", label: "Modo del iPhone", options: { light: "Claro", dark: "Oscuro" } },
  { key: "view", label: "Tamaño de las pantallas (%)", min: 50, max: 100, step: 5 },
];
const KEY = "taller-marca-3";
try { Object.assign(state, JSON.parse(localStorage.getItem(KEY)) || {}); } catch { /* first visit */ }
const save = () => { try { localStorage.setItem(KEY, JSON.stringify(state)); } catch { /* private mode */ } };
function drawControls() {
  $("controls").innerHTML = CONTROLS.map((c) => {
    const id = `c-${c.key}`;
    if (c.options) return `<label for="${id}">${c.label}<select id="${id}">${Object.entries(c.options).map(([v, n]) => `<option value="${v}" ${state[c.key] === v ? "selected" : ""}>${n}</option>`).join("")}</select></label>`;
    if (c.type) return `<label for="${id}">${c.label}<input id="${id}" type="${c.type}" value="${esc(state[c.key])}" ${c.type === "text" ? 'maxlength="16"' : ""}></label>`;
    return `<label for="${id}"><span>${c.label} <output id="${id}-o">${state[c.key]}</output></span><input id="${id}" type="range" min="${c.min}" max="${c.max}" step="${c.step}" value="${state[c.key]}"></label>`;
  }).join("");
  for (const c of CONTROLS) $(`c-${c.key}`).addEventListener("input", (e) => {
    state[c.key] = c.min === undefined ? e.target.value : Number(e.target.value);
    if (c.min !== undefined) $(`c-${c.key}-o`).textContent = e.target.value;
    draw();
  });
}
function draw() {
  $("swatches").innerHTML = swatches();
  drawLogos(); drawStyles(); drawScreens();
  $("line").textContent = "brand " + ["name", "logo", "iconBackground", "iconMark", "angle", "stroke", "gap", "size", "ink"].map((k) => `${k}=${String(state[k]).trim().replace(/\s+/g, "-")}`).join(" ");
  save();
}

document.addEventListener("click", (e) => {
  const b = e.target.closest("button");
  if (!b) return;
  if (b.dataset.pick) { state[b.dataset.pick] = b.dataset.value; draw(); }
  if (b.dataset.ink) { state.ink = b.dataset.ink; $("c-ink").value = state.ink.toLowerCase(); draw(); }
});
$("copy").addEventListener("click", async () => {
  try { await navigator.clipboard.writeText($("line").textContent); $("copied").textContent = "Copiada"; }
  catch { $("copied").textContent = "Selecciona la línea y cópiala"; }
  setTimeout(() => { $("copied").textContent = ""; }, 2500);
});
drawControls(); draw();
document.fonts.ready.then(draw);
}
