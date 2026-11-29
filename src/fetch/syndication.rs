//! Main source: X's own "syndication" endpoint, the one its embedded
//! tweets use. No login needed. It's unofficial, so X may change it.

use anyhow::{Context, Result};
use chrono::{DateTime, Utc};
use reqwest::blocking::Client;
use serde::Deserialize;

use super::segments::{Span, build_segments};
use crate::tweet::{Author, Media, MediaKind, SegmentKind, Tweet, Verified};

const ENDPOINT: &str = "https://cdn.syndication.twimg.com/tweet-result";

/// Returns `Ok(None)` when X has no public data for this tweet
/// (deleted, private account, or a long post we can't read in full here).
pub fn fetch(client: &Client, id: &str) -> Result<Option<Tweet>> {
    let raw: serde_json::Value = client
        .get(ENDPOINT)
        .query(&[("id", id), ("lang", "en"), ("token", &token(id))])
        .send()
        .and_then(|r| r.error_for_status())
        .context("syndication request failed")?
        .json()
        .context("syndication sent something that isn't JSON")?;

    if raw.get("__typename").and_then(|v| v.as_str()) != Some("Tweet") {
        return Ok(None);
    }
    // Long posts ("note tweets") come cut short here; let the fallback get them.
    if raw.get("note_tweet").is_some() {
        return Ok(None);
    }

    let syn: SynTweet = serde_json::from_value(raw).context("unexpected syndication format")?;
    Ok(Some(syn.into_tweet()))
}

/// The endpoint wants a `token`. This mirrors how X's embed script makes it
/// (from the ID). Right now the server only checks that it exists.
fn token(id: &str) -> String {
    let n: f64 = id.parse().unwrap_or(0.0);
    let x = n / 1e15 * std::f64::consts::PI;
    let (integer, fraction) = js_base36_parts(x);
    let digits: String = fraction.iter().filter_map(|d| std::char::from_digit(*d, 36)).collect();
    format!("{}{digits}", to_base36(integer)).replace('0', "")
}

/// Same digits JavaScript's `x.toString(36)` gives: it stops once the
/// remaining digits would be below the float's precision, then rounds.
fn js_base36_parts(x: f64) -> (u64, Vec<u32>) {
    let mut integer = x.trunc() as u64;
    let mut fraction = x.fract();
    let mut delta = (0.5 * (f64::from_bits(x.to_bits() + 1) - x)).max(f64::from_bits(1));
    let mut digits: Vec<u32> = Vec::new();
    while fraction >= delta {
        fraction *= 36.0;
        delta *= 36.0;
        let digit = fraction.trunc() as u32;
        digits.push(digit);
        fraction -= digit as f64;
        let round_up = fraction > 0.5 || (fraction == 0.5 && digit % 2 == 1);
        if round_up && fraction + delta > 1.0 {
            // Carry the +1 leftwards, dropping digits that overflow.
            loop {
                match digits.pop() {
                    None => {
                        integer += 1;
                        break;
                    }
                    Some(d) if d + 1 < 36 => {
                        digits.push(d + 1);
                        break;
                    }
                    Some(_) => {}
                }
            }
            break;
        }
    }
    (integer, digits)
}

fn to_base36(mut n: u64) -> String {
    let mut digits = Vec::new();
    loop {
        digits.push(std::char::from_digit((n % 36) as u32, 36).unwrap_or('0'));
        n /= 36;
        if n == 0 {
            break;
        }
    }
    digits.iter().rev().collect()
}

#[derive(Deserialize)]
struct SynTweet {
    id_str: String,
    text: String,
    created_at: DateTime<Utc>,
    display_text_range: Option<[usize; 2]>,
    #[serde(default)]
    entities: SynEntities,
    user: SynUser,
    favorite_count: Option<u64>,
    conversation_count: Option<u64>,
    #[serde(rename = "mediaDetails", default)]
    media_details: Vec<SynMedia>,
    lang: Option<String>,
}

