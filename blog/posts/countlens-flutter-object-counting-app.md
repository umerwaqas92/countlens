---
title: "I Built a Flutter Object Counting App With No Paywall, No Sign-Up and No Ads"
slug: "countlens-flutter-object-counting-app"
description: "CountLens is a Flutter object counting app that lets you count items with your camera, correct the results, and share a report without creating an account."
primary_keyword: "Flutter object counting app"
secondary_keywords: ["camera object counter", "offline object counting", "Flutter app source code"]
tags: ["flutter", "dart", "android", "showdev"]
medium_tags: ["Flutter", "Mobile App Development", "Startup", "Programming", "Productivity"]
platform: "medium"
hero: "https://umerwaqas92.github.io/countlens/landing/assets/screenshots/01-onboarding.jpg"
hero_alt: "CountLens onboarding slide showing how to choose a tuned counting preset or optional AI Vision"
---

I kept running into the same annoyance when counting coins, stock, pipes, or pills with my phone. I could tally them by hand, or I could try a camera app and get stopped by a paywall, ads, or a sign-up screen. So I built CountLens, a Flutter object counting app that counts with the camera and lets you edit, save, and share the result with no paywall, no sign-up, and no ads.

## What CountLens actually does

I designed CountLens to make it easy to see where a total came from. Pick a preset on Home or in the searchable model library and the camera opens. There are 38 tuned presets across seven categories: Construction, Everyday, Food & Produce, Industrial, Medical & Lab, Nature & Garden, and Generic. Coins, steel pipe ends, and tablets each have their own preset. CountLens runs on Android, iOS, and the web.

