// POSTER: big type on a clean page, made to print and hang on a wall.
// Hierarchy from size and weight only; white space does the separating.

#let t = tweets.at(0)

#set page(width: W, height: H, margin: 9 * u, fill: paper)
#set text(font: ("Inter", "Apple Color Emoji"), fill: ink, lang: data.lang, hyphenate: false)

#grid(rows: (1fr, auto), row-gutter: 8 * u,
  align(left + horizon, fit({
    set par(leading: 0.38em, justify: false)
    text(size: size-for(t.char_count, (10 * u, 8 * u, 6.4 * u, 5.4 * u, 4.4 * u)),
      weight: "semibold", tracking: -0.025em, rich-text(t.segments))
    if t.media.len() > 0 {
      v(6 * u)
      photos(t, gap: 0.8 * u, max-ratio: 0.9)
    }
  })),

  grid(columns: (auto, 1fr, auto), column-gutter: 3 * u, align: bottom,
    avatar(t, 8 * u),
    stack(spacing: 1.4 * u,
      text(weight: "semibold", size: 2.9 * u, t.author.name),
      text(fill: muted, size: 2.7 * u, "@" + t.author.handle)),
    align(right, stack(spacing: 1.4 * u,
      text(fill: muted, size: 2.4 * u, t.date_label),
      text(fill: muted, size: 2.4 * u, t.short_url)))),
)
