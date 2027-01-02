# Postprint: App Store release

> State file for the `app-store-release` skill. Claude reads it first and updates it at the end of every session.
> ✅ done · ⏳ in progress · 👉 your turn · ⬜ to do

## Quick reference

| | |
|---|---|
| Store name | `Postprint: Clean Screenshots` (name decided 2026-12-23) |
| Home-screen name | `Postprint` |
| Bundle ID | `agu.postprint` (`.share`, `.widgets`, group `group.agu.postprint`). Registered on Apple's developer site by Xcode itself, the three of them, with App Groups (seen 2026-12-28, id `7LSGP7BVP8`). Permanent since the app record exists (2026-12-28) |
| Apple ID (App Store Connect) | `6853333847` · store version `1.0` id `98967a28-3066-4f23-92f7-4eaff8c026ac` |
| SKU | `postprint-ios` |
| Team | `56BK7T2JG7` (same as VILLE) |
| Primary language | English (U.S.) |
| Listing locales | en-US, es-ES, de-DE, fr-FR, it, ja, pt-BR, zh-Hans |
| Devices / orientation | iPhone only, portrait |
| Minimum iOS | 26.2 |
| Version (build) | On the store, 1.0 (1). In the project, 1.1 (2) since 2027-01-02 |
| Price | Free (set 2026-12-28, your OK) |
| Category | Photo & Video, secondary Productivity (set 2026-12-28, your OK) |
| Privacy label | Data Not Collected, published 2026-12-28 (checked in the code: no network at all) |
| Privacy policy URL | https://blhdes.github.io/postprint/privacy.html (live since 2026-12-28) |
| Support URL | https://blhdes.github.io/postprint/ (live since 2026-12-28) |

## Decisions

- 2026-12-23: the app is called **Postprint** (the user). Project, identifiers and texts changed. The repo and the console version are still `tweetprint`.
- 2026-12-23: the app says "post" too, in its 8 languages, like the listing.
- 2026-12-23: only X for now, no other networks (the user). Changed on 2026-12-30: photo posts from Instagram too, in the next version
- 2026-12-28: a logo only for the services our apps already work with (the user). The rest, in words, as a possible future integration. So on the website, X with its official logo, and Instagram only mentioned
- 2026-12-23: no "tweet" or "Twitter" in the listing: it says "post", and names X once, in the description, with "not affiliated".

## 1. Foundations

