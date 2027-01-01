// The wall that can be pinched: how each post is drawn, where each one goes with each number
// of columns, and what moves between one and the next. Measures in points of a 402 wide
// iPhone: WallGrid.swift, PostCanvas.swift and StripCanvas.swift. Used by wall.js.
"use strict";
const SCREEN = 402, TALL = 874, CLOCK = 54;
const mix = (a, b, t) => a + (b - a) * t;
const clamp = (n, low, high) => Math.min(high, Math.max(low, n));

// ---------- One post ----------
const PostView = (() => {
  /// Margin, biggest letter and how each one writes: PostStyle.swift.
  const TYPE = {
    classic: { margin: 10, max: 6.4, weight: 400, tracking: 0, leading: .5, family: "system-ui,-apple-system", feed: [1, .62] },
    poster: { margin: 9, max: 12, weight: 600, tracking: -.025, leading: .4, family: "Inter", feed: [1.5, .42] },
    mono: { margin: 9, max: 6, weight: 400, tracking: 0, leading: .62, family: "'JetBrains Mono'", feed: [.94, .72] },
  };
  /// The size of the text in Settings, «Mediano», and the smallest letter: Look.swift.
  const MEDIUM = .8, READABLE = 3.2;
  const kept = new Map(), ruler = document.createElement("div");
  ruler.style.cssText = `position:absolute;left:-9999px;top:0;width:${SCREEN}px;visibility:hidden`;
  ruler.setAttribute("aria-hidden", "true");
  document.body.append(ruler);

  const user = (post) => (post.isInstagram ? "" : "@") + post.handle;
  const line = (text, css) => `<div class="one cut" style="${css}">${esc(text)}</div>`;
  const author = {
    classic: (post, p) => `<div class="who" style="gap:${cq(2.6)};height:${cq(9)}">${avatar({ avatar_file: post.face }, 9)}<div style="display:grid;gap:${cq(1.5)}">${line(post.isInstagram ? user(post) : post.name, `font-weight:700;font-size:${cq(3.4)}`)}${post.isInstagram ? "" : line(user(post), `font-size:${cq(3.1)};color:${p.muted}`)}</div></div>`,
    poster: (post) => `<div class="who" style="gap:${cq(2.2)};height:${cq(7)}">${avatar({ avatar_file: post.face }, 7)}${line(user(post), `font-size:${cq(2.8)};font-weight:500`)}</div>`,
    mono: (post, p) => `<div class="who" style="height:${cq(1.9)}">${line(user(post), `font-size:${cq(2.6)};color:${p.muted}`)}</div>`,
  };
  const open = (kind, f, p, css) => `<div class="page ${kind}" style="background:${p.paper};color:${p.ink};font-family:${f.family},Inter,sans-serif;${css}">`;

  /// The image, 4:5, as it's shared.
  function whole(post, dark) {
    const f = TYPE[post.style], p = palette(dark), width = 100 - 2 * f.margin;
    const space = 125 - 2 * f.margin - (post.style === "classic" ? 15 : 8 + (post.style === "poster" ? 7 : 1.9));
    let middle;
    if (post.isInstagram) {
      // From the workshop of Instagram: photo=0.7 caption=0.65 gap=5 radius=2
      const tall = Math.min(width * post.ratio, space * .7), room = space - tall - 5;
      middle = `<img class="pic left" src="${post.photo}" alt="" style="height:${cq(tall)};width:${cq(tall / post.ratio)};border-radius:${cq(2)};margin-bottom:${cq(5)}">` + content({ text: post.text, media: [] }, f, width, room, f.max * .65, { fill: Math.min(1, .62 * space / room) });
    } else {
      middle = content({ text: post.text, media: post.photo ? [{ file: post.photo, width: 100, height: 100 * post.ratio }] : [] }, f, width, space, f.max, { radius: 2 });
    }
    const who = author[post.style](post, p), isClassic = post.style === "classic";
    return `${open("", f, p, "aspect-ratio:100/125")}<div class="in ${isClassic ? "classic" : "signed"}" style="inset:${cq(f.margin)}">${isClassic ? who + gap(6) + middle : middle + who}</div></div>`;
  }

  /// The same post as tall as what it says, from side to side.
  function tall(post, dark, feed) {
    const f = TYPE[post.style], p = palette(dark), isScreen = feed.shape === "screen", margin = feed.margin / SCREEN * 100;
    const [size, leading] = f.feed, same = TYPE.classic.max * MEDIUM * size;
    const letter = feed.letters === "same" && !isScreen ? same : Math.min(same * 1.25, kept.get(key(post, dark, null)).letter);
    const words = `<div class="words" style="font-size:${cq(letter)};gap:${leading}em;font-weight:${f.weight};letter-spacing:${f.tracking}em;line-height:${.73 + leading}em">${post.text.split("\n").map((t) => t ? `<div style="margin:${-leading / 2}em 0">${esc(t)}</div>` : `<div style="height:.3em"></div>`).join("")}</div>`;
    const edge = feed.photo === "bleed" ? `width:100cqw;margin-inline:${cq(-margin)}` : `border-radius:${cq(2)}`;
    const photo = post.photo ? `<img class="pic" src="${post.photo}" alt="" style="aspect-ratio:${1 / post.ratio};${edge}">` : "";
    const who = author[post.style](post, p), pieces = post.isInstagram ? [photo, words] : [words, photo];
    const all = (post.style === "classic" ? [who, ...pieces] : [...pieces, who]).filter(Boolean);
    const rule = feed.line === "hairline" ? `box-shadow:inset 0 -.5px ${dark ? "#4a4a4a" : "#c8c8c8"};` : "";
    // Measured against the page, so it has to be inside it.
    return `${open("feed", f, p, rule)}<div class="inside" style="gap:${cq(5)};padding:${cq(feed.air / SCREEN * 100)} ${cq(margin)};${isScreen ? `min-height:${cq(TALL / SCREEN * 100)}` : ""}">${all.join("")}</div></div>`;
  }

  const key = (post, dark, feed) => JSON.stringify([post.text, post.photo, post.style, dark, feed]);
  /// Measured once as wide as the iPhone, and from then on everything is in cqw.
  function draw(post, dark, feed = null) {
    const name = key(post, dark, feed);
    if (kept.has(name)) return kept.get(name);
    if (feed) draw(post, dark);
    ruler.innerHTML = feed ? tall(post, dark, feed) : whole(post, dark);
    const page = ruler.firstElementChild, words = page.querySelector(".words"), u = SCREEN / 100;
    if (!feed) {
      words.dataset.max = Math.max(READABLE, Number(words.dataset.max) * MEDIUM);
      fitWords(words);
      for (const e of [words, ...words.children]) {
        if (e.style.width) e.style.width = cq(parseFloat(e.style.width) / u + .05);
        if (e.style.fontSize) e.style.fontSize = cq(parseFloat(e.style.fontSize) / u);
      }
    }
    const made = { height: feed ? page.getBoundingClientRect().height : SCREEN * 1.25, letter: parseFloat(words.style.fontSize), html: page.outerHTML };
    kept.set(name, made);
    return made;
  }
  return { draw, forget: () => kept.clear() };
})();

