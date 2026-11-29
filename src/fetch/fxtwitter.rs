//! Backup source: FxTwitter's public API (a third-party service).
//! Used when X's own endpoint has nothing, and for long posts.

use anyhow::{Context, Result, bail};
use chrono::{DateTime, Utc};
use reqwest::blocking::Client;
use serde::Deserialize;

use super::syndication::bigger_avatar;
use crate::tweet::{Author, Media, MediaKind, Segment, SegmentKind, Tweet, Verified};

pub fn fetch(client: &Client, id: &str) -> Result<Tweet> {
    let reply: FxReply = client
        .get(format!("https://api.fxtwitter.com/status/{id}"))
        .send()
        .context("FxTwitter request failed")?
        .json()
        .context("FxTwitter sent something unexpected")?;

    let Some(fx) = reply.tweet else {
        bail!("FxTwitter can't see tweet {id} ({}): it may be deleted or from a private account", reply.message);
    };
    Ok(fx.into_tweet())
}

#[derive(Deserialize)]
struct FxReply {
    message: String,
    tweet: Option<FxTweet>,
}

#[derive(Deserialize)]
struct FxTweet {
    url: String,
    id: String,
    text: String,
    author: FxAuthor,
    created_timestamp: i64,
    likes: Option<u64>,
    replies: Option<u64>,
    retweets: Option<u64>,
    quotes: Option<u64>,
    bookmarks: Option<u64>,
    views: Option<u64>,
    lang: Option<String>,
    media: Option<FxMediaList>,
}

#[derive(Deserialize)]
struct FxAuthor {
    name: String,
    screen_name: String,
    avatar_url: Option<String>,
    verification: Option<FxVerification>,
}

#[derive(Deserialize)]
struct FxVerification {
    verified: bool,
    #[serde(rename = "type")]
    kind: Option<String>,
}

#[derive(Deserialize)]
struct FxMediaList {
    #[serde(default)]
    all: Vec<FxMedia>,
}

#[derive(Deserialize)]
struct FxMedia {
    #[serde(rename = "type")]
    kind: String,
    url: String,
    thumbnail_url: Option<String>,
    width: Option<u32>,
    height: Option<u32>,
}

impl FxTweet {
    fn into_tweet(self) -> Tweet {
        let media = self.media.map(|m| m.all).unwrap_or_default();
        Tweet {
            id: self.id,
            url: self.url,
            author: Author {
                name: self.author.name,
                handle: self.author.screen_name,
                avatar_url: self.author.avatar_url.map(|u| bigger_avatar(&u)),
                avatar_file: None,
                verified: self
                    .author
                    .verification
                    .filter(|v| v.verified)
                    .map(|v| Verified::from_x_type(v.kind.as_deref())),
            },
            // FxTwitter already cleans the text; we don't get link positions,
            // so it stays as one plain piece.
            segments: vec![Segment::new(SegmentKind::Text, self.text.trim())],
            created_at: DateTime::from_timestamp(self.created_timestamp, 0).unwrap_or_else(Utc::now),
            likes: self.likes,
            replies: self.replies,
            retweets: self.retweets,
            quotes: self.quotes,
            bookmarks: self.bookmarks,
            views: self.views,
            media: media.into_iter().filter_map(FxMedia::into_media).collect(),
            lang: self.lang,
            source: "fxtwitter".into(),
            fetched_at: Utc::now(),
        }
    }
}

impl FxMedia {
    fn into_media(self) -> Option<Media> {
        let (kind, url) = match self.kind.as_str() {
            "photo" => (MediaKind::Photo, self.url),
            // For videos and GIFs, keep the still frame.
            _ => (MediaKind::Video, self.thumbnail_url?),
        };
        Some(Media { kind, url, width: self.width, height: self.height, file: None })
    }
}
