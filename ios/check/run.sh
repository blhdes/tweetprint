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
#   check/run.sh emojis          checks which emojis are read, and where they go
#   check/run.sh keep            checks what is saved and what counts as repeated
#   check/run.sh wall            checks the search of the wall
#   check/run.sh render folder   draws every style and format, and the page in strips
#   check/run.sh video folder    makes the cleaning video, the A4 sheets and the widgets
set -e
paths=("${@:2:a}"); cd "${0:a:h}/.."
bin=$(mktemp -d); trap 'rm -rf $bin' EXIT
cp App/Badges/*.png App/Emojis.txt $bin/   # each program looks for them beside itself
build() { swiftc -O -parse-as-library -default-isolation MainActor App/Core/*.swift App/Shared/{Capture,Inbox,Shelf}.swift App/Models/{Post,Posts,Post+Inbox,PostStyle}.swift App/Views/{PostCanvas,StripCanvas,Strips,WipedScreenshot,WidgetTweet}.swift check/$1.swift -o $bin/$1; }
case ${1:-test} in
  read) build read; $bin/read $paths ;;
  video) build video; mkdir -p $paths[1]; $bin/video $paths[1] App/Fonts check/captures ;;
  render) build render; mkdir -p $paths[1]; $bin/render $paths[1] App/Fonts check/captures ;;
  find) build find; $bin/find check/captures/*.png $paths ;;
  badges)
    # A few at a time, and again the ones that Apple's reader leaves without an answer.
    build badges; from=0; bad=0; stuck=0
    while (( from < $($bin/badges count) )); do
      if perl -e 'alarm 240; exec @ARGV' $bin/badges $from; then :; elif (( $? == 1 )); then bad=1
      elif (( ++stuck < 12 )); then continue; else echo "Apple's reader doesn't answer: $from and after it aren't checked"; exit 2; fi
      (( from += 12 ))
    done
    if (( bad )); then exit 1; else echo OK; fi ;;
  screens) build screens; $bin/screens $paths ;;
  whole) build whole; $bin/whole ;;
  emojis)
    # Goes on from where Apple's reader stops answering. Some emojis have a twin, and the
    # reader has its own mistakes: they don't have to be all of them.
    build emojis; from=0; stuck=0; touch $bin/found
    until $bin/emojis ${2:-120} $from >> $bin/found; do
      from=$(sed -n 's/^#stuck //p' $bin/found | tail -1)
      if (( ++stuck > 12 )) || [[ -z $from ]]; then echo "Apple's reader doesn't answer: from $from on, nothing is checked"; exit 2; fi
    done
    grep -v '^#' $bin/found || true
    awk '/^# / { n++; right += $2; seen += $3; all += $4; words += $5; names += $6 }
      END { printf "%d of %d posts just the same · %d of %d emojis · %d with other words · %d names\n", right, n, seen, all, words, names
            if (right > n * 0.88 && seen > all * 0.97 && names <= n / 30) print "OK"; else { print "mal"; exit 1 } }' $bin/found ;;
  keep) build keep; $bin/keep ;;
  wall) build wall; $bin/wall ;;
  test) build read; $bin/read check/captures/*.png | diff check/expected.txt - && echo "OK" ;;
esac
