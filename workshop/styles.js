// Style workshop: one entry per style. Mirrors templates/<name>.typ;
// token names and defaults must match each template's `tok(...)` lines.
// (`bg` and `ink` are only on the command line: here the theme decides.)
"use strict";

const range = (key, label, def, min, max, step) => ({ key, label, type: "range", def, min, max, step });
const toggle = (key, label, def) => ({ key, label, type: "toggle", def });
const choice = (key, label, def, options) => ({ key, label, type: "select", def, options });
// Inter, plus the fonts in assets/fonts/local/ (window.USER_FONTS, from samples.js).
const USER_FONTS = window.USER_FONTS || [];
const font = (def) => choice("font", "Fuente", USER_FONTS.includes(def) ? def : "Inter", ["Inter", ...USER_FONTS]);

const fill = range("fill", "Alto que puede ocupar el texto", 0.62, 0.3, 1, 0.02);
const who = (def) => choice("author", "Autor", def, ["name", "handle", "both"]);
const date = choice("date", "Fecha", "off", ["off", "year", "day"]);
const position = choice("position", "Posición del texto", "top", ["top", "center", "bottom"]);

// Words at the top (or center/bottom), signature at the foot: poster and mono.
function page(t, k, c, type, foot, footStyle) {
  const width = 100 - 2 * k.margin, my = marginY(k.margin, c.H), footGap = 8;
  const align = { top: "start", center: "center", bottom: "end" }[k.position];
  return `<div style="position:absolute;inset:${cq(my)} ${cq(k.margin)};display:grid;grid-template-rows:1fr auto;row-gap:${cq(footGap)}">
      <div style="align-self:${align}">${content(t, type, width, c.H - 2 * my - footGap - 0.73 * foot, k.size, { fill: k.fill })}</div>
      <div style="font-size:${cq(foot)};min-width:0;${footStyle}">${signature(t, k.author, k.date, c.p.muted)}</div></div>`;
}

const STYLES = {
  classic: {
    title: "Classic · se reconoce como un tweet",
    tokens: [
      font("Chirp"),
      range("size", "Tamaño máximo del texto (u)", 6.4, 3, 12, 0.1),
      fill,
      range("margin", "Margen (u)", 10, 2, 20, 0.5),
      range("leading", "Interlineado (em)", 0.5, 0.1, 1, 0.02),
      toggle("avatar", "Avatar", true),
      who("both"), date,
      range("radius", "Esquinas de la foto (u)", 2, 0, 8, 0.25),
    ],
    render(t, k, c) {
      const width = 100 - 2 * k.margin, my = marginY(k.margin, c.H), head = 9, headGap = 6;
      const extra = details(t, k.author, k.date);
      return `<div style="position:absolute;inset:${cq(my)} ${cq(k.margin)};display:flex;flex-direction:column;justify-content:center">
          <div style="display:flex;align-items:center;gap:${cq(2.6)};height:${cq(head)}">${k.avatar ? avatar(t, head) : ""}
            <div style="display:grid;gap:${cq(1.5)};min-width:0">
              <div class="one cut" style="font-weight:700;font-size:${cq(3.4)}">${esc(author(t, k.author))}</div>
              ${extra ? `<div class="one" style="color:${c.p.muted};font-size:${cq(3.1)}">${extra}</div>` : ""}</div></div>
          ${gap(headGap)}
          ${content(t, { weight: 400, tracking: 0, leading: k.leading }, width, c.H - 2 * my - head - headGap, k.size, { fill: k.fill, space: 5, radius: k.radius })}</div>`;
    },
  },

  poster: {
    title: "Poster · solo las palabras",
    tokens: [
      font("Inter"),
      range("size", "Tamaño máximo del texto (u)", 12, 4, 24, 0.25),
      fill,
      range("margin", "Margen (u)", 9, 2, 20, 0.5),
      choice("weight", "Peso", 600, [400, 500, 600, 700]),
      range("tracking", "Espaciado entre letras (%)", -2.5, -6, 4, 0.5),
      range("leading", "Interlineado (em)", 0.4, 0.1, 1, 0.02),
      position, who("handle"), date,
    ],
    render: (t, k, c) => page(t, k, c, { weight: k.weight, tracking: k.tracking / 100, leading: k.leading }, 2.8, "font-weight:500"),
  },

  mono: {
    title: "Mono · como una hoja impresa",
    fontFamily: "JetBrains Mono",
    tokens: [
      range("size", "Tamaño máximo del texto (u)", 6, 3, 14, 0.1),
      fill,
      range("margin", "Margen (u)", 9, 2, 20, 0.5),
      range("leading", "Interlineado (em)", 0.62, 0.1, 1.2, 0.02),
      position, who("handle"), date,
    ],
    render: (t, k, c) => page(t, k, c, { weight: 400, tracking: 0, leading: k.leading }, 2.6, `color:${c.p.muted}`),
  },
};
