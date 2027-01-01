#!/bin/bash
# run.sh calls it with the folder of the copy. Outside of an app, the program looks
# for its pictures beside itself.
set -euo pipefail
cp "$1"/ios/App/Badges/*.png "$1/ios/App/Emojis.txt" "$1/"
sips -s format png "$1/ios/App/Assets.xcassets/Example.imageset/Example.jpg" --out "$1/Example.png" >/dev/null
# Only for the pictures to look at: the checks compare with the texts in English.
if [ -n "${PICTURES:-}" ]; then xcrun xcstringstool compile "$1/ios/App/Localizable.xcstrings" --output-directory "$1"; fi
# A Mac program has no fingers: `Pinching` moves these.
wall="$1/ios/App/Views/WallFingers.swift"
sed -i '' 's/content\.gesture(TwoFingers(isOn: isOn, changed: changed))/content.onChange(of: Hand.shared.fingers) { _, now in changed(now) }/' "$wall"
grep -q 'Hand.shared.fingers' "$wall" || { echo "The fingers of WallFingers.swift aren't where they were: fix prepare.sh"; exit 1; }
# The photos of the App Store screenshots, if this Mac has them: they aren't in the repo.
photos="$(python3 -c 'import json, os, sys; print(os.path.expanduser(json.load(open(sys.argv[1])).get("store", {}).get("photos", "")))' "$(dirname "$0")/../device-test.json")"
if [ -d "$photos" ]; then
  mkdir -p "$1/home/Documents"
  cp -R "$photos" "$1/home/Documents/StorePhotos"
fi
