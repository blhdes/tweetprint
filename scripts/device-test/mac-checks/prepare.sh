#!/bin/bash
# run.sh calls it with the folder of the copy. Outside of an app, the program looks
# for its pictures beside itself.
set -euo pipefail
cp "$1"/ios/App/Badges/*.png "$1/ios/App/Emojis.txt" "$1/"
sips -s format png "$1/ios/App/Assets.xcassets/Example.imageset/Example.jpg" --out "$1/Example.png" >/dev/null
# Only for the pictures to look at: the checks compare with the texts in English.
if [ -n "${PICTURES:-}" ]; then xcrun xcstringstool compile "$1/ios/App/Localizable.xcstrings" --output-directory "$1"; fi
