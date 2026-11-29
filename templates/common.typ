// Shared by every style. Rust sends all the data as JSON in `sys.inputs.data`
// (see src/render/view.rs → TemplateData). This file is pasted above each style.

#let data = json(bytes(sys.inputs.data))
#let tweets = data.tweets
#let dark = data.theme == "dark"

#let W = data.page.width * 1pt
#let H = data.page.height * 1pt
// One "u" is 1% of the page width, so a style keeps its proportions
// on a 1080 px PNG and on an A3 print alike.
#let u = W / 100

// Fixed line edges (Inter's cap height) so a line with an emoji isn't
// taller than the others.
#set text(top-edge: 0.73em, bottom-edge: "baseline")
// No extra space between Japanese/Chinese and Latin letters or digits
// ("250万", "2014年3月3日"), like x.com and the workshop.
#set text(cjk-latin-spacing: none)
// No automatic space between blocks: every gap is an explicit v(…), so the
// workshop (workshop/index.html) can copy the layout exactly.
#set block(spacing: 0pt)
#set par(spacing: 0pt)

#let ink = if dark { white } else { black }
#let paper = if dark { black } else { white }
#let muted = if dark { luma(62%) } else { luma(40%) }

// Words next to the counts, in the export's language (src/labels/words.rs):
// `words.likes` = "Me gusta", `words-lower.likes` = "me gusta".
#let words = data.words
#let words-lower = data.words_lower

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

// X's official badge (assets/badges), only when X says the account is verified.
#let verified(t) = t.author.at("verified", default: none)
#let badge(t, height: 1.15em) = {
  if verified(t) == none { return none }
  h(0.22em)
  box(baseline: 0.2em, image(sys.inputs.badges.at(verified(t)), format: "svg", height: height))
}
// The author's name, with the badge after it if `show-badge`.
#let name-line(t, show-badge) = { t.author.name; if show-badge { badge(t) } }

// Plain text keeps its line breaks.
#let with-breaks(s) = {
  for (i, line) in s.split("\n").enumerate() {
    if i > 0 { linebreak() }
    line
  }
}

// The tweet text. Links, @mentions and #hashtags get `link-fill` if given.
#let rich-text(segments, link-fill: none) = {
  for s in segments {
    if s.kind == "text" or link-fill == none {
      with-breaks(s.text)
    } else {
      text(fill: link-fill, s.text)
    }
  }
}

#let avatar(t, size) = {
  if t.author.avatar_file == none {
    return box(width: size, height: size, radius: 50%, fill: muted)
  }
  box(width: size, height: size, radius: 50%, clip: true,
    image("/" + t.author.avatar_file, width: size, height: size, fit: "cover"))
}

// One photo keeps its shape (capped so tall ones don't eat the page);
// two to four go in a grid like on X.
#let photos(t, radius: 0pt, gap: 1pt, max-ratio: 1.25, stroke: none) = {
  let media = t.media.filter(m => m.file != none)
  if media.len() == 0 { return none }
  if media.len() == 1 {
    let m = media.at(0)
    return layout(size => {
      let ratio = if m.width != none and m.height != none { m.height / m.width } else { 0.75 }
      block(clip: true, radius: radius, stroke: stroke,
        image("/" + m.file, width: size.width, height: size.width * calc.min(ratio, max-ratio), fit: "cover"))
    })
  }
  layout(size => {
    let cell = (size.width - gap) / 2
    let cell-h = if media.len() == 2 { cell * 1.2 } else { cell * 0.62 }
    block(clip: true, radius: radius, stroke: stroke,
      grid(columns: (1fr, 1fr), gutter: gap,
        ..media.slice(0, calc.min(4, media.len())).map(m =>
          image("/" + m.file, width: 100%, height: cell-h, fit: "cover"))))
  })
}

// Shrinks the design if it doesn't fit, so every export is one page.
// The width is fixed before measuring so the shrunk version keeps exactly
// the same layout (otherwise text and photos reflow and overflow again).
#let fit(body) = layout(size => {
  let fixed = block(width: size.width, body)
  let m = measure(fixed)
  if m.height <= size.height { fixed } else {
    scale((size.height / m.height) * 100%, reflow: true, origin: top + left, fixed)
  }
})

// Bigger type for shorter tweets.
#let size-for(n, sizes) = {
  let (tiny, short, medium, long, very-long) = sizes
  if n < 60 { tiny } else if n < 120 { short } else if n < 200 { medium } else if n < 300 { long } else { very-long }
}
