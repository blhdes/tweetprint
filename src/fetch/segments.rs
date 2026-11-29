//! Turns X's raw text + "entities" (where the links, @mentions and
//! #hashtags sit) into clean pieces the templates can draw.

use crate::tweet::{Segment, SegmentKind};

/// One marked span of the raw text, counted in characters.
pub struct Span {
    pub start: usize,
    pub end: usize,
    /// `None` means "remove this span" (the t.co link X adds for photos).
    pub kind: Option<SegmentKind>,
    /// What to show instead of the raw text (links show their short form).
    pub replacement: Option<String>,
}

/// Splits `text` into segments.
///
/// `visible` is X's `display_text_range`: the part of the text shown in the
/// app (it hides the leading "@user" of replies). Positions count Unicode
/// characters, not bytes, so emoji don't shift them.
pub fn build_segments(text: &str, visible: Option<[usize; 2]>, mut spans: Vec<Span>) -> Vec<Segment> {
    let chars: Vec<char> = text.chars().collect();
    let [vis_start, vis_end] = visible.unwrap_or([0, chars.len()]);
    let vis_end = vis_end.min(chars.len());
    let vis_start = vis_start.min(vis_end);
    let slice = |a: usize, b: usize| chars[a..b].iter().collect::<String>();

    spans.retain(|s| s.start >= vis_start && s.end <= vis_end && s.start < s.end);
    spans.sort_by_key(|s| s.start);

    // If X's positions don't line up with the text (it happens with old
    // tweets), keep the text readable instead of cutting words in half.
    if !spans.iter().all(|s| span_matches(&chars, s)) {
        return finish(vec![Segment::new(SegmentKind::Text, unescape(&slice(vis_start, vis_end)))]);
    }

    let mut out = Vec::new();
    let mut cursor = vis_start;
    for span in spans {
        if span.start < cursor {
            continue; // overlapping entity, already covered
        }
        push_text(&mut out, &slice(cursor, span.start));
        if let Some(kind) = span.kind {
            let shown = span.replacement.unwrap_or_else(|| slice(span.start, span.end));
            out.push(Segment::new(kind, unescape(&shown)));
        }
        cursor = span.end;
    }
    push_text(&mut out, &slice(cursor, vis_end));
    finish(out)
}

fn span_matches(chars: &[char], span: &Span) -> bool {
    let Some(first) = chars.get(span.start) else {
        return false;
    };
    match span.kind {
        Some(SegmentKind::Hashtag) => matches!(first, '#' | '＃'),
        Some(SegmentKind::Mention) => matches!(first, '@' | '＠'),
        Some(SegmentKind::Cashtag) => *first == '$',
        _ => true,
    }
}

fn push_text(out: &mut Vec<Segment>, raw: &str) {
    if raw.is_empty() {
        return;
    }
    out.push(Segment::new(SegmentKind::Text, unescape(raw)));
}

/// Trims spaces left at the start and end once hidden bits are removed.
fn finish(mut segments: Vec<Segment>) -> Vec<Segment> {
    if let Some(first) = segments.first_mut() {
        first.text = first.text.trim_start().to_string();
    }
    if let Some(last) = segments.last_mut() {
        last.text = last.text.trim_end().to_string();
    }
    segments.retain(|s| !s.text.is_empty());
    segments
}

/// X sends `&`, `<` and `>` HTML-escaped (`&amp;` …). Undo that.
pub fn unescape(s: &str) -> String {
    s.replace("&lt;", "<")
        .replace("&gt;", ">")
        .replace("&quot;", "\"")
        .replace("&#39;", "'")
        .replace("&amp;", "&")
}

#[cfg(test)]
mod tests {
    use super::*;

    fn span(start: usize, end: usize, kind: Option<SegmentKind>) -> Span {
        Span { start, end, kind, replacement: None }
    }

    #[test]
    fn colors_hashtags_and_drops_photo_links() {
        let text = "If only Bradley's arm was longer. Best photo ever. #oscars http://t.co/C9U5NOtGap";
        let spans = vec![span(51, 58, Some(SegmentKind::Hashtag)), span(59, 81, None)];
        let segs = build_segments(text, Some([0, 81]), spans);
        assert_eq!(
            segs,
            vec![
                Segment::new(SegmentKind::Text, "If only Bradley's arm was longer. Best photo ever. "),
                Segment::new(SegmentKind::Hashtag, "#oscars"),
            ]
        );
    }

    #[test]
    fn counts_emoji_as_one_character() {
        let text = "🔥 hola @jack";
        let segs = build_segments(text, None, vec![span(7, 12, Some(SegmentKind::Mention))]);
        assert_eq!(segs[1], Segment::new(SegmentKind::Mention, "@jack"));
    }

    #[test]
    fn falls_back_to_plain_text_when_positions_are_off() {
        let segs = build_segments("hello world", None, vec![span(0, 5, Some(SegmentKind::Hashtag))]);
        assert_eq!(segs, vec![Segment::new(SegmentKind::Text, "hello world")]);
    }

    #[test]
    fn unescapes_html() {
        assert_eq!(unescape("salt &amp; pepper &lt;3"), "salt & pepper <3");
    }
}
