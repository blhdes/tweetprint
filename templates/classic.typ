// CLASSIC: the tweet as a card, close to how X shows it.

#let t = tweets.at(0)
#let card = if dark { rgb("#16181c") } else { white }
#let grey = if dark { rgb("#71767b") } else { rgb("#536471") }
#let blue = rgb("#1d9bf0")

#set page(width: W, height: H, margin: 6 * u, fill: if dark { black } else { luma(94%) })
#set text(font: ("Inter", "Apple Color Emoji"), fill: ink, lang: data.lang, hyphenate: false)
#set par(leading: 0.5em, justify: false)

#align(center + horizon, fit(block(width: 100%, fill: card, radius: 3 * u, inset: 6 * u, {
  set align(left)

  grid(columns: (auto, 1fr), column-gutter: 3 * u, align: horizon,
    avatar(t, 11 * u),
    stack(spacing: 1.6 * u,
      text(weight: "bold", size: 3.8 * u, t.author.name),
      text(fill: grey, size: 3.5 * u, "@" + t.author.handle)))

  v(4.5 * u)
  text(size: size-for(t.char_count, (6 * u, 5.2 * u, 4.6 * u, 4.1 * u, 3.6 * u)),
    rich-text(t.segments, link-fill: blue))

  if t.media.len() > 0 {
    v(4 * u)
    photos(t, radius: 2.5 * u, gap: 0.6 * u)
  }

  v(4.5 * u)
  text(fill: grey, size: 3.2 * u, {
    t.date_label
    if t.likes_label != none [ #h(2 * u) *#text(fill: ink, t.likes_label)* #likes-word]
  })
})))
