//! The local library: a copy of every tweet you add (data + images), so
//! exports keep working even if the author deletes the tweet later.
//!
//! Layout on disk:
//! ```text
//! <library>/tweets/<id>/tweet.json
//! <library>/tweets/<id>/avatar.jpg
//! <library>/tweets/<id>/media-1.jpg
//! ```

use std::fs;
use std::path::{Path, PathBuf};

use anyhow::{Context, Result};
use reqwest::blocking::Client;

use crate::fetch;
use crate::tweet::Tweet;

pub struct Library {
    root: PathBuf,
}

impl Library {
    /// Uses `custom` if given, then the `TWEETPRINT_HOME` variable, then
    /// `~/Library/Application Support/tweetprint` (macOS).
    pub fn open(custom: Option<PathBuf>) -> Result<Self> {
        let root = custom
            .or_else(|| std::env::var_os("TWEETPRINT_HOME").map(PathBuf::from))
            .or_else(|| dirs::data_dir().map(|d| d.join("tweetprint")))
            .context("couldn't find a folder for the library; pass --library <folder>")?;
        fs::create_dir_all(root.join("tweets"))
            .with_context(|| format!("couldn't create the library at {}", root.display()))?;
        Ok(Self { root })
    }

    pub fn root(&self) -> &Path {
        &self.root
    }

    fn tweet_dir(&self, id: &str) -> PathBuf {
        self.root.join("tweets").join(id)
    }

    pub fn load(&self, id: &str) -> Result<Option<Tweet>> {
        let path = self.tweet_dir(id).join("tweet.json");
        if !path.exists() {
            return Ok(None);
        }
        let json = fs::read_to_string(&path).with_context(|| format!("couldn't read {}", path.display()))?;
        let tweet = serde_json::from_str(&json).with_context(|| format!("{} is damaged", path.display()))?;
        Ok(Some(tweet))
    }

    /// Returns the saved copy, or fetches and saves it if it's new
    /// (or if `refresh` is on).
    pub fn get_or_fetch(&self, client: &Client, id: &str, refresh: bool) -> Result<(Tweet, bool)> {
        if !refresh
            && let Some(tweet) = self.load(id)? {
                return Ok((tweet, false));
            }
        let mut tweet = fetch::fetch_tweet(client, id)?;
        self.save(client, &mut tweet)?;
        Ok((tweet, true))
    }

    /// Downloads the avatar and images, then writes `tweet.json`.
    pub fn save(&self, client: &Client, tweet: &mut Tweet) -> Result<()> {
        let dir = self.tweet_dir(&tweet.id);
        fs::create_dir_all(&dir).with_context(|| format!("couldn't create {}", dir.display()))?;

        if let Some(url) = &tweet.author.avatar_url {
            tweet.author.avatar_file = Some(self.save_image(client, &tweet.id, "avatar", url)?);
        }
        for (i, media) in tweet.media.iter_mut().enumerate() {
            let url = large_image_url(&media.url);
            media.file = Some(self.save_image(client, &tweet.id, &format!("media-{}", i + 1), &url)?);
        }

        let json = serde_json::to_string_pretty(tweet)?;
        fs::write(dir.join("tweet.json"), json).context("couldn't write tweet.json")?;
        Ok(())
    }

    /// Saves an image and returns its path relative to the library root.
    fn save_image(&self, client: &Client, id: &str, name: &str, url: &str) -> Result<String> {
        let bytes = fetch::download(client, url)?;
        let file = format!("{name}.{}", image_extension(&bytes));
        fs::write(self.tweet_dir(id).join(&file), bytes).with_context(|| format!("couldn't save {file}"))?;
        Ok(format!("tweets/{id}/{file}"))
    }

    /// Every saved tweet, newest first.
    pub fn list(&self) -> Result<Vec<Tweet>> {
        let mut tweets = Vec::new();
        for entry in fs::read_dir(self.root.join("tweets")).context("couldn't read the library")? {
            let id = entry?.file_name().to_string_lossy().to_string();
            if let Some(tweet) = self.load(&id)? {
                tweets.push(tweet);
            }
        }
        tweets.sort_by_key(|t| std::cmp::Reverse(t.created_at));
        Ok(tweets)
    }
}

/// X serves smaller photos by default; ask for the large version (up to 2048 px).
fn large_image_url(url: &str) -> String {
    let base = url.split('?').next().unwrap_or(url);
    if base.contains("pbs.twimg.com/media/") {
        return format!("{base}?name=large");
    }
    url.to_string()
}

/// Picks the file extension from the image's first bytes, not the URL.
fn image_extension(bytes: &[u8]) -> &'static str {
    match bytes {
        [0x89, b'P', b'N', b'G', ..] => "png",
        [b'G', b'I', b'F', ..] => "gif",
        [b'R', b'I', b'F', b'F', _, _, _, _, b'W', b'E', b'B', b'P', ..] => "webp",
        _ => "jpg",
    }
}
