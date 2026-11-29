//! Gets a tweet's data from the internet. No X login involved.
//!
//! Order: X's own embed endpoint first, FxTwitter as backup.

mod fxtwitter;
pub mod segments;
mod syndication;
mod token;

use std::time::Duration;

use anyhow::{Context, Result};
use reqwest::blocking::Client;

use crate::tweet::Tweet;

pub fn http_client() -> Result<Client> {
    Client::builder()
        .user_agent(concat!("tweetprint/", env!("CARGO_PKG_VERSION")))
        .timeout(Duration::from_secs(20))
        .build()
        .context("couldn't set up the HTTP client")
}

/// X's endpoint gives the text with link positions; FxTwitter adds the
/// counts X leaves out (reposts, quotes, bookmarks, views).
pub fn fetch_tweet(client: &Client, id: &str) -> Result<Tweet> {
    let backup = fxtwitter::fetch(client, id);
    match syndication::fetch(client, id) {
        Ok(Some(mut tweet)) => {
            match &backup {
                Ok(extra) => tweet.fill_gaps_from(extra),
                Err(e) => eprintln!("  couldn't get the extra counts for {id} ({e:#}); exporting without them"),
            }
            return Ok(tweet);
        }
        Ok(None) => {}
        // Not fatal: say what happened and use the backup.
        Err(e) => eprintln!("  X endpoint failed for {id} ({e:#}), using FxTwitter…"),
    }
    backup.with_context(|| format!("couldn't get tweet {id} from any source"))
}

/// Downloads an image (avatar or photo) and returns its bytes.
pub fn download(client: &Client, url: &str) -> Result<Vec<u8>> {
    let bytes = client
        .get(url)
        .send()
        .and_then(|r| r.error_for_status())
        .and_then(|r| r.bytes())
        .with_context(|| format!("couldn't download {url}"))?;
    Ok(bytes.to_vec())
}
