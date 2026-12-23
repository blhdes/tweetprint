//! The choices for an export: style, theme, file format and design tweaks.

use serde::Serialize;

use crate::canvas::Canvas;
use crate::dates::Lang;

#[derive(Debug, Clone, Copy, clap::ValueEnum)]
pub enum Style {
    /// Still looks like a tweet: avatar and name, then the text.
    Classic,
    /// Big type on a clean page, made to hang on a wall.
    Poster,
    /// Monospaced, like a printout.
    Mono,
}

impl Style {
    pub(super) fn template(self) -> &'static str {
        match self {
            Style::Classic => include_str!("../../templates/classic.typ"),
            Style::Poster => include_str!("../../templates/poster.typ"),
            Style::Mono => include_str!("../../templates/mono.typ"),
        }
    }

    pub fn name(self) -> &'static str {
        match self {
            Style::Classic => "classic",
            Style::Poster => "poster",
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
