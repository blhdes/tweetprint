// Style workshop: shared helpers. Mirrors templates/common.typ.
// Sizes are in u (1% of the page width), written as cqw in the HTML.
"use strict";

const esc = (s) => String(s).replace(/[&<>"]/g, (c) => ({ "&": "&amp;", "<": "&lt;", ">": "&gt;", '"': "&quot;" }[c]));
const cq = (n) => `${n}cqw`;
const gap = (n) => `<div style="height:${cq(n)}"></div>`;
const palette = (dark) => dark ? { ink: "#ffffff", paper: "#000000", muted: "#9e9e9e" } : { ink: "#000000", paper: "#ffffff", muted: "#666666" };

// Stories get more space above and below: Instagram's buttons go there.
const marginY = (margin, H) => H / 100 > 1.7 ? Math.max(margin, 0.13 * H) : margin;

const avatar = (t, size) => t.avatar_file
  ? `<img class="av" src="${esc(t.avatar_file)}" style="width:${cq(size)};height:${cq(size)}">`
  : `<div class="av" style="width:${cq(size)};height:${cq(size)}"></div>`;

const author = (t, who) => who === "handle" ? `@${t.handle}` : t.name;
function details(t, who, date) {
  const parts = [who === "both" && `@${t.handle}`, date === "year" && t.year, date === "day" && t.day];
  return parts.filter(Boolean).map(esc).join(`<span style="margin-left:.6em"></span>`);
}
function signature(t, who, date, muted) {
  const extra = details(t, who, date);
  return `<div class="one" style="display:flex"><span class="cut">${esc(author(t, who))}</span>${
    extra ? `<span style="margin-left:.6em;font-weight:400;color:${muted}">${extra}</span>` : ""}</div>`;
}

// One photo is never cropped; two to four share a block like on X.
// Returns { html, height } with the height in u.
function photos(t, width, maxHeight, radius, space) {
  const m = t.media.slice(0, 4);
  if (!m.length) return null;
  const img = (i, w, h) => `<img src="${esc(m[i].file)}" style="width:${cq(w)};height:${cq(h)}">`;
  const box = (html) => `<div class="photos" style="width:fit-content;gap:${cq(space)};border-radius:${cq(radius)}">${html}</div>`;
  if (m.length === 1) {
    const ratio = m[0].width && m[0].height ? m[0].height / m[0].width : 0.75;
    const height = Math.min(width * ratio, maxHeight);
    return { html: box(img(0, height / ratio, height)), height };
  }
  const height = Math.min(width * 0.62, maxHeight);
  const cw = (width - space) / 2, ch = (height - space) / 2;
  const column = (a, b) => `<div style="display:grid;gap:${cq(space)}">${img(a, cw, ch)}${img(b, cw, ch)}</div>`;
  const left = m.length === 4 ? column(0, 2) : img(0, cw, height);
  const right = m.length === 4 ? column(1, 3) : m.length === 3 ? column(1, 2) : img(1, cw, height);
  return { html: box(left + right), height };
}

// Words, then photos, inside width × height. The words get their size in
// fitWords(), once the browser can measure them.
function content(t, font, width, height, max, { fill = 0.62, space = 6, radius = 0 } = {}) {
  const pics = photos(t, width, height * (t.text ? 0.6 : 1), radius, 0.6);
  const room = pics ? height - pics.height - space : height;
  const L = font.leading;
  const words = !t.text ? "" : `<div class="words" data-width="${width}" data-height="${Math.min(room, height * fill)}" data-room="${room}" data-max="${max}"
      style="gap:${L}em;font-weight:${font.weight};letter-spacing:${font.tracking}em;line-height:${0.73 + L}em">${
    t.text.split("\n").map((p) => p ? `<div style="margin:${-L / 2}em 0">${esc(p)}</div>` : `<div style="height:.73em"></div>`).join("")}</div>`;
  return `<div>${words}${words && pics ? gap(space) : ""}${pics ? pics.html : ""}</div>`;
}

// The same search as `words` in common.typ: biggest size that fits, then
// each paragraph as narrow as it can be without adding lines.
function fitWords(el) {
  const u = el.closest(".page").clientWidth / 100;
  const [width, height, room, max] = ["width", "height", "room", "max"].map((k) => Number(el.dataset[k]) * u);
  const readable = 3.2 * u;
  const setSize = (px) => { el.style.fontSize = `${px}px`; };

  setSize(max);
  el.style.width = "min-content";
  const widest = el.getBoundingClientRect().width;
  el.style.width = `${width}px`;

  const biggest = (top, tall) => {
    const fits = (px) => { setSize(px); return el.getBoundingClientRect().height <= tall + 0.01; };
    if (fits(top)) return top;
    let low = 0.8 * u, high = top;
    for (let i = 0; i < 9; i++) { const mid = (low + high) / 2; if (fits(mid)) low = mid; else high = mid; }
    return low;
  };
  const limit = widest > width ? max * width / widest : max;
  let size = biggest(limit, height);
  if (size < readable) size = biggest(Math.min(limit, readable), room);
  setSize(size);

  for (const p of el.children) {
    const tall = p.offsetHeight;
    let low = width * 0.4, high = width;
    for (let i = 0; i < 9; i++) {
      const mid = (low + high) / 2;
      p.style.width = `${mid}px`;
      if (p.offsetHeight > tall) low = mid; else high = mid;
    }
    p.style.width = `${high}px`;
  }
}