![CountLens Flutter camera counter onboarding with tuned presets and optional AI Vision](https://umerwaqas92.github.io/countlens/landing/assets/screenshots/01-onboarding.jpg)
*Choose a tuned preset or set up optional AI Vision.*

Live count is on by default. Smart Count processes a small camera frame about once a second and draws numbered markers and a running total over the viewfinder. That gives me a chance to move the camera or spread out a pile of coins before taking a picture. There’s a toggle in the bottom-right corner if I want a clear view while framing the shot. When I’m counting something unfamiliar, I start with just a few items spread out on a plain surface. I can compare the markers with what I see and adjust the setup before photographing the rest of the batch.

![CountLens live camera view with numbered markers over coins and a running total](https://umerwaqas92.github.io/countlens/landing/assets/screens/04-live-camera.jpg)
*The viewfinder updates the coin count as you frame the shot.*

The shutter captures a full-resolution photo for the final count, and the result appears on the same screen. I can pinch to zoom up to 5×, tap an empty spot to add a marker, or tap a marker to remove it. Reset restores the original detected markers if I want to start over.

For a batch of pipes cut to the same size, I can enter the per-item length and let CountLens calculate the total in metres. Notes also have room for a company, batch or location, and a free-text note. Saved counts stay on the device in a searchable History with a thumbnail, date, engine, and notes. I can reopen a count and share its annotated PNG report through the system share sheet.

![CountLens History slide showing saved counts and an annotated PNG report](https://umerwaqas92.github.io/countlens/landing/assets/screenshots/07-history-reports.jpg)
*Reopen a saved count or share its annotated report.*

## The two engines and why I kept both

**Smart Count** is the default. I wrote it in pure Dart so offline object counting works without an API key, account, or photo upload. For round items like coins and pipe ends, a gradient Hough transform uses image edges to find likely circles. For scattered items like beans or tablets, Otsu thresholding separates foreground from background and distance-transform peaks help locate object centers. The engine can fall back automatically between those strategies. I wrote up [how Smart Count works without TensorFlow](https://umerwaqas92.github.io/countlens/blog/count-objects-without-tensorflow/).

**AI Vision · Gemini** is optional and best suited to mixed or unusual objects. You can paste your own [Google AI Studio API key](https://aistudio.google.com/apikey) into Settings, where CountLens stores it using `flutter_secure_storage`. The engine sends the cropped photo to Gemini and requests strict JSON containing the center coordinates and radius for each marker, up to 300 markers. If the key is missing or the request fails, CountLens automatically falls back to Smart Count.

![CountLens settings showing Smart Count and optional AI Vision with Gemini](https://umerwaqas92.github.io/countlens/landing/assets/screenshots/08-settings-engines.jpg)
*Smart Count is the default engine, and AI Vision is available in Settings.*

## What I wanted from a Flutter object counting app

I wanted to go from opening the camera to checking a total without stopping at a registration screen or stepping through a wizard. That’s why the photo, markers, notes, and save and share actions are all part of the same camera flow. There’s no purchase prompt, subscription, or ad between taking a photo and using the result.

I also wanted the default workflow to work somewhere with poor reception. Smart Count keeps photos on the device, and CountLens only sends a photo for counting when you explicitly choose AI Vision. History starts empty. The first saved result is a count you chose to keep.

## What building it taught me as a Flutter developer

- **Keep screens thin.** My camera screen originally did too much. Before launch, I moved the camera lifecycle, flash and torch, and live-count loop into `CameraSessionController`. The `CountSessionController` handles the counting flow, markers, notes, saving, and sharing. Focused widgets render the interface, which makes it easier to see where a change belongs.
- **Keep API keys out of preferences.** I moved the optional key to secure storage backed by Android Keystore and iOS Keychain. The app removes any legacy plaintext copy on startup, and a unit test checks that the key never gets written to SharedPreferences.
- **Match the image work to the job.** Running pure-Dart vision on smaller preview frames was fast enough for roughly one update a second without shipping a heavy ML model. The full-resolution capture gives you a photo you can zoom into to review individual markers.
- **Show the real app in the listing.** When someone buys source code, screenshots show what they can expect to run, and the docs show where to make their first change. I regenerated the preview slides and tightened the buyer docs before approval. I covered those revisions in [the CodeCanyon soft rejection story](https://umerwaqas92.github.io/countlens/blog/codecanyon-soft-rejection-fixes/).

## From side project to source code you can buy

The full Flutter app source code is $18 under the [CodeCanyon Regular License](https://codecanyon.net/item/countlens-flutter-ai-object-counting-app/66494292), with an Extended License also offered on the item page. It’s also a [one-time $18 purchase on Gumroad](https://quickaidev.gumroad.com/l/countlens-flutter-object-counting-app).

The package includes the complete `lib/`, `android/`, `ios/`, `web/`, and `test/` folders, 38 model photos, bundled fonts, eight annotated 1280 × 720 preview slides, offline HTML buyer docs, `Changelog.html`, and `LICENSES.md`. The release has a clean analyzer run and all eight tests pass. For a closer look at the project layout and customization points, see [what's inside the CountLens source code](https://umerwaqas92.github.io/countlens/blog/flutter-object-counting-app-source-code/).

## Try it yourself

Open the [free live web demo](https://umerwaqas92.github.io/countlens/) or download the [Android APK](https://github.com/umerwaqas92/countlens/releases/latest/download/CountLens.apk). Neither requires an account. The browser camera needs HTTPS or localhost. On other origins, the web app offers gallery import.

## Frequently asked questions

### Is CountLens really free of paywalls and ads?

Yes. You can count, edit, save, and share without ads, an account, or an in-app purchase. The source code is sold separately.

### Which platforms does the Flutter object counting app support?

CountLens runs on Android 7.0 (API 24) and later, iOS 13 and later, and modern web browsers. On the web, the live camera requires HTTPS or localhost and camera permission.

### Does CountLens need an API key or an internet connection?

Smart Count processes photos on the device and needs neither an API key nor an internet connection. Optional AI Vision needs your own Gemini API key and an internet connection to send the cropped photo for counting.

### Can I buy the source code and customize it?

Yes. The buyer docs cover changing the name, colors, and icon, adding or editing presets, and setting up native Android and iOS builds.

### How accurate is the offline Smart Count engine?

Accuracy depends on the scene. Even lighting, a plain contrasting background, and space between objects make it easier to distinguish individual items. If a photo contains overlapping objects or strong shadows, zoom in and check the markers before saving the total.

Try a count in the [live demo](https://umerwaqas92.github.io/countlens/), or visit the [CountLens product page](https://umerwaqas92.github.io/countlens/landing/) to get the source code on CodeCanyon or Gumroad.

Google AI Studio's free tier is subject to quotas, and paid usage tiers may apply; using the optional Gemini AI feature may cause additional usage costs beyond the CountLens purchase price.
