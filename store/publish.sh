#!/bin/bash
# Sends the app to the App Store, one step at a time, from what's in store/.
# Copy to <repo>/store/publish.sh and fill in the five values below.
#
#   store/publish.sh check            # what Apple still misses. Only reads
#   store/publish.sh texts            # name, description, keywords…
#   store/publish.sh review           # contact and notes for App Review, and manual release
#   store/publish.sh shots            # store/screenshots/final/, in every language, or only in one: shots es-ES --go
#   store/publish.sh build            # archives it and looks at it, on this Mac
#   store/publish.sh submit           # puts the build in the version, checks it again and sends it for review
#   store/publish.sh release          # once Apple approves it: to the public
#
# Without --go nothing leaves this Mac: it says what it would send. ⛔ Each --go needs the
# owner's yes, one by one. App Privacy isn't here: it's published on Apple's page, in Chrome.

set -euo pipefail
cd "$(dirname "$0")/.."

app=6853333847              # Apple ID: asc apps list --bundle-id <bundle id>
version=1.1                 # the one in the listing, like 1.0.0. It has to be MARKETING_VERSION
versionID=DECIDE            # asc versions list --app <app>. Only once 1.1 is in the listing: TestFlight goes without it
project=ios/Postprint.xcodeproj  # App.xcodeproj, from the repo
scheme=Postprint
archive="store/build/$scheme.xcarchive"

stop() { echo "publish.sh: $1" >&2; exit 1; }
for value in "$app" "$version" "$project" "$scheme"; do [ "$value" != DECIDE ] || stop "there are values to fill in, at the top"; done
step="${1:-}"; go=""; only=""
case "$step" in review|submit|release) [ "$versionID" != DECIDE ] || stop "version $version isn't in the listing yet: create it and put its id at the top" ;; esac
for word in "${@:2}"; do
  case "$word" in
    --go) go=1 ;;
    [a-z][a-z]|[a-z][a-z]-[A-Z]*) [ "$step" = shots ] || stop "only shots takes a language"; only="$word" ;;
    *) stop "I don't know «$word»" ;;
  esac
done
settings=""
readSettings() { settings="$(xcodebuild -project "$project" -scheme "$scheme" -configuration Release -showBuildSettings 2>/dev/null)" || stop "Xcode can't read $project with the scheme $scheme"; }
setting() { awk -v key="$1" '$1 == key && $2 == "=" && !seen++ { print $3 }' <<<"$settings"; }

