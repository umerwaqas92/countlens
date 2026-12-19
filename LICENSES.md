# Third-Party Licenses, Credits & Attribution

CountLens is distributed under the Envato CodeCanyon license (Regular or
Extended License, as purchased). The application source code, UI design and
original graphics were created for CountLens and are copyright (c) 2026 Umer
Waqas. All rights reserved.

The app bundles or depends on the following third-party components, fonts and
photo assets.

---

## 1. Flutter / Dart Packages

| Package | Version | License | URL |
| :--- | :--- | :--- | :--- |
| **Flutter SDK** | 3.41.x | BSD-3-Clause | https://flutter.dev/ |
| **cupertino_icons** | ^1.0.8 | MIT | https://pub.dev/packages/cupertino_icons |
| **provider** | ^6.1.6 | MIT | https://pub.dev/packages/provider |
| **image_picker** | ^1.2.4 | BSD-3-Clause | https://pub.dev/packages/image_picker |
| **camera** | ^0.12.0+2 | BSD-3-Clause | https://pub.dev/packages/camera |
| **image** | ^4.13.1 | MIT | https://pub.dev/packages/image |
| **path_provider** | ^2.1.6 | BSD-3-Clause | https://pub.dev/packages/path_provider |
| **path** | ^1.9.1 | BSD-3-Clause | https://pub.dev/packages/path |
| **shared_preferences** | ^2.5.6 | BSD-3-Clause | https://pub.dev/packages/shared_preferences |
| **share_plus** | ^13.3.1 | BSD-3-Clause | https://pub.dev/packages/share_plus |
| **http** | ^1.7.0 | BSD-3-Clause | https://pub.dev/packages/http |
| **intl** | ^0.20.3 | BSD-3-Clause | https://pub.dev/packages/intl |
| **flutter_lints** (dev) | ^6.0.0 | BSD-3-Clause | https://pub.dev/packages/flutter_lints |
| **flutter_launcher_icons** (dev) | ^0.14.4 | MIT | https://pub.dev/packages/flutter_launcher_icons |

Federated plugin platform implementations downloaded automatically by `flutter
pub get` (Android: `camera_android_camerax`, `image_picker_android`,
`path_provider_android`, `share_plus`, `shared_preferences_android`, `jni`,
`flutter_plugin_android_lifecycle`; iOS: `camera_avfoundation`,
`image_picker_ios`, `path_provider_foundation`, `share_plus`,
`shared_preferences_foundation`; Web: `camera_web`,
`image_picker_for_web`, `share_plus`, `shared_preferences_web`,
`url_launcher_web`) are distributed under their respective BSD-3-Clause / MIT
licenses by the Flutter team and the fluttercommunity.dev authors.

---

## 2. Fonts and Icons

- **Plus Jakarta Sans** — Copyright 2020 The Plus Jakarta Sans Project Authors
  (Tokotype). Licensed under the **SIL Open Font License, Version 1.1** —
  https://fonts.google.com/specimen/Plus+Jakarta+Sans
- **Space Grotesk** — Copyright 2018 The Space Grotesk Project Authors
  (Florian Karsten). Licensed under the **SIL Open Font License, Version 1.1**
  — https://fonts.google.com/specimen/Space+Grotesk
- **Material Icons** — Apache License 2.0 (Google LLC) —
  https://fonts.google.com/icons
- **Cupertino Icons** — MIT License (Apple-style icon font distributed via
  `cupertino_icons`) — https://pub.dev/packages/cupertino_icons

Both font files are bundled in `assets/fonts/`:
`PlusJakartaSans-Variable.ttf` and `SpaceGrotesk-Variable.ttf`. The SIL OFL 1.1
allows bundling and commercial use; the fonts may not be sold by themselves.

---

## 3. Model Cover Photos (`assets/models/*.jpg`)