// ---------- The wall ----------
/// `look` has what's chosen: feed, effect, spacing, dark, bar and top.
class Wall {
  constructor(box, { posts, look, size, level, scroll = 0, label, hasFingers = false }) {
    Object.assign(this, { box, posts, look, k: size, level, hasFingers, layers: new Map(), isMoving: false });
    box.className = `phone ${look.dark ? "dark" : ""}`;
    box.style.cssText = `--pt:${size}px;--wall:${this.ground(level)}`;
    box.innerHTML = `<div class="scroller" tabindex="0" aria-label="${label}"><div class="canvas"></div></div>
      <div class="clock" aria-hidden="true"><span>9:41</span><i></i></div>
      <div class="wallbar" aria-hidden="true"><span class="glass"><svg viewBox="0 0 24 24"><path d="M4 7h9M19 7h1M4 17h1M11 17h9"/><circle cx="16" cy="7" r="2.6"/><circle cx="8" cy="17" r="2.6"/></svg></span><span class="glass"><svg viewBox="0 0 24 24"><circle cx="11" cy="11" r="6"/><path d="M15.5 15.5L20 20"/></svg></span><b>Añadir captura</b></div>
      ${hasFingers ? `<div class="finger"></div><div class="finger"></div>` : ""}`;
    [this.scroller, this.canvas, this.bar] = [".scroller", ".canvas", ".wallbar"].map((c) => box.querySelector(c));
    let last = 0;
    this.scroller.addEventListener("scroll", () => {
      const now = this.scroller.scrollTop;
      if (this.isMoving || performance.now() < this.quiet) { last = now; return; }
      if (this.level > 1 || this.look.bar === "stay" || now < 40) this.bar.classList.remove("away");
      else if (Math.abs(now - last) > 3) this.bar.classList.toggle("away", now > last);
      last = now;
    }, { passive: true });
    this.rest(level, scroll);
  }

