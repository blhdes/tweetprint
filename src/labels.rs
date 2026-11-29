//! Human-friendly text for dates and counts ("3 mar. 2014", "1,9 M").
//! Done here instead of in the templates so every style agrees.

use chrono::{DateTime, Local, Utc};

#[derive(Debug, Clone, Copy, PartialEq, Eq, clap::ValueEnum, serde::Serialize)]
#[serde(rename_all = "lowercase")]
pub enum Lang {
    Es,
    En,
}

const MONTHS_ES: [&str; 12] = [
    "ene.", "feb.", "mar.", "abr.", "may.", "jun.", "jul.", "ago.", "sept.", "oct.", "nov.", "dic.",
];
const MONTHS_EN: [&str; 12] = [
    "Jan", "Feb", "Mar", "Apr", "May", "Jun", "Jul", "Aug", "Sep", "Oct", "Nov", "Dec",
];

/// The date in your Mac's time zone, like X shows it.
pub fn date(when: DateTime<Utc>, lang: Lang) -> String {
    use chrono::{Datelike, Timelike};
    let t = when.with_timezone(&Local);
    let month = t.month0() as usize;
    match lang {
        Lang::Es => format!("{} {} {} · {}:{:02}", t.day(), MONTHS_ES[month], t.year(), t.hour(), t.minute()),
        Lang::En => {
            let (pm, hour) = t.hour12();
            let ampm = if pm { "PM" } else { "AM" };
            format!("{hour}:{:02} {ampm} · {} {}, {}", t.minute(), MONTHS_EN[month], t.day(), t.year())
        }
    }
}

/// The date exactly as X writes it under a post: "4:06 a. m. · 3 mar. 2014".
pub fn date_x(when: DateTime<Utc>, lang: Lang) -> String {
    use chrono::{Datelike, Timelike};
    let t = when.with_timezone(&Local);
    let (pm, hour) = t.hour12();
    let month = t.month0() as usize;
    match lang {
        Lang::Es => {
            let ampm = if pm { "p. m." } else { "a. m." };
            format!("{hour}:{:02} {ampm} · {} {} {}", t.minute(), t.day(), MONTHS_ES[month], t.year())
        }
        Lang::En => date(when, Lang::En),
    }
}

/// Short counts: 12.345 → "12,3 mil" / "12.3K"; 1.889.639 → "1,9 M" / "1.9M".
pub fn count(n: u64, lang: Lang) -> String {
    let (value, es_unit, en_unit) = match n {
        0..=9_999 => return group_thousands(n, lang),
        10_000..=999_999 => (n as f64 / 1_000.0, " mil", "K"),
        _ => (n as f64 / 1_000_000.0, " M", "M"),
    };
    let rounded = format!("{value:.1}");
    let rounded = rounded.trim_end_matches(".0");
    match lang {
        Lang::Es => format!("{}{es_unit}", rounded.replace('.', ",")),
        Lang::En => format!("{rounded}{en_unit}"),
    }
}

fn group_thousands(n: u64, lang: Lang) -> String {
    if n < 1_000 {
        return n.to_string();
    }
    let sep = if lang == Lang::Es { "." } else { "," };
    format!("{}{sep}{:03}", n / 1_000, n % 1_000)
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn short_counts() {
        assert_eq!(count(7, Lang::Es), "7");
        assert_eq!(count(1_234, Lang::Es), "1.234");
        assert_eq!(count(1_234, Lang::En), "1,234");
        assert_eq!(count(12_345, Lang::Es), "12,3 mil");
        assert_eq!(count(20_000, Lang::En), "20K");
        assert_eq!(count(1_889_639, Lang::Es), "1,9 M");
        assert_eq!(count(1_889_639, Lang::En), "1.9M");
    }
}
