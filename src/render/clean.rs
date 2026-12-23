//! The tweet's words as they go on the image: the author's text, no links.
//!
//! The saved copy keeps everything; links are only left out when drawing.
//! - A link that closes a line is dropped (nearly all of them: "Read more: …").
//! - A link inside a sentence shows just its site ("nasa.gov"), so the
//!   sentence still makes sense.

use crate::tweet::{SegmentKind, Tweet};

enum Piece {
    Words(String),
    /// A link, already cut down to its site ("nasa.gov").
    Link(String),
}

pub fn text_without_links(tweet: &Tweet) -> String {
    let mut pieces = Vec::new();
    for segment in &tweet.segments {
        match segment.kind {
            SegmentKind::Link => pieces.push(Piece::Link(site(&segment.text))),
            // FxTwitter's text comes in one piece, with the links written out.
            _ => split_links(&segment.text, &mut pieces),
        }
    }

    let mut out = String::new();
    for (i, piece) in pieces.iter().enumerate() {
        match piece {
            Piece::Words(words) => out.push_str(words),
            Piece::Link(site) if !closes_line(&pieces[i + 1..]) => out.push_str(site),
            Piece::Link(_) => {}
        }
    }
    let text = tidy(&out);
    if !text.is_empty() || !tweet.media.is_empty() {
        return text;
    }
    // Nothing but a link and no photo: its site is all there is to show.
    pieces.into_iter().find_map(|p| if let Piece::Link(site) = p { Some(site) } else { None }).unwrap_or_default()
}

/// `true` if only spaces and other links come before the end of the line.
fn closes_line(rest: &[Piece]) -> bool {
    for piece in rest {
        let Piece::Words(words) = piece else { continue };
        let line = words.split('\n').next().unwrap_or("");
        if !line.trim().is_empty() {
            return false;
        }
        if words.contains('\n') {
            return true;
        }
    }
    true
}

/// Cuts `https://…` addresses out of plain text.
fn split_links(text: &str, out: &mut Vec<Piece>) {
    let mut rest = text;
    while let Some(start) = find_link(rest) {
        let (before, from_link) = rest.split_at(start);
        let end = from_link.find(char::is_whitespace).unwrap_or(from_link.len());
        // A full stop or bracket right after a link belongs to the sentence.
        let link = from_link[..end].trim_end_matches(['.', ',', ';', ':', '!', '?', ')', '"', '”', '»', '…']);
        out.push(Piece::Words(before.to_string()));
        out.push(Piece::Link(site(link)));
        rest = &from_link[link.len()..];
    }
    out.push(Piece::Words(rest.to_string()));
}

fn find_link(text: &str) -> Option<usize> {
    [text.find("https://"), text.find("http://")].into_iter().flatten().min()
}

/// "https://www.nasa.gov/missions?x=1" → "nasa.gov"
fn site(link: &str) -> String {
    let link = link.trim_start_matches("https://").trim_start_matches("http://").trim_start_matches("www.");
    link.split(['/', '?', '#']).next().unwrap_or(link).to_string()
}

/// Removes the gaps links leave: spaces at line ends, more than one blank line.
fn tidy(text: &str) -> String {
    let mut lines: Vec<&str> = Vec::new();
    for line in text.lines().map(str::trim_end) {
        if line.is_empty() && lines.last().is_none_or(|l| l.is_empty()) {
            continue;
        }
        lines.push(line);
    }
    lines.join("\n").trim().to_string()
}

#[cfg(test)]
mod tests {
    use chrono::Utc;

    use super::*;
    use crate::tweet::{Author, Media, MediaKind, Segment};

    fn tweet(segments: Vec<Segment>) -> Tweet {
        Tweet {
            id: "1".into(),
            url: "https://x.com/a/status/1".into(),
            author: Author { name: "A".into(), handle: "a".into(), avatar_url: None, avatar_file: None, verified: None },
            segments,
            created_at: Utc::now(),
            likes: None,
            replies: None,
            retweets: None,
            quotes: None,
            bookmarks: None,
            views: None,
            media: vec![],
            lang: None,
            source: "test".into(),
            fetched_at: Utc::now(),
        }
    }

    fn clean(text: &str) -> String {
        text_without_links(&tweet(vec![Segment::new(SegmentKind::Text, text)]))
    }

    #[test]
    fn drops_links_that_close_a_line() {
        assert_eq!(clean("Four more years. http://t.co/bAJE6Vom"), "Four more years.");
        assert_eq!(clean("New post:\n\nhttps://a.com/b https://c.com"), "New post:");
        assert_eq!(clean("One https://a.com/b\n\nhttps://a.com\n\nTwo"), "One\n\nTwo");
    }

    #[test]
    fn keeps_the_site_inside_a_sentence() {
        assert_eq!(clean("Go to https://www.nasa.gov/live?x=1 at noon"), "Go to nasa.gov at noon");
        assert_eq!(clean("It's all here (https://a.com/b)."), "It's all here (a.com).");
    }

    #[test]
    fn handles_links_marked_by_x() {
        let t = tweet(vec![
            Segment::new(SegmentKind::Text, "Read this "),
            Segment::new(SegmentKind::Link, "nasa.gov/missions/mar…"),
            Segment::new(SegmentKind::Text, " "),
            Segment::new(SegmentKind::Hashtag, "#mars"),
        ]);
        assert_eq!(text_without_links(&t), "Read this nasa.gov #mars");
    }

    #[test]
    fn a_tweet_that_is_only_a_link() {
        let mut t = tweet(vec![Segment::new(SegmentKind::Text, "https://nasa.gov/live")]);
        assert_eq!(text_without_links(&t), "nasa.gov");
        t.media.push(Media { kind: MediaKind::Photo, url: String::new(), width: None, height: None, file: None });
        assert_eq!(text_without_links(&t), "");
    }

    #[test]
    fn leaves_everything_else_alone() {
        let text = "Hey you …\nYeah you Queen …\n\nYou’re gonna make it! 💕💕 #yes @you";
        assert_eq!(clean(text), text);
    }
}
