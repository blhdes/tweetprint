//! The fonts exports can use.
//!
//! Inter and JetBrains Mono are built into the app (assets/fonts, SIL OFL) so
//! exports look the same on every computer. Local-only fonts (e.g. Chirp) go in
//! `assets/fonts/local/` (TTF or OTF): that folder is in .gitignore and is read
//! when exporting, so they never end up in git or inside the app.
//! Emoji and other scripts come from the Mac's own fonts: see `mac_fonts.rs`.

use std::fs;
use std::path::Path;

use anyhow::{Context, Result};
use typst::foundations::Bytes;
use typst::text::{Font, FontInfo};

static BUILT_IN: [&[u8]; 6] = [
    include_bytes!("../assets/fonts/Inter-Regular.ttf"),
    include_bytes!("../assets/fonts/Inter-Medium.ttf"),
    include_bytes!("../assets/fonts/Inter-SemiBold.ttf"),
    include_bytes!("../assets/fonts/Inter-Bold.ttf"),
    include_bytes!("../assets/fonts/JetBrainsMono-Regular.ttf"),
    include_bytes!("../assets/fonts/JetBrainsMono-Bold.ttf"),
];

/// One font file, with the family and weight written inside it.
pub struct FontFile {
    pub family: String,
    pub weight: u16,
    pub data: Bytes,
    /// Local-only, from `assets/fonts/local/` (not built into the app).
    pub added: bool,
}

impl FontFile {
    fn read(data: Bytes, added: bool) -> Option<Self> {
        let info = FontInfo::new(&data, 0)?;
        Some(Self { family: info.family, weight: info.variant.weight.to_number(), data, added })
    }

    /// The font as Typst uses it.
    pub fn typst(&self) -> Option<Font> {
        Font::new(self.data.clone(), 0)
    }

    /// `true` for OpenType-CFF files (`.otf`), `false` for TrueType (`.ttf`).
    pub fn is_otf(&self) -> bool {
        self.data.starts_with(b"OTTO")
    }
}

/// Where the local-only fonts live: inside the project, ignored by git.
const LOCAL_DIR: &str = concat!(env!("CARGO_MANIFEST_DIR"), "/assets/fonts/local");

/// The built-in fonts plus the local-only ones.
pub fn load() -> Result<Vec<FontFile>> {
    let mut fonts: Vec<FontFile> = BUILT_IN.iter().filter_map(|file| FontFile::read(Bytes::new(*file), false)).collect();

    let dir = Path::new(LOCAL_DIR);
    if !dir.is_dir() {
        return Ok(fonts);
    }
    let mut paths: Vec<_> = fs::read_dir(dir)
        .with_context(|| format!("couldn't read {}", dir.display()))?
        .filter_map(|entry| entry.ok().map(|e| e.path()))
        .filter(|p| p.extension().is_some_and(|ext| ext.eq_ignore_ascii_case("ttf") || ext.eq_ignore_ascii_case("otf")))
        .collect();
    paths.sort();
    for path in paths {
        let data = fs::read(&path).with_context(|| format!("couldn't read {}", path.display()))?;
        match FontFile::read(Bytes::new(data), true) {
            Some(font) => fonts.push(font),
            None => eprintln!("  skipped {}: not a font file Typst can read", path.display()),
        }
    }
    Ok(fonts)
}

/// Local-only families (e.g. `["Chirp"]`), for the templates and the workshop.
pub fn added_families(fonts: &[FontFile]) -> Vec<String> {
    let mut families: Vec<String> = fonts.iter().filter(|f| f.added).map(|f| f.family.clone()).collect();
    families.sort();
    families.dedup();
    families
}
