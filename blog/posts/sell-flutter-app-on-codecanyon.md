---
title: "How to Sell a Flutter App on CodeCanyon: Approval, Pricing and Listing Lessons"
slug: "sell-flutter-app-on-codecanyon"
description: "Learn how to sell Flutter app on CodeCanyon, prepare your source code for review, choose a price, and build a listing that answers buyers' questions up front."
primary_keyword: "sell Flutter app on CodeCanyon"
secondary_keywords: ["CodeCanyon Flutter requirements", "sell app source code", "Envato license", "CodeCanyon submission checklist"]
tags: ["flutter", "showdev", "webdev", "career"]
medium_tags: ["Flutter", "Entrepreneurship", "Programming", "Mobile App Development", "Startup"]
platform: "devto"
hero: "https://umerwaqas92.github.io/countlens/blog/assets/codecanyon-approval-timeline.png"
hero_alt: "CountLens CodeCanyon timeline from initial submission and soft rejection to resubmission on December 21 and approval on December 23, 2026"
---

On December 23, 2026, my Flutter app went live on CodeCanyon as **CountLens | Flutter AI Object Counting App**, after one soft rejection and a resubmission with v1.0.1+2. If you're ready to sell a Flutter app on CodeCanyon, start by packaging it for someone who has never seen your project, then price it for the work it saves and show buyers exactly what they can try. Here's what reviewers flagged, how I priced the source, and what I changed once the listing was live.

