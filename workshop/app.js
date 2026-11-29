// Style workshop: the page itself (state, gallery, controls, line to paste).
"use strict";

const FORMATS = {
  portrait: { w: 1080, h: 1350, flag: "--size portrait" },
  square: { w: 1080, h: 1080, flag: "--size square" },
  story: { w: 1080, h: 1920, flag: "--size story" },
  a4: { w: 210, h: 297, flag: "--paper a4 --format pdf" },
};
const state = { sample: 0, lang: "en", theme: "light", format: "portrait", viewWidth: 390, selected: "classic", values: {} };
const $ = (id) => document.getElementById(id);

// Languages: the ones of Culla (labels written by `tweetprint workshop`).
const LANG_NAMES = { en: "English", es: "Español", de: "Deutsch", fr: "Français", it: "Italiano", ja: "日本語", "pt-BR": "Português (Brasil)", "zh-Hans": "简体中文" };
const labels = () => (window.LABELS || {})[state.lang] || { words: {}, words_lower: {}, tweets: [] };
// A sample tweet with its dates and counts in the chosen language.
const sampleAt = (i) => ({ ...(window.SAMPLES || [])[i], ...labels().tweets[i] });

function defaults(name, dark) {
  const out = {};
  for (const tok of STYLES[name].tokens) out[tok.key] = tok.type === "color" ? tok.def(dark) : tok.def;
  return out;
}
// Values the user changed, per style. Colors that weren't touched follow the theme.
function tokensFor(name) {
  return { ...defaults(name, state.theme === "dark"), ...(state.values[name] || {}) };
}

// ---------- Rendering ----------
function renderGallery() {
  const samples = window.SAMPLES || [];
  const gallery = $("gallery");
  if (!samples.length) {
    gallery.innerHTML = `<p class="empty">No hay tweets de muestra. Ejecuta <code>tweetprint workshop &lt;enlaces&gt;</code> en la carpeta del proyecto y recarga.</p>`;
    return;
  }
  const t = sampleAt(state.sample);
  const f = FORMATS[state.format];
  const dark = state.theme === "dark";
  const ctx = { dark, words: labels().words, wordsLower: labels().words_lower, p: palette(dark) };
  gallery.innerHTML = Object.entries(STYLES).map(([name, style]) => {
    const k = tokensFor(name);
    return `<figure data-style="${name}" class="${name === state.selected ? "on" : ""}">
        <figcaption class="label">${name}</figcaption>
        <div class="page" style="width:${state.viewWidth}px;aspect-ratio:${f.w}/${f.h};background:${style.bg(k, ctx)}${k.font ? `;font-family:'${k.font}','Inter','Apple Color Emoji',sans-serif` : ""}">${style.render(t, k, ctx)}</div>
      </figure>`;
  }).join("");
  gallery.querySelectorAll("figure").forEach((fig) => fig.addEventListener("click", () => select(fig.dataset.style)));
  requestAnimationFrame(fitAll);
}

// Like Typst's fit(): shrink the content if it doesn't fit its box.
function fitAll() {
  document.querySelectorAll(".fitwrap").forEach((wrap) => {
    const body = wrap.firstElementChild;
    body.style.transform = "";
    wrap.style.alignItems = wrap.dataset.align || (wrap.dataset.align = wrap.style.alignItems);
    const need = body.scrollHeight, have = wrap.clientHeight;
    if (need > have && have > 0) {
      body.style.transform = `scale(${have / need})`;
      wrap.style.alignItems = "flex-start";
    }
  });
}

