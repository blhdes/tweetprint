// CLASSIC: still looks like a tweet. Avatar and name, then the words.

// Tokens (--set key=value). Sizes in u = 1% of the page width.
#let k-font = tok("font", font-or("Chirp", "Inter"))  // X's own font if it's in assets/fonts/local/
#let k-size = tok("size", 6.4)        // biggest text size; long tweets go smaller
#let k-fill = tok("fill", 0.62)       // how much of the height the words may take
#let k-margin = tok("margin", 10)
#let k-leading = tok("leading", 0.5)  // space between lines, in em
#let k-avatar = tok("avatar", true)
#let k-author = tok("author", "both") // name · handle · both
#let k-date = tok("date", "off")      // off · year · day
#let k-radius = tok("radius", 2)      // photo corners
#let k-bg = tok-color("bg", paper)
#let k-ink = tok-color("ink", ink)

#set page(width: W, height: H, margin: (x: k-margin * u, y: margin-y(k-margin)), fill: k-bg)
#set text(font: (k-font, "Inter", ..data.extra_fonts), fill: k-ink)

#let head = 9 * u      // height of the avatar row
#let head-gap = 6 * u
#let head-gutter = 2.6 * u

#let width = W - 2 * k-margin * u

#align(left + horizon, {
  // The name, with the @handle and the date under it.
  let extra = details(k-author, k-date)
  let who = stack(spacing: 1.5 * u,
    one-line(if k-avatar { width - head - head-gutter } else { width }, author(k-author),
      name => text(weight: "bold", size: 3.4 * u, name)),
    ..if extra != none { (text(fill: muted, size: 3.1 * u, extra),) })
  if k-avatar {
    grid(columns: (head, 1fr), rows: head, column-gutter: head-gutter, align: horizon, avatar(head), who)
  } else { block(height: head, align(horizon, who)) }
  v(head-gap)

  content((weight: 400, tracking: 0, leading: k-leading),
    width, H - 2 * margin-y(k-margin) - head - head-gap, k-size * u,
    fill: k-fill, gap: 5 * u, radius: k-radius * u)
})
