//! The date that can go next to the author ("3 mar 2014"), in the languages
//! Culla and CullaMusic use. Formats copy what x.com shows in each language
//! (checked on 29/11/2026). Days follow your Mac's time zone.

use chrono::{DateTime, Datelike, Local, TimeZone, Utc};

#[derive(Debug, Clone, Copy, PartialEq, Eq, clap::ValueEnum)]
pub enum Lang {
    En,
    Es,
    De,
    Fr,
    It,
    Ja,
    #[value(name = "pt-BR", aliases = ["pt", "pt-br"])]
    PtBr,
    #[value(name = "zh-Hans", aliases = ["zh", "zh-hans"])]
    ZhHans,
}

impl Lang {
    pub const ALL: [Lang; 8] = [Lang::En, Lang::Es, Lang::De, Lang::Fr, Lang::It, Lang::Ja, Lang::PtBr, Lang::ZhHans];

    /// The name used on the command line (`--lang pt-BR`).
    pub fn code(self) -> &'static str {
        match self {
            Lang::En => "en",
            Lang::Es => "es",
            Lang::De => "de",
            Lang::Fr => "fr",
            Lang::It => "it",
            Lang::Ja => "ja",
            Lang::PtBr => "pt-BR",
            Lang::ZhHans => "zh-Hans",
        }
    }

    /// The language code Typst wants (two letters, no region).
    pub fn typst(self) -> &'static str {
        match self {
            Lang::PtBr => "pt",
            Lang::ZhHans => "zh",
            other => other.code(),
        }
    }
}

/// "3 mar 2014", in your Mac's time zone.
pub fn day(when: DateTime<Utc>, lang: Lang) -> String {
    write_day(&when.with_timezone(&Local), lang)
}

/// "2014": the same in every language.
pub fn year(when: DateTime<Utc>) -> String {
    when.with_timezone(&Local).year().to_string()
}

fn write_day<Tz: TimeZone>(t: &DateTime<Tz>, lang: Lang) -> String {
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

    /// What x.com showed for @jack's first post (21/3/2006).
    #[test]
    fn same_as_x() {
        let t = Utc.with_ymd_and_hms(2006, 3, 21, 20, 50, 0).unwrap();
        let x = |lang| write_day(&t, lang);
        assert_eq!(x(Lang::En), "Mar 21, 2006");
        assert_eq!(x(Lang::Es), "21 mar 2006");
        assert_eq!(x(Lang::De), "21. März 2006");
        assert_eq!(x(Lang::Fr), "21 mars 2006");
        assert_eq!(x(Lang::It), "21 mar 2006");
        assert_eq!(x(Lang::Ja), "2006年3月21日");
        assert_eq!(x(Lang::PtBr), "21 de mar. de 2006");
        assert_eq!(x(Lang::ZhHans), "2006年3月21日");
    }
}
