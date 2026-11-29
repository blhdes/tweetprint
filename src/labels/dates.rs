//! Dates as x.com writes them in each language, in your Mac's time zone.
//! X uses the standard formats of each language: "8:50 PM · Mar 21, 2006",
//! "20:50 · 21 mar 2006", "20:50 · 2006年3月21日"…

use chrono::{DateTime, Datelike, Local, TimeZone, Timelike, Utc};

use super::Lang;

/// The date exactly as X writes it under a post: "4:06 AM · Mar 3, 2014".
pub fn date_x(when: DateTime<Utc>, lang: Lang) -> String {
    let t = when.with_timezone(&Local);
    format!("{} · {}", time(&t, lang), day(&t, lang))
}

/// The date for the print styles: day first ("3 mar 2014 · 4:06"),
/// except in English, which keeps X's order.
pub fn date(when: DateTime<Utc>, lang: Lang) -> String {
    let t = when.with_timezone(&Local);
    match lang {
        Lang::En => format!("{} · {}", time(&t, lang), day(&t, lang)),
        _ => format!("{} · {}", day(&t, lang), time(&t, lang)),
    }
}

/// "4:06 AM" in English, "4:06" (24 hours) everywhere else.
fn time<Tz: TimeZone>(t: &DateTime<Tz>, lang: Lang) -> String {
    if lang != Lang::En {
        return format!("{}:{:02}", t.hour(), t.minute());
    }
    let (pm, hour) = t.hour12();
    format!("{hour}:{:02} {}", t.minute(), if pm { "PM" } else { "AM" })
}

fn day<Tz: TimeZone>(t: &DateTime<Tz>, lang: Lang) -> String {
    let (d, y) = (t.day(), t.year());
    let month = t.month0() as usize;
    match lang {
        Lang::En => format!("{} {d}, {y}", MONTHS_EN[month]),
        Lang::Es => format!("{d} {} {y}", MONTHS_ES[month]),
        Lang::De => format!("{d}. {} {y}", MONTHS_DE[month]),
        Lang::Fr => format!("{d} {} {y}", MONTHS_FR[month]),
        Lang::It => format!("{d} {} {y}", MONTHS_IT[month]),
        Lang::PtBr => format!("{d} de {} de {y}", MONTHS_PT[month]),
        Lang::Ja | Lang::ZhHans => format!("{y}年{}月{d}日", month + 1),
    }
}

const MONTHS_EN: [&str; 12] = ["Jan", "Feb", "Mar", "Apr", "May", "Jun", "Jul", "Aug", "Sep", "Oct", "Nov", "Dec"];
const MONTHS_ES: [&str; 12] = ["ene", "feb", "mar", "abr", "may", "jun", "jul", "ago", "sept", "oct", "nov", "dic"];
const MONTHS_DE: [&str; 12] = ["Jan.", "Feb.", "März", "Apr.", "Mai", "Juni", "Juli", "Aug.", "Sept.", "Okt.", "Nov.", "Dez."];
const MONTHS_FR: [&str; 12] = ["janv.", "févr.", "mars", "avr.", "mai", "juin", "juil.", "août", "sept.", "oct.", "nov.", "déc."];
const MONTHS_IT: [&str; 12] = ["gen", "feb", "mar", "apr", "mag", "giu", "lug", "ago", "set", "ott", "nov", "dic"];
const MONTHS_PT: [&str; 12] = ["jan.", "fev.", "mar.", "abr.", "mai.", "jun.", "jul.", "ago.", "set.", "out.", "nov.", "dez."];

#[cfg(test)]
mod tests {
    use super::*;

    /// What x.com showed for @jack's first post (21/3/2006, 20:50 UTC).
    #[test]
    fn same_as_x() {
        let t = Utc.with_ymd_and_hms(2006, 3, 21, 20, 50, 0).unwrap();
        let x = |lang| format!("{} · {}", time(&t, lang), day(&t, lang));
        assert_eq!(x(Lang::En), "8:50 PM · Mar 21, 2006");
        assert_eq!(x(Lang::Es), "20:50 · 21 mar 2006");
        assert_eq!(x(Lang::De), "20:50 · 21. März 2006");
        assert_eq!(x(Lang::Fr), "20:50 · 21 mars 2006");
        assert_eq!(x(Lang::It), "20:50 · 21 mar 2006");
        assert_eq!(x(Lang::Ja), "20:50 · 2006年3月21日");
        assert_eq!(x(Lang::PtBr), "20:50 · 21 de mar. de 2006");
        assert_eq!(x(Lang::ZhHans), "20:50 · 2006年3月21日");
    }
}
