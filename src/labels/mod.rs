//! Human-friendly text for dates, counts and their words ("3 mar 2014",
//! "1,8 M", "Me gusta"), in every language the app speaks.
//! Done here instead of in the templates so every style agrees.
//!
//! The languages are the ones Culla and CullaMusic use. Formats copy what
//! x.com shows in each language (checked on 29/11/2026): `dates.rs`,
//! `numbers.rs` and `words.rs`.

mod dates;
mod numbers;
mod words;

pub use dates::{date, date_x};
pub use numbers::count;
pub use words::Words;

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
