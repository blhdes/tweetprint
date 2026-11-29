// X: like the post page on x.com. Layout, sizes and colors measured from
// X's web on 29/11/2026 (see the vault note "recursos-oficiales").
// X's own typeface is Chirp. It's used when it's in `assets/fonts/local/`
// (local only, never in git: see the README there); otherwise Inter.
// Sizes are in X's CSS pixels: `px` maps X's 566 px text column to the page.

// Tokens (--set key=value)
#let k-font = tok("font", font-or("Chirp", "Inter"))
#let k-zoom = tok("zoom", 1)              // 1 = same line breaks as x.com
#let k-margin = tok("margin", 8)          // space around the post, in u
#let k-avatar = tok("avatar", true)
#let k-badge = tok("badge", true)
#let k-views = tok("views", true)         // "· 1,2 M Visualizaciones" after the date
#let k-stats = tok("stats", true)         // reposts, quotes, likes, bookmarks
#let k-dividers = tok("dividers", false)  // X's thin lines around the stats

#let t = tweets.at(0)
#let fg = if dark { white } else { black }                      // --x-fg-primary
#let fg2 = if dark { rgb("#999999") } else { rgb("#666666") }   // --x-fg-secondary
#let blue = rgb("#1d9bf0")                                      // --x-blue-500
#let divider = if dark { white.transparentize(80%) } else { black.transparentize(94%) }
#let media-border = if dark { white.transparentize(96%) } else { black.transparentize(96%) }

#let px = (W - 2 * k-margin * u) / 566 * k-zoom
#let words = if es {
  (views: "Visualizaciones", retweets: "Reposts", quotes: "Citas", likes: "Me gusta", bookmarks: "Elementos guardados")
} else {
  (views: "Views", retweets: "Reposts", quotes: "Quotes", likes: "Likes", bookmarks: "Bookmarks")
}

#set page(width: W, height: H, margin: k-margin * u, fill: if dark { black } else { white })
#set text(font: (k-font, "Inter", "Apple Color Emoji"), fill: fg, size: 15 * px, lang: data.lang, hyphenate: false)

#let count(n, word) = box[#text(weight: "bold", fill: fg, n) #text(fill: fg2, word)]
#let rule = if k-dividers { line(length: 100%, stroke: px + divider) }

#align(left + horizon, fit({
  // Header: 40 px avatar, name over @handle (20 px lines).
  let who = stack(spacing: 9 * px,
    text(weight: "bold", name-line(t, k-badge)),
    text(fill: fg2, "@" + t.author.handle))
  if k-avatar {
    grid(columns: (40 * px, 1fr), column-gutter: 8 * px, align: horizon, avatar(t, 40 * px), who)
  } else { who }

  // Text: 17 px on 24 px lines, 12 px below the header.
  v(18 * px)
  {
    set par(leading: 11.6 * px)
    text(size: 17 * px, rich-text(t.segments, link-fill: blue))
  }

  // Photos: 16 px corners and a faint frame.
  if t.media.len() > 0 {
    v(16 * px)
    photos(t, radius: 16 * px, gap: 2 * px, stroke: px + media-border)
  }

  // Date row, 16 px below.
  v(20 * px)
  text(fill: fg2, {
    t.date_x_label
    if k-views and t.counts.views != none [ · #count(t.counts.views, words.views)]
  })

  // Stats row.
  let c = t.counts
  let parts = (
    (c.retweets, words.retweets), (c.quotes, words.quotes),
    (c.likes, words.likes), (c.bookmarks, words.bookmarks),
  ).filter(p => p.at(0) != none)
  if k-stats and parts.len() > 0 {
    v(16 * px)
    rule
    v(if k-dividers { 16 * px } else { 0pt })
    parts.map(p => count(..p)).join(h(20 * px))
    v(if k-dividers { 16 * px } else { 0pt })
    rule
  }
}))
