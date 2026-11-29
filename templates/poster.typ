// POSTER: big type on a clean page, made to print and hang on a wall.
// Hierarchy from size and weight only; white space does the separating.

// Tokens (--set key=value). Sizes in u = 1% of the page width.
#let k-font = tok("font", "Inter")   // Inter, or a font from assets/fonts/local/ (e.g. Chirp)
#let k-scale = tok("scale", 1)          // text size ×
#let k-margin = tok("margin", 9)
#let k-weight = tok("weight", 600)      // 400 regular · 500 medium · 600 semibold · 700 bold
#let k-tracking = tok("tracking", -2.5) // letter spacing, in % of the size
#let k-leading = tok("leading", 0.38)   // space between lines, in em
#let k-bg = tok-color("bg", paper)
#let k-ink = tok-color("ink", ink)
#let k-avatar = tok("avatar", true)
#let k-badge = tok("badge", true)
#let k-url = tok("url", true)           // x.com/… link in the footer

#let t = tweets.at(0)

#set page(width: W, height: H, margin: k-margin * u, fill: k-bg)
#set text(font: (k-font, "Inter", "Apple Color Emoji"), fill: k-ink, lang: data.lang, hyphenate: false)

#grid(rows: (1fr, auto), row-gutter: 8 * u,
  align(left + horizon, fit({
    set par(leading: k-leading * 1em, justify: false)
    text(size: k-scale * size-for(t.char_count, (10 * u, 8 * u, 6.4 * u, 5.4 * u, 4.4 * u)),
      weight: k-weight, tracking: k-tracking * 0.01em, rich-text(t.segments))
    if t.media.len() > 0 {
      v(9 * u)
      photos(t, gap: 0.8 * u, max-ratio: 0.9)
    }
  })),

  {
    grid(columns: (auto, 1fr, auto), column-gutter: if k-avatar { 3 * u } else { 0pt }, align: bottom,
      if k-avatar { avatar(t, 8 * u) },
      stack(spacing: 1.4 * u,
        text(weight: "semibold", size: 2.9 * u, name-line(t, k-badge)),
        text(fill: muted, size: 2.7 * u, "@" + t.author.handle)),
      text(fill: muted, size: 2.4 * u, t.date_label))
    // The link gets its own line: it's long and would squeeze the name.
    if k-url {
      v(3 * u)
      align(right, text(fill: muted, size: 2.4 * u, t.short_url))
    }
  },
)
