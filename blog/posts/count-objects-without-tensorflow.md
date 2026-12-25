---
title: "How CountLens Counts Objects Without TensorFlow: Hough Circles, Otsu and Pure-Dart Vision"
slug: "count-objects-without-tensorflow"
description: "Learn how CountLens handles object counting without TensorFlow so you can build an offline Flutter counter with live camera feedback and editable markers."
primary_keyword: "object counting without TensorFlow"
secondary_keywords: ["Flutter object detection without TensorFlow", "Hough circle transform", "Otsu thresholding", "pure Dart image processing"]
tags: ["flutter", "dart", "ai", "programming"]
medium_tags: ["Flutter", "Computer Vision", "Programming", "Dart", "Technology"]
platform: "devto"
hero: "https://umerwaqas92.github.io/countlens/blog/assets/smart-count-pipeline.png"
hero_alt: "CountLens diagram showing the Hough circle and Otsu distance-peak pipelines and the optional Gemini path"
---

It's natural to assume that counting objects in a Flutter camera app means bundling TensorFlow Lite or training a custom model. CountLens does object counting without TensorFlow using Smart Count, its default engine, built in pure Dart on the `image` package. It runs on-device and offline on Android, iOS, and the web, and returns a center and radius for every numbered marker the user can review.

## Why use object counting without TensorFlow?

If the user already knows what they're counting, a preset can narrow the job to estimating where each item sits. Pipe ends have circular rims, and beans against a contrasting surface form compact regions.

Smart Count ships without model weights or a native ML runtime. That saves package space and avoids a source of platform-specific build problems. The same counting code can run in a Dart isolate on mobile or in the browser. Because processing stays local, Smart Count uploads no images, and small camera frames let it refresh the viewfinder count about once per second.

Machine learning is a better fit for complex scenes where the app needs to recognize or classify different objects. CountLens offers an optional AI Vision · Gemini engine for unusual items or mixed scenes, with automatic fallback to Smart Count when the API key is missing or a request fails.

