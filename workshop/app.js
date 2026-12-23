// Style workshop: the page itself (state, gallery, controls, line to paste).
"use strict";

const FORMATS = {
  portrait: { w: 1080, h: 1350, flag: "--size portrait" },
  square: { w: 1080, h: 1080, flag: "--size square" },
  story: { w: 1080, h: 1920, flag: "--size story" },
  a4: { w: 210, h: 297, flag: "--paper a4 --format pdf" },
};
const LANG_NAMES = { en: "English", es: "Español", de: "Deutsch", fr: "Français", it: "Italiano", ja: "日本語", "pt-BR": "Português (Brasil)", "zh-Hans": "简体中文" };
const SAMPLES = window.SAMPLES || [];
const state = { sample: 0, lang: "en", format: "portrait", viewWidth: 390, style: "classic", theme: "light", values: {} };
const $ = (id) => document.getElementById(id);

// The template's defaults, plus whatever was changed here.
const tokensFor = (name) => ({ ...Object.fromEntries(STYLES[name].tokens.map((tok) => [tok.key, tok.def])), ...state.values[name] });

// ---------- Gallery: every style, light and dark ----------
function renderGallery() {
  if (!SAMPLES.length) {
    $("gallery").innerHTML = `<p class="empty">No hay tweets de muestra. Ejecuta <code>tweetprint workshop &lt;enlaces&gt;</code> en la carpeta del proyecto y recarga.</p>`;
    return;
  }
  const sample = SAMPLES[state.sample];
  const t = { ...sample, day: sample.days[state.lang] };
  const f = FORMATS[state.format];
  $("gallery").innerHTML = ["light", "dark"].map((theme) => `<div class="row">${Object.entries(STYLES).map(([name, style]) => {
    const k = tokensFor(name);
    const p = palette(theme === "dark");
    const on = name === state.style && theme === state.theme;
    return `<figure data-style="${name}" data-theme="${theme}" class="${on ? "on" : ""}">
        <figcaption class="label">${name}</figcaption>
        <div class="page" style="width:${state.viewWidth}px;aspect-ratio:${f.w}/${f.h};background:${p.paper};color:${p.ink};font-family:'${style.fontFamily || k.font}','Inter','Apple Color Emoji',sans-serif">${
          style.render(t, k, { p, H: 100 * f.h / f.w })}</div>
      </figure>`;
  }).join("")}</div>`).join("");
  document.querySelectorAll("figure").forEach((fig) => fig.addEventListener("click", () => {
    Object.assign(state, { style: fig.dataset.style, theme: fig.dataset.theme });
    renderAll();
  }));
  document.querySelectorAll(".words").forEach(fitWords);
}

// ---------- Controls of the chosen style ----------
function renderWorkshop() {
  const style = STYLES[state.style];
  const k = tokensFor(state.style);
  $("wsTitle").textContent = style.title;
  $("tokens").innerHTML = style.tokens.map((tok) => {
    const v = k[tok.key];
    let input;
    if (tok.type === "range") input = `<input type="range" data-key="${tok.key}" min="${tok.min}" max="${tok.max}" step="${tok.step}" value="${v}"><span class="val">${v}</span>`;
    else if (tok.type === "toggle") input = `<select data-key="${tok.key}"><option value="on" ${v ? "selected" : ""}>sí</option><option value="off" ${v ? "" : "selected"}>no</option></select>`;
    else input = `<select data-key="${tok.key}">${tok.options.map((o) => `<option ${o === v ? "selected" : ""}>${o}</option>`).join("")}</select>`;
    return `<label><span class="label">${tok.label} · <code>${tok.key}</code></span>${input}</label>`;
  }).join("") + `<button id="reset">Volver a los valores de la plantilla</button>`;

  $("tokens").querySelectorAll("[data-key]").forEach((el) => el.addEventListener("input", () => {
    const tok = style.tokens.find((x) => x.key === el.dataset.key);
    let v = el.value;
    if (tok.type === "range") { v = Number(v); el.nextElementSibling.textContent = v; }
    if (tok.type === "toggle") v = v === "on";
    if (typeof tok.def === "number") v = Number(v);
    (state.values[state.style] ||= {})[tok.key] = v;
    renderGallery(); renderLine();
  }));
  $("reset").addEventListener("click", () => { delete state.values[state.style]; renderAll(); });
  renderLine();
}

// The line to paste back: a real tweetprint command with every value.
function renderLine() {
  const k = tokensFor(state.style);
  const parts = Object.entries(k).map(([key, v]) => {
    const text = typeof v === "boolean" ? (v ? "on" : "off") : String(v);
    return `${key}=${text.includes(" ") ? `'${text}'` : text}`;   // quote names like "GT America"
  });
  const link = SAMPLES.length ? SAMPLES[state.sample].url : "<enlace>";
  const lang = k.date === "day" && state.lang !== "en" ? ` --lang ${state.lang}` : "";
  $("line").textContent = `tweetprint export ${link} --style ${state.style} --theme ${state.theme}${lang} ${FORMATS[state.format].flag} --set ${parts.join(" ")}`;
}

function renderAll() { renderGallery(); renderWorkshop(); }

// ---------- Top bar ----------
SAMPLES.forEach((t, i) => {
  $("sample").insertAdjacentHTML("beforeend", `<option value="${i}">@${esc(t.handle)} · ${esc(t.text.slice(0, 40) || "solo foto")}</option>`);
});
for (const [code, name] of Object.entries(LANG_NAMES)) $("lang").insertAdjacentHTML("beforeend", `<option value="${code}">${name}</option>`);
$("sample").addEventListener("input", (e) => { state.sample = Number(e.target.value); renderAll(); });
$("lang").addEventListener("input", (e) => { state.lang = e.target.value; renderAll(); });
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
// Sizes depend on the real fonts: measure again once they are in.
document.fonts.ready.then(renderGallery);
document.fonts.addEventListener("loadingdone", renderGallery);
