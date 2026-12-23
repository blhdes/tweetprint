#!/bin/zsh
# Checks the app's reader and images on the Mac, with no iPhone involved.
#   check/run.sh                 reads check/captures (invented posts) and compares with expected.txt
#   check/run.sh read a.png …    shows what the app reads in your own screenshots
#   check/run.sh badges          checks names with every verified badge
#   check/run.sh find            checks which screenshots pass for a tweet
#   check/run.sh wall            checks the search of the wall
#   check/run.sh render folder   draws every style and format
set -e
paths=("${@:2:a}"); cd "${0:a:h}/.."
bin=$(mktemp -d); trap 'rm -rf $bin' EXIT
build() { swiftc -O -parse-as-library -default-isolation MainActor App/Core/*.swift App/Shared/{Capture,Inbox}.swift App/Models/PostStyle.swift App/Views/{PostCanvas,CleaningView,FramelessPage}.swift check/$1.swift -o $bin/$1; }
case ${1:-test} in
  read) build read; $bin/read $paths ;;
  render) build render; mkdir -p $paths[1]; $bin/render $paths[1] App/Fonts check/captures ;;
  find) build find; $bin/find check/captures/*.png $paths ;;
  badges) build badges; $bin/badges $paths ;;
  wall) build wall; $bin/wall ;;
  test) build read; $bin/read check/captures/*.png | diff check/expected.txt - && echo "OK" ;;
esac
