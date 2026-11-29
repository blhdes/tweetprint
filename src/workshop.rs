//! `tweetprint workshop <links>`: gets sample tweets ready for
//! `workshop/index.html`, the page where the styles are tuned by eye.
//!
//! It writes `samples.js` (the same data the templates get), copies the
//! images into `media/` and writes `fonts.css`. None of them go in git:
//! the first two are other people's tweets, the last one is generated.

use std::fs;
use std::path::Path;

use anyhow::{Context, Result};
use base64::Engine;
use reqwest::blocking::Client;

use crate::labels::Lang;
use crate::render;
use crate::store::Library;
use crate::tweet::{Tweet, parse_tweet_id};

pub fn prepare(library: &Library, client: &Client, links: &[String], dir: &Path, lang: Lang) -> Result<()> {
    let media_dir = dir.join("media");
    fs::create_dir_all(&media_dir).with_context(|| format!("couldn't create {}", media_dir.display()))?;

    let mut tweets: Vec<Tweet> = Vec::new();
    for link in links {
        let id = parse_tweet_id(link).with_context(|| format!("not a tweet link: {link}"))?;
        let (tweet, _) = library.get_or_fetch(client, &id, false)?;
        tweets.push(tweet);
    }

    // Point the page at copies of the images that sit next to it.
    for tweet in &mut tweets {
        if let Some(file) = tweet.author.avatar_file.take() {
            tweet.author.avatar_file = Some(copy_image(library.root(), &file, &media_dir)?);
        }
        for media in &mut tweet.media {
            if let Some(file) = media.file.take() {
                media.file = Some(copy_image(library.root(), &file, &media_dir)?);
            }
        }
    }

    write_fonts_css(dir)?;
    let data = serde_json::to_string_pretty(&render::tweet_views(&tweets, lang))?;
    let js = format!("// Written by `tweetprint workshop`. Not in git: these are other people's tweets.\nwindow.SAMPLES = {data};\n");
    let out = dir.join("samples.js");
    fs::write(&out, js).with_context(|| format!("couldn't write {}", out.display()))?;
    println!("✓ {} tweets ready in {}. Open {}", tweets.len(), out.display(), dir.join("index.html").display());
    Ok(())
}

/// Browsers won't load font files from a page opened by double-click, so the
/// fonts go inside the CSS itself.
fn write_fonts_css(dir: &Path) -> Result<()> {
    let mut css = String::from("/* Written by `tweetprint workshop`: the app's fonts, embedded. */\n");
    for (family, weight, file) in render::FONTS {
        let data = base64::engine::general_purpose::STANDARD.encode(file);
        css.push_str(&format!(
            "@font-face {{ font-family: \"{family}\"; font-weight: {weight}; src: url(data:font/ttf;base64,{data}) format(\"truetype\"); }}\n"
        ));
    }
    fs::write(dir.join("fonts.css"), css).context("couldn't write fonts.css")
}

/// Copies `tweets/<id>/avatar.jpg` to `media/<id>-avatar.jpg`.
fn copy_image(root: &Path, relative: &str, media_dir: &Path) -> Result<String> {
    let name = relative.trim_start_matches("tweets/").replace('/', "-");
    fs::copy(root.join(relative), media_dir.join(&name)).with_context(|| format!("couldn't copy {relative}"))?;
    Ok(format!("media/{name}"))
}
