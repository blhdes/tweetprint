//! Draws tweets with a Typst template (one template per style) and exports
//! the result as PDF, PNG or SVG.

use std::path::Path;

use anyhow::{Context, Result, anyhow};
use serde::Serialize;
use typst::foundations::{Bytes, Dict, IntoValue};
use typst_as_lib::{TypstEngine, typst_kit_options::TypstKitFontOptions};
use typst_layout::PagedDocument;

use crate::canvas::Canvas;
use crate::labels::{self, Lang};
use crate::tweet::Tweet;

/// Inter and JetBrains Mono are built into the app so exports look the same
/// on every computer. Emoji fall back to the Mac's own fonts.
/// (family, weight, file) — the workshop page uses the same list.
pub static FONTS: [(&str, u16, &[u8]); 6] = [
    ("Inter", 400, include_bytes!("../assets/fonts/Inter-Regular.ttf")),
    ("Inter", 500, include_bytes!("../assets/fonts/Inter-Medium.ttf")),
    ("Inter", 600, include_bytes!("../assets/fonts/Inter-SemiBold.ttf")),
    ("Inter", 700, include_bytes!("../assets/fonts/Inter-Bold.ttf")),
    ("JetBrains Mono", 400, include_bytes!("../assets/fonts/JetBrainsMono-Regular.ttf")),
    ("JetBrains Mono", 700, include_bytes!("../assets/fonts/JetBrainsMono-Bold.ttf")),
];

/// X's official badges (see assets/badges/SOURCE.md).
static BADGES: [(&str, &[u8]); 3] = [
    ("blue", include_bytes!("../assets/badges/blue.svg")),
    ("business", include_bytes!("../assets/badges/business.svg")),
    ("government", include_bytes!("../assets/badges/government.svg")),
];

const COMMON: &str = include_str!("../templates/common.typ");

#[derive(Debug, Clone, Copy, clap::ValueEnum)]
pub enum Style {
    /// The tweet as a card on a soft background.
    Classic,
    /// Big type on a clean page, made to hang on a wall.
    Poster,
    /// Like the post page on X: same layout, sizes and colors.
    X,
    /// Magazine page: small uppercase labels, large text, lots of air.
    Editorial,
    /// Monospaced, like a printout.
    Mono,
}

impl Style {
    fn template(self) -> &'static str {
        match self {
            Style::Classic => include_str!("../templates/classic.typ"),
            Style::Poster => include_str!("../templates/poster.typ"),
            Style::X => include_str!("../templates/x.typ"),
            Style::Editorial => include_str!("../templates/editorial.typ"),
            Style::Mono => include_str!("../templates/mono.typ"),
        }
    }

    pub fn name(self) -> &'static str {
        match self {
            Style::Classic => "classic",
            Style::Poster => "poster",
            Style::X => "x",
            Style::Editorial => "editorial",
            Style::Mono => "mono",
        }
    }
}

#[derive(Debug, Clone, Copy, clap::ValueEnum, Serialize)]
#[serde(rename_all = "lowercase")]
pub enum Theme {
    Light,
    Dark,
}

#[derive(Debug, Clone, Copy, PartialEq, Eq, clap::ValueEnum)]
pub enum Format {
    Png,
    Pdf,
    Svg,
}

impl Format {
    pub fn extension(self) -> &'static str {
        match self {
            Format::Png => "png",
            Format::Pdf => "pdf",
            Format::Svg => "svg",
        }
    }
}

pub struct Options {
    pub style: Style,
    pub theme: Theme,
    pub format: Format,
    pub canvas: Canvas,
    pub lang: Lang,
    /// Design tweaks from `--set key=value` (the workshop's output).
    pub tokens: serde_json::Map<String, serde_json::Value>,
}

/// Everything the template receives, as JSON in `sys.inputs.data`.
#[derive(Serialize)]
struct TemplateData<'a> {
    tweets: Vec<TweetView<'a>>,
    theme: Theme,
    lang: Lang,
    page: PageView,
    tokens: &'a serde_json::Map<String, serde_json::Value>,
}

#[derive(Serialize)]
struct PageView {
    width: f64,
    height: f64,
}

