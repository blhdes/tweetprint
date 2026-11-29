//! Draws tweets with a Typst template (one template per style) and exports
//! the result as PDF, PNG or SVG.

use std::path::Path;

use anyhow::{Context, Result, anyhow};
use serde::Serialize;
use typst::foundations::{Dict, IntoValue};
use typst_as_lib::{TypstEngine, typst_kit_options::TypstKitFontOptions};
use typst_layout::PagedDocument;

use crate::labels::{self, Lang};
use crate::tweet::Tweet;

/// Inter is built into the app so exports look the same on every computer.
/// Emoji and other scripts fall back to the Mac's own fonts.
static FONTS: [&[u8]; 4] = [
    include_bytes!("../assets/fonts/Inter-Regular.ttf"),
    include_bytes!("../assets/fonts/Inter-Medium.ttf"),
    include_bytes!("../assets/fonts/Inter-SemiBold.ttf"),
    include_bytes!("../assets/fonts/Inter-Bold.ttf"),
];
const COMMON: &str = include_str!("../templates/common.typ");

#[derive(Debug, Clone, Copy, clap::ValueEnum)]
pub enum Style {
    /// The tweet as a card, close to how X shows it.
    Classic,
    /// Big type on a clean page, made to hang on a wall.
    Poster,
}

impl Style {
    fn template(self) -> &'static str {
        match self {
            Style::Classic => include_str!("../templates/classic.typ"),
            Style::Poster => include_str!("../templates/poster.typ"),
        }
    }

    pub fn name(self) -> &'static str {
        match self {
            Style::Classic => "classic",
            Style::Poster => "poster",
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

#[derive(Debug, Clone, Copy, clap::ValueEnum)]
pub enum Paper {
    A5,
    A4,
    A3,
}

/// The page: its size in points (1 pt = 1/72 inch) and how many PNG
/// pixels each point becomes.
#[derive(Debug, Clone, Copy)]
pub struct Canvas {
    pub width_pt: f64,
    pub height_pt: f64,
    pub pixel_per_pt: f64,
}

impl Canvas {
    /// A size in pixels, for social media (e.g. 1080×1350). 1 pt = 3 px.
    pub fn pixels(width: u32, height: u32) -> Self {
        Self { width_pt: width as f64 / 3.0, height_pt: height as f64 / 3.0, pixel_per_pt: 3.0 }
    }

    /// A paper size for printing. PNGs come out at 300 dpi.
    pub fn paper(paper: Paper) -> Self {
        let (w_mm, h_mm) = match paper {
            Paper::A5 => (148.0, 210.0),
            Paper::A4 => (210.0, 297.0),
            Paper::A3 => (297.0, 420.0),
        };
        let pt = |mm: f64| mm / 25.4 * 72.0;
        Self { width_pt: pt(w_mm), height_pt: pt(h_mm), pixel_per_pt: 300.0 / 72.0 }
    }

    pub fn pixel_size(&self) -> (u32, u32) {
        let px = |pt: f64| (pt * self.pixel_per_pt).round() as u32;
        (px(self.width_pt), px(self.height_pt))
    }
}

pub struct Options {
    pub style: Style,
    pub theme: Theme,
    pub format: Format,
    pub canvas: Canvas,
    pub lang: Lang,
}

/// Everything the template receives, as JSON in `sys.inputs.data`.
#[derive(Serialize)]
struct TemplateData<'a> {
    tweets: Vec<TweetView<'a>>,
    theme: Theme,
    lang: Lang,
    page: PageView,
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
    likes_label: Option<String>,
    short_url: String,
}

impl<'a> TweetView<'a> {
    fn new(tweet: &'a Tweet, lang: Lang) -> Self {
        Self {
            char_count: tweet.plain_text().chars().count(),
            date_label: labels::date(tweet.created_at, lang),
            likes_label: tweet.likes.filter(|n| *n > 0).map(|n| labels::count(n, lang)),
            short_url: tweet.url.trim_start_matches("https://").to_string(),
            tweet,
        }
    }
}

/// Returns the finished file's bytes.
pub fn render(library_root: &Path, tweets: &[Tweet], opts: &Options) -> Result<Vec<u8>> {
    let data = TemplateData {
        tweets: tweets.iter().map(|t| TweetView::new(t, opts.lang)).collect(),
        theme: opts.theme,
        lang: opts.lang,
        page: PageView { width: opts.canvas.width_pt, height: opts.canvas.height_pt },
    };
    let mut inputs = Dict::new();
    inputs.insert("data".into(), serde_json::to_string(&data)?.into_value());

    let engine = TypstEngine::builder()
        .main_file(format!("{COMMON}\n{}", opts.style.template()))
        .fonts(FONTS)
        .search_fonts_with(TypstKitFontOptions::default().include_system_fonts(true))
        // Lets templates load the saved avatars and photos.
        .with_file_system_resolver(library_root)
        .build();

    let compiled = engine.compile_with_input(inputs);
    for warning in &compiled.warnings {
        eprintln!("  typst warning: {}", warning.message);
    }
    let doc: PagedDocument = compiled.output.map_err(|e| anyhow!("the {} template failed:\n{e}", opts.style.name()))?;

    let page = doc.pages().first().context("the template produced no pages")?;
    if doc.pages().len() > 1 && opts.format != Format::Pdf {
        eprintln!("  note: the design took {} pages; only the first one is exported", doc.pages().len());
    }

    match opts.format {
        Format::Pdf => typst_pdf::pdf(&doc, &Default::default()).map_err(|errors| {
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
