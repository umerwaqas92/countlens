---
title: "Flutter Object Counting App Source Code: What's Inside CountLens"
slug: "flutter-object-counting-app-source-code"
description: "See what comes with the CountLens Flutter object counting app source code so you can plan your build, rebrand the app, and choose a license before buying."
primary_keyword: "Flutter object counting app source code"
secondary_keywords: ["CodeCanyon Flutter app", "Flutter camera app source code", "buy Flutter source code"]
tags: ["flutter", "dart", "android", "showdev"]
medium_tags: ["Flutter", "Dart", "Programming", "Mobile App Development", "Open Source"]
platform: "devto"
hero: "https://umerwaqas92.github.io/countlens/blog/assets/countlens-codebase-map.png"
hero_alt: "CountLens codebase map showing Flutter screens, controllers, services, models, and data"
---

When you buy Flutter object counting app source code, what do you actually get, and how much counting logic is already implemented? CountLens is a complete Flutter project for Android, iOS, and the web with working camera capture, object detection, editable counts, and report export. The source costs $18 with the CodeCanyon Regular License, with an Extended License also offered on the item page, or $18 as a one-time purchase on Gumroad.

If you're evaluating it for your own app or a client project, start with the files you'll receive, then trace a count from capture through export. That gives you a concrete way to estimate how much code you'll need to touch.

## What you get in the Flutter object counting app source code

- **Complete Flutter project** with `lib/`, `android/`, `ios/`, `web/`, `assets/`, and `test/`.
- **38 tuned presets and 38 Pexels cover photos** across Construction, Everyday, Food & Produce, Industrial, Medical & Lab, Nature & Garden, and Generic.
- **Two counting engines**, with offline Smart Count as the default and AI Vision · Gemini available as an option.
- **Bundled fonts**, Plus Jakarta Sans and Space Grotesk, under the SIL Open Font License.
- **Offline HTML buyer documentation** covering build and run steps, native Android and iOS setup, permissions, customization, licensing, troubleshooting, and frequently asked questions.
- **Eight annotated 1280 × 720 preview slides**, plus `Changelog.html`, `LICENSES.md`, and unit and widget tests.

The presets give users a starting point for common subjects such as steel pipes, coins, and blueberries. Home also includes scan tips for lighting, background contrast, and spacing. The app opens without sign-up and has no ads, subscriptions, in-app purchases, or preloaded demo results.

