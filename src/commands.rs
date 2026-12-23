//! What each console command does (`add`, `export`, `list`).
//! The commands themselves, with their options, are defined in `main.rs`.

use std::path::PathBuf;

use anyhow::{Context, Result, bail};

use crate::ExportArgs;
use crate::canvas::{Canvas, Paper};
use crate::fetch;
use crate::render::{self, Format, Options};
use crate::store::Library;
use crate::tweet;

pub fn add(library: &Library, links: &[String], refresh: bool) -> Result<()> {
    let client = fetch::http_client()?;
    let mut failed = 0;
    for link in links {
        let Some(id) = tweet::parse_tweet_id(link) else {
            eprintln!("✗ not a tweet link: {link}");
            failed += 1;
            continue;
        };
        match library.get_or_fetch(&client, &id, refresh) {
            Ok((t, true)) => println!("✓ saved   @{}: {}", t.author.handle, preview(&t.plain_text())),
            Ok((t, false)) => println!("· already @{}: {}", t.author.handle, preview(&t.plain_text())),
            Err(e) => {
                eprintln!("✗ {link}: {e:#}");
                failed += 1;
            }
        }
    }
    if failed > 0 {
        bail!("{failed} of {} links failed", links.len());
    }
    Ok(())
}

pub fn export(library: &Library, args: ExportArgs) -> Result<()> {
    let id = tweet::parse_tweet_id(&args.link).with_context(|| format!("not a tweet link: {}", args.link))?;
    let client = fetch::http_client()?;
    let (tweet, _) = library.get_or_fetch(&client, &id, args.refresh)?;

    let canvas = match (args.paper, args.format) {
        (Some(paper), _) => Canvas::paper(paper),
        (None, Format::Pdf) => Canvas::paper(Paper::A4),
        (None, _) => Canvas::from_size(&args.size)?,
    };
    let options = Options {
        style: args.style,
        theme: args.theme,
        format: args.format,
        canvas,
        lang: args.lang,
        tokens: parse_tokens(&args.set)?,
    };
    let bytes = render::render(library.root(), std::slice::from_ref(&tweet), &options)?;

    let out = args.out.unwrap_or_else(|| {
        PathBuf::from(format!("{}-{}-{}.{}", tweet.author.handle, tweet.id, args.style.name(), args.format.extension()))
    });
    std::fs::write(&out, bytes).with_context(|| format!("couldn't write {}", out.display()))?;

    let (w, h) = canvas.pixel_size();
    let size = if args.format == Format::Png { format!("{w}×{h} px") } else { format!("{:.0}×{:.0} pt", canvas.width_pt, canvas.height_pt) };
    println!("✓ {} ({size})", out.display());
    Ok(())
}

pub fn list(library: &Library) -> Result<()> {
    let tweets = library.list()?;
    if tweets.is_empty() {
        println!("The library is empty. Add a tweet with: tweetprint add <link>");
        return Ok(());
    }
    for t in &tweets {
        println!("{:<20} @{:<16} {}  {}", t.id, t.author.handle, t.created_at.format("%Y-%m-%d"), preview(&t.plain_text()));
    }
    println!("\n{} tweets in {}", tweets.len(), library.root().display());
    Ok(())
}

/// Turns `key=value` pairs into typed values for the templates:
/// numbers stay numbers, on/off become true/false, the rest is text.
fn parse_tokens(pairs: &[String]) -> Result<serde_json::Map<String, serde_json::Value>> {
    let mut tokens = serde_json::Map::new();
    for pair in pairs {
        let (key, raw) = pair.split_once('=').with_context(|| format!("--set needs KEY=VALUE, got '{pair}'"))?;
        let value = match raw {
            "on" | "true" | "yes" => serde_json::Value::Bool(true),
            "off" | "false" | "no" => serde_json::Value::Bool(false),
            // Whole numbers stay whole: Typst won't take 500.0 as a font weight.
            _ => match (raw.parse::<i64>(), raw.parse::<f64>()) {
                (Ok(n), _) => serde_json::json!(n),
                (_, Ok(n)) => serde_json::json!(n),
                _ => serde_json::Value::String(raw.to_string()),
            },
        };
        tokens.insert(key.trim().to_string(), value);
    }
    Ok(tokens)
}

/// First line of the text, cut to 60 characters.
fn preview(text: &str) -> String {
    let line = text.lines().next().unwrap_or("");
    let short: String = line.chars().take(60).collect();
    if short.chars().count() < line.chars().count() { format!("{short}…") } else { short }
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn set_values_get_their_types() {
        let pairs = ["size=1.2", "weight=500", "avatar=off", "position=top", "bg=#ffffff"].map(String::from);
        let t = parse_tokens(&pairs).unwrap();
        assert_eq!(t["size"], serde_json::json!(1.2));
        assert!(t["weight"].is_i64());
        assert_eq!(t["avatar"], serde_json::json!(false));
        assert_eq!(t["position"], serde_json::json!("top"));
        assert_eq!(t["bg"], serde_json::json!("#ffffff"));
        assert!(parse_tokens(&["oops".to_string()]).is_err());
    }
}
