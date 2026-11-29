//! The words next to the counts ("1,8 M Me gusta"), as x.com writes them.
//!
//! Checked on x.com on 29/11/2026 (logged out, `?lang=…`), except the ones
//! marked UNCHECKED: X only shows them when logged in (quotes) or showed a
//! different short form (Japanese views: "回").

use serde::Serialize;

use super::Lang;

/// Field names match the counts the templates get (`t.counts.likes`…).
#[derive(Debug, Clone, Serialize)]
pub struct Words {
    pub views: String,
    pub retweets: String,
    pub quotes: String,
    pub likes: String,
    pub bookmarks: String,
}

impl Words {
    /// As X's stats row writes them: "Reposts", "Me gusta".
    pub fn of(lang: Lang) -> Self {
        let w = |views: &str, retweets: &str, quotes: &str, likes: &str, bookmarks: &str| Words {
            views: views.into(),
            retweets: retweets.into(),
            quotes: quotes.into(),
            likes: likes.into(),
            bookmarks: bookmarks.into(),
        };
        match lang {
            Lang::En => w("Views", "Reposts", "Quotes", "Likes", "Bookmarks"),
            Lang::Es => w("Visualizaciones", "Reposts", "Citas", "Me gusta", "Elementos guardados"), // Citas: UNCHECKED
            Lang::De => w("Aufrufe", "Reposts", "Zitate", "„Gefällt mir“-Angaben", "Lesezeichen"), // Zitate: UNCHECKED
            Lang::Fr => w("Vues", "Reposts", "Citations", "J’aime", "Signets"),                    // Citations: UNCHECKED
            Lang::It => w("Visualizzazioni", "Repost", "Citazioni", "Mi piace", "Segnalibri"),     // Citazioni: UNCHECKED
            Lang::Ja => w("件の表示", "件のリポスト", "件の引用", "件のいいね", "件のブックマーク"), // 件の表示, 件の引用: UNCHECKED
            Lang::PtBr => w("Visualizações", "Reposts", "Citações", "Gostos", "Itens salvos"),     // Citações: UNCHECKED
            Lang::ZhHans => w("次观看", "转帖", "引用", "点赞", "书签"),                           // 引用: UNCHECKED
        }
    }

    /// Inside running text, lowercase where the language allows it
    /// ("me gusta"); German nouns and Japanese/Chinese stay as they are.
    pub fn lower(lang: Lang) -> Self {
        let words = Self::of(lang);
        if matches!(lang, Lang::De | Lang::Ja | Lang::ZhHans) {
            return words;
        }
        Words {
            views: words.views.to_lowercase(),
            retweets: words.retweets.to_lowercase(),
            quotes: words.quotes.to_lowercase(),
            likes: words.likes.to_lowercase(),
            bookmarks: words.bookmarks.to_lowercase(),
        }
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn lowercase_only_where_it_fits() {
        assert_eq!(Words::lower(Lang::Es).likes, "me gusta");
        assert_eq!(Words::lower(Lang::Fr).likes, "j’aime");
        assert_eq!(Words::lower(Lang::De).bookmarks, "Lesezeichen");
    }
}
