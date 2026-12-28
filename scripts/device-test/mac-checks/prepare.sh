#!/bin/bash
# run.sh calls it with the folder of the copy. Outside of an app, the program looks
# for its pictures beside itself.
set -euo pipefail
cp "$1"/ios/App/Badges/*.png "$1/ios/App/Emojis.txt" "$1/"
sips -s format png "$1/ios/App/Assets.xcassets/Example.imageset/Example.jpg" --out "$1/Example.png" >/dev/null
# Only for the pictures to look at: the checks compare with the texts in English.
if [ -n "${PICTURES:-}" ]; then xcrun xcstringstool compile "$1/ios/App/Localizable.xcstrings" --output-directory "$1"; fi
# The photos of the App Store screenshots, if this Mac has them: they aren't in the repo.
photos="$(python3 -c 'import json, os, sys; print(os.path.expanduser(json.load(open(sys.argv[1])).get("store", {}).get("photos", "")))' "$(dirname "$0")/../device-test.json")"
if [ -d "$photos" ]; then
  mkdir -p "$1/home/Documents"
  cp -R "$photos" "$1/home/Documents/StorePhotos"
fi