  // MARK: Where each one goes

  isDark(post, level) { return level === 1 && this.look.feed.tone === "phone" ? this.look.dark : post.dark ?? this.look.dark; }
  drawn(post, level) { return PostView.draw(post, this.isDark(post, level), level === 1 && this.look.feed.shape !== "image" ? this.look.feed : null); }
  /// Behind the images: gray, and the same paper with one column.
  ground(level) { return level === 1 ? (this.look.dark ? "#000000" : "#ffffff") : (this.look.dark ? "#0f0f0f" : "#f0f0f0"); }

  places(level) {
    const count = this.posts.length;
    if (level === 1) {
      let y = this.look.feed.shape === "screen" ? 0 : CLOCK;
      const all = this.posts.map((post) => { const h = this.drawn(post, 1).height, place = { x: 0, y, w: SCREEN, h }; y += h; return place; });
      return { all, radius: 0, height: Math.max(TALL, y + (this.look.feed.shape === "screen" ? 0 : 100)) };
    }
    // Today, with two columns: cornerRadius=9 spacing=11 side=16. With more, smaller.
    const space = this.look.spacing * 2 / level, w = (SCREEN - 32 - space * (level - 1)) / level, h = w * 1.25;
    const all = this.posts.map((_, i) => ({ x: 16 + (i % level) * (w + space), y: CLOCK + 16 + Math.floor(i / level) * (h + space), w, h }));
    return { all, radius: 9 / level, height: Math.max(TALL, CLOCK + 16 + Math.ceil(count / level) * (h + space) + 96) };
  }

  // MARK: Drawing

  layer(level) {
    if (this.layers.has(level)) return this.layers.get(level);
    const element = document.createElement("div"), places = this.places(level);
    element.className = "layer";
    element.innerHTML = this.posts.map((post) => `<div class="item" style="width:${SCREEN * this.k}px">${this.drawn(post, level).html}</div>`).join("");
    this.canvas.append(element);
    const layer = { element, items: [...element.children], ...places };
    this.layers.set(level, layer);
    return layer;
  }

  put(item, x, y, w, h, radius) {
    const scale = w / SCREEN, { k } = this;
    item.style.transform = `translate(${x * k}px,${y * k}px) scale(${scale})`;
    item.style.height = `${h / scale * k}px`;
    item.style.borderRadius = `${radius / scale * k}px`;
  }

  /// One number of columns, still.
  rest(level, scroll = 0) {
    const layer = this.layer(level);
    this.level = level;
    this.isMoving = false;
    for (const [n, other] of this.layers) {
      other.element.style.cssText = n === level ? "" : "display:none";
    }
    layer.items.forEach((item, i) => { const p = layer.all[i]; this.put(item, p.x, p.y, p.w, p.h, layer.radius); item.style.opacity = item.style.visibility = ""; });
    this.canvas.style.height = `${layer.height * this.k}px`;
    this.box.style.setProperty("--wall", this.ground(level));
    this.canvas.querySelectorAll(".stop").forEach((e) => e.remove());
    const stops = level === 1 && this.look.feed.shape === "screen";
    if (stops) this.canvas.insertAdjacentHTML("beforeend", layer.all.map((p) => `<div class="stop" style="top:${p.y * this.k}px;height:${p.h * this.k}px"></div>`).join(""));
    this.scroller.classList.toggle("stops", stops);
    this.scroller.classList.remove("still");
    // Not a finger: the bar stays as it was.
    this.quiet = performance.now() + 120;
    this.scroller.scrollTop = scroll * this.k;
    if (level > 1) this.bar.classList.remove("away");
    this.box.classList.toggle("soft", level === 1 && this.look.top === "soft");
  }

  // MARK: Pinching