![Timeline for selling a Flutter app on CodeCanyon showing the CountLens submission, soft rejection, December 21 resubmission and December 23 approval](https://umerwaqas92.github.io/countlens/blog/assets/codecanyon-approval-timeline.png)
*CountLens v1.0.0 went through one soft rejection before v1.0.1+2 was resubmitted and approved.*

## Why sell source code on CodeCanyon?

CodeCanyon already attracts people shopping for code, and Envato handles checkout and marketplace licensing. An agency might buy a starting point for a client project, a freelancer might want a working camera flow, and a founder might want to see how a feature behaves before building a product around it. A working demo helps each of them judge how much of their project is already covered.

You keep your codebase, and selling through other channels may be possible depending on your exclusivity choice. Check the current terms before putting the same download up for sale elsewhere. Sales depend on the niche, the quality of the listing, and the support you provide. Budget time for setup questions and maintenance when deciding whether the marketplace makes sense for you. [Envato Author Help Center](https://help.author.envato.com/)

## What reviewers check when you sell a Flutter app on CodeCanyon

I used the CountLens review to build this CodeCanyon submission checklist. Check the current upload form and category guidance alongside it. The feedback on my item covered the structure of the source as well as what reviewers and buyers could see on the listing.

- **Keep screens thin.** My original camera screen handled too much state. I moved camera lifecycle, torch, and live counting into `CameraSessionController`, and marker edits, notes, saving, and sharing into `CountSessionController`. Counting and engine selection live in a service. That split gives buyers a place to start when they want to change a feature.
- **Move secrets out of preferences and source.** CountLens uses `SecureKeyStore` to store the buyer's Gemini API key with Android Keystore or iOS Keychain through the storage package. Startup deletes any legacy plaintext copy, and a regression test verifies that the key never gets written to SharedPreferences. [flutter_secure_storage package](https://pub.dev/packages/flutter_secure_storage)
- **Measure the exported preview files.** For my submission, I regenerated eight landscape slides at exactly 1280 × 720 pixels (16:9). If you use portrait previews, check for a height of 700–900 pixels. Inspect the actual PNG or JPG properties, then open the ZIP and check the files inside. A correctly sized design canvas can still produce an export at a different scale.
- **Match every claim to a working feature.** I aligned the title, description, buyer docs, README, and changelog around what AI actually does. CountLens defaults to on-device Smart Count. Optional AI Vision uses the buyer's own Google Gemini key, sends a cropped photo for processing, and falls back to Smart Count if the key is missing or a request fails. I disclosed potential usage charges in the listing and in Settings.
- **Give reviewers a direct path through the demo.** Include a URL, an APK if available, and credentials if the app requires a login. CountLens needs no login. For a quick walkthrough, open the browser demo, choose Coins, and try the count flow. The Android build is also available as a [demo APK](https://github.com/umerwaqas92/countlens/releases/latest/download/CountLens.apk).
- **Inspect the release ZIP as a buyer would.** Include source, setup docs, a changelog, dependency and asset credits, and the tests. Check that your tests pass and leave out build artifacts, local certificates, and IDE files. CountLens includes offline HTML documentation, `Changelog.html`, and `LICENSES.md`. Open the setup guide from an extracted copy to check that the referenced files are present.
- **Check the title and tags in the submission form.** Use the `Brand | Item Classification` format and supply exactly the number of tags the form requires. CountLens used 10 unique, relevant tags. Choose terms that describe the framework and what the app actually does.

![CountLens onboarding slide showing tuned object-counting models and optional AI Vision](https://umerwaqas92.github.io/countlens/landing/assets/screenshots/01-onboarding.jpg)
*The onboarding slide shows the tuned models alongside optional AI Vision.*

For the reviewer feedback and the changes I made before resubmitting, read [the full CodeCanyon soft rejection story](https://umerwaqas92.github.io/countlens/blog/codecanyon-soft-rejection-fixes/).

## Pricing a Flutter app source code item

I priced CountLens at $18 for the Regular License on CodeCanyon and $18 one-time on Gumroad. The CodeCanyon page also offers an Extended License. A lower price can make a focused utility easier to try. A higher price is easier to explain when the source covers more of a buyer's project or comes with more support. I treated CountLens as a focused utility and made the package contents explicit so buyers could judge what they'd save time on.

Envato adds a buyer fee to the item price. Check the item page for the price and fee breakdown, then read the author fee terms to understand what you keep. The displayed purchase price and the author proceeds are different figures. [Envato Author Help Center](https://help.author.envato.com/)

A Regular License covers one end product whose end users aren't charged. An Extended License covers one end product whose end users may be charged. Check the license terms for the details of your use case. [Envato Standard Licenses](https://codecanyon.net/licenses/standard)

## Publishing your own landing page alongside the listing

CountLens uses a static GitHub Pages landing page with a browser demo, screenshots, FAQ, pricing, and buy buttons. Gumroad provides a second purchase option. The page gives me one URL to share when someone wants to see the app in action, and the marketplace page carries the purchase details for CodeCanyon buyers.

Use the same feature names, platform requirements, and cost disclosures in the listing, landing page, and docs. Someone who tries a demo and then opens the source should recognize the same workflow. For examples, see [what's inside the CountLens source code](https://umerwaqas92.github.io/countlens/blog/flutter-object-counting-app-source-code/) and [why I built CountLens without paywalls or ads](https://umerwaqas92.github.io/countlens/blog/countlens-flutter-object-counting-app/).

## What happened after approval

Once the item went live, I updated the CodeCanyon description with all 14 screenshots, including eight annotated 1280 × 720 slides and six real app screens. I kept the docs and changelog in sync, and I updated the description from the item's Edit tab.

![Annotated CountLens camera preview showing numbered markers and a live total of 45 coins](https://umerwaqas92.github.io/countlens/landing/assets/screenshots/04-live-camera-count.jpg)
*The live camera slide shows 45 coins marked and counted in the viewfinder.*

## Frequently asked questions

### How much does it cost to become a CodeCanyon author?

Check the current author onboarding terms if you're deciding whether to sell a Flutter app on CodeCanyon. Author fees depend on Envato's current terms and your exclusivity choice. [Envato Author Help Center](https://help.author.envato.com/)

### What license do buyers get on CodeCanyon?

Buyers choose from the licenses offered on the item page. For CountLens, the choice is Regular or Extended, based on whether end users can be charged for the end product. [Envato Standard Licenses](https://codecanyon.net/licenses/standard)

### Can I also sell my app on Gumroad or my own site?

That depends on your Envato exclusivity choice. Check the current author terms before selling the same item through another storefront. [Envato Author Help Center](https://help.author.envato.com/)

### How long does CodeCanyon review take?

CountLens was submitted on 19 December 2026, resubmitted on 21 December after one soft rejection, and approved on 23 December 2026. Review timelines vary by submission.

### What screenshots does CodeCanyon require?

For CountLens, the landscape previews had to be 1280 × 720 pixels, and portrait previews, if used, had to be 700–900 pixels tall. Check the current category guidance and verify the dimensions of your exported files. [Envato Author Help Center](https://help.author.envato.com/)

If you want a head start, try the [live web demo](https://umerwaqas92.github.io/countlens/) first. See the [CountLens landing page](https://umerwaqas92.github.io/countlens/landing/) for the package details, or get the source on [CodeCanyon ($18 Regular License)](https://codecanyon.net/item/countlens-flutter-ai-object-counting-app/66494292) or [Gumroad ($18 one-time)](https://quickaidev.gumroad.com/l/countlens-flutter-object-counting-app).

*Google AI Studio's free tier is subject to quotas, and paid tiers may apply. Optional Gemini AI use may incur costs beyond the CountLens purchase price. [Gemini API pricing](https://ai.google.dev/gemini-api/docs/pricing)*
