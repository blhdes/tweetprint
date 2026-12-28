# Postprint: App Store release

> State file for the `app-store-release` skill. Claude reads it first and updates it at the end of every session.
> ✅ done · ⏳ in progress · 👉 your turn · ⬜ to do

## Quick reference

| | |
|---|---|
| Store name | `Postprint: Clean Screenshots` (name decided 2026-12-23) |
| Home-screen name | `Postprint` |
| Bundle ID | `agu.postprint` (`.share`, `.widgets`, group `group.agu.postprint`). Registered on Apple's developer site by Xcode itself, the three of them, with App Groups (seen 2026-12-28, id `7LSGP7BVP8`). No app record yet; permanent once there is one |
| Apple ID (App Store Connect) | |
| SKU | |
| Team | `56BK7T2JG7` (same as VILLE) |
| Primary language | English (U.S.) |
| Listing locales | en-US, es-ES, de-DE, fr-FR, it, ja, pt-BR, zh-Hans |
| Devices / orientation | iPhone only, portrait |
| Minimum iOS | 26.2 |
| Version (build) | 1.0 (1) |
| Price | Free (plan) |
| Category | Proposal: Photo & Video, secondary Productivity |
| Privacy label | Data Not Collected (checked in the code: no network at all) |
| Privacy policy URL | planned: https://blhdes.github.io/postprint/privacy.html (**not live**) |
| Support URL | planned: https://blhdes.github.io/postprint/ (**not live**) |

## Decisions

- 2026-12-23: the app is called **Postprint** (the user). Project, identifiers and texts changed. The repo and the console version are still `tweetprint`.
- 2026-12-23: the app says "post" too, in its 8 languages, like the listing.
- 2026-12-23: only X for now, no other networks (the user).
- 2026-12-28: on the website, X's official logo, and Instagram only in words and in another place: Meta's rules ask not to show it next to other networks, nor to suggest a relationship.
- 2026-12-23: no "tweet" or "Twitter" in the listing: it says "post", and names X once, in the description, with "not affiliated".

## 1. Foundations

