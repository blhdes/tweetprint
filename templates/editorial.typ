// EDITORIAL: a magazine page. Small uppercase labels, large text, lots of air.
// Same rules as Ale's own design: pure white/black, Inter only, hierarchy
// from size and weight, no lines.

// Tokens (--set key=value). Sizes in u = 1% of the page width.
#let k-font = tok("font", "Inter")   // Inter, or a font from assets/fonts/local/ (e.g. Chirp)
#let k-scale = tok("scale", 1)            // text size ×
#let k-margin = tok("margin", 10)
#let k-weight = tok("weight", 500)        // 400 · 500 · 600 · 700
#let k-tracking = tok("tracking", -1.5)   // letter spacing, in % of the size
#let k-leading = tok("leading", 0.45)     // space between lines, in em
#let k-position = tok("position", "top")  // top · center · bottom
#let k-labels = tok("labels", true)       // small uppercase labels at the top
#let k-badge = tok("badge", true)
#let k-bg = tok-color("bg", paper)
#let k-ink = tok-color("ink", ink)

#let t = tweets.at(0)
#let label(body) = text(size: 2.2 * u, tracking: 0.2em, fill: muted, upper(body))
#let place-text = if k-position == "center" { horizon } else if k-position == "bottom" { bottom } else { top }

#set page(width: W, height: H, margin: k-margin * u, fill: k-bg)
#set text(font: (k-font, "Inter", "Apple Color Emoji"), fill: k-ink, lang: data.lang, hyphenate: false)

#grid(rows: (auto, 1fr, auto), row-gutter: 8 * u,
  if k-labels {
    grid(columns: (1fr, auto), label("@" + t.author.handle), label(t.date_label))
  },

  align(left + place-text, fit({
    set par(leading: k-leading * 1em, justify: false)
    text(size: k-scale * size-for(t.char_count, (8.5 * u, 7 * u, 5.8 * u, 5 * u, 4.2 * u)),
      weight: k-weight, tracking: k-tracking * 0.01em, rich-text(t.segments))
    if t.media.len() > 0 {
      v(9 * u)
      photos(t, gap: 0.8 * u, max-ratio: 0.9)
    }
  })),

  stack(spacing: 1.8 * u,
    text(weight: "semibold", size: 3 * u, name-line(t, k-badge)),
    text(fill: muted, size: 2.4 * u, t.short_url)),
)
