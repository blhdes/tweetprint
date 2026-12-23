//! Draws tweets with a Typst template (one template per style) and exports
//! the result as PDF, PNG or SVG.
//!
//! `options.rs` has the export choices, `view.rs` the data the template gets
//! and `clean.rs` takes the links out of the text.

mod clean;
mod options;
mod view;

use std::path::Path;

use anyhow::{Context, Result, anyhow};
use typst::foundations::{Dict, IntoValue};
use typst::text::Font;
use typst_as_lib::TypstEngine;
use typst_layout::PagedDocument;

use crate::fonts;
use crate::mac_fonts;
use crate::tweet::Tweet;
pub use options::{Format, Options, Style, Theme};
pub use view::workshop_views;

const COMMON: &str = include_str!("../../templates/common.typ");

/// Returns the finished file's bytes.
pub fn render(library_root: &Path, tweets: &[Tweet], opts: &Options) -> Result<Vec<u8>> {
    let files = fonts::load()?;
    let mut fonts: Vec<Font> = files.iter().filter_map(|f| f.typst()).collect();
    let covered: Vec<_> = fonts.iter().map(|f| f.info().clone()).collect();
    let (extra, extra_families) = mac_fonts::for_tweets(tweets, &covered);
    fonts.extend(extra);

    let data = view::TemplateData::new(tweets, opts, fonts::added_families(&files), extra_families);
    let mut inputs = Dict::new();
    inputs.insert("data".into(), serde_json::to_string(&data)?.into_value());

    let engine = TypstEngine::builder()
        .main_file(format!("{COMMON}\n{}", opts.style.template()))
        .fonts(fonts)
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
