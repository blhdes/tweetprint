//! Short counts ("19K", "1,8 M", "2.5万"): each language's standard short
//! form, cut down instead of rounded up like x.com does (25.516 → "25K").
//!
//! Two of x.com's own quirks are left out on purpose: it drops the decimals of
//! millions in Spanish, German, French, Italian and Portuguese ("2 M" for 2.5
//! million), and uses "K" in Italian. Here every language keeps its standard form.

use super::Lang;

/// How a language writes short numbers.
struct Style {
    decimal: char,
    /// Thousands separator for full numbers (only languages with no short
    /// form for thousands need one).
    group: Option<char>,
    /// (size, suffix), smallest first. The suffix carries its own space.
    units: &'static [(u64, &'static str)],
}

/// Units after a number take a no-break space ("\u{a0}") so they never
/// end up alone on the next line.
fn style(lang: Lang) -> Style {
    match lang {
        Lang::En => Style { decimal: '.', group: None, units: &[(1_000, "K"), (1_000_000, "M"), (1_000_000_000, "B")] },
        Lang::Es => Style { decimal: ',', group: None, units: &[(1_000, "\u{a0}mil"), (1_000_000, "\u{a0}M")] },
        Lang::De => Style { decimal: ',', group: Some('.'), units: &[(1_000_000, "\u{a0}Mio."), (1_000_000_000, "\u{a0}Mrd.")] },
        Lang::Fr => Style { decimal: ',', group: None, units: &[(1_000, "\u{a0}k"), (1_000_000, "\u{a0}M"), (1_000_000_000, "\u{a0}Md")] },
        Lang::It => Style { decimal: ',', group: Some('.'), units: &[(1_000_000, "\u{a0}Mln"), (1_000_000_000, "\u{a0}Mld")] },
        Lang::Ja => Style { decimal: '.', group: None, units: &[(10_000, "万"), (100_000_000, "億")] },
        Lang::PtBr => Style { decimal: ',', group: None, units: &[(1_000, "\u{a0}mil"), (1_000_000, "\u{a0}mi"), (1_000_000_000, "\u{a0}bi")] },
        Lang::ZhHans => Style { decimal: '.', group: None, units: &[(10_000, "万"), (100_000_000, "亿")] },
    }
}

pub fn count(n: u64, lang: Lang) -> String {
    let style = style(lang);
    let Some(&(size, suffix)) = style.units.iter().rev().find(|(size, _)| n >= *size) else {
        return full(n, style.group);
    };
    // One decimal below 10 units ("2.5M"), none above ("134K"); always cut down.
    let whole = n / size;
    if whole >= 10 {
        return format!("{whole}{suffix}");
    }
    let tenth = n * 10 / size % 10;
    if tenth == 0 { format!("{whole}{suffix}") } else { format!("{whole}{}{tenth}{suffix}", style.decimal) }
}

/// The whole number, grouped from five digits on ("3059", "11.205").
fn full(n: u64, group: Option<char>) -> String {
    let digits = n.to_string();
    let Some(sep) = group.filter(|_| n >= 10_000) else {
        return digits;
    };
    let mut out = String::new();
    for (i, ch) in digits.chars().enumerate() {
        if i > 0 && (digits.len() - i) % 3 == 0 {
            out.push(sep);
        }
        out.push(ch);
    }
    out
}

#[cfg(test)]
mod tests {
    use super::*;

    /// Values x.com showed on 29/11/2026 for @jack's and Ellen's posts.
    #[test]
    fn same_as_x() {
        let nb = |s: &str| s.replace(' ', "\u{a0}");
        assert_eq!(count(716, Lang::En), "716");
        assert_eq!(count(3_059, Lang::En), "3K");
        assert_eq!(count(25_516, Lang::En), "25K");
        assert_eq!(count(1_889_639, Lang::En), "1.8M");
        assert_eq!(count(2_525_000, Lang::En), "2.5M");
        assert_eq!(count(8_054, Lang::Es), nb("8 mil"));
        assert_eq!(count(158_633, Lang::Es), nb("158 mil"));
        assert_eq!(count(1_889_639, Lang::Es), nb("1,8 M"));
        assert_eq!(count(3_059, Lang::De), "3059");
        assert_eq!(count(134_353, Lang::De), "134.353");
        assert_eq!(count(2_525_000, Lang::De), nb("2,5 Mio."));
        assert_eq!(count(19_264, Lang::Fr), nb("19 k"));
        assert_eq!(count(158_633, Lang::It), "158.633");
        assert_eq!(count(3_059, Lang::Ja), "3059");
        assert_eq!(count(25_516, Lang::Ja), "2.5万");
        assert_eq!(count(325_217, Lang::Ja), "32万");
        assert_eq!(count(1_889_639, Lang::Ja), "188万");
        assert_eq!(count(3_059, Lang::PtBr), nb("3 mil"));
        assert_eq!(count(19_264, Lang::ZhHans), "1.9万");
    }
}
