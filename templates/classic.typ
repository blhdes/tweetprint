// CLASSIC: the tweet as a card on a soft background.

// Tokens (--set key=value). Sizes in u = 1% of the page width.
#let k-font = tok("font", "Inter")   // Inter, or a font from assets/fonts/local/ (e.g. Chirp)
#let k-scale = tok("scale", 1)        // text size ×
#let k-margin = tok("margin", 6)      // space around the card
#let k-padding = tok("padding", 6)    // space inside the card
#let k-radius = tok("radius", 3)      // card corners
#let k-bg = tok-color("bg", if dark { black } else { luma(94%) })
#let k-card = tok-color("card", if dark { rgb("#16181c") } else { white })
#let k-accent = tok-color("accent", rgb("#1d9bf0"))   // links, @, #
#let k-avatar = tok("avatar", true)
#let k-badge = tok("badge", true)
#let k-stats = tok("stats", true)     // likes next to the date

#let t = tweets.at(0)
#let grey = if dark { rgb("#71767b") } else { rgb("#536471") }

#set page(width: W, height: H, margin: k-margin * u, fill: k-bg)
#set text(font: (k-font, "Inter", "Apple Color Emoji"), fill: ink, lang: data.lang, hyphenate: false)
#set par(leading: 0.5em, justify: false)

#align(center + horizon, fit(block(width: 100%, fill: k-card, radius: k-radius * u, inset: k-padding * u, {
  set align(left)

  let who = stack(spacing: 1.6 * u,
    text(weight: "bold", size: 3.8 * u, name-line(t, k-badge)),
    text(fill: grey, size: 3.5 * u, "@" + t.author.handle))
  if k-avatar {
    grid(columns: (auto, 1fr), column-gutter: 3 * u, align: horizon, avatar(t, 11 * u), who)
  } else { who }

  v(8 * u)
  text(size: k-scale * size-for(t.char_count, (6 * u, 5.2 * u, 4.6 * u, 4.1 * u, 3.6 * u)),
    rich-text(t.segments, link-fill: k-accent))

  if t.media.len() > 0 {
    v(6 * u)
    photos(t, radius: 2.5 * u, gap: 0.6 * u)
  }

  v(7 * u)
  text(fill: grey, size: 3.2 * u, {
    t.date_label
    if k-stats and t.counts.likes != none [ #h(2 * u) *#text(fill: ink, t.counts.likes)* #words.likes]
  })
})))