All 38 counting-model cover photos are royalty-free stock photos from
[Pexels](https://www.pexels.com) and are used under the **Pexels License**
(free to use for commercial and non-commercial purposes, no attribution
required — credited here as a courtesy). The app bundles edited/resized copies
of these photos as model cards. Buyers may replace any photo with their own.

| File | Model | Pexels photo ID |
| :--- | :--- | :--- |
| `steel_pipes.jpg` | Steel Pipes | 12951634 |
| `pvc_pipes.jpg` | PVC Pipes | 29301874 |
| `round_timber.jpg` | Round Timber | 5505546 |
| `rebar_bundles.jpg` | Rebar Bundles | 35598610 |
| `square_tubes.jpg` | Square Tubes | 15508177 |
| `scaffold_frames.jpg` | Scaffold Frames | 11464702 |
| `bricks.jpg` | Bricks | 11022180 |
| `concrete_piles.jpg` | Concrete Piles | 29417483 |
| `coins.jpg` | Coins | 9648243 |
| `bottle_caps.jpg` | Bottle Caps | 7829471 |
| `buttons.jpg` | Buttons | 18221241 |
| `pencils.jpg` | Pencils | 220325 |
| `books.jpg` | Books | 3847658 |
| `lighters.jpg` | Lighters | 14315013 |
| `blueberries.jpg` | Blueberries | 19650387 |
| `beans.jpg` | Beans | 40241793 |
| `eggs.jpg` | Eggs | 7804963 |
| `coffee_beans.jpg` | Coffee Beans | 14929936 |
| `strawberries.jpg` | Strawberries | 39574306 |
| `almonds.jpg` | Almonds | 5254824 |
| `corn_kernels.jpg` | Corn Kernels | 12408945 |
| `screws.jpg` | Screws | 259958 |
| `nuts_bolts.jpg` | Nuts & Bolts | 28119519 |
| `tires.jpg` | Tires | 1301410 |
| `cardboard_boxes.jpg` | Cardboard Boxes | 17260158 |
| `solar_panels.jpg` | Solar Panels | 9799766 |
| `bearings.jpg` | Bearings | 39994421 |
| `tablets.jpg` | Tablets | 3683112 |
| `capsules.jpg` | Capsules | 19497086 |
| `vials.jpg` | Vials | 37548861 |
| `cotton_swabs.jpg` | Cotton Swabs | 6682974 |
| `flowers.jpg` | Flowers | 4622950 |
| `seashells.jpg` | Seashells | 7232505 |
| `leaves.jpg` | Leaves | 797797 |
| `any_round.jpg` | Anything Round | 8669981 |
| `any_scattered.jpg` | Anything Scattered | 5469042 |
| `any_square.jpg` | Anything Square | 40080972 |
| `any_object.jpg` | Anything | 6192506 |

**Pexels License summary:** photos may be used and modified free of charge;
attribution is not required; photos may not be sold unaltered, and identifiable
people may not be shown in a bad light. Full license:
https://www.pexels.com/license/

### Test fixtures (`test/fixtures/`)

The three unit-test sample photos (`sample_pipes.png`, `sample_coins.png`,
`sample_blueberries.png`) are cropped test copies derived from the Pexels
photos listed above (IDs 12951634, 9648243 and 19650387) under the same Pexels
License.

---

## 4. App Icon, Branding & Previews

- The CountLens app icon (`assets/branding/app_icon.png`), brand wordmark,
  UI illustrations and painter artwork (`lib/widgets/model_art.dart`,
  `lib/widgets/brand_logo.dart`) were created originally for CountLens and are
  copyright (c) 2026 Umer Waqas. Buyers may replace them with their own
  branding.
- Product screenshots and annotated preview slides in `documentation/` are
  original captures of the CountLens app and may be used in the purchaser's
  marketplace listing for this item.

---

## 5. External Services (Not Bundled / Optional)

- **Google Gemini API (AI Vision · optional):** The app can optionally send a
  photo to Google's Generative Language API when the buyer enables AI Vision
  and supplies their own API key from Google AI Studio. The Gemini API is
  governed by Google's terms and pricing; no API key, quota or paid plan is
  included with this package. Smart Count (the default engine) does not use
  any external service.
- **Google Play Console:** $25 USD one-time registration fee charged by Google
  (required only if publishing to Google Play).
- **Apple Developer Program:** $99 USD annual membership fee charged by Apple
  (required only if publishing to the App Store / TestFlight).
- **AdMob / Ads:** No Google AdMob or third-party advertising SDK is bundled in
  CountLens. If a buyer adds an ad network later, the buyer is solely
  responsible for creating and maintaining their own AdMob (or other network)
  account, ad unit IDs, consent/policy compliance and any associated costs.