- ⬜ Program License Agreement accepted (Account Holder)
- ⬜ Paid Applications Schedule accepted (App Store Connect → Business)
- ✅ Explicit App ID registered (by Xcode's automatic signing, seen 2026-12-28)
- ⬜ App record created in App Store Connect
- ✅ API key: the team's, `asc auth status --validate` → works (2026-12-28)

## 2. Project readiness

- ✅ `audit.sh` (2026-12-28): one ❌, a false alarm. `creationDate` is a photo's (`PHAsset`), not a file's
- ✅ Privacy manifest
- ✅ Export compliance key
- ✅ Devices and orientation
- ✅ Release build compiles
- ⬜ Third-party content: basis for the rights answer written under Risks

## 3. Product page

- ✅ Copy written in `store/metadata/` (8 locales, `asc metadata validate`: 0 errors). On 2026-12-28 the user didn't want to read it and left it to Claude: minimalist, short, attractive, kind, straight to the strong points. Description cut to less than half (es 1,558 → 700). The 6 locales besides en and es were not checked by a native speaker
- ⏳ Privacy policy and support pages written in `store/site/` (en + es), not live. GitHub Pages needs a public repo. This one is public since 2026-12-24, but its address would be `blhdes.github.io/tweetprint/`: for `/postprint/`, use a small one only for the pages
- ⏳ Listing done in the 8 languages on 2026-12-28 (last paragraph of the description). Website written, not live. Asked by the user on 2026-12-28: say that **for now it only works with X**, and that other networks may come, perhaps Instagram. On the website with the official logos, unmodified and from each company's own brand page, as Culla Music's does with Apple Music's. In the listing without logos and without promising Instagram: Apple can refuse a page that announces what the app doesn't do yet
- ⬜ Metadata pushed (`asc metadata apply`)
- ⬜ Category, age rating, App Privacy, content rights, price and availability

## 4. Screenshots

- ✅ Demo content: 14 invented posts in each of the 8 languages, public-domain paintings and the user's own photos. Usernames free on X on 2026-12-28. Pictures and licences in `~/Pictures/Postprint capturas/`, out of the repo
- ✅ Robot (`device-test.sh shots`, [`StoreShots.swift`](../ios/PostprintUITests/StoreShots.swift)): run on 2026-12-28, 17 captures in each of the 8 languages, all looked at
- ✅ Workshop, in Spanish first (the user): [`compose/workshop.html`](screenshots/compose/workshop.html). Chosen on 2026-12-28, as proposed: nine pictures, the first on black, Inter, hook captions. It's `DEFAULTS` in [`shots.js`](screenshots/compose/shots.js)
- ✅ The captions of the other 7 languages and Apple's frame: `store/screenshots/compose/compose.sh` leaves nine in each language at 1206 × 2622 in `store/screenshots/final/`, out of git
- ⚠️ X's blue badge is in them (asked for by the user). If Apple refuses it: empty `SandboxStore.verified`, take them again (`device-test.sh shots --go`), compose and send again
- ✅ Size and transparency checked by `compose.sh`
- ✅ Japanese and Chinese taken again on 2026-12-28 (21:59): 14 of 14 posts in both, so the fix of the search works on the iPhone too. Composed, nine each
- ✅ Japanese once more, at 22:30: in picture 4 the app had cut an invented username short, and what was left is a real person's. The invented one is now `@karudatabun` (free on X on 2026-12-28), and it's read right. Composed. The usernames in picture 4 were looked at in all eight languages: right
- ⬜ Uploaded

## 5. Build and submit

- ✅ The real app of `main` installed on the iPhone 13 on 2026-12-28 at 22:33, over the one before and without opening it (your OK)
- ✅ Final testing on the iPhone (2026-12-28): [`TESTS.md`](../TESTS.md)
- ⬜ Archive and upload
- ⬜ TestFlight check
- ⬜ Review notes
- ⬜ Submitted
- ⬜ Released

## Risks and open questions

- **Name.** Why not Tweetprint: TWEET is a registered trademark of X Corp. (US 4338963, live according to a third-party tracker; a cancellation is being disputed since December 2025). Postprint, Separata and Quoteprint were free in the App Store search of us, es, de and jp on 2026-12-23. Trademark registers: the user looked at TMview and says it's clear (told 2026-12-28).
- **Third-party content (5.2.2 and the rights question).** The app has no content of its own: the person brings screenshots they took. The author always shows. Screenshots of the listing use invented posts.
- **A username cut short (seen 2026-12-28, not fixed).** On the iPhone, in Japanese, `@karu_tabun` lost everything after the `_`, in the two posts that have it. The same picture is read right on the Mac, so the cause isn't known. It can be corrected by hand by tapping the image.
- The public contact is the personal Gmail, as in VILLE and Warket. Confirmed by the user on 2026-12-28.

## Log

- 2026-12-23: renamed to Postprint. `audit.sh`: the app was also being built for iPad (XcodeGen adds it to each target), fixed: iPhone only. Its ❌ about file timestamps is a false alarm: `creationDate` is the one of a photo (`PHAsset`), not of a file.
- 2026-12-23: copy in 8 locales, privacy policy and support page written. Nothing sent to Apple, nothing published.
- 2026-12-23: general review, 13 fixes (saving before deleting, repeated posts, posts that came out cut, the first reading, privacy page, accessibility). Checked on the Mac only. On the iPhone, look first at how long the first reading takes after installing.
- 2026-12-24: the repo is public (the user). Every test, on the Mac and on the iPhone, is now in `TESTS.md`; the next session runs them. Fixed on the way: the "Getting ready to read" note covered the button of the first screen.
- 2026-12-28: MIT licence, everything merged to `main`. Screenshots start on `feat/postprint-capturas`, with the user's changes: realistic posts, meme pictures, the Home Screen widget, a minimalist style with strong captions, and Apple's frame. The new posts showed a fault of the app, fixed: in German and French, a line could start with the closing quotation mark of the one before.
- 2026-12-28: the nine pictures, composed in the 8 languages. Taking them showed two faults of the app, fixed: the search skipped some posts (the quick look didn't see small gray words: now it looks by thirds, 0 missed of 1,680 on the Mac), and some names lost their last letter, taken for a company's logo ("nuria", "佐藤"). With the user's 60 real screenshots, 45 of 50 perfect, before 43. **Not checked on the iPhone yet**, nor is the app installed there up to date.
