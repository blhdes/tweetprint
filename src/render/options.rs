//! The choices for an export: style, theme, file format and design tweaks.

use serde::Serialize;

use crate::canvas::Canvas;
use crate::labels::Lang;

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
    pub(super) fn template(self) -> &'static str {
        match self {
            Style::Classic => include_str!("../../templates/classic.typ"),
            Style::Poster => include_str!("../../templates/poster.typ"),
            Style::X => include_str!("../../templates/x.typ"),
            Style::Editorial => include_str!("../../templates/editorial.typ"),
            Style::Mono => include_str!("../../templates/mono.typ"),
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
