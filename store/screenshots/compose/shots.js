// What goes around each screen in the App Store pictures. The workshop and the pictures
// themselves are drawn with this same file, so what's chosen there is what comes out.

export const CANVAS = { w: 1206, h: 2622 };  // what the App Store asks for

// What goes around the screen: the whole piece, and where the screen is in it, in its own pixels.
// Apple's own frame has to be shown whole and as it is: not cut, tilted, with a shadow or drawn
// over. The plain one has nothing that's only the iPhone's (no notch, no buttons): Apple asks for
// that too when the frame isn't theirs.
export const FRAMES = {
  // «iPhone 17 - Black - Portrait.png»: its screen is the canvas's size, 1206 × 2622.
  iphone: { file: "iphone-17-black.png", w: 1350, h: 2760, x: 72, y: 69, sw: 1206, sh: 2622, round: 0.13 },
  // An iPhone 13's screen, the one the captures come from: 1170 × 2532.
  plain: { w: 1242, h: 2604, x: 36, y: 36, sw: 1170, sh: 2532, round: 0.13 },
};

// What each picture is about, and the robot's captures that can tell it (StoreShots.swift).
export const IDEAS = {
  split: ["split", "split-dark"],
  wall: ["wall", "wall-dark"],
  widget: ["widget"],
  found: ["found"],
  poster: ["poster", "poster-light"],
  phrase: ["phrase", "phrase-done"],
  share: ["share"],
  look: ["look", "look-post"],
  several: ["several", "several-share"],
  waiting: ["wall-waiting"],
  post: ["post"],
};
export const MOST = 10;  // the App Store's limit
export const ideaOf = (screen) => Object.keys(IDEAS).find((idea) => IDEAS[idea].includes(screen));
const DARK = new Set(["wall-dark", "poster", "phrase", "phrase-done"]);

// Two short lines each: «/» is where the second one starts. 14 letters a line fit at any size.
export const CAPTIONS = {
  hook: {
    split: "lo que dijo. / nada más.", wall: "todo junto / en tu muro", widget: "siempre / a la vista", found: "ya los tienes / en tus capturas",
    poster: "dilo / en grande", phrase: "quédate con / una frase", share: "listo para / compartir", look: "con tu letra / y tu color",
    several: "varios posts, / un carrusel", waiting: "haces captura, / ya te espera", post: "solo queda / lo que dijo",
  },
  plain: {
    split: "tu captura / se limpia sola", wall: "tus posts, / en un muro", widget: "un post tuyo / cada media hora", found: "encuentra posts / en tus capturas",
    poster: "tres estilos, / claro y oscuro", phrase: "elige solo / una frase", share: "post, historia / o papel", look: "elige fuente / y color",
    several: "comparte varios / a la vez", waiting: "la última, / a un toque", post: "el post, / limpio",
  },
  search: {
    split: "limpia capturas / de posts", wall: "guarda posts / sin cuenta", widget: "un widget / con tus posts", found: "busca posts en / tus capturas",
    poster: "posts como / un póster", phrase: "solo la frase / que importa", share: "imagen, vídeo / o para imprimir", look: "cambia fuente / y color",
    several: "carruseles / con tus posts", waiting: "limpia capturas / con un toque", post: "posts en / una imagen",
  },
};

// The other languages of the listing, with the user's choice for Spanish (2026-12-28) told in
// each one's own way, not word by word. German keeps its capitals. «Wall» is the app's word.
export const LOCALES = {
  "es-ES": {},
  "en-US": { captions: {
    split: "what they said. / nothing else.", wall: "all together / on your wall", widget: "always / in sight", found: "already in your / screenshots",
    poster: "say it / big", phrase: "keep just / one line", share: "ready / to share", look: "your font, / your color", several: "several posts, / one carousel",
  } },
  "de-DE": { lower: false, captions: {
    split: "Nur der Post. / Sonst nichts.", wall: "Alles zusammen / auf deiner Wand", widget: "Immer / im Blick", found: "Schon in deinen / Screenshots",
    poster: "Sag es / in groß", phrase: "Nur der Satz, / der zählt", share: "Bereit / zum Teilen", look: "Deine Schrift, / deine Farbe", several: "Mehrere Posts, / ein Karussell",
  } },
  "fr-FR": { captions: {
    split: "le post. / rien d’autre.", wall: "tout réuni / sur votre mur", widget: "toujours / sous les yeux", found: "déjà dans / vos captures",
    poster: "dites-le / en grand", phrase: "ne gardez / qu’une phrase", share: "prêt / à partager", look: "votre police, / votre couleur", several: "plusieurs posts, / un carrousel",
  } },
  "it": { captions: {
    split: "solo il post. / nient’altro.", wall: "tutto insieme / sul tuo muro", widget: "sempre / in vista", found: "già nei tuoi / screenshot",
    poster: "dillo / in grande", phrase: "tieni solo / una frase", share: "pronto da / condividere", look: "il tuo font, / il tuo colore", several: "tanti post, / un carosello",
  } },
  "pt-BR": { captions: {
    split: "só o post. / nada mais.", wall: "tudo junto / no seu mural", widget: "sempre / à vista", found: "já estão nas / suas capturas",
    poster: "em letras / garrafais", phrase: "fique só com / uma frase", share: "pronto para / compartilhar", look: "sua fonte, / sua cor", several: "vários posts, / um carrossel",
  } },
  "ja": { captions: {
    split: "残るのは / 投稿だけ", wall: "ぜんぶ / ウォールに", widget: "いつも / 目に入る", found: "もうスクショの / 中にある",
    poster: "言葉を / 大きく", phrase: "ひとことだけ / 残す", share: "すぐに / 共有できる", look: "好きな書体と / 好きな色で", several: "複数の投稿を / カルーセルに",
  } },
  "zh-Hans": { captions: {
    split: "只留下 / 帖子本身", wall: "全都在 / 你的墙上", widget: "抬眼 / 就能看到", found: "早就在 / 你的截屏里",
    poster: "把话 / 放大", phrase: "只留 / 一句话", share: "随时 / 可以分享", look: "你的字体 / 你的颜色", several: "多条帖子 / 一组轮播图",
  } },
};

