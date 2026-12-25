---
title: "CodeCanyon Soft Rejection: What Reviewers Flagged and How CountLens Got Approved"
slug: "codecanyon-soft-rejection-fixes"
description: "Learn how I fixed five issues after a CodeCanyon soft rejection, verified my Flutter release package, and tracked the resubmission until CountLens was approved."
primary_keyword: "CodeCanyon soft rejection"
secondary_keywords: ["CodeCanyon review process", "Envato soft rejection", "CodeCanyon Flutter requirements", "resubmit rejected item"]
tags: ["showdev", "flutter", "webdev", "programming"]
medium_tags: ["Flutter", "Entrepreneurship", "Programming", "Mobile App Development", "Startup"]
platform: "devto"
hero: "https://umerwaqas92.github.io/countlens/blog/assets/codecanyon-approval-timeline.png"
hero_alt: "CountLens review timeline from the first submission through soft rejection, December 21 resubmission, and December 23 approval"
---

I submitted CountLens as v1.0.0 and got a CodeCanyon soft rejection. It was frustrating to see the item come back, but I could fix the issues in the review and send it back from my author dashboard. After that one soft rejection, I resubmitted v1.0.1+2 on December 21, 2026, and the item was approved on December 23, 2026, as CountLens | Flutter AI Object Counting App.

I had five things to fix across the Flutter code, the preview files, and the listing. Below is what I changed, what I checked before uploading again, and where I looked in the dashboard to tell whether there was fresh feedback.