#[derive(Deserialize, Default)]
#[serde(default)]
struct SynEntities {
    hashtags: Vec<SynTag>,
    symbols: Vec<SynTag>,
    user_mentions: Vec<SynIndexed>,
    urls: Vec<SynUrl>,
    media: Vec<SynIndexed>,
}

#[derive(Deserialize)]
struct SynTag {
    indices: [usize; 2],
}

#[derive(Deserialize)]
struct SynIndexed {
    indices: [usize; 2],
}

#[derive(Deserialize)]
struct SynUrl {
    indices: [usize; 2],
    display_url: String,
}

#[derive(Deserialize)]
struct SynUser {
    name: String,
    screen_name: String,
    profile_image_url_https: Option<String>,
    #[serde(default)]
    is_blue_verified: bool,
    /// Old-style ("legacy") verification.
    #[serde(default)]
    verified: bool,
    verified_type: Option<String>,
}

#[derive(Deserialize)]
struct SynMedia {
    #[serde(rename = "type")]
    kind: String,
    media_url_https: String,
    original_info: Option<SynSize>,
}

#[derive(Deserialize)]
struct SynSize {
    width: u32,
    height: u32,
}

impl SynTweet {
    fn into_tweet(self) -> Tweet {
        let e = &self.entities;
        let span = |[start, end]: [usize; 2], kind, replacement| Span { start, end, kind, replacement };
        let mut spans = Vec::new();
        spans.extend(e.hashtags.iter().map(|t| span(t.indices, Some(SegmentKind::Hashtag), None)));
        spans.extend(e.symbols.iter().map(|t| span(t.indices, Some(SegmentKind::Cashtag), None)));
        spans.extend(e.user_mentions.iter().map(|m| span(m.indices, Some(SegmentKind::Mention), None)));
        spans.extend(e.urls.iter().map(|u| span(u.indices, Some(SegmentKind::Link), Some(u.display_url.clone()))));
        spans.extend(e.media.iter().map(|m| span(m.indices, None, None)));

        let segments = build_segments(&self.text, self.display_text_range, spans);
        let handle = self.user.screen_name;

        Tweet {
            url: format!("https://x.com/{handle}/status/{}", self.id_str),
            id: self.id_str,
            author: Author {
                name: self.user.name,
                handle,
                avatar_url: self.user.profile_image_url_https.map(|u| bigger_avatar(&u)),
                avatar_file: None,
                verified: (self.user.is_blue_verified || self.user.verified || self.user.verified_type.is_some())
                    .then(|| Verified::from_x_type(self.user.verified_type.as_deref())),
            },
            segments,
            created_at: self.created_at,
            likes: self.favorite_count,
            replies: self.conversation_count,
            retweets: None,
            quotes: None,
            bookmarks: None,
            views: None,
            media: self.media_details.into_iter().map(SynMedia::into_media).collect(),
            lang: self.lang,
            source: "syndication".into(),
            fetched_at: Utc::now(),
        }
    }
}

impl SynMedia {
    fn into_media(self) -> Media {
        let kind = if self.kind == "photo" { MediaKind::Photo } else { MediaKind::Video };
        Media {
            kind,
            url: self.media_url_https,
            width: self.original_info.as_ref().map(|s| s.width),
            height: self.original_info.as_ref().map(|s| s.height),
            file: None,
        }
    }
}

/// X gives a 48 px avatar (`_normal`); ask for the 400 px one for printing.
pub fn bigger_avatar(url: &str) -> String {
    url.replace("_normal.", "_400x400.")
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn token_matches_x_embed_script() {
        // Values computed with the same formula in JavaScript.
        assert_eq!(token("440322224407314432"), "12fb9qdo78ad");
        assert_eq!(token("1585841080431321088"), "3ue2efeb2g");
    }

    #[test]
    fn asks_for_the_big_avatar() {
        assert_eq!(
            bigger_avatar("https://pbs.twimg.com/profile_images/1/abc_normal.jpg"),
            "https://pbs.twimg.com/profile_images/1/abc_400x400.jpg"
        );
    }
}
