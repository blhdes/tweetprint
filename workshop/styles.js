// Style workshop: one entry per style. Mirrors templates/<name>.typ;
// token names and defaults must match each template's `tok(...)` lines.
"use strict";

const range = (key, label, def, min, max, step) => ({ key, label, type: "range", def, min, max, step });
const toggle = (key, label, def) => ({ key, label, type: "toggle", def });
const choice = (key, label, def, options) => ({ key, label, type: "select", def, options });
const color = (key, label, def) => ({ key, label, type: "color", def });   // def(theme) → hex
// Inter, plus the fonts in assets/fonts/local/ (window.USER_FONTS, from samples.js).
const USER_FONTS = window.USER_FONTS || [];
const font = (def) => choice("font", "Fuente", USER_FONTS.includes(def) ? def : "Inter", ["Inter", ...USER_FONTS]);

const STYLES = {
  classic: {
    title: "Classic · tarjeta sobre fondo suave",
    tokens: [
      font("Inter"),
      range("scale", "Tamaño del texto ×", 1, 0.6, 1.6, 0.05),
      range("margin", "Margen exterior (u)", 6, 0, 20, 0.5),
      range("padding", "Relleno de la tarjeta (u)", 6, 2, 14, 0.5),
      range("radius", "Esquinas (u)", 3, 0, 8, 0.25),
      color("bg", "Fondo", (d) => d ? "#000000" : "#f0f0f0"),
      color("card", "Tarjeta", (d) => d ? "#16181c" : "#ffffff"),
      color("accent", "Enlaces, @ y #", () => "#1d9bf0"),
      toggle("avatar", "Avatar", true), toggle("badge", "Verificado", true), toggle("stats", "Me gusta", true),
    ],
    render(t, k, c) {
      const grey = c.dark ? "#71767b" : "#536471";
      const who = `<div class="stack" style="gap:${cq(1.6)}">
          <div class="one" style="font-weight:700;font-size:${cq(3.8)}">${esc(t.author.name)}${badge(t, k.badge)}</div>
          <div class="one" style="color:${grey};font-size:${cq(3.5)}">@${esc(t.author.handle)}</div></div>`;
      const head = k.avatar ? `<div style="display:flex;align-items:center;gap:${cq(3)}">${avatar(t, cq(11))}${who}</div>` : who;
      const likes = k.stats && t.counts.likes ? `&nbsp;&nbsp;&nbsp;<b style="color:${c.p.ink}">${esc(t.counts.likes)}</b> ${c.es ? "Me gusta" : "Likes"}` : "";
      const card = `<div style="background:${k.card};border-radius:${cq(k.radius)};padding:${cq(k.padding)};color:${c.p.ink};text-align:left">
          ${head}${gap(cq(8))}
          ${para(`font-size:${cq(k.scale * sizeFor(t.char_count, [6, 5.2, 4.6, 4.1, 3.6]))}`, ".5em", richText(t.segments, k.accent))}
          ${t.media.length ? gap(cq(6)) + photos(t, { radius: cq(2.5), gap: cq(0.6) }) : ""}
          ${gap(cq(7))}<div class="one" style="color:${grey};font-size:${cq(3.2)}">${esc(t.date_label)}${likes}</div></div>`;
      return `<div style="position:absolute;inset:${cq(k.margin)};display:flex">${fit("center", card)}</div>`;
    },
    bg: (k) => k.bg,
  },

  poster: {
    title: "Poster · para la pared",
    tokens: [
      font("Inter"),
      range("scale", "Tamaño del texto ×", 1, 0.6, 1.6, 0.05),
      range("margin", "Margen (u)", 9, 2, 20, 0.5),
      choice("weight", "Peso", 600, [400, 500, 600, 700]),
      range("tracking", "Espaciado entre letras (%)", -2.5, -6, 4, 0.5),
      range("leading", "Interlineado (em)", 0.38, 0.1, 1, 0.02),
      color("bg", "Fondo", (d) => d ? "#000000" : "#ffffff"),
      color("ink", "Texto", (d) => d ? "#ffffff" : "#000000"),
      toggle("avatar", "Avatar", true), toggle("badge", "Verificado", true), toggle("url", "Enlace x.com", true),
    ],
    render(t, k, c) {
      const body = para(`font-size:${cq(k.scale * sizeFor(t.char_count, [10, 8, 6.4, 5.4, 4.4]))};font-weight:${k.weight};letter-spacing:${k.tracking / 100}em`, `${k.leading}em`, richText(t.segments))
        + (t.media.length ? gap(cq(9)) + photos(t, { gap: cq(0.8), maxRatio: 0.9 }) : "");
      const foot = `<div><div style="display:grid;grid-template-columns:auto 1fr auto;column-gap:${k.avatar ? cq(3) : 0};align-items:end">
          ${k.avatar ? avatar(t, cq(8)) : "<span></span>"}
          <div class="stack" style="gap:${cq(1.4)}"><div class="one" style="font-weight:600;font-size:${cq(2.9)}">${esc(t.author.name)}${badge(t, k.badge)}</div>
            <div class="one" style="color:${c.p.muted};font-size:${cq(2.7)}">@${esc(t.author.handle)}</div></div>
          <div class="one" style="color:${c.p.muted};font-size:${cq(2.4)}">${esc(t.date_label)}</div></div>
          ${k.url ? gap(cq(3)) + `<div class="one" style="text-align:right;color:${c.p.muted};font-size:${cq(2.4)}">${esc(t.short_url)}</div>` : ""}</div>`;
      return `<div style="position:absolute;inset:${cq(k.margin)};display:grid;grid-template-rows:1fr auto;row-gap:${cq(8)};color:${k.ink}">${fit("center", body)}${foot}</div>`;
    },
    bg: (k) => k.bg,
  },

  x: {
    title: "X · como la página de un post en x.com",
    tokens: [
      font("Chirp"),
      range("zoom", "Zoom (1 = mismos saltos de línea que x.com)", 1, 0.6, 2.5, 0.05),
      range("margin", "Margen (u)", 8, 0, 20, 0.5),
      toggle("avatar", "Avatar", true), toggle("badge", "Verificado", true),
      toggle("views", "Visualizaciones", true), toggle("stats", "Contadores", true), toggle("dividers", "Líneas de X", false),
    ],
    render(t, k, c) {
      const fg = c.dark ? "#ffffff" : "#000000", fg2 = c.dark ? "#999999" : "#666666";
      const divider = c.dark ? "rgba(255,255,255,.2)" : "rgba(0,0,0,.06)";
      const mediaBorder = c.dark ? "rgba(255,255,255,.04)" : "rgba(0,0,0,.04)";
      const px = (n) => cq(n * (100 - 2 * k.margin) / 566 * k.zoom);
      const w = c.es ? { views: "Visualizaciones", retweets: "Reposts", quotes: "Citas", likes: "Me gusta", bookmarks: "Elementos guardados" }
                     : { views: "Views", retweets: "Reposts", quotes: "Quotes", likes: "Likes", bookmarks: "Bookmarks" };
      const count = (n, word) => `<span style="white-space:nowrap"><b style="color:${fg}">${esc(n)}</b> ${word}</span>`;
      const who = `<div class="stack" style="gap:${px(9)}"><div class="one" style="font-weight:700">${esc(t.author.name)}${badge(t, k.badge)}</div>
          <div class="one" style="color:${fg2}">@${esc(t.author.handle)}</div></div>`;
      const head = k.avatar ? `<div style="display:grid;grid-template-columns:${px(40)} 1fr;column-gap:${px(8)};align-items:center">${avatar(t, px(40))}${who}</div>` : who;
      const cs = t.counts;
      const parts = [[cs.retweets, w.retweets], [cs.quotes, w.quotes], [cs.likes, w.likes], [cs.bookmarks, w.bookmarks]].filter((p) => p[0]);
      const rule = k.dividers ? `<div style="height:${px(1)};background:${divider}"></div>` : "";
      const stats = k.stats && parts.length
        ? gap(px(16)) + rule + (k.dividers ? gap(px(16)) : "") + para(`color:${fg2}`, ".65em", parts.map((p) => count(...p)).join(`<span style="display:inline-block;width:${px(20)}"></span>`)) + (k.dividers ? gap(px(16)) : "") + rule
        : "";
      const views = k.views && cs.views ? ` · ${count(cs.views, w.views)}` : "";
      const body = `<div style="font-size:${px(15)};color:${fg}">${head}${gap(px(18))}
          ${para(`font-size:${px(17)}`, px(11.6), richText(t.segments, "#1d9bf0"))}
          ${t.media.length ? gap(px(16)) + photos(t, { radius: px(16), gap: px(2), stroke: `${px(1)} solid ${mediaBorder}` }) : ""}
          ${gap(px(20))}<div class="one" style="color:${fg2}">${esc(t.date_x_label)}${views}</div>${stats}</div>`;
      return `<div style="position:absolute;inset:${cq(k.margin)};display:flex">${fit("center", body)}</div>`;
    },
    bg: (k, c) => c.dark ? "#000000" : "#ffffff",
  },

  editorial: {
    title: "Editorial · página de revista",
    tokens: [
      font("Inter"),
      range("scale", "Tamaño del texto ×", 1, 0.6, 1.6, 0.05),
      range("margin", "Margen (u)", 10, 2, 20, 0.5),
      choice("weight", "Peso", 500, [400, 500, 600, 700]),
      range("tracking", "Espaciado entre letras (%)", -1.5, -6, 4, 0.5),
      range("leading", "Interlineado (em)", 0.45, 0.1, 1, 0.02),
      choice("position", "Posición del texto", "top", ["top", "center", "bottom"]),
      color("bg", "Fondo", (d) => d ? "#000000" : "#ffffff"),
      color("ink", "Texto", (d) => d ? "#ffffff" : "#000000"),
      toggle("labels", "Etiquetas arriba", true), toggle("badge", "Verificado", true),
    ],
    render(t, k, c) {
      const label = (s) => `<div class="one" style="font-size:${cq(2.2)};letter-spacing:.2em;text-transform:uppercase;color:${c.p.muted}">${esc(s)}</div>`;
      const top = k.labels ? `<div style="display:grid;grid-template-columns:1fr auto">${label("@" + t.author.handle)}${label(t.date_label)}</div>` : "<div></div>";
      const align = { top: "flex-start", center: "center", bottom: "flex-end" }[k.position];
      const body = para(`font-size:${cq(k.scale * sizeFor(t.char_count, [8.5, 7, 5.8, 5, 4.2]))};font-weight:${k.weight};letter-spacing:${k.tracking / 100}em`, `${k.leading}em`, richText(t.segments))
        + (t.media.length ? gap(cq(9)) + photos(t, { gap: cq(0.8), maxRatio: 0.9 }) : "");
      const foot = `<div class="stack" style="gap:${cq(1.8)}"><div class="one" style="font-weight:600;font-size:${cq(3)}">${esc(t.author.name)}${badge(t, k.badge)}</div>
          <div class="one" style="color:${c.p.muted};font-size:${cq(2.4)}">${esc(t.short_url)}</div></div>`;
      return `<div style="position:absolute;inset:${cq(k.margin)};display:grid;grid-template-rows:auto 1fr auto;row-gap:${cq(8)};color:${k.ink}">${top}${fit(align, body)}${foot}</div>`;
    },
    bg: (k) => k.bg,
  },

  mono: {
    title: "Mono · como una hoja impresa",
    tokens: [
      range("scale", "Tamaño del texto ×", 1, 0.6, 1.6, 0.05),
      range("margin", "Margen (u)", 8, 2, 20, 0.5),
      choice("case", "Mayúsculas", "normal", ["normal", "upper"]),
      range("leading", "Interlineado (em)", 0.62, 0.1, 1.2, 0.02),
      color("bg", "Fondo", (d) => d ? "#000000" : "#ffffff"),
      color("ink", "Texto", (d) => d ? "#ffffff" : "#000000"),
      toggle("stats", "Contadores", true), toggle("url", "Enlace x.com", true), toggle("badge", "Verificado", true),
    ],
    render(t, k, c) {
      const cased = (s) => k.case === "upper" ? s.toUpperCase() : s;
      const w = c.es ? ["me gusta", "reposts", "citas"] : ["likes", "reposts", "quotes"];
      const cs = t.counts;
      const stats = [[cs.likes, w[0]], [cs.retweets, w[1]], [cs.quotes, w[2]]].filter((p) => p[0]).map((p) => cased(`${p[0]} ${p[1]}`)).join("  ·  ");
      const head = `<div class="stack" style="gap:${cq(1.8)}"><div class="one" style="font-weight:700">${esc(cased(t.author.name))}${badge(t, k.badge)}</div>
          <div class="one" style="color:${c.p.muted};white-space:pre">${esc(cased("@" + t.author.handle + "  " + t.date_label))}</div></div>`;
      const body = para(`font-size:${cq(k.scale * sizeFor(t.char_count, [6.2, 5, 4.3, 3.7, 3.2]))}`, `${k.leading}em`, richText(t.segments, null, cased))
        + (t.media.length ? gap(cq(9)) + photos(t, { gap: cq(0.8), maxRatio: 0.9 }) : "");
      const foot = `<div class="stack" style="gap:${cq(1.8)};color:${c.p.muted}">${k.stats && stats ? para("white-space:pre-wrap", ".65em", esc(stats)) : ""}${k.url ? `<div class="one">${esc(cased(t.short_url))}</div>` : ""}</div>`;
      return `<div style="position:absolute;inset:${cq(k.margin)};display:grid;grid-template-rows:auto 1fr auto;row-gap:${cq(8)};color:${k.ink};font-family:'JetBrains Mono','Apple Color Emoji',monospace;font-size:${cq(2.6)}">${head}${fit("flex-start", body)}${foot}</div>`;
    },
    bg: (k) => k.bg,
  },
};
