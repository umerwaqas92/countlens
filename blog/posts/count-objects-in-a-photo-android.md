---
title: "How to Count Objects in a Photo on Android (10-Second Guide)"
slug: "count-objects-in-a-photo-android"
description: "Count objects in a photo on Android in seconds with CountLens: live numbered markers, quick manual fixes and a shareable annotated count report, no sign-up."
primary_keyword: "count objects in a photo Android"
secondary_keywords: ["object counter app", "counting app using camera", "count items in picture Android"]
tags: ["android", "flutter", "productivity", "tutorial"]
medium_tags: ["Android", "Productivity", "How To", "Mobile App Development", "AI"]
platform: "medium"
hero: "https://umerwaqas92.github.io/countlens/landing/assets/screens/04-live-camera.jpg"
hero_alt: "CountLens on Android showing numbered markers over coins and a running total in the live camera view"
---

You can count objects in a photo on Android by pointing a camera-based counter app at the items, letting it place numbered markers, and tapping to correct any misses. CountLens is a free object counter app you can try as an Android APK or in your browser: pick a preset, frame the items, and tap the shutter to get a total you can check.

## What you need

- An Android phone. The CountLens APK supports Android 7.0 (API 24) and up.
- The free CountLens APK or the web demo in a modern browser.
- Good light and enough room to spread out the items.

## How to count objects in a photo on Android, step by step

### 1. Install the APK or open the web demo

Download the [CountLens Android APK](https://github.com/umerwaqas92/countlens/releases/latest/download/CountLens.apk) and open the downloaded file to install it. If you prefer to try it in your browser, open the [free CountLens web demo](https://umerwaqas92.github.io/countlens/). Allow camera access when prompted if you're taking a fresh photo.

### 2. Pick a counting preset

Choose a preset on Home or search the model library. For loose change, choose **Coins**. For a bundle viewed end-on, choose **Steel Pipes** or the preset that matches your material. A preset sets up the camera for the kind of item you want to count. If you’re unsure where to start, see the guide to [38 things you can count with your camera](https://umerwaqas92.github.io/countlens/blog/things-you-can-count-with-your-camera/).

![CountLens searchable model library showing object counting presets on Android](https://umerwaqas92.github.io/countlens/landing/assets/screens/03-model-library.jpg)
*Search the model library for a preset that matches your items.*

### 3. Frame the items and watch the live count

Hold the phone steady and fit every item inside the viewfinder. Live count is on by default. Smart Count checks small camera frames about once a second, drawing numbered markers and updating the running total. If you want a clear view while arranging the items, use the toggle at the bottom right of the frame.

![Counting objects in a photo on Android with live numbered markers over coins](https://umerwaqas92.github.io/countlens/landing/assets/screens/04-live-camera.jpg)
*The running total updates as you frame the coins.*

### 4. Tap the shutter

Once every item is visible, tap the shutter. CountLens captures a full-resolution photo and shows the final total and editable markers on the same screen. If you already have a photo, use the gallery option on the camera screen to select it. For a practical example with loose change, see how to [count coins from a photo](https://umerwaqas92.github.io/countlens/blog/count-coins-from-photo/).

### 5. Check the markers and fix misses

Scan the photo from one edge to the other and check that each item has one marker. Tap an unmarked item to add a marker, or tap an existing marker to remove it. Pinch to zoom up to 5x when items are small or close together. Use reset to return to the original AI result if you want to start your review again. If the photo cuts off any items, retake it before saving.

### 6. Add notes and an optional item length

Enter the company, batch or location, and any details you want to remember in the free note field. If the items all have the same length, enter the length of one item and CountLens calculates the total in metres from the count. This is useful when you need both the number of pieces and their combined length, such as a batch of equal-length pipes.

### 7. Save to History and share the report

Save after checking the markers. History keeps the count on your device with its thumbnail, date, counting engine, and notes. You can search for it later, reopen it, or share it again. Use **Share** to export an annotated PNG through the system share sheet so the recipient can see which items make up the total.

![Saved CountLens result with numbered coins and the total count](https://umerwaqas92.github.io/countlens/landing/assets/screens/05-result-saved.jpg)
*The saved result keeps the markers visible alongside the total.*

## Set up the photo for an accurate count

- Use a plain background that contrasts with the objects. Try a light sheet of paper under dark screws.
- Use even light. Move the objects away from direct reflections if shiny surfaces produce bright spots.
- Keep items apart. A small gap makes individual edges easier to see.
- Fill the frame while leaving a little room around the outermost items. For flat layouts, shoot straight down so items near the back appear about the same size as those near the front.

![CountLens Scan tips sheet showing background, lighting, and spacing guidance](https://umerwaqas92.github.io/countlens/landing/assets/screens/06-scan-tips.jpg)
*Open Scan tips for reminders about contrast, lighting, and spacing.*

## Choose between Smart Count and AI Vision

**Smart Count** is the default. It runs on your device in pure Dart and works offline, with no key, account, or uploads. It uses a gradient Hough transform to find circles such as coin rims and pipe ends. For scattered objects like beans or tablets, Otsu thresholding separates foreground from background and distance-transform peaks help find individual centers. It can switch between those strategies automatically.

**AI Vision with Gemini** is optional and best suited to mixed or unusual objects. Add your own [Google AI Studio API key](https://aistudio.google.com/apikey) in Settings. CountLens stores the key in platform secure storage and sends the cropped photo to Gemini for counting. If the key is missing or the request fails, CountLens automatically falls back to Smart Count.

## Where photo counts need a closer look

Touching or overlapping items can appear as one shape. Patterned backgrounds and shiny surfaces can introduce extra edges, and tiny objects can be difficult to distinguish in a cluttered frame. A better photo usually helps more than switching models when the objects themselves are hard to see. Spread the items out and retake the photo when several are obscured. For isolated misses or extras, correct the markers by hand.

## Counting by hand vs. using a camera counter app

| What matters | By hand | With a camera counter app |
| --- | --- | --- |
| Speed | Quick for a small handful | Gives you an initial total to review |
| Fatigue | Repeated counts can make it easy to lose your place | Markers help you track what has already been counted |
| Verification and records | Requires a tally or a recount | Check the numbered photo and share a saved report |

## Frequently asked questions

### How do I count objects in a photo on Android?

Start with a preset that matches your items and take or import a photo. Check that each object has one numbered marker, then save or share the verified total.

### Is CountLens free on Android?

Yes, the Android APK is free to use, with no paywall, ads, or sign-up. The full Flutter source code is sold separately.

### Can I count objects in a photo I already took?

Yes. Choose a preset, then open the gallery from the camera screen and select your photo. Review and edit the markers before saving.

### How accurate is counting objects from a photo?

It depends on how clearly the photo shows each item. Check the markers closely if objects touch, overlap, or blend into the background.

### Does CountLens work offline?

Yes, Smart Count processes photos directly on your phone and works offline. The optional Gemini engine needs an internet connection to send the cropped image for counting.

Try a count from the [CountLens product page](https://umerwaqas92.github.io/countlens/landing/). CountLens is built with Flutter, and the full source code is available for $18 as a [CodeCanyon Regular License](https://codecanyon.net/item/countlens-flutter-ai-object-counting-app/66494292) or a [one-time Gumroad purchase](https://quickaidev.gumroad.com/l/countlens-flutter-object-counting-app).

Google AI Studio's free tier is subject to quotas, and paid usage tiers may apply; using the optional Gemini AI feature may cause additional usage costs beyond the CountLens purchase price.
