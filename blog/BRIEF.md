# CountLens Article Brief (for all writers)

You are writing SEO articles for **CountLens**, a Flutter object counting app made by Umer Waqas (Quickaidev).
Each writer gets ONE article assignment. Write the complete article to the exact file path given in your task
(`blog/posts/<slug>.md`). Do not edit any other file. Do not run builds or tests.

## Hard rules

1. Markdown with YAML front matter, exactly this shape:

```
---
title: "<the exact title given in your task>"
slug: "<slug from your task>"
description: "<SEO meta description, 150-160 characters, includes the primary keyword and a benefit>"
primary_keyword: "<from your task>"
secondary_keywords: ["<3-5 related search terms>"]
tags: ["<devto tag>", "<devto tag>", "<devto tag>", "<devto tag>"]
medium_tags: ["<Medium tag>", "<Medium tag>", "<Medium tag>", "<Medium tag>", "<Medium tag>"]
platform: "<medium or devto from your task>"
hero: "<hero image URL from your task>"
hero_alt: "<descriptive alt text for the hero>"
---
```

   - `tags` must be exactly 4 lowercase Dev.to-style tags (letters/numbers only, no spaces, e.g. `flutter`, `dart`, `android`, `showdev`).
   - `medium_tags` must be exactly 5 Medium-style tags.
   - After the closing `---` and one blank line, the article body starts. **Do not put an H1 in the body** (the title is rendered from front matter). Start with an intro paragraph. Use `##` and `###` headings.

2. **SEO, written for humans:**
   - Use the primary keyword in the first 100 words, in at least one `##` heading, and naturally 4–7 times in total. Never stuff.
   - Answer the search intent clearly in the first 2–3 sentences.
   - Use short paragraphs, concrete steps, bullet lists and a small Markdown table where it helps.
   - Include one `## Frequently asked questions` section with 4–5 `###` questions phrased like real searches, each answered in 2–4 sentences. Include the primary keyword once there (naturally).
   - End with a short call to action and a one-line disclosure if you mention Gemini (see facts).
   - Length: **1,100–1,500 words** (body, not counting front matter).
   - US English. Concrete, honest, helpful. No hype. No "in today's fast-paced world", no "delve", no "unlock", no em-dash overuse (max 2–3 in the whole article), no fake statistics, no made-up quotes or studies, no income claims.

3. **Images (inline, real URLs only):**
   - Use 2–4 images in the body, each on its own line: `![descriptive alt text](URL)`
   - Follow each image with a short italic caption on the next line, e.g. `*Caption: ...*`.
   - Put the primary keyword or a close variant in at least one image alt text.
   - **Only use URLs listed in THIS brief or your task.** Never invent an image URL, and never use local paths.
   - Do not use an image as the very first thing in the body; start with text.

