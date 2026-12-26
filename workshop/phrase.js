// Phrase workshop: keeping one phrase of a long post. Drawn with the real
// export styles (common.js and styles.js, shared with the other workshops).
"use strict";
{
const $ = (id) => document.getElementById(id);
const svg = (box, art) => "data:image/svg+xml," + encodeURIComponent(`<svg xmlns="http://www.w3.org/2000/svg" viewBox="${box}">${art}</svg>`);
const scene = svg("0 0 1200 800", `<defs><linearGradient id="a" x2="0" y2="1"><stop stop-color="#8d99a6"/><stop offset=".7" stop-color="#d9d6cf"/></linearGradient></defs><rect width="1200" height="800" fill="url(#a)"/><circle cx="860" cy="330" r="46" fill="#f6f1e4" opacity=".8"/><path d="M0 520Q260 400 560 500T1200 440V800H0Z" fill="#a9adb0"/><path d="M0 610Q320 520 700 620T1200 560V800H0Z" fill="#7d8387"/><path d="M0 720Q420 640 820 720T1200 700V800H0Z" fill="#474c50"/>`);
// Invented accounts, each with a drawn profile picture.
const PEOPLE = [
  ["Nombre de ejemplo", "ejemplo1", svg("0 0 100 100", `<rect width="100" height="100" fill="#e8b04a"/><circle cx="50" cy="42" r="17" fill="#fff3d6"/><path d="M0 70Q30 52 58 66T100 60V100H0Z" fill="#8a4b2d"/>`)],
  ["Otra persona", "ejemplo2", svg("0 0 100 100", `<rect width="100" height="100" fill="#2f5d62"/><path d="M28 78V36L40 48H60L72 36V78Z" fill="#f1e9dc"/><circle cx="42" cy="59" r="3.5"/><circle cx="58" cy="59" r="3.5"/><path d="M47 67h6l-3 4Z"/>`)],
  ["Alguien más", "ejemplo3", svg("0 0 100 100", `<rect width="100" height="100" fill="#c9d3dc"/><path d="M30 42H66V64A14 14 0 0 1 52 78H44A14 14 0 0 1 30 64Z" fill="#b5402f"/><path d="M66 48h5a8 8 0 0 1 0 16h-5" fill="none" stroke="#b5402f" stroke-width="5"/>`)],
];
const LONG = {
  pan: { name: "Historia larga", who: 0, pick: "cansarse es hacer algo que no le importa a nadie.",
    text: "Esta mañana el panadero me ha contado que lleva treinta años levantándose a las cuatro. Le he preguntado si no se cansa y se ha reído. Dice que eso es dormir poco, que cansarse es hacer algo que no le importa a nadie.\n\nLuego me ha dado mal el cambio, a mi favor, y no me he dado cuenta hasta la esquina. He vuelto. Estaba en la puerta con la barra que me había dejado en el mostrador.\n\nHemos quedado en paz sin decir nada." },
  bicis: { name: "Lista", who: 1, pick: "Si necesitas fuerza, es que vas al revés.",
    text: "Cosas que he aprendido arreglando bicis:\n\n1. El ruido nunca está donde suena.\n2. Si necesitas fuerza, es que vas al revés.\n3. Las piezas que sobran no sobran.\n4. Nadie la ha tocado, siempre venía así.\n5. Todo se arregla mejor después de comer.\n\nMañana abro a las diez." },
  niebla: { name: "Con foto", who: 2, pick: "Casi todo lo bueno me ha pasado así, de espaldas y con las manos ocupadas.", photo: true,
    text: "Hemos subido a ver amanecer y no ha amanecido. Niebla, frío y un termo de café que sabía a termo. A las ocho ha salido el sol detrás de nosotros, donde nadie miraba. Casi todo lo bueno me ha pasado así, de espaldas y con las manos ocupadas." },
};
const SHORT = [["Perder el tren y que no importe.", 1], ["Bajar la basura y volver con un gato.", 0], ["El pan del martes sabe mejor que el del lunes.", 2]];
// How big the letters come out in 58 real screenshots, in points on the iPhone (Classic, vertical).
const SIZES = [10.8, 11.2, 12.5, 12.9, 13.9, 14.9, 14.9, 15.2, 15.7, 16.7, 16.7, 17.8, 17.9, 18.4, 18.4, 19.1, 20.2, 20.6, 20.6, 20.6, 20.6, 21, 21.2, 21.4, 23.1, 23.3, 23.9, ...Array(31).fill(25)];
const INKS = { none: "Ninguno (gris)", "#FFE600": "Amarillo", "#FF2D78": "Rosa", "#00B4FF": "Azul", "#39FF14": "Verde", "#FF6600": "Naranja", "#00FFEE": "Turquesa", "#BF00FF": "Morado" };

const CONTROLS = [
  { key: "sample", label: "Texto", options: { ...Object.fromEntries(Object.entries(LONG).map(([k, p]) => [k, p.name])), own: "El mío" } },
  { key: "own", label: "Pega aquí un post tuyo", type: "text", when: () => state.sample === "own" },
  { key: "mode", label: "Modo del iPhone", options: { light: "Claro", dark: "Oscuro" } },
  { key: "style", label: "Estilo", options: { classic: "Classic", poster: "Poster", mono: "Mono" } },
  { key: "pick", label: "Con el dedo", options: { both: "Frases y palabras", sentence: "Solo frases enteras", words: "Solo palabras" } },
  { key: "mark", label: "Mientras eliges", options: { dim: "Se apaga el resto", marker: "Rotulador" } },
  { key: "dim", label: "Lo que queda del resto", min: .1, max: .7, step: .05, when: () => state.mark === "dim" },
  { key: "ink", label: "Color del rotulador", options: INKS, when: () => state.mark === "marker" },
  { key: "cut", label: "Señal de que falta texto", options: { dots: "«…» siempre", mid: "«…» solo si parto una frase", brackets: "«[…]» siempre", off: "Ninguna" } },
  { key: "photo", label: "Si el post lleva foto", options: { on: "La foto se queda", off: "La foto se va" } },
  { key: "scale", label: "Cuánto puede crecer la frase (×)", min: 1, max: 1.8, step: .1 },
  { key: "below", label: "Se ofrece si la letra baja de (pt)", min: 12, max: 25, step: 1, note: (v) => `En ${SIZES.filter((s) => s < v).length} de tus 58 capturas` },
  { key: "view", label: "Tamaño de las pantallas (%)", min: 50, max: 100, step: 5 },
];
const DEFAULTS = { rest: "off", enter: "word", sample: "pan", own: "", mode: "light", style: "classic", pick: "both", mark: "dim", dim: .35, ink: "none", cut: "off", photo: "on", scale: 1, below: 20, view: 80, sel: null, at: { word: "post", hold: "post", correct: "post" }, applied: {} };
const state = structuredClone(DEFAULTS);

// ---------- The post and its phrase ----------
const segmenter = new Intl.Segmenter("es", { granularity: "sentence" });
const sentences = (text) => [...segmenter.segment(text)]
  .map(({ segment: s, index: i }) => [i + s.length - s.trimStart().length, i + s.trimEnd().length])
  .filter(([a, b]) => b > a);
const find = (text, phrase) => { const a = text.indexOf(phrase); return a < 0 ? null : [a, a + phrase.length]; };
function post(key = state.sample) {
  const p = LONG[key] || { who: 0, text: state.own.trim() || "Pega un post en los ajustes." };
  const [name, handle, avatar_file] = PEOPLE[p.who];
  return { text: p.text, name, handle, avatar_file, media: p.photo ? [{ file: scene, width: 1200, height: 800 }] : [] };
}
const chosen = (key = state.sample) => key === state.sample && state.sel ? state.sel : find(post(key).text, LONG[key]?.pick || "") || sentences(post(key).text)[0];

// Marks that go through the styles as plain letters and become spans at the end.
const [ON, OFF, CUT, END, S] = ["\ue000", "\ue001", "\ue002", "\ue003", 0xe100];
const paint = (html) => html
  .replace(/[\ue000-\ue002]/g, (c) => `<span class="${{ [ON]: "on", [OFF]: "off", [CUT]: "gone" }[c]}">`)
  .replace(/[\ue100-\ue1ff]/g, (c) => `<span data-s="${c.charCodeAt(0) - S}">`)
  .replaceAll(END, "</span>");

const onlyPhrase = (text, [a, b]) => {
  const all = sentences(text), starts = all.some((s) => s[0] === a), ends = all.some((s) => s[1] === b);
  while (!ends && /[,;:\s]/.test(text[b - 1])) b--;
  const shows = (whole) => state.cut !== "off" && (state.cut !== "mid" || !whole);
  const sign = CUT + (state.cut === "brackets" ? "[…]" : "…") + END;
  const head = text.slice(0, a).trim() && shows(starts) ? `${sign}\u00a0` : "";
  const tail = text.slice(b).trim() && shows(ends) ? (ends || state.cut === "brackets" ? "\u00a0" : "") + sign : "";
  return head + text.slice(a, b) + tail;
};
const marked = (text, [a, b]) => {
  let at = 0;
  return text.split("\n").map((p) => {
    const cut = (i) => Math.min(Math.max(i - at, 0), p.length), [x, y] = [cut(a), cut(b)];
    at += p.length + 1;
    return [[OFF, p.slice(0, x)], [ON, p.slice(x, y)], [OFF, p.slice(y)]].map(([mark, s]) => s && mark + s + END).join("");
  }).join("\n");
};
const inSentences = (text) => {
  let out = "", at = 0;
  sentences(text).forEach(([a, b], i) => { out += text.slice(at, a) + String.fromCharCode(S + i) + text.slice(a, b) + END; at = b; });
  return out + text.slice(at);
};
const withPhrase = (key) => {
  const t = post(key);
  return { ...t, text: onlyPhrase(t.text, chosen(key)), media: state.photo === "on" ? t.media : [] };
};
const withMark = (key) => { const t = post(key); return { ...t, text: marked(t.text, chosen(key)) }; };
const result = (key) => state.rest === "off" ? withPhrase(key) : withMark(key);

// ---------- The exported image ----------
const dark = () => state.mode === "dark";
function image(t, width, scale = 1) {
  const p = palette(dark()), s = STYLES[state.style];
  const k = Object.fromEntries(s.tokens.map((tok) => [tok.key, tok.def]));
  k.size *= scale;
  const family = state.style === "classic" ? "system-ui, -apple-system" : `'${s.fontFamily || "Inter"}'`;
  return paint(`<div class="page" style="width:calc(${width} * var(--pt));aspect-ratio:1080/1350;background:${p.paper};color:${p.ink};font-family:${family},Inter,sans-serif">${s.render(t, k, { p, H: 125 })}</div>`);
}
const grown = () => state.rest === "off" ? state.scale : 1;
const points = (el) => { const w = el.querySelector(".words"); return w ? Math.round(parseFloat(w.style.fontSize) / w.closest(".page").clientWidth * 3900) / 10 : 25; };
const say = (n) => n.toLocaleString("es", { maximumFractionDigits: 2 });
const look = () => `--pt:${state.view / 100}px;--rest:${state.dim};--marker:${state.ink === "none" ? (dark() ? "#fff4" : "#0002") : state.ink + (dark() ? "88" : "77")}`;
const how = () => state.mark === "marker" ? "marker" : "";

// ---------- Screens ----------
const back = `<div class="top"><button disabled aria-label="Volver"><svg viewBox="0 0 24 24" aria-hidden="true"><path d="M15 5l-7 7 7 7"/></svg></button></div>`;
const wide = () => 4.02 * state.view;
const figure = (inside, caption) => `<figure style="width:${wide()}px">${inside}<figcaption>${caption}</figcaption></figure>`;
const name = (kind, key, title) => `<button data-choose="${kind}" data-value="${key}" aria-pressed="${state[kind] === key}">${title}</button>`;

const ENTERS = {
  word: ["Una palabra abajo", "«Frase» solo sale en los posts largos. Se ve a la primera, pero añade algo a la pantalla principal."],
  hold: ["Mantener pulsado", "Aprietas la frase en la propia imagen y se queda sola. No añade nada, pero hay que saberlo."],
  correct: ["Dentro de Corregir", "Tocas el post, como ahora, y ahí está «Solo una frase». No añade nada a la pantalla principal y cuesta un toque más."],
};
const isSmall = () => state.small < state.below;
const SCREENS = {
  post(enter) {
    const applied = state.applied[enter], t = post();
    const picture = applied ? image(result(), 402, grown()) : image({ ...t, text: inSentences(t.text) }, 402);
    const word = enter === "word" && (isSmall() || applied) ? `<button data-go="choose">Frase</button>` : "";
    return `${back}<div class="stagebox">${picture}</div><div class="bottom">${word}<button class="go" disabled>Compartir</button></div>`;
  },
  correct(enter) {
    const t = post();
    return `<div class="fix"><div>${esc(t.text)}</div><small>${esc(t.name)}<br><span>@</span>${t.handle}</small></div>
      <div class="bottom">${enter === "correct" ? `<button data-go="choose">Solo una frase</button>` : ""}<button class="go" data-go="post">Listo</button></div>`;
  },
  choose() {
    const text = post().text, hint = { both: "Toca una frase, o pasa el dedo por las palabras.", sentence: "Toca una frase, o pasa el dedo por varias.", words: "Pasa el dedo por las palabras." }[state.pick];
    let at = 0;
    const paragraphs = text.split("\n").map((p) => { const from = at; at += p.length + 1; return [from, p]; }).filter(([, p]) => p.trim());
    const all = sentences(text);
    const token = (from, s) => [...s.matchAll(/\s+|\S+/g)].map((m) => `<span data-a="${from + m.index}" data-b="${from + m.index + m[0].length}">${esc(m[0])}</span>`).join("");
    const body = paragraphs.map(([from, p]) => {
      let out = "", i = from;
      for (const [a, b] of all.filter(([a]) => a >= from && a < from + p.length)) {
        out += token(i, text.slice(i, a)) + `<span role="button" tabindex="0" data-from="${a}">${token(a, text.slice(a, b))}</span>`;
        i = b;
      }
      return `<p>${out}</p>`;
    }).join("");
    return `<p class="hint">${hint}</p><div class="choose">${body}</div><div class="bottom"><button data-whole>Entero</button><button class="go" data-done>Listo</button></div>`;
  },
};
const phone = (inside, attrs = "", wall = palette(dark()).paper) => `<div class="phone ${dark() ? "dark" : ""} ${how()}" ${attrs} style="${look()};--wall:${wall}">${inside}</div>`;

// ---------- Drawing ----------
const fit = (box) => box.querySelectorAll(".words").forEach(fitWords);
function drawResults() {
  const page = (t, scale) => `<div class="${how()}" style="${look()}">${image(t, 402, scale)}</div>`;
  $("results").innerHTML =
    figure(page(post()), `<span class="still">Entero, como hoy</span><p></p>`) +
    figure(page(withPhrase(), state.scale), name("rest", "off", "Solo la frase") + "<p></p>") +
    figure(page(withMark()), name("rest", "soft", "Entero, con la frase marcada") + "<p></p>");
  fit($("results"));
  const notes = ["", " El resto sigue guardado y vuelve cuando quieras.", " Respeta el «siempre entero», pero la letra no crece."];
  $("results").querySelectorAll("figure").forEach((f, i) => { const pt = points(f); if (!i) state.small = pt; f.querySelector("p").textContent = `Letra de ${say(pt)} pt en el iPhone.${notes[i]}`; });
}
function drawPhone(enter, arriving) {
  const box = document.querySelector(`[data-phone=${enter}]`);
  box.innerHTML = SCREENS[state.at[enter]](enter);
  box.classList.remove("leaving", "holding");
  box.classList.toggle("arriving", Boolean(arriving));
  fit(box);
  if (state.at[enter] === "choose") { sizeUp(box.querySelector(".choose")); showChoice(); }
}
// As big as fits without scrolling: a finger that scrolls can't choose.
function sizeUp(area) {
  for (let pt = 26; pt >= 13; pt--) {
    area.style.fontSize = `calc(${pt} * var(--pt))`;
    if (area.scrollHeight <= area.clientHeight) return;
  }
  area.style.overflowY = "auto"; area.style.touchAction = "pan-y";
}
function showChoice() {
  const now = state.sel;   // nothing at first: all of it can be read
  document.querySelectorAll(".choose [data-a]").forEach((w) => {
    const on = now && Number(w.dataset.a) >= now[0] && Number(w.dataset.a) < now[1];
    w.classList.toggle("on", Boolean(on)); w.classList.toggle("off", Boolean(now) && !on);
  });
}
function drawEnters() {
  $("enters").innerHTML = Object.entries(ENTERS).map(([k, [title, note]]) => figure(phone("", `data-phone="${k}"`),
    name("enter", k, title) + `<p>${note}${k === "word" && !isSmall() ? " Con este texto no saldría: la letra ya es grande." : ""}</p>`)).join("");
  Object.keys(ENTERS).forEach((k) => drawPhone(k));
}
function drawWalls() {
  const keys = [...new Set([LONG[state.sample] ? state.sample : "own", ...Object.keys(LONG)])].slice(0, 3);
  const wall = (long) => {
    const tiles = keys.flatMap((k, i) => { const [text, who] = SHORT[i], [n, handle, avatar_file] = PEOPLE[who]; return [image(long(k), 179.5, long === result ? grown() : 1), image({ text, name: n, handle, avatar_file, media: [] }, 179.5)]; });
    // Long ones on both sides, as they'd fall.
    const [a, b, c, d, e, f] = tiles;
    return phone(`<div class="grid"><div>${a}${d}${e}</div><div>${b}${c}${f}</div></div>`, "", dark() ? "hsl(0 0% 6%)" : "hsl(0 0% 94%)");
  };
  $("walls").innerHTML = figure(wall(post), `<span class="still">Hoy</span><p>Los largos no se leen sin abrirlos.</p>`) + figure(wall(result), `<span class="still">Con una frase en los largos</span><p>El muro entero se lee de un vistazo.</p>`);
  fit($("walls"));
}
function drawLine() {
  const keys = ["rest", "enter", "below", "pick", "mark", state.mark === "dim" || state.rest === "soft" ? "dim" : "", state.mark === "marker" ? "ink" : "", "cut", "photo", "scale"].filter(Boolean);
  $("line").textContent = "phrase " + keys.map((k) => `${k}=${state[k]}`).join(" ");
}
function draw() { drawResults(); drawEnters(); drawWalls(); drawLine(); save(); }

// ---------- Choosing with the finger ----------
let press = null;
const wordAt = (area, e) => {
  const far = (r) => Math.max(r.top - e.clientY, e.clientY - r.bottom, 0) * 4 + Math.max(r.left - e.clientX, e.clientX - r.right, 0);
  let best = null, least = Infinity;
  for (const w of area.querySelectorAll("[data-a]")) if (w.textContent.trim()) for (const r of w.getClientRects()) if (far(r) < least) [best, least] = [w, far(r)];
  return best && [Number(best.dataset.a), Number(best.dataset.b)];
};
const sentenceOf = ([a]) => sentences(post().text).find((s) => a >= s[0] && a < s[1]);
function choose(from, to) {
  const ends = state.pick === "sentence" ? [sentenceOf(from), sentenceOf(to)] : [from, to];
  state.sel = [Math.min(ends[0][0], ends[1][0]), Math.max(ends[0][1], ends[1][1])];
  showChoice();
}
const settled = () => { drawResults(); drawWalls(); save(); };

document.addEventListener("pointerdown", (e) => {
  state.justHeld = false;
  const area = e.target.closest(".choose"), picture = e.target.closest("[data-phone=hold] .stagebox");
  if (area) {
    const word = wordAt(area, e);
    if (word) press = { area, word, x: e.clientX, y: e.clientY, moved: false };
    return;
  }
  if (!picture) return;
  const box = picture.closest(".phone"), held = e.target.closest("[data-s]");
  if (held) { box.querySelectorAll(`[data-s="${held.dataset.s}"]`).forEach((s) => s.classList.add("held")); box.classList.add("holding"); }
  press = { box, x: e.clientX, y: e.clientY, timer: setTimeout(() => {
    if (held) state.sel = sentences(post().text)[Number(held.dataset.s)];
    press = null; state.at.hold = "choose"; state.justHeld = true; drawPhone("hold"); settled();
  }, 480) };
});
document.addEventListener("pointermove", (e) => {
  if (!press) return;
  const far = Math.hypot(e.clientX - press.x, e.clientY - press.y) > 8;
  if (press.timer) { if (far) letGo(); return; }
  if (!far && !press.moved) return;
  press.moved = true;
  const word = wordAt(press.area, e);
  if (word) choose(press.word, word);
});
function letGo() { if (press?.timer) { clearTimeout(press.timer); press.box.classList.remove("holding"); press.box.querySelectorAll(".held").forEach((s) => s.classList.remove("held")); } press = null; }
document.addEventListener("pointerup", () => {
  const was = press;
  letGo();
  if (!was?.area) return;
  if (!was.moved) choose(...(state.pick === "words" ? [was.word, was.word] : [sentenceOf(was.word) || was.word, sentenceOf(was.word) || was.word]));
  settled();
});
document.addEventListener("pointercancel", letGo);
document.addEventListener("contextmenu", (e) => { if (e.target.closest(".stagebox, .choose")) e.preventDefault(); });
document.addEventListener("keydown", (e) => {
  const s = e.target.closest?.("[data-from]");
  if (!s || (e.key !== "Enter" && e.key !== " ")) return;
  e.preventDefault();
  state.sel = sentences(post().text).find(([a]) => a === Number(s.dataset.from)); showChoice(); settled();
});

// ---------- Buttons ----------
const still = matchMedia("(prefers-reduced-motion: reduce)");
document.addEventListener("click", (e) => {
  if (state.justHeld) { state.justHeld = false; if (e.target.closest(".phone")) return; }
  const b = e.target.closest("button"), box = e.target.closest("[data-phone]"), enter = box?.dataset.phone;
  if (b?.dataset.choose) { state[b.dataset.choose] = b.dataset.value; draw(); return; }
  if (!enter) return;
  if (!b) { if (e.target.closest(".stagebox")) { state.at[enter] = "correct"; drawPhone(enter); } return; }
  if (b.dataset.go) { state.at[enter] = b.dataset.go; drawPhone(enter, b.dataset.go === "post"); return; }
  const whole = "whole" in b.dataset;
  if (!whole && !("done" in b.dataset)) return;
  state.at[enter] = "post"; state.applied[enter] = !whole && Boolean(state.sel); save();
  if (!state.applied[enter] || still.matches) { drawPhone(enter, true); return; }
  // What's left over goes away first, like when a screenshot is cleaned.
  box.classList.add("leaving");
  setTimeout(() => drawPhone(enter, true), 320);
});
$("copy").addEventListener("click", async () => {
  try { await navigator.clipboard.writeText($("line").textContent); $("copied").textContent = "Copiada"; }
  catch { $("copied").textContent = "Selecciona la línea y cópiala"; }
  setTimeout(() => { $("copied").textContent = ""; }, 2500);
});

// ---------- Controls ----------
const KEY = "taller-frase-1";
function save() { try { localStorage.setItem(KEY, JSON.stringify(state)); } catch { /* private mode: nothing to remember */ } }
function drawControls() {
  $("controls").innerHTML = CONTROLS.map((c) => {
    const id = `c-${c.key}`, hidden = c.when && !c.when() ? "hidden" : "";
    if (c.type === "text") return `<label for="${id}" ${hidden}>${c.label}<textarea id="${id}" rows="5">${esc(state[c.key])}</textarea></label>`;
    if (c.options) return `<label for="${id}" ${hidden}>${c.label}<select id="${id}">${Object.entries(c.options).map(([v, n]) => `<option value="${v}" ${state[c.key] === v ? "selected" : ""}>${n}</option>`).join("")}</select></label>`;
    return `<label for="${id}" ${hidden}><span>${c.label} <output id="${id}-o">${say(state[c.key])}</output></span><input id="${id}" type="range" min="${c.min}" max="${c.max}" step="${c.step}" value="${state[c.key]}">${c.note ? `<span id="${id}-n">${c.note(state[c.key])}</span>` : ""}</label>`;
  }).join("");
  for (const c of CONTROLS) $(`c-${c.key}`).addEventListener("input", (e) => {
    state[c.key] = c.min === undefined ? e.target.value : Number(e.target.value);
    if (c.min !== undefined) $(`c-${c.key}-o`).textContent = say(state[c.key]);
    if (c.note) $(`c-${c.key}-n`).textContent = c.note(state[c.key]);
    if (c.key === "sample" || c.key === "own") Object.assign(state, { sel: null, applied: {}, at: { ...DEFAULTS.at } });
    for (const o of CONTROLS) if (o.when) $(`c-${o.key}`).closest("label").hidden = !o.when();
    draw();
  });
}

function start(kept) {
  let saved = {};
  try { saved = JSON.parse(localStorage.getItem(KEY)) || {}; } catch { /* first visit */ }
  Object.assign(state, saved, kept, { justHeld: false });
  drawControls(); draw();
  document.fonts.ready.then(draw);
}
const hot = window.claude?.hot;
hot?.snapshot?.(() => state);
if (hot?.ready) hot.ready((d) => start(d || {})); else start(hot?.data ?? {});
}