function renderWorkshop() {
  const name = state.selected;
  const style = STYLES[name];
  const k = tokensFor(name);
  $("wsTitle").textContent = style.title;
  $("tokens").innerHTML = style.tokens.map((tok) => {
    const v = k[tok.key];
    let input;
    if (tok.type === "range") input = `<input type="range" data-key="${tok.key}" min="${tok.min}" max="${tok.max}" step="${tok.step}" value="${v}"><span class="val">${v}</span>`;
    else if (tok.type === "toggle") input = `<select data-key="${tok.key}"><option value="on" ${v ? "selected" : ""}>sí</option><option value="off" ${v ? "" : "selected"}>no</option></select>`;
    else if (tok.type === "select") input = `<select data-key="${tok.key}">${tok.options.map((o) => `<option ${o == v ? "selected" : ""}>${o}</option>`).join("")}</select>`;
    else input = `<input type="color" data-key="${tok.key}" value="${v}">`;
    return `<label><span class="label">${tok.label} · <code>${tok.key}</code></span>${input}</label>`;
  }).join("") + `<button id="reset">Volver a los valores de la plantilla</button>`;

  $("tokens").querySelectorAll("[data-key]").forEach((el) => el.addEventListener("input", () => {
    const tok = style.tokens.find((x) => x.key === el.dataset.key);
    let v = el.value;
    if (tok.type === "range") { v = Number(v); el.nextElementSibling.textContent = v; }
    if (tok.type === "toggle") v = v === "on";
    if (tok.type === "select" && typeof tok.def === "number") v = Number(v);
    (state.values[name] ||= {})[tok.key] = v;
    renderGallery(); renderLine();
  }));
  $("reset").addEventListener("click", () => { delete state.values[name]; renderAll(); });
  renderLine();
}

// The line to paste back: a real tweetprint command with every value.
function renderLine() {
  const name = state.selected;
  const k = tokensFor(name);
  const changed = state.values[name] || {};
  const parts = STYLES[name].tokens
    .filter((tok) => tok.type !== "color" || tok.key in changed)
    .map((tok) => {
      const v = k[tok.key];
      const text = typeof v === "boolean" ? (v ? "on" : "off") : String(v);
      return `${tok.key}=${text.includes(" ") ? `'${text}'` : text}`;   // quote names like "GT America"
    });
  const sample = (window.SAMPLES || [])[state.sample];
  const link = sample ? sample.url : "<enlace>";
  $("line").textContent = `tweetprint export ${link} --style ${name} --theme ${state.theme}${state.lang === "en" ? "" : ` --lang ${state.lang}`} ${FORMATS[state.format].flag} --set ${parts.join(" ")}`;
}

function select(name) { state.selected = name; renderAll(); }
function renderAll() { renderGallery(); renderWorkshop(); }

// ---------- Controls ----------
(window.SAMPLES || []).forEach((t, i) => {
  const text = t.segments.map((s) => s.text).join("").slice(0, 40);
  $("sample").insertAdjacentHTML("beforeend", `<option value="${i}">@${esc(t.author.handle)} · ${esc(text)}</option>`);
});
$("sample").addEventListener("input", (e) => { state.sample = Number(e.target.value); renderAll(); });
Object.keys(LANG_NAMES).filter((code) => code in (window.LABELS || { en: 0 })).forEach((code) => {
  $("lang").insertAdjacentHTML("beforeend", `<option value="${code}">${LANG_NAMES[code] || code}</option>`);
});
$("lang").addEventListener("input", (e) => { state.lang = e.target.value; renderAll(); });
$("theme").addEventListener("input", (e) => { state.theme = e.target.value; renderAll(); });
$("format").addEventListener("input", (e) => { state.format = e.target.value; renderAll(); });
$("viewWidth").addEventListener("input", (e) => { state.viewWidth = Number(e.target.value); renderAll(); });
$("room").addEventListener("input", (e) => {
  document.body.classList.toggle("room-light", e.target.value === "light");
  document.body.classList.toggle("room-dark", e.target.value === "dark");
});
$("copy").addEventListener("click", async () => {
  await navigator.clipboard.writeText($("line").textContent);
  $("copied").textContent = "copiada";
  setTimeout(() => ($("copied").textContent = ""), 1500);
});

renderAll();
document.fonts.ready.then(fitAll);
window.addEventListener("load", fitAll);
