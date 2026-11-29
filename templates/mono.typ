// MONO: monospaced, like a printout.

// Tokens (--set key=value). Sizes in u = 1% of the page width.
#let k-scale = tok("scale", 1)          // text size ×
#let k-margin = tok("margin", 8)
#let k-case = tok("case", "normal")     // normal · upper
#let k-leading = tok("leading", 0.62)   // space between lines, in em
#let k-stats = tok("stats", true)
#let k-url = tok("url", true)
#let k-badge = tok("badge", true)
#let k-bg = tok-color("bg", paper)
#let k-ink = tok-color("ink", ink)

#let t = tweets.at(0)
#let cased(s) = if k-case == "upper" { upper(s) } else { s }
#let segments = t.segments.map(s => (kind: s.kind, text: cased(s.text)))
#let small = 2.6 * u

#set page(width: W, height: H, margin: k-margin * u, fill: k-bg)
#set text(font: ("JetBrains Mono", "Apple Color Emoji"), fill: k-ink, size: small, lang: data.lang, hyphenate: false)

#let stats = {
  let c = t.counts
  let words = if es { (likes: "me gusta", retweets: "reposts", quotes: "citas") } else { (likes: "likes", retweets: "reposts", quotes: "quotes") }
  ((c.likes, words.likes), (c.retweets, words.retweets), (c.quotes, words.quotes))
    .filter(p => p.at(0) != none)
    .map(p => cased(p.at(0) + " " + p.at(1)))
    .join("  ·  ")
}

#grid(rows: (auto, 1fr, auto), row-gutter: 8 * u,
  stack(spacing: 1.8 * u,
    text(weight: "bold", { cased(t.author.name); if k-badge { badge(t) } }),
    text(fill: muted, cased("@" + t.author.handle + "  " + t.date_label))),

  align(left + top, fit({
    set par(leading: k-leading * 1em, justify: false)
    text(size: k-scale * size-for(t.char_count, (6.2 * u, 5 * u, 4.3 * u, 3.7 * u, 3.2 * u)), rich-text(segments))
    if t.media.len() > 0 {
      v(9 * u)
      photos(t, gap: 0.8 * u, max-ratio: 0.9)
    }
  })),

  stack(spacing: 1.8 * u,
    if k-stats and stats != none { text(fill: muted, stats) },
    if k-url { text(fill: muted, cased(t.short_url)) }),
)