![Pipeline for counting objects without TensorFlow using Hough circles or Otsu distance peaks, alongside the optional Gemini path](https://umerwaqas92.github.io/countlens/blog/assets/smart-count-pipeline.png)
*The selected preset guides Smart Count's strategy. AI Vision is available as an optional engine.*

## The two Smart Count strategies and when each runs

Every preset in `lib/data/model_catalog.dart` specifies a counting strategy.

| Strategy | First pass | Example items |
| --- | --- | --- |
| Round Objects | Gradient Hough circle transform | Pipe ends, coins, bottle caps, round timber |
| Scattered Objects | Otsu thresholding and distance-transform peaks | Berries, beans, tablets, boxes |
| Auto | Run both detectors and choose a result | Scenes where either visual cue could work |

The circle strategy tries the blob detector if it finds fewer than two circles and uses the blobs if that produces more detections. The blob strategy tries circles if it comes up empty. Auto normally prefers a nonempty blob result. It picks circles when there are at least two and their count is more than 12% higher than the blob count, or when the blob pass finds nothing.

## Round objects with a gradient Hough transform in plain Dart

The circle pass caps the longest side of its working image at 520 pixels. It converts the image to grayscale and applies Sobel filters to measure how brightness changes horizontally and vertically. Those two measurements give each pixel a gradient magnitude and direction. An adaptive magnitude threshold keeps strong edges while limiting the amount of voting work in a busy image.

A strong edge on a circular rim points roughly along the line between the rim and its center. For each radius being tested, the edge pixel votes for possible centers along its gradient direction. Each radius has its own two-dimensional accumulator, so several rim pixels can reinforce the same proposed center and radius. A small box filter smooths each accumulator plane so nearby votes can support one another.

The detector keeps vote peaks in each 3×3 neighborhood and checks the same center at adjacent radii. Non-maximum suppression then collapses concentric rings and nearby duplicates. To verify the remaining candidates against the image, it samples 36 positions around each ring. At least 28% of the samples must hit an edge with sufficient gradient strength and a radial alignment score above 0.55.

Once at least five circles pass verification, the detector drops rings smaller than 0.55 times the median radius. This helps reject little rings in a scene with similarly sized objects. The circle pass works best on clearly defined rims with decent contrast. In a pile of irregular objects, the edge directions may give it little evidence for a center.

## Scattered objects with Otsu thresholding and distance peaks

The scattered-object pass resizes the longest side to at most 680 pixels, computes grayscale luminance, and builds a brightness histogram. Otsu thresholding finds the split that best separates two brightness groups by maximizing the variance between them. Smart Count also estimates the dominant background brightness from the mode of the smoothed histogram.

The actual cutoff sits just outside normal background variation, using a margin derived from the difference between the Otsu split and the background mode, with a minimum of eight luminance levels. That margin helps keep background highlights and contact shadows from joining the foreground mask. Depending on the background, the binary mask selects either dark or light objects.

A two-pass chamfer distance transform estimates how far each foreground pixel sits from the nearest background pixel, using weights of 3 for straight steps and 4 for diagonals. The resulting map tends to be highest near the middle of a compact object. A local maximum supplies a candidate center, and its distance value provides a radius estimate. The detector suppresses duplicate peaks on flat plateaus and skips overlapping candidates whose centers are closer than about 0.8 times their combined radii.

Plain connected components would count two touching blueberries as one region. The distance map can still have a separate peak inside each berry because the narrow contact between them is closer to background pixels than either center. Heavy overlap can flatten that distinction and leave a single peak.

## From detections to editable markers

Before either engine runs, `lib/services/counting_service.dart` applies the crop rectangle and remaps any exclude-brush masks into cropped coordinates. In `lib/services/local_counting_engine.dart`, each detector works at its own image size and returns normalized coordinates.

```dart
List<Detection> count(bytes, strategy) {
  final image = decodeAndOrient(bytes);
  if (image == null) return [];
  final candidates = runStrategy(
    strategy,
    circles: () => detectCircles(resizeMax(image, 520)),
    blobs: () => detectBlobs(resizeMax(image, 680)),
  );
  return finalizeDetections(candidates);
}
```

Finalization clamps the marker radius, sorts detections in reading order, and caps the local result at 900 markers. The live loop calls the same engine on small camera frames. Pressing the shutter captures a full-resolution photo for the final pass, which still uses the detector's working-size limit. On that photo, tap empty space to add a marker or tap an existing marker to remove it. See how the services and camera controllers fit together [inside the CountLens source code](https://umerwaqas92.github.io/countlens/blog/flutter-object-counting-app-source-code/).

![Live CountLens camera screen with numbered markers over coins](https://umerwaqas92.github.io/countlens/landing/assets/screens/04-live-camera.jpg)
*Numbered markers and a running total appear over the live image.*

![Annotated CountLens viewfinder preview showing 45 counted coins](https://umerwaqas92.github.io/countlens/landing/assets/screenshots/04-live-camera-count.jpg)
*The live total previews the scene before the shutter captures the editable result.*

## When to switch from pure Dart to AI Vision

Mixed piles, low contrast, unusual shapes, and weak edges can leave Smart Count with too few reliable candidates. In those cases, switch to the Custom Object preset and select AI Vision · Gemini, or correct the markers manually. With your own key configured, `lib/services/gemini_counting_engine.dart` sends the cropped photo to `gemini-2.5-flash`, then tries `gemini-2.0-flash` if the first model is unavailable. It requests a strict JSON schema for marker coordinates `x`, `y`, and `r` at temperature 0, with up to 300 markers.

Setup details are covered in [storing a Gemini API key safely in Flutter](https://umerwaqas92.github.io/countlens/blog/store-gemini-api-key-flutter-secure-storage/). There are several reasons [why vision chatbots miscount objects](https://umerwaqas92.github.io/countlens/blog/why-chatgpt-miscounts-objects/).

## Frequently asked questions

### Can I count objects without machine learning in Flutter?

Yes. For object counting without TensorFlow, start with a visual cue that repeats across the scene, such as circular rims or compact foreground regions. CountLens turns those cues into markers using deterministic image processing.

### How accurate is Hough circle detection for counting?

Results depend on rim contrast, visibility, and how closely each rim projects as a circle. A tilted pipe end or a partially covered coin may produce too few consistent votes to pass verification.

### Why does the distance transform help with touching objects?

Two items can share a connected foreground region and still have distinct peaks in their interiors. Counting the peaks lets the app place a marker on each item when that separation is visible.

### Does Smart Count work offline and on the web?

Yes. Smart Count processes photos locally without an API key. Browser camera access requires HTTPS or localhost, and gallery import is available when the camera is unavailable.

### When should I use Gemini AI Vision instead?

Try it for unusual shapes or mixed scenes that need visual recognition. Review the markers afterward and correct any missed or extra detections.

Try the [live web demo](https://umerwaqas92.github.io/countlens/) or download the [Android APK demo](https://github.com/umerwaqas92/countlens/releases/latest/download/CountLens.apk). The [CountLens product page](https://umerwaqas92.github.io/countlens/landing/) shows what's included with the full Flutter source code, available for $18 under the [CodeCanyon Regular License](https://codecanyon.net/item/countlens-flutter-ai-object-counting-app/66494292) or as a [one-time Gumroad purchase](https://quickaidev.gumroad.com/l/countlens-flutter-object-counting-app).

Google AI Studio's free tier is subject to quotas, and paid usage tiers may apply; using the optional Gemini AI feature may cause additional usage costs beyond the CountLens purchase price.
