// POSTER: only the words, big, on a clean page. Made to hang on a wall.
// Hierarchy from size and weight only; white space does the separating.

// Tokens (--set key=value). Sizes in u = 1% of the page width.
#let k-font = tok("font", "Inter")      // Inter, or a font from assets/fonts/local/
#let k-size = tok("size", 12)           // biggest text size; long tweets go smaller
#let k-fill = tok("fill", 0.62)         // how much of the height the words may take
#let k-margin = tok("margin", 9)
#let k-weight = tok("weight", 600)      // 400 regular · 500 medium · 600 semibold · 700 bold
#let k-tracking = tok("tracking", -2.5) // letter spacing, in % of the size
#let k-leading = tok("leading", 0.4)    // space between lines, in em
#let k-position = tok("position", "top") // top · center · bottom
#let k-author = tok("author", "handle") // name · handle · both
#let k-date = tok("date", "off")        // off · year · day
#let k-bg = tok-color("bg", paper)
#let k-ink = tok-color("ink", ink)

#set page(width: W, height: H, margin: (x: k-margin * u, y: margin-y(k-margin)), fill: k-bg)
#set text(font: (k-font, "Inter", ..data.extra_fonts), fill: k-ink)

#let foot = 2.8 * u      // size of the signature
#let foot-gap = 8 * u
#let width = W - 2 * k-margin * u
#let place-words = if k-position == "center" { horizon } else if k-position == "bottom" { bottom } else { top }

#grid(rows: (1fr, auto), row-gutter: foot-gap,
  align(left + place-words,
    content((weight: k-weight, tracking: k-tracking / 100, leading: k-leading),
      width, H - 2 * margin-y(k-margin) - foot-gap - 0.73 * foot, k-size * u, fill: k-fill)),
  text(size: foot, weight: 500, signature(width, k-author, k-date)))