![CountLens CodeCanyon review timeline showing the soft rejection, December 21 resubmission, and December 23 approval](https://umerwaqas92.github.io/countlens/blog/assets/codecanyon-approval-timeline.png)
*CountLens went through one round of fixes before approval.*

## What a CodeCanyon soft rejection means

A soft rejection means approval is still pending and you can revise the item. The item stays in your account so you can address the listed issues and resubmit it. I started with the reviewer’s message and turned each point into a change I could verify. Some needed code changes, while others needed updated files or clearer wording on the listing.

Read the full message before you rebuild anything, then check the item status and Item History in your dashboard. If a point touches several places, check each one. A corrected screenshot in your working folder, for example, still needs to make it into the ZIP you upload. I cover the broader submission process in [how to sell a Flutter app on CodeCanyon](https://umerwaqas92.github.io/countlens/blog/sell-flutter-app-on-codecanyon/).

## The five things reviewers flagged and how I fixed them

### 1. The camera screen held too much state and logic

My camera screen handled the camera lifecycle, flash and torch state, live counting, and the actions you can take after capturing a photo. CountLens keeps capture and result editing on one screen, so the file accumulated responsibilities from both parts of the flow.

I moved the camera lifecycle, flash and torch state, and live-count loop into `CameraSessionController`. I moved counting, marker editing, notes, saving, and sharing into `CountSessionController`. I split the interface into focused widgets under `lib/widgets/camera/` and moved shared enums such as the scan stage into the models. That left a thin `CameraScreen` and made the session logic easier to read and test.

### 2. The Gemini API key was stored in SharedPreferences

The app originally put the buyer’s Gemini key in SharedPreferences. I added `flutter_secure_storage` and routed key access through a `SecureKeyStore` boundary. `PlatformSecureKeyStore` uses secure storage backed by Android Keystore or iOS Keychain, and `InMemorySecureKeyStore` gives tests an implementation that runs without platform storage.

`SettingsController` now reads and writes the key only through that boundary and removes any legacy plaintext copy from SharedPreferences on startup. I added `settings_controller_test.dart` to verify that saving the key never writes it to preferences. I describe the implementation in [storing a Gemini API key safely in Flutter](https://umerwaqas92.github.io/countlens/blog/store-gemini-api-key-flutter-secure-storage/).

### 3. The preview slides were 1400 × 900

I had exported my annotated slides at 1400 × 900 pixels. I regenerated all eight at exactly 1280 × 720, the 16:9 size CodeCanyon expects for landscape previews. I rebuilt `preview-screenshots.zip` from those same JPGs and updated every reference to the old dimensions in the docs and metadata.

Check the actual pixel dimensions of every image, then open the ZIP and check the files inside it too. That second check catches an archive built from an older set of exports. If you use portrait previews, check that they are 700–900 pixels tall.

![Annotated CountLens home dashboard showing 38 counting presets and scan tips](https://umerwaqas92.github.io/countlens/landing/assets/screenshots/02-home-dashboard.jpg)
*The regenerated home dashboard slide measures 1280 × 720 pixels.*

### 4. The optional Gemini feature needed a cost disclosure

I added the disclosure at the top of the item description, in the feature bullet, in the important warning block, and in the in-app Settings copy. Smart Count works offline with no key. AI Vision · Gemini is optional and uses the buyer’s own Google AI Studio API key. I wanted buyers to see the cost information both when reading the listing and when deciding whether to enter a key.

![CountLens Settings slide showing the Smart Count and optional AI Vision Gemini engines](https://umerwaqas92.github.io/countlens/landing/assets/screenshots/08-settings-engines.jpg)
*The Settings slide shows both counting engines where users choose between them.*

### 5. The title and feature descriptions needed to agree

The app included an optional AI engine, and the original title omitted AI. I renamed the listing to **CountLens | Flutter AI Object Counting App** and aligned the description, README, docs, metadata, and changelog. Those materials now explain that Smart Count is the default and that AI Vision is optional and needs the buyer’s key.

Read the title, description, screenshots, and app together before submitting. A reviewer sees all four, and a mismatch can make a feature sound broader than it is. For CountLens, the wording had to make sense to someone who opens Settings and finds two engines.

## The resubmission checklist I ran before sending it back

1. I bumped the version to `v1.0.1+2` and updated the changelog.
2. I ran `flutter analyze` and got a clean result. I ran `flutter test` and all eight tests passed.
3. I ran `flutter build web --release` and `flutter build apk --release`.
4. I rebuilt the release ZIP with the packaging script and checked that it excluded build artifacts, `.git`, IDE files, local certificates, and keystores.
5. I uploaded the main file, inline preview image, preview screenshots ZIP, and thumbnail, then saved the updated description.
6. I filled in the item name and tags and used **Message to the Reviewer** to list the changes for all five points.

Keep the message short and specific so the reviewer can match each fix to the original feedback. Keep anything the reviewer asked you to retain when replacing files or revising the description.

## The status quirks I watched after resubmitting

An item can keep showing `[Soft Rejected]` and stay hidden after you resubmit, until a reviewer approves it. The **Rejection Details** sidebar can also echo the message you wrote when you sent the fixes back. Seeing that text again can make it look as though something new has happened.

Check **Item History** for a fresh **Soft Rejection** event. That entry is what indicates new reviewer feedback. Leave the pending submission in place while it’s under review. When checking the dashboard, compare the latest history entry with the date you sent the revised files. That gives you a specific event to look for on your next visit.

## What I would do differently next time

- Budget time for a round of review and fixes.
- Verify screenshot dimensions before uploading, including the copies inside the ZIP.
- Keep API keys out of preferences from the first version.
- Keep screens thin by moving session logic into controllers as it grows.
- Write cost disclosures as soon as I add an optional service with usage fees.
- Check that the title and claims match the listing, screenshots, and app.

## Frequently asked questions

### What is a CodeCanyon soft rejection?

It means your item needs changes before it can be approved. The item remains in your author account so you can work through the feedback and resubmit it.

### Can I resubmit after a soft rejection?

Yes. Fix the issues in the review, upload the revised files, and summarize each fix in **Message to the Reviewer**.

### How long did approval take after resubmitting?

I resubmitted on December 21, 2026, and CountLens was approved on December 23, 2026. Review timelines vary.

### How do I contact the reviewer or check for new feedback?

Use **Message to the Reviewer** when resubmitting, and look in **Item History** for a new review event. If the feedback is unclear, use Envato author support.

### What screenshot sizes does CodeCanyon require?

Use 1280 × 720 pixels for landscape previews and 700–900 pixels in height for portrait previews. Check the exported files and the copies in the preview ZIP before uploading.

If you want to see the approved version, try the [live CountLens web demo](https://umerwaqas92.github.io/countlens/) or read [what's inside the CountLens source code](https://umerwaqas92.github.io/countlens/blog/flutter-object-counting-app-source-code/). The [CountLens product page](https://umerwaqas92.github.io/countlens/landing/) covers the features. The full Flutter source code is $18 on [CodeCanyon with the Regular License](https://codecanyon.net/item/countlens-flutter-ai-object-counting-app/66494292), where an Extended License is also offered, and $18 as a one-time purchase on [Gumroad](https://quickaidev.gumroad.com/l/countlens-flutter-object-counting-app).

Google AI Studio's free tier is subject to quotas, and paid usage tiers may apply, so using the optional Gemini AI feature may cause additional usage costs beyond the CountLens purchase price.
