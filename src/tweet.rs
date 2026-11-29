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
    #[serde(default)]
    pub retweets: Option<u64>,
    #[serde(default)]
    pub quotes: Option<u64>,
    #[serde(default)]
    pub bookmarks: Option<u64>,
    /// Only tweets from late 2022 on have a view count.
    #[serde(default)]
    pub views: Option<u64>,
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
    /// The account's real verification on X, if any. Only ever filled from
    /// X's data: the app never lets you mark an account as verified.
    #[serde(default)]
    pub verified: Option<Verified>,
}

/// Which badge X shows next to the name.
#[derive(Debug, Clone, Copy, PartialEq, Eq, Serialize, Deserialize)]
#[serde(rename_all = "lowercase")]
pub enum Verified {
    /// Blue check (people, paid or legacy).
    Blue,
    /// Gold check (companies and organizations).
    Business,
    /// Grey check (governments and officials).
    Government,
}

impl Verified {
    /// Reads X's own wording ("Business", "government", "individual"…).
    pub fn from_x_type(kind: Option<&str>) -> Self {
        match kind.map(str::to_ascii_lowercase).as_deref() {
            Some("business") => Verified::Business,
            Some("government") => Verified::Government,
            _ => Verified::Blue,
        }
    }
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

    /// Fills in counts and verification that `other` (same tweet, another
    /// source) knows and this one doesn't.
    pub fn fill_gaps_from(&mut self, other: &Tweet) {
        let fill = |mine: &mut Option<u64>, theirs: Option<u64>| {
            if mine.is_none() {
                *mine = theirs;
            }
        };
        fill(&mut self.likes, other.likes);
        fill(&mut self.replies, other.replies);
        fill(&mut self.retweets, other.retweets);
        fill(&mut self.quotes, other.quotes);
        fill(&mut self.bookmarks, other.bookmarks);
        fill(&mut self.views, other.views);
        // The backup source tells business/government apart more reliably.
        if other.author.verified.is_some() {
            self.author.verified = other.author.verified;
        }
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
    fn reads_x_verification_types() {
        assert_eq!(Verified::from_x_type(Some("Business")), Verified::Business);
        assert_eq!(Verified::from_x_type(Some("government")), Verified::Government);
        assert_eq!(Verified::from_x_type(Some("individual")), Verified::Blue);
        assert_eq!(Verified::from_x_type(None), Verified::Blue);
    }

    #[test]
    fn rejects_links_that_are_not_tweets() {
        assert_eq!(parse_tweet_id("https://x.com/jack"), None);
        assert_eq!(parse_tweet_id("https://x.com/jack/status/"), None);
        assert_eq!(parse_tweet_id("hello"), None);
    }
}
