#!/bin/zsh
# Checks the app's reader and images on the Mac, with no iPhone involved.
# After changing the code, the first reading takes one to three minutes: macOS
# prepares its text reader for each new program (see App/Core/Patience.swift).
#   check/run.sh                 reads check/captures (invented posts) and compares with expected.txt
#   check/run.sh read a.png …    shows what the app reads in your own screenshots
#   check/run.sh badges          checks names with every verified badge
#   check/run.sh screens         checks what X puts around a tweet, in the 8 languages
#   check/run.sh find            checks which screenshots pass for a tweet
#   check/run.sh whole           checks that posts with hours, scores and numbers come out whole
#   check/run.sh keep            checks what is saved and what counts as repeated
#   check/run.sh wall            checks the search of the wall
#   check/run.sh render folder   draws every style and format
#   check/run.sh video folder    makes the cleaning video, the A4 sheets and the widgets
set -e
paths=("${@:2:a}"); cd "${0:a:h}/.."
bin=$(mktemp -d); trap 'rm -rf $bin' EXIT
build() { swiftc -O -parse-as-library -default-isolation MainActor App/Core/*.swift App/Shared/{Capture,Inbox,Shelf}.swift App/Models/{Post,Posts,Post+Inbox,PostStyle}.swift App/Views/{PostCanvas,CleaningView,FramelessPage,WidgetTweet}.swift check/$1.swift -o $bin/$1; }
case ${1:-test} in
  read) build read; $bin/read $paths ;;
  video) build video; mkdir -p $paths[1]; $bin/video $paths[1] App/Fonts check/captures ;;
  render) build render; mkdir -p $paths[1]; $bin/render $paths[1] App/Fonts check/captures ;;
  find) build find; $bin/find check/captures/*.png $paths ;;
  badges) build badges; $bin/badges $paths ;;
  screens) build screens; $bin/screens $paths ;;
  whole) build whole; $bin/whole ;;
  keep) build keep; $bin/keep ;;
  wall) build wall; $bin/wall ;;
  test) build read; $bin/read check/captures/*.png | diff check/expected.txt - && echo "OK" ;;
esac