4. **Links:**
   - Link naturally with descriptive anchor text (never "click here").
   - Reusable links:
     - Landing page (product + pricing): https://umerwaqas92.github.io/countlens/landing/
     - Live web demo (free, in browser): https://umerwaqas92.github.io/countlens/
     - Android APK demo: https://github.com/umerwaqas92/countlens/releases/latest/download/CountLens.apk
     - CodeCanyon item (source code, Regular License $18): https://codecanyon.net/item/countlens-flutter-ai-object-counting-app/66494292
     - Gumroad (source code, $18 one-time): https://quickaidev.gumroad.com/l/countlens-flutter-object-counting-app
     - Google AI Studio API key page: https://aistudio.google.com/apikey
     - Gemini API pricing: https://ai.google.dev/gemini-api/docs/pricing
     - Envato license terms: https://codecanyon.net/licenses/standard
     - flutter_secure_storage package: https://pub.dev/packages/flutter_secure_storage
     - Other blog posts (internal links): `https://umerwaqas92.github.io/countlens/blog/<slug>/`
   - Every article must link to the landing page at least once and to the live web demo at least once.
   - Buyer-focused articles (#6, #9) must also link to the CodeCanyon item and Gumroad.
   - Link to 1–3 other CountLens articles using the exact `https://umerwaqas92.github.io/countlens/blog/<slug>/` URLs from the slug list below. Use descriptive anchor text.
   - When linking to an external reference site (Google, pub.dev, Envato, Android docs), a normal Markdown link is fine.

5. **Facts — never contradict these:**
   - **CountLens** is a Flutter app for **Android, iOS and the Web** that turns the camera into an object counter. It auto-places numbered markers on each detected item, shows the total, and lets the user edit the result.
   - **Count flow:** pick a preset on Home (or in the searchable model library) -> camera screen opens -> live viewfinder. Tap the shutter -> the photo is counted in the same screen -> numbered markers + total appear -> user can edit markers, add notes, save to History, share an annotated PNG report, or retake. One-screen flow, not a wizard.
   - **Live count:** on by default; the on-device Smart Count engine runs on small camera frames about once a second and draws numbered markers plus a running total over the live viewfinder. Toggle at the bottom-right of the frame. The shutter still captures a full-resolution photo for the final editable result.
   - **Auto flash:** button cycles Auto -> On -> Off. In Auto, frame brightness is measured continuously and the torch turns on by itself when the scene is dark ("Auto flash · low light" chip on the viewfinder). Torch works on phones; browsers do not expose a torch.
   - **Edit markers:** tap empty space on the photo to add a manual marker; tap a marker to remove it; pinch-zoom up to 5x; reset to the original AI result.
   - **Notes & metre totals:** optional per-item length plus company, batch/location and a free note. Entering a single item length calculates the total metres automatically (useful for pipes, rebar, timber, cables).
   - **History:** saved counts stay on-device with thumbnail, date, engine used and notes; searchable, re-openable, re-shareable and deletable.
   - **Share:** exports a clean annotated PNG report through the system share sheet.
   - **No paywall, no subscription, no in-app purchase SDK, no ads, no sign-up, no account.** No preloaded demo data or fake results.
   - **38 tuned counting presets across 7 categories:**
     - Construction (8): Steel Pipes, PVC Pipes, Round Timber, Rebar Bundles, Square Tubes, Scaffold Frames, Bricks, Concrete Piles
     - Everyday (6): Coins, Bottle Caps, Buttons, Pencils, Books, Lighters
     - Food & Produce (7): Blueberries, Beans, Eggs, Coffee Beans, Strawberries, Almonds, Corn Kernels
     - Industrial (6): Screws, Nuts & Bolts, Tires, Cardboard Boxes, Solar Panels, Bearings
     - Medical & Lab (4): Tablets, Capsules, Vials, Cotton Swabs
     - Nature & Garden (3): Flowers, Sea Shells, Leaves
     - Generic (4): Round Objects, Scattered Objects, Square Objects, Custom Object
   - **Two counting engines:**
     - **Smart Count** (default; on-device; pure Dart; works offline; no API key, no account, no uploads): gradient Hough transform for round objects (pipe ends, coins, bottle caps, round timber) and Otsu thresholding + distance-transform peaks for scattered blobs (berries, beans, tablets, boxes); automatic fallback between the two strategies; can also run on small live camera frames.
     - **AI Vision · Gemini** (optional; buyer pastes their own Google AI Studio API key in Settings; key stored with `flutter_secure_storage` in Android Keystore / iOS Keychain, never in SharedPreferences): sends the cropped photo to `gemini-2.5-flash` (then `gemini-2.0-flash` if unavailable), asks for strict JSON marker coordinates (x, y, r) at temperature 0, up to 300 markers, and is best for mixed or unusual objects. It falls back to Smart Count automatically if the key is missing or a request fails.
     - **Cost disclosure (must appear in any article that mentions Gemini):** Google AI Studio's free tier is subject to quotas, and paid usage tiers may apply; using the optional Gemini AI feature may cause additional usage costs beyond the CountLens purchase price.
   - **Guidance built in:** "For a perfect count" card on Home, a rotating tip under the viewfinder, and a full "Scan tips" sheet: plain contrasting background, even light, items kept apart, fill the frame, and how live count works.
   - **Platform requirements:** Flutter 3.41.0+ (Dart >=3.11.4 <4.0.0); Android API 24+ (compileSdk/targetSdk 36); iOS 13+; modern web browsers. On the web, the live camera needs HTTPS or localhost; otherwise the app offers gallery import.
   - **Buying the source code:** sold as full Flutter source code with offline HTML buyer documentation, 38 model photos (Pexels), bundled fonts (Plus Jakarta Sans and Space Grotesk, SIL OFL), 8 annotated 1280x720 preview slides, tests, Changelog.html and LICENSES.md. Price: **$18 Regular License on CodeCanyon** (an Extended License is also offered on the item page) and **$18 one-time on Gumroad**. Do not quote an extended license price. No "lifetime updates" promise beyond what CodeCanyon/Gumroad normally provides; you may say "all v1.x fixes" only if needed.
   - **Source layout:** `lib/screens/` (onboarding, home, camera, history, settings, result...), `lib/controllers/` (`CameraSessionController` owns camera lifecycle, flash/torch, live-count loop; `CountSessionController` owns counting, markers, notes, save, share), `lib/services/` (`CountingService` handles crop, exclude masks, engine choice and fallback; `LocalCountingEngine`; `GeminiCountingEngine`; `SettingsController`; `SecureKeyStore`; `HistoryController`; `ImageUtils`), `lib/models/`, `lib/data/model_catalog.dart` (38 presets), `lib/widgets/` (camera widgets, marker painter, scan tips, UI kit), `lib/theme/app_theme.dart`.
   - **Customization help from buyer docs:** change theme hex colors, app name, replace app icon on Android/iOS, add or edit presets, set up native Android/iOS builds. Android permissions CAMERA + INTERNET; iOS camera and photo library usage strings already configured.
   - **Tests/quality:** `flutter analyze` clean; `flutter test` 8/8 passing; includes tests for the Smart Count engine, app shell widget, and a test proving the Gemini key is never written to SharedPreferences.
   - **CodeCanyon timeline (for #9 and #10):** first submission was v1.0.0; it was soft-rejected once; fixes shipped as v1.0.1+2 and resubmitted on **21 December 2026**; approved **23 December 2026**; item live at `CountLens | Flutter AI Object Counting App`. The soft-rejection feedback led to: (1) splitting the giant camera screen into `CameraSessionController`, `CountSessionController` and focused widgets; (2) moving the Gemini API key from SharedPreferences to `flutter_secure_storage` and deleting any legacy plaintext copy on startup, with a test; (3) regenerating the 8 preview slides at exactly **1280x720** (landscape); (4) adding the optional Gemini usage cost disclosure to the description and in-app Settings; (5) updating the title/docs/description so "AI" matches the actual optional AI Vision feature. Portrait preview screenshots (if used) must be 700–900 px tall. After resubmitting, the item stays hidden and labelled `[Soft Rejected]` until a reviewer approves it; the sidebar "Rejection Details" can echo the author's own resubmission message, and only a new "Soft Rejection" entry in Item History is fresh reviewer feedback. Do not resubmit again while a resubmission is pending.
   - **Author:** Umer Waqas (brand: Quickaidev). Medium: @umerwaqas, Dev.to: @umerwaqas92.
   - **Already published (do not duplicate these titles):**
     - "CountLens: A Flutter Object Counter That Counts With Your Camera" (Medium)
     - "Show DEV: CountLens – a Flutter object counter that counts with your camera" (Dev.to)

## Image URL bank (use only these)

**Raw app screens** (portrait 780x1688, real Android screenshots) — base:
`https://umerwaqas92.github.io/countlens/landing/assets/screens/`
- `01-onboarding-models.jpg` — onboarding: 38 tuned models + AI Vision
- `02-onboarding-review.jpg` — onboarding: review, note, save, share
- `03-model-library.jpg` — model picker list
- `04-live-camera.jpg` — live camera with numbered markers over coins and a running total
- `05-result-saved.jpg` — saved result: numbered coins with total
- `06-scan-tips.jpg` — scan tips sheet (background, light, spacing)

**Annotated preview slides** (landscape 1280x720, with numbered callouts and feature cards) — base:
`https://umerwaqas92.github.io/countlens/landing/assets/screenshots/`
- `01-onboarding.jpg` — onboarding slide (choose a tuned counting model or optional AI Vision)
- `02-home-dashboard.jpg` — home dashboard, 38 models, tips
- `03-model-library.jpg` — searchable 38-preset model library
- `04-live-camera-count.jpg` — live camera count, 45 coins numbered and counted
- `05-result-edit-save.jpg` — result editing (tap to add/remove markers)
- `06-count-notes.jpg` — count notes and automatic metre totals
- `07-history-reports.jpg` — history and annotated PNG reports
- `08-settings-engines.jpg` — settings: Smart Count and AI Vision · Gemini

**Diagrams** (1200x675, made for these articles) — base:
`https://umerwaqas92.github.io/countlens/blog/assets/`
- `smart-count-pipeline.png` — flow of Smart Count (Hough circles / Otsu + distance peaks) and optional Gemini path
- `api-key-security.png` — Gemini API key stored via SecureKeyStore -> Android Keystore / iOS Keychain, never SharedPreferences
- `countlens-codebase-map.png` — codebase map: screens, controllers, services, models & data
- `codecanyon-approval-timeline.png` — submission -> soft rejection -> resubmission v1.0.1+2 (21 Dec 2026) -> approved (23 Dec 2026)

## The 10 articles (slug, platform, title, primary keyword)

| # | Slug | Platform | Title | Primary keyword |
|---|------|----------|-------|-----------------|
| 1 | `count-objects-in-a-photo-android` | medium | How to Count Objects in a Photo on Android (10-Second Guide) | count objects in a photo Android |
| 2 | `why-chatgpt-miscounts-objects` | medium | Why ChatGPT Miscounts Objects in Photos (and What to Use Instead) | ChatGPT count objects in image |
| 3 | `things-you-can-count-with-your-camera` | medium | 38 Things You Can Count With Your Camera: Coins, Pipes, Pills and More | things you can count with your camera |
| 4 | `countlens-flutter-object-counting-app` | medium | I Built a Flutter Object Counting App With No Paywall, No Sign-Up and No Ads | Flutter object counting app |
| 5 | `count-coins-from-photo` | medium | How to Count Coins From a Photo Without a Coin Sorter | count coins from photo |
| 6 | `flutter-object-counting-app-source-code` | devto | Flutter Object Counting App Source Code: What's Inside CountLens | Flutter object counting app source code |
| 7 | `count-objects-without-tensorflow` | devto | How CountLens Counts Objects Without TensorFlow: Hough Circles, Otsu and Pure-Dart Vision | object counting without TensorFlow |
| 8 | `store-gemini-api-key-flutter-secure-storage` | devto | How to Store a Gemini API Key Safely in Flutter (flutter_secure_storage) | store Gemini API key Flutter |
| 9 | `sell-flutter-app-on-codecanyon` | devto | How to Sell a Flutter App on CodeCanyon: Approval, Pricing and Listing Lessons | sell Flutter app on CodeCanyon |
| 10 | `codecanyon-soft-rejection-fixes` | devto | CodeCanyon Soft Rejection: What Reviewers Flagged and How CountLens Got Approved | CodeCanyon soft rejection |

## Cross-link map (blog post URLs)

- #1: https://umerwaqas92.github.io/countlens/blog/count-objects-in-a-photo-android/
- #2: https://umerwaqas92.github.io/countlens/blog/why-chatgpt-miscounts-objects/
- #3: https://umerwaqas92.github.io/countlens/blog/things-you-can-count-with-your-camera/
- #4: https://umerwaqas92.github.io/countlens/blog/countlens-flutter-object-counting-app/
- #5: https://umerwaqas92.github.io/countlens/blog/count-coins-from-photo/
- #6: https://umerwaqas92.github.io/countlens/blog/flutter-object-counting-app-source-code/
- #7: https://umerwaqas92.github.io/countlens/blog/count-objects-without-tensorflow/
- #8: https://umerwaqas92.github.io/countlens/blog/store-gemini-api-key-flutter-secure-storage/
- #9: https://umerwaqas92.github.io/countlens/blog/sell-flutter-app-on-codecanyon/
- #10: https://umerwaqas92.github.io/countlens/blog/codecanyon-soft-rejection-fixes/

## Final self-check before you finish

- [ ] Front matter is complete, valid YAML, description is 150–160 characters (count it), 4 tags, 5 medium_tags.
- [ ] Body has no H1, starts with an intro paragraph, has clear `##` sections and an FAQ with 4–5 `###` questions.
- [ ] Primary keyword appears in the first 100 words and in a heading.
- [ ] 2–4 inline images from the URL bank only, each with alt text + italic caption.
- [ ] Landing page and live web demo are linked; relevant buyer links included; 1–3 internal blog links included.
- [ ] Gemini cost disclosure present if Gemini is mentioned.
- [ ] Body is 1,100–1,500 words, accurate to the facts, no invented stats or claims.
- [ ] File saved at exactly `blog/posts/<slug>.md`.
