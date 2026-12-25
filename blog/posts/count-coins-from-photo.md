---
title: "How to Count Coins From a Photo Without a Coin Sorter"
slug: "count-coins-from-photo"
description: "Use your phone to count coins from photo scans, check each numbered marker, and save a shareable total without buying a sorter or counting by hand again."
primary_keyword: "count coins from photo"
secondary_keywords: ["coin counter app camera", "coin counting app", "count coins with phone"]
tags: ["productivity", "android", "flutter", "howto"]
medium_tags: ["Productivity", "Personal Finance", "How To", "Mobile App Development", "Technology"]
platform: "medium"
hero: "https://umerwaqas92.github.io/countlens/landing/assets/screens/05-result-saved.jpg"
hero_alt: "Saved CountLens result showing 45 numbered coins and the total"
---

You can use a camera-based coin counter app to count coins from photo scans of the change in a jar, drawer, or bag. Spread the coins on a contrasting surface, take a photo from directly above, and check the app’s numbered markers before correcting any misses and saving the total. CountLens has a Coins preset you can try in the [free browser demo](https://umerwaqas92.github.io/countlens/) or with the [free Android APK](https://github.com/umerwaqas92/countlens/releases/latest/download/CountLens.apk), with no paywall or sign-up.

## Before you start

- **A matte surface that contrasts with the coins.** Try dark paper for bright silver-colored coins or light cardstock for dark, tarnished coins.
- **Even, diffuse light.** A shaded window or a lamp bounced off a light wall can help keep reflections and shadows soft.
- **Room to spread the coins out flat.** A sheet of paper or a tray lined with plain paper gives you a place to work in batches.
- **CountLens on your phone.** Open the web demo in a modern browser or install the Android APK. Allow camera access when prompted if you’re using the live viewfinder.

## How to count coins from photo scans, step by step

### 1. Choose the Coins preset

Find **Coins** on Home or search for it in the model library. Selecting the preset opens the camera. If you have mixed change, decide whether you want one total for the whole lot or separate counts by denomination before you arrange the coins.

### 2. Spread the coins with small gaps

Lay the coins flat in a single layer. Nudge touching coins apart until you can see a little background around each rim. If some coins are still stacked after you pour them out, slide the top coin off and give it its own spot.

### 3. Frame the coins and watch the live count

Hold your phone parallel to the surface and fit every coin inside the viewfinder, with a little room at the edges. Live count is on by default and updates about once a second, drawing numbered markers and showing a running total. Give the preview a moment to update after moving a coin. The toggle at the bottom right of the frame controls the live preview count.

![CountLens camera view counting coins with numbered markers and a running total](https://umerwaqas92.github.io/countlens/landing/assets/screens/04-live-camera.jpg)
*The running total updates as you adjust the framing or space out the coins.*

### 4. Tap the shutter

When the rims are sharp and the coins fit in the frame, tap the shutter. CountLens captures a full-resolution photo and displays the editable count on the same screen. Check that each visible coin has one marker, especially if the final total differs from the preview.

### 5. Review and edit the numbered markers

Tap an empty spot near an unmarked coin to add a marker. Tap an unwanted marker to remove it. Pinch to zoom up to 5× when checking coins near the edge of the photo or two coins that sit close together. If you lose track of your changes, reset to the original AI result and review it again.

![CountLens result editing slide showing how to tap to add or remove coin markers](https://umerwaqas92.github.io/countlens/landing/assets/screenshots/05-result-edit-save.jpg)
*Add a marker for a missed coin or remove an extra one before saving.*

### 6. Save the count and share the report

Save the reviewed result to History. You can add a note such as the jar name, denomination, or batch number so you can find it later. History stays on the device, and you can reopen a saved count or share its annotated PNG through the system share sheet. The recipient can see the total and check which coins were counted.

![Saved count of 45 coins in a photo with a numbered marker on each coin](https://umerwaqas92.github.io/countlens/landing/assets/screens/05-result-saved.jpg)
*The saved result shows 45 numbered coins and the total.*

## Photo setup that makes coin counting work

Shoot straight down so the rims stay circular in the photo. Fill the frame while keeping every rim visible. If moving closer means cutting off the outer coins, tighten up the arrangement while leaving a gap between each pair, or split the coins into smaller batches.

Choose a plain background. A busy pattern makes the outlines harder to distinguish, and glare can hide part of a shiny rim. If you see bright reflections or a hard shadow from your phone, move the light or shift the tray until the coins are evenly lit.

The Coins preset counts coin objects. If you need counts by denomination, sort the coins into groups first and photograph each group separately. Label each saved count with the denomination, then use those counts to calculate the total value.

## How the coin counting actually works

The Coins preset uses Smart Count’s round-object strategy. A gradient Hough transform looks for circular rims by using the direction of brightness changes along edges. Clear contrast and gaps help the engine find each rim. Smart Count runs on the device and works offline, with no API key, account, or photo uploads.

The live count runs the same engine on small camera frames to keep the running total up to date. Tapping the shutter captures a full-resolution photo for the final editable result, giving you more detail to inspect as you review the markers.

For a tricky batch, you can try the optional **AI Vision · Gemini** engine. Enter your own Google AI Studio API key in Settings. CountLens keeps the key in secure storage and sends the cropped photo to Gemini with a request for marker coordinates in strict JSON. If the key is missing or the request fails, CountLens automatically falls back to Smart Count.

For more on different counting workflows, see how to [count objects in a photo on Android](https://umerwaqas92.github.io/countlens/blog/count-objects-in-a-photo-android/) and [why AI chatbots miscount objects](https://umerwaqas92.github.io/countlens/blog/why-chatgpt-miscounts-objects/).

## Honest limits

A camera counter can miss stacked or overlapping coins because the photo hides part or all of their rims. Coins standing on edge, bright reflections, and low contrast can also cause misses. Heavy overlap makes a mix of coin sizes especially hard to check.

Spread the coins out, adjust the light if needed, and retake the photo. Use manual markers to fix any remaining errors you can verify visually. For a big jar, count in batches and set each batch aside after saving it so you can add the totals without counting the same coins twice.

## Other ways to count coins

| Method | When it helps | Trade-off |
| --- | --- | --- |
| By hand | A small handful or when you want to sort as you count | Free, but slow and easy to lose track of in a big pile |
| Coin sorter machine | Fast sorting for mixed change | Requires a device. Store or bank machines may charge a fee or require membership. Check locally. |
| Bank counter | Counting change for a deposit | The bank may require an account or charge a fee. |
| CountLens camera counter | A free count with numbered markers you can check and an annotated PNG you can share | Requires a phone and a clear photo. |

## Frequently asked questions

### How can I count coins from a photo?

Use the Coins preset in CountLens and photograph a single layer of coins from above. Check that each coin has one numbered marker before saving the result.

### Is there a free app to count coins?

CountLens offers a free browser demo and a free Android APK. Both let you use the Coins preset without signing up.

### Can a phone app count stacked or overlapping coins?

A phone camera can only see the exposed parts of the pile, so hidden coins can go uncounted. Separate overlapping or stacked coins and take another photo.

### Does coin counting work without internet?

Smart Count works offline once the app is running. The optional cloud engine needs an internet connection to process a photo.

### Can I save or share the coin count?

Save the result to History to review it later. Use Share to export an annotated PNG with the numbered markers and total.

Try a handful of change in the [free web demo](https://umerwaqas92.github.io/countlens/) or with the [Android APK](https://github.com/umerwaqas92/countlens/releases/latest/download/CountLens.apk). See the [CountLens product page](https://umerwaqas92.github.io/countlens/landing/) for details, including [other things you can count with your camera](https://umerwaqas92.github.io/countlens/blog/things-you-can-count-with-your-camera/). The full Flutter source code is available for $18 on [CodeCanyon with a Regular License](https://codecanyon.net/item/countlens-flutter-ai-object-counting-app/66494292) or as a [one-time purchase on Gumroad](https://quickaidev.gumroad.com/l/countlens-flutter-object-counting-app).

Google AI Studio's free tier is subject to quotas, and paid usage tiers may apply; using the optional Gemini AI feature may cause additional usage costs beyond the CountLens purchase price.