/// A tweet plus ready-made labels, so templates don't do any formatting.
#[derive(Serialize)]
struct TweetView<'a> {
    #[serde(flatten)]
    tweet: &'a Tweet,
    char_count: usize,
    date_label: String,
    date_x_label: String,
    short_url: String,
    counts: Counts,
}

/// Counts as short labels ("1,9 M"); missing or zero counts are left out.
#[derive(Serialize)]
struct Counts {
    replies: Option<String>,
    retweets: Option<String>,
    quotes: Option<String>,
    likes: Option<String>,
    bookmarks: Option<String>,
    views: Option<String>,
}

impl<'a> TweetView<'a> {
    fn new(tweet: &'a Tweet, lang: Lang) -> Self {
        let label = |n: Option<u64>| n.filter(|n| *n > 0).map(|n| labels::count(n, lang));
        Self {
            char_count: tweet.plain_text().chars().count(),
            date_label: labels::date(tweet.created_at, lang),
            date_x_label: labels::date_x(tweet.created_at, lang),
            short_url: tweet.url.trim_start_matches("https://").to_string(),
            counts: Counts {
                replies: label(tweet.replies),
                retweets: label(tweet.retweets),
                quotes: label(tweet.quotes),
                likes: label(tweet.likes),
                bookmarks: label(tweet.bookmarks),
                views: label(tweet.views),
            },
            tweet,
        }
    }
}

/// The per-tweet data the templates get, as JSON (the workshop uses it too).
pub fn tweet_views(tweets: &[Tweet], lang: Lang) -> serde_json::Value {
    let views: Vec<_> = tweets.iter().map(|t| TweetView::new(t, lang)).collect();
    serde_json::json!(views)
}

/// Returns the finished file's bytes.
pub fn render(library_root: &Path, tweets: &[Tweet], opts: &Options) -> Result<Vec<u8>> {
    let data = TemplateData {
        tweets: tweets.iter().map(|t| TweetView::new(t, opts.lang)).collect(),
        theme: opts.theme,
        lang: opts.lang,
        page: PageView { width: opts.canvas.width_pt, height: opts.canvas.height_pt },
        tokens: &opts.tokens,
    };
    let mut badges = Dict::new();
    for (name, svg) in BADGES {
        badges.insert(name.into(), Bytes::new(svg.to_vec()).into_value());
    }
    let mut inputs = Dict::new();
    inputs.insert("data".into(), serde_json::to_string(&data)?.into_value());
    inputs.insert("badges".into(), badges.into_value());

    let engine = TypstEngine::builder()
        .main_file(format!("{COMMON}\n{}", opts.style.template()))
        .fonts(FONTS.map(|(_, _, file)| file))
        .search_fonts_with(TypstKitFontOptions::default().include_system_fonts(true))
        // Lets templates load the saved avatars and photos.
        .with_file_system_resolver(library_root)
        .build();

    let compiled = engine.compile_with_input(inputs);
    for warning in &compiled.warnings {
        eprintln!("  typst warning: {}", warning.message);
    }
    let doc: PagedDocument = compiled.output.map_err(|e| anyhow!("the {} template failed:\n{e}", opts.style.name()))?;
    export(&doc, opts)
}

fn export(doc: &PagedDocument, opts: &Options) -> Result<Vec<u8>> {
    let page = doc.pages().first().context("the template produced no pages")?;
    if doc.pages().len() > 1 && opts.format != Format::Pdf {
        eprintln!("  note: the design took {} pages; only the first one is exported", doc.pages().len());
    }
    match opts.format {
        Format::Pdf => typst_pdf::pdf(doc, &Default::default()).map_err(|errors| {
            let messages: Vec<_> = errors.iter().map(|e| e.message.to_string()).collect();
            anyhow!("PDF export failed: {}", messages.join("; "))
        }),
        Format::Png => {
            let options = typst_render::RenderOptions {
                pixel_per_pt: typst_utils::Scalar::new(opts.canvas.pixel_per_pt),
                render_bleed: false,
            };
            typst_render::render(page, &options).encode_png().context("PNG export failed")
        }
        Format::Svg => Ok(typst_svg::svg(page, &Default::default()).into_bytes()),
    }
}
