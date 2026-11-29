//! Gets a tweet's data from the internet. No X login involved.
//!
//! Order: X's own embed endpoint first, FxTwitter as backup.

mod fxtwitter;
pub mod segments;
mod syndication;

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

pub fn fetch_tweet(client: &Client, id: &str) -> Result<Tweet> {
    match syndication::fetch(client, id) {
        Ok(Some(tweet)) => return Ok(tweet),
        Ok(None) => {}
        // Not fatal: say what happened and try the backup.
        Err(e) => eprintln!("  X endpoint failed for {id} ({e:#}), trying FxTwitter…"),
    }
    fxtwitter::fetch(client, id).with_context(|| format!("couldn't get tweet {id} from any source"))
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