  /// What's under the fingers stays there.
  grab(x = SCREEN / 2, y = TALL / 2) {
    const layer = this.layer(this.level), top = this.scroller.scrollTop / this.k;
    const far = (p) => Math.max(p.x - x, x - p.x - p.w, 0) + Math.max(p.y - y - top, y + top - p.y - p.h, 0);
    let i = 0;
    layer.all.forEach((p, n) => { if (far(p) < far(layer.all[i])) i = n; });
    const p = layer.all[i];
    this.held = { i, f: clamp((y + top - p.y) / p.h, 0, 1), y: clamp(y, p.y - top, p.y - top + p.h), from: this.level, top, stuck: this.scroller.scrollTop };
    this.isMoving = true;
    this.scroller.classList.add("still");
  }

  scrollFor(level) {
    const { i, f, y, from, top } = this.held, layer = this.layer(level), p = layer.all[i];
    if (level === from) return top;
    return clamp(this.look.feed.shape === "screen" && level === 1 ? p.y : p.y + f * p.h - y, 0, layer.height - TALL);
  }

  /// Between two: 0 is `a` and 1 is `b`.
  between(a, b, t, effect = this.look.effect) {
    const A = this.layer(a), B = this.layer(b), { i, f, stuck } = this.held, { k } = this, top = stuck / k;
    const scrolls = [this.scrollFor(a), this.scrollFor(b)], [pa, pb] = [A.all[i], B.all[i]];
    for (const [n, layer] of this.layers) if (n !== a && n !== b) layer.element.style.display = "none";
    this.canvas.style.height = `${Math.max(A.height, B.height, top + TALL) * k}px`;
    this.box.style.setProperty("--wall", `color-mix(in srgb, ${this.ground(b)} ${t * 100}%, ${this.ground(a)})`);
    const w = pa.w ** (1 - t) * pb.w ** t, easy = t * t * (3 - 2 * t);
    if (effect === "follow") {
      const point = (p, scroll) => ({ x: p.x + p.w / 2, y: p.y + f * p.h - scroll });
      const from = point(pa, scrolls[0]), to = point(pb, scrolls[1]), x = mix(from.x, to.x, t), y = mix(from.y, to.y, t);
      [[A, pa, 1 - clamp(easy * 2 - 1, 0, 1)], [B, pb, clamp(easy * 2, 0, 1)]].forEach(([layer, p, opacity], order) => {
        const s = w / p.w;
        layer.items.forEach((item, n) => { const q = layer.all[n]; this.put(item, q.x, q.y, q.w, q.h, layer.radius); item.style.visibility = ""; });
        layer.element.style.cssText = `z-index:${order};opacity:${opacity};transform:translate(${(x - s * (p.x + p.w / 2)) * k}px,${(y - s * (p.y + f * p.h) + top) * k}px) scale(${s})`;
      });
      return;
    }
    [A, B].forEach((layer, order) => {
      layer.element.style.cssText = `z-index:${order};opacity:${order ? easy : 1}`;
      layer.items.forEach((item, n) => {
        const q = A.all[n], r = B.all[n], ya = q.y - scrolls[0], yb = r.y - scrolls[1];
        const isSeen = Math.min(ya, yb) < TALL && Math.max(ya + q.h, yb + r.h) > 0;
        item.style.visibility = isSeen ? "" : "hidden";
        if (isSeen) this.put(item, mix(q.x, r.x, t), mix(ya, yb, t) + top, mix(q.w, r.w, t), mix(q.h, r.h, t), mix(A.radius, B.radius, t));
      });
    });
  }

  /// The two fingers of the example, as far apart as the images are big.
  fingers(t) {
    const apart = mix(52, 118, t);
    this.box.querySelectorAll(".finger").forEach((e, i) => {
      const side = i ? 1 : -1;
      e.style.left = `${(SCREEN / 2 + side * apart * .8) * this.k}px`;
      e.style.top = `${(TALL / 2 - side * apart) * this.k}px`;
    });
  }

  /// From where it is to one of the two, and there it stays.
  settle(a, b, t, target, effect, done) {
    const began = performance.now(), isStill = matchMedia("(prefers-reduced-motion: reduce)").matches, time = isStill ? 0 : 340;
    cancelAnimationFrame(this.frame);
    const step = (now) => {
      const part = time ? clamp((now - began) / time, 0, 1) : 1;
      if (part === 1) {
        this.rest(target ? b : a, this.scrollFor(target ? b : a));
        return done?.();
      }
      this.between(a, b, mix(t, target, 1 - (1 - part) ** 3), effect);
      this.frame = requestAnimationFrame(step);
    };
    this.frame = requestAnimationFrame(step);
  }
}
