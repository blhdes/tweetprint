//! The data a template receives: the tweets plus ready-made labels
//! (dates, counts), so templates don't do any formatting themselves.

use serde::Serialize;

use super::{Options, Theme};
use crate::labels::{self, Lang, Words};
use crate::tweet::Tweet;

/// Everything the template receives, as JSON in `sys.inputs.data`.
#[derive(Serialize)]
pub(super) struct TemplateData<'a> {
    tweets: Vec<TweetView<'a>>,
    theme: Theme,
    /// Typst's language code ("pt", not "pt-BR").
    lang: &'static str,
    /// "Reposts", "Me gusta"… as X's stats row writes them.
    words: Words,
    /// The same words for running text ("me gusta").
    words_lower: Words,
    page: PageView,
    /// Local-only font families from `assets/fonts/local/` (e.g. Chirp).
    user_fonts: Vec<String>,
    tokens: &'a serde_json::Map<String, serde_json::Value>,
}

impl<'a> TemplateData<'a> {
    pub(super) fn new(tweets: &'a [Tweet], opts: &'a Options, user_fonts: Vec<String>) -> Self {
        Self {
            tweets: tweets.iter().map(|t| TweetView::new(t, opts.lang)).collect(),
            theme: opts.theme,
            lang: opts.lang.typst(),
            words: Words::of(opts.lang),
            words_lower: Words::lower(opts.lang),
            page: PageView { width: opts.canvas.width_pt, height: opts.canvas.height_pt },
            user_fonts,
            tokens: &opts.tokens,
        }
    }
}

#[derive(Serialize)]
struct PageView {
    width: f64,
    height: f64,
}

/// A tweet plus ready-made labels.
#[derive(Serialize)]
struct TweetView<'a> {
    #[serde(flatten)]
    tweet: &'a Tweet,
    char_count: usize,
    date_label: String,
    date_x_label: String,
    short_url: String,
    counts: Counts,
}

/// Counts as short labels ("1,9 M"); missing or zero counts are left out.
#[derive(Serialize)]
struct Counts {
    replies: Option<String>,
    retweets: Option<String>,
    quotes: Option<String>,
    likes: Option<String>,
    bookmarks: Option<String>,
    views: Option<String>,
}

impl<'a> TweetView<'a> {
    fn new(tweet: &'a Tweet, lang: Lang) -> Self {
        let label = |n: Option<u64>| n.filter(|n| *n > 0).map(|n| labels::count(n, lang));
        Self {
            char_count: tweet.plain_text().chars().count(),
            date_label: labels::date(tweet.created_at, lang),
            date_x_label: labels::date_x(tweet.created_at, lang),
            short_url: tweet.url.trim_start_matches("https://").to_string(),
            counts: Counts {
                replies: label(tweet.replies),
                retweets: label(tweet.retweets),
                quotes: label(tweet.quotes),
                likes: label(tweet.likes),
                bookmarks: label(tweet.bookmarks),
                views: label(tweet.views),
            },
            tweet,
        }
    }
}

/// The per-tweet data the templates get, as JSON (the workshop uses it too).
pub fn tweet_views(tweets: &[Tweet], lang: Lang) -> serde_json::Value {
    let views: Vec<_> = tweets.iter().map(|t| TweetView::new(t, lang)).collect();
    serde_json::json!(views)
}

/// The labels in every language, for the workshop's language menu:
/// `{"es": {words, words_lower, tweets: [{date_label, date_x_label, counts}…]}…}`.
pub fn labels_by_lang(tweets: &[Tweet]) -> serde_json::Value {
    let mut out = serde_json::Map::new();
    for lang in Lang::ALL {
        let labels: Vec<_> = tweets
            .iter()
            .map(|t| {
                let v = TweetView::new(t, lang);
                serde_json::json!({ "date_label": v.date_label, "date_x_label": v.date_x_label, "counts": v.counts })
            })
            .collect();
        let entry = serde_json::json!({ "words": Words::of(lang), "words_lower": Words::lower(lang), "tweets": labels });
        out.insert(lang.code().to_string(), entry);
    }
    serde_json::Value::Object(out)
}