// Letter spacing that suits each typeface at this size, in em.
export const FONTS = { Inter: -0.035, "Instrument Serif": -0.015, Newsreader: -0.025 };

export const DEFAULTS = {
  shots: ["split", "wall", "widget", "found", "poster", "phrase", "share", "look", "several"],
  ground: "first", font: "Inter", weight: 600, size: 4.8, align: "center", lower: true, frame: "iphone",
  captions: CAPTIONS.hook,
};

const safe = (text) => text.replace(/[&<>"]/g, (one) => ({ "&": "&amp;", "<": "&lt;", ">": "&gt;", '"': "&quot;" })[one]);
const part = (value) => `${(value * 100).toFixed(4)}%`;
// In parts of the canvas: over the caption, between it and the iPhone, and under the iPhone.
const SPACE = { top: 0.042, middle: 0.03, bottom: 0.036 };

export const names = (style) => style.shots.map((screen, place) => `${String(place + 1).padStart(2, "0")}-${screen}`);

// The brand's colour is black: on the first one, on the dark screens, on all or on none.
const groundOf = (style, place) => {
  if (style.ground === "first") return place === 0 ? "black" : "white";
  if (style.ground === "match") return DARK.has(style.shots[place]) ? "black" : "white";
  return style.ground;
};

// One picture, by its place. `screens` is the folder with the captures.
export function shot(place, style, { screens, frames = "frames", ext = "png", lang = "es" }) {
  const file = style.shots[place], frame = FRAMES[style.frame];
  const { w: W, h: H } = CANVAS;
  // Always room for two lines, so the iPhone is in the same place in all of them.
  const caption = (style.size * 2.1) / 100;
  const tall = 1 - SPACE.top - caption - SPACE.middle - SPACE.bottom;
  const wide = (tall * H * frame.w) / frame.h / W;
  const words = style.captions[ideaOf(file)] ?? "";
  const said = style.lower ? words.toLocaleLowerCase(lang) : words.replace(/(^|[.!?] \/ )(\p{Ll})/gu, (_, before, one) => before + one.toLocaleUpperCase(lang));
  // An iPhone 13's screen is a touch shorter than the 17's: it stands on the bottom, unstretched,
  // and what's missing over it (4 points, plain ground) is its own first row, by a second copy.
  const screen = `left:${part(frame.x / frame.w)};top:${part(frame.y / frame.h)};width:${part(frame.sw / frame.w)};height:${part(frame.sh / frame.h)};border-radius:${part(frame.round)} / ${part((frame.round * frame.sw) / frame.sh)}`;
  return `<section class="shot" data-ground="${groundOf(style, place)}" data-align="${style.align}"` +
    ` style="--size:${style.size};--weight:${style.weight};--font:'${style.font}';--spacing:${FONTS[style.font]}em">` +
    `<h1 lang="${lang}" style="top:${part(SPACE.top)};height:${part(caption)};--side:${part(Math.max(0.055, (1 - wide) / 2 + 0.01))}"><span>${said.split("/").map((line) => safe(line.trim())).join("<br>")}</span></h1>` +
    `<div class="phone" data-frame="${style.frame}" style="top:${part(1 - SPACE.bottom - tall)};height:${part(tall)};width:${part(wide)}">` +
    `<div class="screen" style="${screen}"><img src="${screens}/${file}.${ext}" alt="" class="under"><img src="${screens}/${file}.${ext}" alt=""></div>` +
    (frame.file ? `<img class="frame" src="${frames}/${frame.file}" alt="">` : "") + `</div></section>`;
}

// The line that's copied from the workshop. It only takes the captions of the pictures that go up.
export const line = (style) => {
  const captions = Object.fromEntries(style.shots.map((screen) => [ideaOf(screen), style.captions[ideaOf(screen)]]));
  return `StoreShots(${JSON.stringify({ ...Object.fromEntries(Object.keys(DEFAULTS).map((key) => [key, style[key]])), frame: "iphone", captions })})`;
};