case "$step" in
  check) asc validate --app "$app" --version "$version" --check-urls --output table ;;

  texts)
    asc metadata validate --dir store/metadata >/dev/null
    if [ -n "$go" ]; then asc metadata apply --app "$app" --version "$version" --dir store/metadata
    else asc metadata apply --app "$app" --version "$version" --dir store/metadata --dry-run --output table; fi ;;

  review)
    # CONTACT_FIRST_NAME, CONTACT_LAST_NAME, CONTACT_EMAIL, CONTACT_PHONE, and in demo.env whatever the
    # notes ask for as {{NAME}}. Neither file is in git, and neither is shown here.
    [ -f store/contact.env ] || stop "there's no store/contact.env"
    set -a; source store/contact.env; [ ! -f store/demo.env ] || source store/demo.env; set +a
    for name in CONTACT_FIRST_NAME CONTACT_LAST_NAME CONTACT_EMAIL CONTACT_PHONE; do [ -n "${!name:-}" ] || stop "store/contact.env has no $name"; done
    notes="$(python3 -c 'import os, re; print(re.sub(r"\{\{(\w+)\}\}", lambda gap: os.environ.get(gap[1]) or gap[0], open("store/review-notes.txt").read()))')"
    case "$notes" in *"{{"*) stop "the notes still have a gap to fill in" ;; esac
    [ ${#notes} -le 4000 ] || stop "the notes are ${#notes} characters, and Apple takes 4,000"
    # YOURS: if the notes give a demo key, ask the server for it here. If it doesn't answer, Apple would see an empty app.
    echo "The notes are ${#notes} characters. Contact: complete."
    [ -n "$go" ] || { echo "It would send them, and set the release to manual."; exit 0; }
    # Said out loud: without it Apple can take it as «yes», and then asks for a user and a password.
    asc review details-create --version-id "$versionID" --contact-first-name "$CONTACT_FIRST_NAME" --contact-last-name "$CONTACT_LAST_NAME" \
      --contact-email "$CONTACT_EMAIL" --contact-phone "$CONTACT_PHONE" --demo-account-required=false --notes "$notes" --if-exists update >/dev/null
    asc versions update --version-id "$versionID" --release-type MANUAL >/dev/null
    echo "Sent." ;;

  shots)
    # A language needs its texts sent first: that's what creates it in the listing.
    if [ -n "$go" ]; then how=(--replace --confirm); else how=(--replace --dry-run); fi
    sets=()
    for folder in store/screenshots/final/${only:-*}/*/; do
      folder="${folder%/}"
      case "$(basename "$folder")" in
        iphone) sizes="1206x2622 1179x2556"; type=IPHONE_61 ;;
        ipad) sizes="2064x2752 2048x2732"; type=IPAD_PRO_3GEN_129 ;;
        *) stop "I don't know the device of $folder" ;;
      esac
      ls "$folder"/*.png >/dev/null 2>&1 || stop "there are no pictures in $folder"
      for picture in "$folder"/*.png; do
        read -r size opaque <<<"$(magick identify -format '%wx%h %[opaque]' "$picture")"
        case " $sizes " in *" $size "*) ;; *) stop "$picture is $size: it has to be one of $sizes" ;; esac
        [ "$opaque" = True ] || stop "$picture has transparency, and Apple takes none"
      done
      sets+=("$folder $type")
    done
    for one in "${sets[@]}"; do
      folder="${one% *}"
      asc screenshots upload --app "$app" --version "$version" --locale "$(basename "$(dirname "$folder")")" --path "$folder" --device-type "${one##* }" "${how[@]}"
    done ;;

  build)
    [ -z "$(git status --porcelain)" ] || stop "there are changes that aren't committed"
    readSettings
    number="$(setting CURRENT_PROJECT_VERSION)"
    [ "$(setting MARKETING_VERSION)" = "$version" ] || stop "the project says $(setting MARKETING_VERSION), and the listing $version"
    echo "$scheme $version ($number), from $(git log -1 --format='%h %s')"
    if [ -z "$go" ]; then
      git merge-base --is-ancestor HEAD origin/main || echo "⚠️ this commit isn't in main yet"
      rm -rf "$archive"; mkdir -p store/build
      xcodebuild -project "$project" -scheme "$scheme" -configuration Release -destination 'generic/platform=iOS' \
        -derivedDataPath store/build/derived -archivePath "$archive" -allowProvisioningUpdates -quiet archive
      built="$(ls -d "$archive"/Products/Applications/*.app)"
      plutil -p "$built/Info.plist" | grep -E 'CFBundleShortVersionString|"CFBundleVersion"|ITSAppUsesNonExemptEncryption' || true
      # With a robot (swift-device-test), nothing of its test app can be in here.
      [ ! -f scripts/device-test/check.py ] || python3 -B scripts/device-test/check.py same "$built" "$built"
      git rev-parse HEAD >store/build/commit
      echo "Archived in $archive. It would upload it: --go does it."; exit 0
    fi
    [ -d "$archive" ] || stop "there's no archive: run it first without --go"
    [ "$(cat store/build/commit)" = "$(git rev-parse HEAD)" ] || stop "the archive is from another commit: run it again without --go"
    # Homebrew's rsync isn't the one Xcode expects.
    PATH="/usr/bin:/bin:/usr/sbin:/sbin:$PATH" xcodebuild -exportArchive -archivePath "$archive" \
      -exportOptionsPlist store/ExportOptions.plist -exportPath store/build -allowProvisioningUpdates
    echo "Uploaded. Apple takes from two minutes to half an hour: asc builds list --app $app" ;;

  submit)
    readSettings
    number="$(setting CURRENT_PROJECT_VERSION)"
    plan="$(asc review submit --app "$app" --version "$version" --build-number "$number" --dry-run)" || stop "build $number isn't ready yet"
    echo "$plan"
    [ -n "$go" ] || exit 0
    build="$(python3 -c 'import json, sys; print(json.loads(sys.argv[1])["buildId"])' "$plan")"
    # The check always says there's no build until it's in the version: so first in, and then checked.
    asc versions attach-build --version-id "$versionID" --build-id "$build"
    store/publish.sh check || stop "Apple still misses something: not sent"
    asc review submit --app "$app" --version "$version" --build-id "$build" --confirm ;;

  release)
    asc review status --app "$app" --version "$version" --output table
    [ -n "$go" ] || { echo "With --go it goes out to the public."; exit 0; }
    asc versions release --version-id "$versionID" --confirm ;;

  *) sed -n '5,15s/^# \{0,1\}//p' "$0"; exit 1 ;;
esac
