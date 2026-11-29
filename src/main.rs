//! tweetprint: save tweets and export them as print-ready PDF, PNG or SVG.
//!
//! This file defines the console commands and their options; what each one
//! does is in `commands.rs` (and `workshop.rs` for the style workshop).

mod canvas;
mod commands;
mod fetch;
mod fonts;
mod labels;
mod render;
mod store;
mod tweet;
mod workshop;

use std::path::PathBuf;

use anyhow::Result;
use clap::{Args, Parser, Subcommand};

use canvas::Paper;
use labels::Lang;
use render::{Format, Style, Theme};
use store::Library;

#[derive(Parser)]
#[command(name = "tweetprint", version, about = "Save tweets and export them as print-ready PDF, PNG or SVG.")]
struct Cli {
    /// Library folder (default: ~/Library/Application Support/tweetprint).
    #[arg(long, global = true)]
    library: Option<PathBuf>,
    #[command(subcommand)]
    command: Command,
}

#[derive(Subcommand)]
enum Command {
    /// Save tweets (text, avatar and photos) to the local library.
    Add {
        /// Tweet links or IDs.
        #[arg(required = true)]
        links: Vec<String>,
        /// Download again even if already saved.
        #[arg(long)]
        refresh: bool,
    },
    /// Export one tweet as PNG, PDF or SVG (saves it to the library too).
    Export(ExportArgs),
    /// Show the saved tweets.
    List,
    /// Get sample tweets ready for the style workshop (workshop/index.html).
    Workshop {
        /// Tweet links or IDs to use as samples.
        #[arg(required = true)]
        links: Vec<String>,
        /// Folder with the workshop page.
        #[arg(long, default_value = "workshop")]
        dir: PathBuf,
        #[arg(long, value_enum, default_value_t = Lang::Es)]
        lang: Lang,
    },
}

#[derive(Args)]
struct ExportArgs {
    /// Tweet link or ID.
    link: String,
    #[arg(long, value_enum, default_value_t = Style::Classic)]
    style: Style,
    #[arg(long, short, value_enum, default_value_t = Format::Png)]
    format: Format,
    /// Pixel size: portrait (1080x1350), square (1080x1080), story (1080x1920) or WIDTHxHEIGHT.
    #[arg(long, default_value = "portrait")]
    size: String,
    /// Paper size for printing. Wins over --size. PDFs use A4 when not set.
    #[arg(long, value_enum)]
    paper: Option<Paper>,
    #[arg(long, value_enum, default_value_t = Theme::Light)]
    theme: Theme,
    /// Language for dates and labels.
    #[arg(long, value_enum, default_value_t = Lang::Es)]
    lang: Lang,
    /// Design tweaks, e.g. `--set scale=1.1 --set avatar=off` (the workshop
    /// writes these for you). Several can go after one --set.
    #[arg(long = "set", value_name = "KEY=VALUE", num_args = 1..)]
    set: Vec<String>,
    /// Output file (default: <handle>-<id>-<style>.<ext> in the current folder).
    #[arg(long, short)]
    out: Option<PathBuf>,
    /// Download the tweet again even if already saved.
    #[arg(long)]
    refresh: bool,
}

fn main() -> Result<()> {
    let cli = Cli::parse();
    let library = Library::open(cli.library)?;
    match cli.command {
        Command::Add { links, refresh } => commands::add(&library, &links, refresh),
        Command::Export(args) => commands::export(&library, args),
        Command::List => commands::list(&library),
        Command::Workshop { links, dir, lang } => workshop::prepare(&library, &fetch::http_client()?, &links, &dir, lang),
    }
}
