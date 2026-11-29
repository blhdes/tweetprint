// Style workshop: shared helpers. Mirrors templates/common.typ.
"use strict";

const esc = (s) => String(s).replace(/[&<>"]/g, (c) => ({ "&": "&amp;", "<": "&lt;", ">": "&gt;", '"': "&quot;" }[c]));
const cq = (n) => `${n}cqw`;
const sizeFor = (n, sizes) => n < 60 ? sizes[0] : n < 120 ? sizes[1] : n < 200 ? sizes[2] : n < 300 ? sizes[3] : sizes[4];

function richText(segments, linkColor, transform = (s) => s) {
  return segments.map((s) => {
    const html = esc(transform(s.text)).replace(/\n/g, "<br>");
    return s.kind === "text" || !linkColor ? html : `<span style="color:${linkColor}">${html}</span>`;
  }).join("");
}
function avatar(t, size, on = true) {
  if (!on) return "";
  const src = t.author.avatar_file;
  return src ? `<img class="av" src="${esc(src)}" style="width:${size};height:${size}">`
             : `<div class="av" style="width:${size};height:${size}"></div>`;
}
function badge(t, on) {
  const kind = t.author.verified;
  return on && kind ? `<img class="badge" src="../assets/badges/${kind}.svg" alt="">` : "";
}
function photos(t, { radius = "0", gap = "0", maxRatio = 1.25, stroke = "" } = {}) {
  const media = t.media.filter((m) => m.file);
  if (!media.length) return "";
  const frame = `border-radius:${radius};${stroke ? `outline:${stroke};outline-offset:-1px;` : ""}`;
  if (media.length === 1) {
    const m = media[0];
    const ratio = Math.min(m.width && m.height ? m.height / m.width : 0.75, maxRatio);
    return `<div class="photos" style="${frame}aspect-ratio:${1 / ratio}"><img src="${esc(m.file)}"></div>`;
  }
  const rows = media.length === 2 ? 1 : 2;
  const cellRatio = media.length === 2 ? 1.2 : 0.62;
  return `<div class="photos" style="${frame}grid-template-columns:1fr 1fr;gap:${gap};aspect-ratio:${2 / (cellRatio * rows)}">${
    media.slice(0, 4).map((m) => `<img src="${esc(m.file)}">`).join("")}</div>`;
}
// A text block whose lines measure like Typst: cap height to baseline, plus leading.
const para = (style, leadingEm, html) =>
  `<div style="${style};line-height:calc(.73em + ${leadingEm});margin:calc(${leadingEm} / -2) 0">${html}</div>`;
const gap = (n) => `<div style="height:${n}"></div>`;
const fit = (align, body) => `<div class="fitwrap" style="align-items:${align}"><div class="fitbody">${body}</div></div>`;

function palette(dark) {
  return dark ? { ink: "#ffffff", paper: "#000000", muted: "#9e9e9e" } : { ink: "#000000", paper: "#ffffff", muted: "#666666" };
}
