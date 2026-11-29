//! What a tweet looks like inside the app, and how to read a tweet link.

use chrono::{DateTime, Utc};
use serde::{Deserialize, Serialize};

/// A tweet saved in the local library, already cleaned up and ready to draw.
#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct Tweet {
    pub id: String,
    pub url: String,
    pub author: Author,
    /// The visible text, split into pieces so a template can color
    /// links, @mentions and #hashtags differently from plain text.
    pub segments: Vec<Segment>,
    pub created_at: DateTime<Utc>,
    pub likes: Option<u64>,
    pub replies: Option<u64>,
    pub media: Vec<Media>,
    pub lang: Option<String>,
    /// Which service the data came from ("syndication" or "fxtwitter").
    pub source: String,
    pub fetched_at: DateTime<Utc>,
}

#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct Author {
    pub name: String,
    /// The @handle, without the "@".
    pub handle: String,
    pub avatar_url: Option<String>,
    /// Local copy of the avatar, relative to the library folder.
    pub avatar_file: Option<String>,
}

#[derive(Debug, Clone, Copy, PartialEq, Eq, Serialize, Deserialize)]
#[serde(rename_all = "lowercase")]
pub enum SegmentKind {
    Text,
    Link,
    Mention,
    Hashtag,
    Cashtag,
}

#[derive(Debug, Clone, PartialEq, Eq, Serialize, Deserialize)]
pub struct Segment {
    pub kind: SegmentKind,
    pub text: String,
}

impl Segment {
    pub fn new(kind: SegmentKind, text: impl Into<String>) -> Self {
        Self { kind, text: text.into() }
    }
}

#[derive(Debug, Clone, Copy, PartialEq, Eq, Serialize, Deserialize)]
#[serde(rename_all = "lowercase")]
pub enum MediaKind {
    Photo,
    /// For videos and GIFs we keep the still frame (the "poster").
    Video,
}

#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct Media {
    pub kind: MediaKind,
    pub url: String,
    pub width: Option<u32>,
    pub height: Option<u32>,
    /// Local copy of the image, relative to the library folder.
    pub file: Option<String>,
}

impl Tweet {
    /// The whole visible text as one plain string.
    pub fn plain_text(&self) -> String {
        self.segments.iter().map(|s| s.text.as_str()).collect()
    }
}

/// Finds the tweet ID in a link, or accepts a bare ID.
///
/// Works with x.com, twitter.com, mobile.twitter.com, fxtwitter.com,
/// vxtwitter.com and links with extra bits like `?s=20` or `/photo/1`.
pub fn parse_tweet_id(input: &str) -> Option<String> {
    let input = input.trim();
    if is_id(input) {
        return Some(input.to_string());
    }

    let after_status = input
        .split_once("/status/")
        .or_else(|| input.split_once("/statuses/"))?
        .1;
    let id: String = after_status.chars().take_while(char::is_ascii_digit).collect();
    if !is_id(&id) {
        return None;
    }
    Some(id)
}

fn is_id(s: &str) -> bool {
    !s.is_empty() && s.len() <= 20 && s.chars().all(|c| c.is_ascii_digit())
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn reads_ids_from_all_kinds_of_links() {
        let cases = [
            ("https://x.com/jack/status/20", "20"),
            ("https://twitter.com/jack/status/20?s=46&t=abc", "20"),
            ("https://mobile.twitter.com/jack/status/20/photo/1", "20"),
            ("https://fxtwitter.com/jack/status/20", "20"),
            ("https://x.com/i/web/status/1585841080431321088", "1585841080431321088"),
            ("  1585841080431321088 ", "1585841080431321088"),
        ];
        for (link, id) in cases {
            assert_eq!(parse_tweet_id(link).as_deref(), Some(id), "link: {link}");
        }
    }

    #[test]
    fn rejects_links_that_are_not_tweets() {
        assert_eq!(parse_tweet_id("https://x.com/jack"), None);
        assert_eq!(parse_tweet_id("https://x.com/jack/status/"), None);
        assert_eq!(parse_tweet_id("hello"), None);
    }
}
