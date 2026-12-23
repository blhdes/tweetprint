// Shared by every style. Rust sends all the data as JSON in `sys.inputs.data`
// (see src/render/view.rs → TemplateData). This file is pasted above each style.
//
// An image has three things at most: the words, the photo, who wrote it.

#let data = json(bytes(sys.inputs.data))
#let t = data.tweets.at(0)
#let dark = data.theme == "dark"

#let W = data.page.width * 1pt
#let H = data.page.height * 1pt
// One "u" is 1% of the page width, so a style keeps its proportions
// on a 1080 px PNG and on an A3 print alike.
#let u = W / 100

// Fixed line edges (Inter's cap height) so a line with an emoji isn't
// taller than the others.
#set text(top-edge: 0.73em, bottom-edge: "baseline", hyphenate: false, lang: data.lang)
// No extra space between Japanese/Chinese and Latin letters or digits
// ("2014年3月3日"), like x.com and the workshop.
#set text(cjk-latin-spacing: none)
// No automatic space between blocks: every gap is an explicit v(…), so the
// workshop (workshop/index.html) can copy the layout exactly.
#set block(spacing: 0pt)
#set par(spacing: 0pt, justify: false)

// Space above and below. Stories get more: Instagram covers the top and
// bottom 250 px of a 1080×1920 image with its own buttons.
#let margin-y(margin) = if H / W > 1.7 { calc.max(margin * u, 0.13 * H) } else { margin * u }

#let ink = if dark { white } else { black }
#let paper = if dark { black } else { white }
#let muted = if dark { luma(62%) } else { luma(40%) }

// Design values. Each style lists its own at the top with a default;
// `--set key=value` (what the workshop writes) overrides them.
#let tok(key, default) = data.tokens.at(key, default: default)
#let tok-color(key, default) = {
  let v = data.tokens.at(key, default: none)
  if v == none { default } else { rgb(v) }
}

// A local-only font from `assets/fonts/local/` (src/fonts.rs), or the
// fallback when it isn't there.
#let font-or(name, fallback) = if name in data.user_fonts { name } else { fallback }

#let avatar(size) = box(width: size, height: size, radius: 50%, clip: true, fill: muted,
  if t.avatar_file != none { image("/" + t.avatar_file, width: size, height: size, fit: "cover") })

// What goes with the author's name, in grey: the @handle and the date.
// `who`: name · handle · both. `date`: off · year · day.
#let details(who, date) = {
  let parts = (if who == "both" { "@" + t.handle }, if date == "year" { t.year }, if date == "day" { t.day })
  parts.filter(p => p != none).join(h(0.6em))
}
#let author(who) = if who == "handle" { "@" + t.handle } else { t.name }

// One line, cut with "…" if it's too long. `write` draws the text it's given.
#let one-line(width, s, write) = context {
  if measure(write(s)).width <= width { return write(s) }
  let letters = s.clusters()
  while letters.len() > 1 and measure(write(letters.join() + "…")).width > width { letters = letters.slice(0, -1) }
  write(letters.join().trim() + "…")
}

// Who wrote it, on one line.
#let signature(width, who, date) = one-line(width, author(who), name => {
  name
  let extra = details(who, date)
  if extra != none { h(0.6em); text(weight: "regular", fill: muted, extra) }
})

// One photo is never cropped: full width, or narrower if it's too tall.
// Two to four share a block with X's arrangement (three = one big, two small).
#let photos(width, max-height, radius: 0pt, gap: 1pt) = {
  let m = t.media.slice(0, calc.min(4, t.media.len()))
  let pic(i, w, h) = image("/" + m.at(i).file, width: w, height: h, fit: "cover")
  if m.len() == 0 { return none }
  if m.len() == 1 {
    let ratio = if m.at(0).width != none and m.at(0).height != none { m.at(0).height / m.at(0).width } else { 0.75 }
    let height = calc.min(width * ratio, max-height)
    return block(clip: true, radius: radius, pic(0, height / ratio, height))
  }
  let height = calc.min(width * 0.62, max-height)
  let (cw, ch) = ((width - gap) / 2, (height - gap) / 2)
  let column(..items) = stack(spacing: gap, ..items)
  block(clip: true, radius: radius, stack(dir: ltr, spacing: gap,
    if m.len() == 4 { column(pic(0, cw, ch), pic(2, cw, ch)) } else { pic(0, cw, height) },
    if m.len() == 4 { column(pic(1, cw, ch), pic(3, cw, ch)) }
    else if m.len() == 3 { column(pic(1, cw, ch), pic(2, cw, ch)) }
    else { pic(1, cw, height) }))
}

// The words, as big as they fit in `width` × `height`, up to `max`. If that
// makes them hard to read (a very long post), they may use all of `room`.
// `font` is how the style writes: (weight, tracking, leading), the last two in em.
#let words(font, width, height, room, max) = {
  let write(size, body) = text(size: size, weight: font.weight, tracking: font.tracking * 1em, body)
  // A long word can't be split, so it has to fit in one line.
  // (Japanese, Chinese and Korean break anywhere: no limit there.)
  let widest = calc.max(0pt, ..t.text.split(regex("\s+|-"))
    .filter(w => w.find(regex("[\u{3000}-\u{9fff}\u{ac00}-\u{d7af}\u{ff00}-\u{ffef}]")) == none)
    .map(w => measure(write(max, w)).width))
  let paragraphs = t.text.split("\n")
  let paragraph(size, w, body) = {
    set par(leading: font.leading * size)
    block(width: w, height: if body == "" { 0.73 * size } else { auto }, write(size, body))
  }
  let all(size, width-of) = stack(spacing: font.leading * size,
    ..paragraphs.map(p => paragraph(size, width-of(p), p)))

  let biggest(max, height) = {
    let fits(size) = measure(all(size, p => width)).height <= height
    if fits(max) { return max }
    // Halve the search each time: 9 tries land within 0.5% of the best size.
    let (low, high) = (0.8 * u, max)
    for _ in range(9) {
      let middle = (low + high) / 2
      if fits(middle) { low = middle } else { high = middle }
    }
    low
  }
  let readable = 3.2 * u
  let limit = if widest > width { max * (width / widest) } else { max }
  let size = biggest(limit, height)
  if size < readable { size = biggest(calc.min(limit, readable), room) }

  // Even lines: each paragraph takes the narrowest width that keeps its
  // number of lines, so the last one never holds a single lonely word.
  all(size, p => {
    let height-at(w) = measure(paragraph(size, w, p)).height
    let tall = height-at(width)
    let (low, high) = (width * 0.4, width)
    for _ in range(9) {
      let middle = (low + high) / 2
      if height-at(middle) > tall { low = middle } else { high = middle }
    }
    high
  })
}

// Words, then photos, inside `width` × `height`. `fill` is how much of that
// height the words may take; the rest stays empty.
#let content(font, width, height, max, fill: 0.62, gap: 6 * u, radius: 0pt) = context {
  let has-words = t.text != ""
  let pics = photos(width, height * if has-words { 0.6 } else { 1 }, radius: radius, gap: 0.6 * u)
  let room = if pics == none { height } else { height - measure(pics).height - gap }
  let body = {
    if has-words { words(font, width, calc.min(room, height * fill), room, max) }
    if has-words and pics != none { v(gap) }
    pics
  }
  // Safety net for the very long posts X allows: shrink the lot to one page.
  let total = measure(block(width: width, body)).height
  if total <= height { body } else { scale(height / total * 100%, reflow: true, origin: top + left, block(width: width, body)) }
}