![CountLens home dashboard with counting presets and scan tips](https://umerwaqas92.github.io/countlens/landing/assets/screenshots/02-home-dashboard.jpg)
*The Home screen gives users a place to pick a preset and check their shooting conditions.*

## The architecture at a glance

![Flutter object counter source layout showing screens, controllers, services, models, and data](https://umerwaqas92.github.io/countlens/blog/assets/countlens-codebase-map.png)
*The codebase map shows where the camera, counting engines, and preset catalog fit.*

| Where to look | What's there |
| --- | --- |
| `lib/screens/` | Onboarding, Home, camera, History, Settings, and result UI |
| `lib/controllers/` | `CameraSessionController` manages camera lifecycle, flash and torch, and live counting. `CountSessionController` manages counting, markers, notes, saving, and sharing. |
| `lib/services/` | `CountingService` handles cropping, exclude masks, engine choice, and fallback. The directory also contains `LocalCountingEngine`, `GeminiCountingEngine`, `SettingsController`, `SecureKeyStore`, `HistoryController`, and `ImageUtils`. |
| `lib/models/` and `lib/data/model_catalog.dart` | App data models and the catalog of 38 presets |
| `lib/widgets/` and `lib/theme/app_theme.dart` | Camera widgets, marker painter, scan tips, UI kit, and the shared theme |

Keeping screens thin gives you a clear place to make each kind of change. A visual refresh starts with the theme and widgets, while changes to the live camera loop start in the camera controller. That also gives the next developer a short list of files to open when you hand the project over to a client.

## How a count flows through the app

1. **Pick a preset.** Choose one on Home or find it in the searchable library. Both use the presets defined in `model_catalog.dart`.
2. **Open the camera.** Live count is on by default. Smart Count processes small frames about once a second and overlays numbered markers and a running total. The toggle sits at the bottom right of the viewfinder.
3. **Capture or import a photo.** The shutter takes a full-resolution photo for the editable count. You can also open an image from the gallery. The result appears on the same screen.
4. **Prepare and count the image.** `CountingService` crops the image, applies exclude masks, and routes it to Smart Count or the optional Gemini engine. Smart Count uses a gradient Hough transform for round objects and Otsu thresholding with distance-transform peaks for scattered objects. See [how the counting engine works without TensorFlow](https://umerwaqas92.github.io/countlens/blog/count-objects-without-tensorflow/).
5. **Review and keep the result.** Detections become numbered markers. `CountSessionController` handles manual edits, notes, saving to on-device History, and sharing an annotated PNG through the system share sheet. You can also retake the photo.

Tap empty space to add a marker or tap an existing marker to remove it. You can zoom in up to 5× and reset to the original result. If you're counting stock such as pipes or timber, enter the length of one item to calculate the total in meters. Notes can also hold a company name, batch or location, and a free-form comment.

![CountLens result screen showing numbered markers and controls for editing and saving a count](https://umerwaqas92.github.io/countlens/landing/assets/screenshots/05-result-edit-save.jpg)
*Check the marked photo, correct the count, and save it from the same screen.*

## What you can customize without fighting the codebase

For a rebrand, start with the app name, Android and iOS launcher icons, and theme colors in `lib/theme/app_theme.dart`. The offline buyer docs include before-and-after snippets for common changes such as theme hex values and preset edits, along with steps for native setup.

Use `lib/data/model_catalog.dart` to edit or add presets for the objects your users handle. If your project uses AI Vision, the prompt and JSON response schema live in `gemini_counting_engine.dart`. The native setup already includes Android camera and internet permissions and iOS camera and photo library usage descriptions.

## Quality checks already in the box

The packaged release is clean under `flutter analyze` and passes all eight `flutter test` checks. The suite includes Smart Count tests with sample photos, an app shell widget test, and `settings_controller_test.dart`, which verifies that the Gemini key goes into secure storage and stays out of SharedPreferences.

The project requires Flutter 3.41.0+ and Dart `>=3.11.4 <4.0.0`. It supports Android API 24+ with compileSdk and targetSdk 36, iOS 13+, and modern browsers. The web build works, with HTTPS or localhost required for live camera access. Gallery import is available otherwise. The release preview ZIP excludes build artifacts, local certificates, and IDE files.

## How the optional Gemini key is handled

Paste your own [Google AI Studio API key](https://aistudio.google.com/apikey) into Settings to enable AI Vision. On Android and iOS, `flutter_secure_storage` uses Android Keystore and iOS Keychain, respectively. CountLens never writes the key to SharedPreferences and removes any legacy plaintext copy at startup. A missing key or failed request triggers an automatic fallback to Smart Count. The storage implementation is covered in [store a Gemini API key safely in Flutter](https://umerwaqas92.github.io/countlens/blog/store-gemini-api-key-flutter-secure-storage/).

![CountLens Settings showing the Smart Count and AI Vision Gemini engine options](https://umerwaqas92.github.io/countlens/landing/assets/screenshots/08-settings-engines.jpg)
*Settings is where users choose an engine and configure optional AI Vision.*

## Licensing and price, plainly

The $18 CodeCanyon Regular License covers use by you or one client in a single end product that end users can use for free. The item page also offers an Extended License for cases where end users can be charged. Read the [Envato license terms](https://codecanyon.net/licenses/standard) for your specific use. Gumroad lists the source at $18 as a one-time purchase.

For more on how the package was prepared for the marketplace, see [lessons selling a Flutter app on CodeCanyon](https://umerwaqas92.github.io/countlens/blog/sell-flutter-app-on-codecanyon/).

## Try it before you buy

Open the [free live web demo](https://umerwaqas92.github.io/countlens/) or install the [Android APK demo](https://github.com/umerwaqas92/countlens/releases/latest/download/CountLens.apk). Choose **Coins** on Home, spread some coins apart on a contrasting surface, and take a photo or import one. Check the markers against the photo, tap to make a correction, and share the annotated report to see what your users will receive.

## Frequently asked questions

### What is included in the CountLens Flutter object counting app source code?

You get a complete Flutter project with both engines, all 38 presets and cover photos, bundled fonts, and tests. The download also includes offline HTML buyer docs, preview slides, a changelog, and license notices.

### Do I need an API key to use CountLens?

Smart Count runs offline in Dart and needs no API key. You only need your own key to use optional AI Vision.

### What Flutter, Android, and iOS versions does CountLens need?

Use Flutter 3.41.0 or newer with Dart 3.11.4 up to, but excluding, 4.0. The mobile minimums are Android API 24 and iOS 13.

### Can I rebrand CountLens and publish it?

The buyer docs walk through changing the name, icons, and theme for your build. Read the license terms that apply to your purchase before publishing, especially if end users will pay to use the app.

See the [CountLens product page](https://umerwaqas92.github.io/countlens/landing/) or get the source on [CodeCanyon](https://codecanyon.net/item/countlens-flutter-ai-object-counting-app/66494292) or [Gumroad](https://quickaidev.gumroad.com/l/countlens-flutter-object-counting-app).

Google AI Studio's free tier is subject to quotas, and paid usage tiers may apply; using the optional Gemini AI feature may cause additional usage costs beyond the CountLens purchase price.
