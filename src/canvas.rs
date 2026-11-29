//! Page sizes: pixel sizes for social media and paper sizes for printing.

use anyhow::{Context, Result};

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

    /// Reads `portrait`, `square`, `story` or `WIDTHxHEIGHT` (pixels).
    pub fn from_size(size: &str) -> Result<Self> {
        let preset = match size {
            "portrait" => Some((1080, 1350)),
            "square" => Some((1080, 1080)),
            "story" => Some((1080, 1920)),
            _ => None,
        };
        if let Some((w, h)) = preset {
            return Ok(Self::pixels(w, h));
        }
        let (w, h) = size.split_once(['x', '×']).with_context(|| format!("unknown size '{size}'"))?;
        let px = |s: &str| s.trim().parse::<u32>().with_context(|| format!("'{s}' isn't a number of pixels"));
        Ok(Self::pixels(px(w)?, px(h)?))
    }

    pub fn pixel_size(&self) -> (u32, u32) {
        let px = |pt: f64| (pt * self.pixel_per_pt).round() as u32;
        (px(self.width_pt), px(self.height_pt))
    }
}
