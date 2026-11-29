//! Draws tweets with a Typst template (one template per style) and exports
//! the result as PDF, PNG or SVG.
//!
//! `options.rs` has the export choices, `view.rs` the data the template gets.

mod options;
mod view;

use std::path::Path;

use anyhow::{Context, Result, anyhow};
use typst::foundations::{Bytes, Dict, IntoValue};
use typst_as_lib::{TypstEngine, typst_kit_options::TypstKitFontOptions};
use typst_layout::PagedDocument;

use crate::fonts;
use crate::tweet::Tweet;
pub use options::{Format, Options, Style, Theme};
pub use view::{labels_by_lang, tweet_views};

/// X's official badges (see assets/badges/SOURCE.md).
static BADGES: [(&str, &[u8]); 3] = [
    ("blue", include_bytes!("../../assets/badges/blue.svg")),
    ("business", include_bytes!("../../assets/badges/business.svg")),
    ("government", include_bytes!("../../assets/badges/government.svg")),
];

const COMMON: &str = include_str!("../../templates/common.typ");

/// Returns the finished file's bytes.
pub fn render(library_root: &Path, tweets: &[Tweet], opts: &Options) -> Result<Vec<u8>> {
    let fonts = fonts::load()?;
    let data = view::TemplateData::new(tweets, opts, fonts::added_families(&fonts));
    let mut badges = Dict::new();
    for (name, svg) in BADGES {
        badges.insert(name.into(), Bytes::new(svg.to_vec()).into_value());
    }
    let mut inputs = Dict::new();
    inputs.insert("data".into(), serde_json::to_string(&data)?.into_value());
    inputs.insert("badges".into(), badges.into_value());

    let engine = TypstEngine::builder()
        .main_file(format!("{COMMON}\n{}", opts.style.template()))
        .fonts(fonts.into_iter().map(|f| f.data))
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