- ✅ Agreements: no banners in App Store Connect (2026-12-28)
- ✅ Explicit App ID registered (by Xcode's automatic signing, seen 2026-12-28)
- ✅ App record created in Chrome (2026-12-28, your OK)
- ✅ API key: the team's, `asc auth status --validate` → works (2026-12-28)

## 2. Project readiness

- ✅ `audit.sh` (2026-12-28): one ❌, a false alarm. `creationDate` is a photo's (`PHAsset`), not a file's
- ✅ Privacy manifest
- ✅ Export compliance key
- ✅ Devices and orientation
- ✅ Release build compiles
- ✅ Third-party content: basis for the rights answer written under Risks

## 3. Product page

- ✅ Copy written in `store/metadata/` (8 locales, `asc metadata validate`: 0 errors). On 2026-12-28 the user didn't want to read it and left it to Claude: minimalist, short, attractive, kind, straight to the strong points. Description cut to less than half (es 1,558 → 700). The 6 locales besides en and es were not checked by a native speaker
- ✅ Privacy policy and support pages live since 2026-12-28 (your OK), en + es: public repo `blhdes/postprint`, a copy of `store/site/` (`~/Claude/postprint` on this Mac). To change them: here first, then copy and push there
- ✅ «For now, only X»: in the listing (last paragraph, 8 languages, no logos) and on the website with X's official logo, untouched
- ✅ Texts sent in the 8 languages (2026-12-28, your OK). Rehearsed again afterwards: no changes left
- ✅ Category, age rating (4+, everything «no», the two new questions too), App Privacy, content rights («no third-party content»), price, copyright and manual release (2026-12-28, your OK)
- ✅ Availability: 174 countries, all but China mainland. China: see Risks

## 4. Screenshots

- ✅ Demo content: 14 invented posts in each of the 8 languages, public-domain paintings and the user's own photos. Usernames free on X on 2026-12-28. Pictures and licences in `~/Pictures/Postprint capturas/`, out of the repo
- ✅ Robot (`device-test.sh shots`, [`StoreShots.swift`](../ios/PostprintUITests/StoreShots.swift)): run on 2026-12-28, 17 captures in each of the 8 languages, all looked at
- ✅ Workshop, in Spanish first (the user): [`compose/workshop.html`](screenshots/compose/workshop.html). Chosen on 2026-12-28, as proposed: nine pictures, the first on black, Inter, hook captions. It's `DEFAULTS` in [`shots.js`](screenshots/compose/shots.js)
- ✅ The captions of the other 7 languages and Apple's frame: `store/screenshots/compose/compose.sh` leaves nine in each language at 1206 × 2622 in `store/screenshots/final/`, out of git
- ⚠️ X's blue badge is in them (asked for by the user). If Apple refuses it: empty `SandboxStore.verified`, take them again (`device-test.sh shots --go`), compose and send again
- ✅ Size and transparency checked by `compose.sh`
- ✅ Japanese and Chinese taken again on 2026-12-28 (21:59): 14 of 14 posts in both, so the fix of the search works on the iPhone too. Composed, nine each
- ✅ Japanese once more, at 22:30: in picture 4 the app had cut an invented username short, and what was left is a real person's. The invented one is now `@karudatabun` (free on X on 2026-12-28), and it's read right. Composed. The usernames in picture 4 were looked at in all eight languages: right
- ✅ Uploaded (2026-12-28, your OK): 72, nine in each language, all `COMPLETE`

## 5. Build and submit

- ✅ The real app of `main` installed on the iPhone 13 on 2026-12-28 at 22:33, over the one before and without opening it (your OK)
- ✅ Final testing on the iPhone (2026-12-28): [`TESTS.md`](../TESTS.md)
- ✅ 1.0 (1) archived from `d006c83` and uploaded (2026-12-28, 22:53, your OK). Processed: `VALID`, build id `9e82b8b2-cb18-45e3-938c-bc2fea4d6274`
- ➖ TestFlight: skipped, as in Warket (2026-12-28, your OK)
- ✅ Review notes, contact and an invented post as an example (`ios/check/captures/post.png`) sent (2026-12-28, your OK)
- ✅ Submitted for review on 2026-12-28 at 23:05, manual release (your OK). Submission `9bf63d99-3f49-408d-9d1e-ae3a1b3e9827`
- ✅ Approved and out: on the App Store since 2026-12-30, 21:30 (seen on 2026-12-31 in the public store of es and us: 1.0, `READY_FOR_SALE`)

## 6. Next version (1.1): Instagram, strips, quotes, the "_", the size of the text and pinching the wall

In the branch `feat/instagram`, not merged into `main`. Nothing sent to Apple, nothing on the website. The number 1.1 is Claude's proposal.

- ✅ Code done, tested by the robot and installed on the iPhone 13 (2026-12-31, and again on 2027-01-01 at 18:43 with the size of the text, commit `d68c22e`, with the user's OK)
- ✅ Texts written on 2026-12-31: `store/metadata/version/1.1/` (8 languages, with What's New; `asc metadata validate`: 0 errors), `store/review-notes.txt` and `store/site/`. The 6 languages besides en and es were not checked by a native speaker. The app itself never said "only X": nothing to change there
- ✅ Size of the text, asked for and chosen by the user on 2027-01-01: `text size=0.8 small=0.65 large=1 reach=cap place=settings control=steps` (`workshop/text-size.html`). Programmed and checked on the Mac that day. Whoever updates sees their short posts smaller, and «Large» gives exactly the images of 1.0. In What's New, the help and the privacy page, in every language. The robot went through sections 8 and 11 on the iPhone 13 that day: boxes 27, 40, 43 and 70 of `TESTS.md`
- 🟡 Pinching the wall, asked for and chosen by the user on 2027-01-01: 5, 3, 2 or 1 columns, and with one, a feed from edge to edge. `wall levels=1,2,3,5 start=2 effect=follow feed=natural air=28 margin=24 line=none photo=bleed letters=same tone=own bar=hide top=soft remember=yes spacing=11` (`workshop/wall.html`). Programmed and checked on the Mac that day. In What's New, the help and the privacy page. The robot went through sections 3, 7, 8 and 11 on the iPhone 13 that day, and it's in the real app since 22:32 (commit `045fe2e`, with the user's OK, not opened). Left: the user says whether it's smooth (box 71), and VoiceOver
- ✅ TestFlight, asked for by the user on 2027-01-02, for the iPhone they use every day: 1.1 (2) archived from `e3b07a5` and uploaded at 10:22 (your OK). Build id `62c26ed5-a5e9-4f8a-bd6e-b5c51e7e3377`, in testing, until 2027-04-02. Internal group «Interno» (`71bd35e3-66e1-40fc-b407-aa8211e75477`), with the user as its only tester, and every new build gets to it by itself. No review and nothing public. ⚠️ Probably no way back: 1.1 saves the posts in another shape, which 1.0 doesn't know (not tried). Another build: a new number in `ios/project.yml`, commit, `store/publish.sh build`, and with `--go`, after a yes
- ⏳ 👉 What the user finds using it these days
- ⬜ 👉 Today's nine pictures of the listing have the text of 1.0, bigger, and the one of Settings doesn't have the new choice. Take them again (`device-test.sh shots --go`), or leave them
- ⬜ 👉 Instagram's official logo for the website, next to X's. Meta's brand page doesn't let itself be read automatically: the user downloads it, and its rules are read that day. Until then it says "Instagram" in words. Not in the App Store listing, and not in the keywords (it's someone else's trademark)
- ⬜ Decide whether a picture of the listing shows Instagram or the strips. Today's nine only show posts from X
- ⬜ The day it goes out, each with the user's yes: merge into `main` · a new build number in `ios/project.yml`, if the code has changed since the last one uploaded · the version in App Store Connect, and its id in `store/publish.sh` · texts, build and notes · **the website last, once 1.1 is out**: copy `store/site/` to `~/Claude/postprint` and push. Before that it would announce what the app doesn't do yet
- ⬜ In the README of `blhdes/postprint`, "not affiliated" has to name Meta too

## Risks and open questions

- **Name.** Why not Tweetprint: TWEET is a registered trademark of X Corp. (US 4338963, live according to a third-party tracker; a cancellation is being disputed since December 2025). Postprint, Separata and Quoteprint were free in the App Store search of us, es, de and jp on 2026-12-23. Trademark registers: the user looked at TMview and says it's clear (told 2026-12-28).
- **Third-party content (5.2.2 and the rights question).** The app has no content of its own: the person brings screenshots they took. The author always shows. Screenshots of the listing use invented posts.
- **A username cut short (seen 2026-12-28; fixed for 1.1 in `e23a184`, 1.0 still has it).** On the iPhone, in Japanese, `@karu_tabun` lost everything after the `_`, in the two posts that have it. The same picture is read right on the Mac, so the cause isn't known. It can be corrected by hand by tapping the image.
- **China mainland (asked by the user on 2026-12-28).** Out for now. It doesn't hold back the first version: a country can be added later without a new build. What's known:
  - Apple asks every app sold there for two declarations, in App Store Connect → App Compliance: AI-generated content, and security assessment. An app without AI and without encrypted chat answers «No» to both. Apps already on sale there have until 2027-01-31 ([Apple](https://developer.apple.com/help/app-store-connect/manage-compliance-information/view-china-mainland-compliance-information/)).
  - China's filing number (ICP): Apple says «some apps» need it, without saying which. A company or a partner in China has to ask for it. Consultants say an app that never uses the internet is exempt; nothing official found that says so.
  - Postprint has no AI-generated content, no chat and no internet. X is blocked in China, so few people there would use it.
  - The user's other apps: Culla, Culla Music and doppio were already on sale there, and have both declarations answered «No» since 2026-12-28 (your OK). ville. and Warket stay out: they depend on the internet.
- The public contact is the personal Gmail, as in VILLE and Warket. Confirmed by the user on 2026-12-28.

## Log

- 2026-12-23: renamed to Postprint. `audit.sh`: the app was also being built for iPad (XcodeGen adds it to each target), fixed: iPhone only. Its ❌ about file timestamps is a false alarm: `creationDate` is the one of a photo (`PHAsset`), not of a file.
- 2026-12-23: copy in 8 locales, privacy policy and support page written. Nothing sent to Apple, nothing published.
- 2026-12-23: general review, 13 fixes (saving before deleting, repeated posts, posts that came out cut, the first reading, privacy page, accessibility). Checked on the Mac only. On the iPhone, look first at how long the first reading takes after installing.
- 2026-12-24: the repo is public (the user). Every test, on the Mac and on the iPhone, is now in `TESTS.md`; the next session runs them. Fixed on the way: the "Getting ready to read" note covered the button of the first screen.
- 2026-12-28: MIT licence, everything merged to `main`. Screenshots start on `feat/postprint-capturas`, with the user's changes: realistic posts, meme pictures, the Home Screen widget, a minimalist style with strong captions, and Apple's frame. The new posts showed a fault of the app, fixed: in German and French, a line could start with the closing quotation mark of the one before.
- 2026-12-28: the nine pictures, composed in the 8 languages. Taking them showed two faults of the app, fixed: the search skipped some posts (the quick look didn't see small gray words: now it looks by thirds, 0 missed of 1,680 on the Mac), and some names lost their last letter, taken for a company's logo ("nuria", "佐藤"). With the user's 60 real screenshots, 45 of 50 perfect, before 43. **Not checked on the iPhone yet**, nor is the app installed there up to date.
- 2026-12-28: website live, app record, texts, 72 pictures, review notes and build 1.0 (1) sent to App Store Connect, each with the user's yes. Sent for review at 23:05, with manual release. Next: Apple's answer, and then the user decides when it goes out.
- 2026-12-31: texts of the next version written in `feat/instagram`, nothing sent or published (section 6). Seen that day: 1.0 is on the App Store since the 30th.
