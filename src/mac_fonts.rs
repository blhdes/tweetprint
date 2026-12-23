//! The Mac's own fonts for what Inter can't write: emoji, Japanese, Chinese,
//! Korean, Arabic… Only the ones a tweet needs, read from disk once.
//! (typst-as-lib's own font search reads the whole file again every time a
//! font is used, which made a Japanese tweet take a minute.)

use typst::text::{Font, FontInfo, FontStyle};
use typst_kit::fonts::{FontPath, FontSource, system};

use crate::tweet::Tweet;

/// Tried first, in this order, so the result matches Inter (sans serif).
/// Chinese and Japanese share characters but not their shapes, so the
/// tweet's language decides which one goes first.
fn preferred(lang: Option<&str>) -> [&'static str; 5] {
    match lang {
        Some(l) if l.starts_with("zh") => ["Apple Color Emoji", "PingFang SC", "Hiragino Sans GB", "Hiragino Sans", "Apple SD Gothic Neo"],
        _ => ["Apple Color Emoji", "Hiragino Sans", "PingFang SC", "Hiragino Sans GB", "Apple SD Gothic Neo"],
    }
}

/// The extra fonts for the characters `have` doesn't cover, and their family
/// names in the order the templates should try them.
pub fn for_tweets(tweets: &[Tweet], have: &[FontInfo]) -> (Vec<Font>, Vec<String>) {
    let mut missing: Vec<(char, Option<&str>)> = Vec::new();
    for t in tweets {
        for c in t.plain_text().chars().chain(t.author.name.chars()) {
            let known = c.is_whitespace() || c.is_control() || missing.iter().any(|(m, _)| *m == c);
            if !known && !have.iter().any(|f| f.coverage.contains(c as u32)) {
                missing.push((c, t.lang.as_deref()));
            }
        }
    }
    if missing.is_empty() {
        return (vec![], vec![]);
    }

    let on_mac: Vec<(FontPath, FontInfo)> = system().filter(|(_, f)| f.variant.style == FontStyle::Normal).collect();
    let mut families: Vec<String> = Vec::new();
    for (c, lang) in missing {
        let covers = |f: &FontInfo| f.coverage.contains(c as u32);
        if on_mac.iter().any(|(_, f)| families.contains(&f.family) && covers(f)) {
            continue;
        }
        let family = preferred(lang)
            .into_iter()
            .find(|name| on_mac.iter().any(|(_, f)| f.family == *name && covers(f)))
            .or_else(|| on_mac.iter().find(|(_, f)| covers(f)).map(|(_, f)| f.family.as_str()));
        match family {
            Some(name) => families.push(name.to_string()),
            None => eprintln!("  no font on this Mac has the character {c:?} (U+{:04X})", c as u32),
        }
    }

    // Only the weights the styles use; the other ones are megabytes for nothing.
    let fonts = on_mac
        .iter()
        .filter(|(_, f)| families.contains(&f.family) && (400..=700).contains(&f.variant.weight.to_number()))
        .filter_map(|(path, _)| path.load())
        .collect();
    (fonts, families)
}
