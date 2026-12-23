//! What a template receives about each tweet: its words, its photos and who
//! wrote it. Nothing else reaches the image (no links, counts or badges).

use serde::Serialize;

use super::clean::text_without_links;
use super::{Options, Theme};
use crate::dates::{self, Lang};
use crate::tweet::{Media, Tweet};

/// Everything the template receives, as JSON in `sys.inputs.data`.
#[derive(Serialize)]
pub(super) struct TemplateData<'a> {
    tweets: Vec<TweetView<'a>>,
    theme: Theme,
    /// Typst's language code ("pt", not "pt-BR").
    lang: &'static str,
    page: PageView,
    /// Local-only font families from `assets/fonts/local/` (e.g. Chirp).
    user_fonts: Vec<String>,
    /// The Mac's fonts for what Inter lacks (emoji, Japanese…).
    extra_fonts: Vec<String>,
    tokens: &'a serde_json::Map<String, serde_json::Value>,
}

impl<'a> TemplateData<'a> {
    pub(super) fn new(tweets: &'a [Tweet], opts: &'a Options, user_fonts: Vec<String>, extra_fonts: Vec<String>) -> Self {
        Self {
            tweets: tweets.iter().map(|t| TweetView::new(t, opts.lang)).collect(),
            theme: opts.theme,
            lang: opts.lang.typst(),
            page: PageView { width: opts.canvas.width_pt, height: opts.canvas.height_pt },
            user_fonts,
            extra_fonts,
            tokens: &opts.tokens,
        }
    }
}

#[derive(Serialize)]
struct PageView {
    width: f64,
    height: f64,
}

#[derive(Serialize)]
struct TweetView<'a> {
    text: String,
    name: &'a str,
    /// Without the "@".
    handle: &'a str,
    avatar_file: Option<&'a str>,
    media: Vec<&'a Media>,
    /// "3 mar 2014"
    day: String,
    /// "2014"
    year: String,
}

impl<'a> TweetView<'a> {
    fn new(tweet: &'a Tweet, lang: Lang) -> Self {
        Self {
            text: text_without_links(tweet),
            name: &tweet.author.name,
            handle: &tweet.author.handle,
            avatar_file: tweet.author.avatar_file.as_deref(),
            media: tweet.media.iter().filter(|m| m.file.is_some()).collect(),
            day: dates::day(tweet.created_at, lang),
            year: dates::year(tweet.created_at),
        }
    }
}

/// The same data for the workshop page, plus each tweet's link (for the line
/// to paste) and its date in every language (`days.es` = "3 mar 2014").
pub fn workshop_views(tweets: &[Tweet]) -> Result<serde_json::Value, serde_json::Error> {
    let mut out = Vec::new();
    for tweet in tweets {
        let mut view = serde_json::to_value(TweetView::new(tweet, Lang::En))?;
        let days: serde_json::Map<_, _> =
            Lang::ALL.iter().map(|l| (l.code().to_string(), dates::day(tweet.created_at, *l).into())).collect();
        view["url"] = tweet.url.as_str().into();
        view["days"] = days.into();
        out.push(view);
    }
    Ok(out.into())
}
