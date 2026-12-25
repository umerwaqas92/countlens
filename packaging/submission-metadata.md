# CodeCanyon Submission Metadata — CountLens

Copy these values into the CodeCanyon item form, upload the release ZIP and
submit for review.

---

## 1. Item Title (39 characters, pipe format, no "Pro/Plus")

```
CountLens | Flutter AI Object Counting App
```

- Uses the required `BrandName | Item Classification` format with the pipe `|`
  separator.
- Under 80–90 characters (39), so it will never truncate in the form.
- No "Pro", "Plus", "Ultimate", "VIP" or "Premium", and no other brand's name.

---

## 2. Category

```
Mobile > Flutter > Full Applications
```

---

## 3. Tags (exactly 10 unique, non-overlapping, no filler)

```
object-counting, image-counter, inventory-count, stock-taking, construction-takeoff, coin-counter, pipe-counter, flutter, android, ios
```

---

## 4. Item Description (HTML)

Paste the body markup from:

```
packaging/description-body.html
```

(A fully styled preview is available at `packaging/description.html`.)

Included in the description:

- Upfront notice at the very top: no paywall / no subscriptions / no in-app
  purchases / no ads; only optional AI Vision uses the buyer's own Gemini key.
- Dedicated `<h3>Demo Instructions</h3>` section with the Android APK link,
  live web preview link, demo credentials (`demo@countlens.app` /
  `DemoPassword123!`), Instant Guest Access note and testing steps.
- Natural feature copy without keyword stuffing.
- Verified technical requirements (Flutter 3.41.0+, Dart `>=3.11.4 <4.0.0`,
  Android `compileSdk 36` / `targetSdk 36` / `minSdk 24`, Xcode 15+, iOS 13.0+,
  no hardcoded Apple team ID).
- Explicit warning covering optional Gemini API key costs, Google Play $25 and
  Apple Developer $99/year fees, no bundled AdMob/ads (and buyer responsibility
  if they add ads later), and web camera HTTPS requirement.
- Photo (Pexels License), font (SIL OFL 1.1) and asset licensing summary.
- Easy customization summary.
- `AI Disclosure` section.
- Support email `vovokhan@gmail.com`.

---

## 5. Demo Instructions / Live Preview Fields

- **Demo APK URL:**
  `https://github.com/umerwaqas92/countlens/releases/latest/download/CountLens.apk`
- **Live Web Preview URL:**
  `https://umerwaqas92.github.io/countlens/`
  *(HTTPS — required for the live camera in browsers; gallery import works too.)*
- **Demo Login Credentials:**
  - Email: `demo@countlens.app`
  - Password: `DemoPassword123!`
  - Note: CountLens has no sign-in screen or account system. Instant Guest
    Access is enabled by default at launch — all features are unlocked with no
    registration. The credentials above are provided for demo test records only
    and are not required to use the app.
- **Testing Steps:** Install the Android APK or open the HTTPS web preview →
  allow camera access → choose **Coins** or **Steel Pipes** → watch the live
  count overlay → tap the shutter → edit markers → open **Notes** → **Save** to
  History → **Share** the annotated PNG report → open **Settings** to switch
  themes/engines or paste your own Gemini key.

---

## 6. Files Included

```
Dart, YAML, Kotlin, Swift, XML, Plist, HTML, CSS, PNG, JPG, TTF, JSON, Markdown
```

---

## 7. Software Version

```
Flutter 3.41.x (Dart >=3.11.4 <4.0.0)
```

---

## 8. Main File for Upload

```
countlens_flutter.zip
```

**Listing Upload Assets (not bundled inside the release ZIP):**

- **Thumbnail (80×80 PNG):** `packaging/thumbnail-80x80.png`
- **Inline Preview Image (590×300 JPEG):** `packaging/inline-preview-590x300.jpg`
- **Preview Screenshots (ZIP of 8 × 1280×720 JPG slides):** `packaging/preview-screenshots.zip`

Also copied to `dist/` for convenient uploading. None of these assets are bundled inside the
release ZIP — upload each in its matching CodeCanyon form field.

Built by `packaging/build-package.sh` into `dist/countlens_flutter.zip`.

ZIP top-level structure:

```text
countlens_flutter.zip
├── countlens/                 # Clean Flutter source project
├── documentation/             # Offline buyer documentation
│   ├── index.html
│   └── screenshots/           # 8 annotated 1280×720 slides + raw states
├── Changelog.html
└── LICENSES.md
```

---

## 9. Comments to the Reviewer (initial submission)

```text
Hello Envato Review Team,

CountLens | Flutter AI Object Counting App is submitted as a complete, ready-to-run Flutter item. All CodeCanyon Flutter approval requirements have been checked before submission:

1. TITLE & BRANDING: "CountLens | Flutter AI Object Counting App" uses the pipe format, is 42 characters (no truncation), contains no Pro/Plus/Premium terms and no other brand's name. No other product names or third-party brand names appear anywhere in the code, UI, description or screenshots. All branding is original CountLens.

2. SDKs & BUILD CONFIG: pubspec.yaml sdk constraint is ">=3.11.4 <4.0.0", matching pubspec.lock (dart ">=3.11.4 <4.0.0", flutter ">=3.41.0"). android/app/build.gradle.kts uses explicit compileSdk = 36, targetSdk = 36, minSdk = 24 (no flutter.compileSdkVersion placeholders). ios/Runner.xcodeproj/project.pbxproj has DEVELOPMENT_TEAM = "" everywhere (no personal team ID). Podfile declares platform :ios, '13.0'. No google_mobile_ads / AdMob SDK is bundled. No dead C++/NDK code exists.

3. ANALYZER & TESTS: flutter analyze reports "No issues found!" and flutter test passes 8/8 tests. No deprecated .withOpacity() calls; .withValues() is used.

4. SCREENSHOTS: The listing screenshots are eight 1280×720 (16:9) annotated slides with numbered category badges, titles, subtitles, numbered pointer callouts on interactive controls, and bottom feature cards explaining each control in plain English. Every slide shows the app in active use (live camera with "Live · 45 counted" markers, populated result, saved History record, active settings) — no disabled or empty states.

5. LISTING DESCRIPTION: Natural, non-repetitive wording (no keyword stuffing). Contains a dedicated <h3>Demo Instructions</h3> section with the working demo APK link, HTTPS web preview, demo credentials and Instant Guest Access note. The top notice explains there is no paywall / no in-app purchase SDK / no ads, and that optional AI Vision uses the buyer's own Gemini key. The description states clearly that using the optional Google Gemini AI feature may cause additional usage costs for the buyer or end user beyond the purchase price. Store fees (Google Play $25 one-time, Apple Developer $99/year), optional Gemini API costs and buyer AdMob responsibility are disclosed, along with an AI Disclosure section.

6. TAGS: Exactly 10 unique, high-intent tags with no filler or overlapping variations.

7. DEMO & LICENSING: Standalone utility with instant guest access; no login required. Full offline documentation (documentation/index.html) includes buyer-facing walkthrough, native Android/iOS setup with permission lists, plugin/channel reference, concrete before/after customization snippets (theme hex colors, app name, icon replacement workflow for Android and iOS), Pexels photo credits (38 IDs), font licensing (SIL OFL 1.1), Troubleshooting & FAQ and support contact. LICENSES.md lists all third-party packages and assets.

8. PACKAGE HYGIENE: The release ZIP is built by packaging/build-package.sh which excludes .git, build, .dart_tool, .idea, *.iml, *.zip, local certificates (serve/.serve_tls), android/local.properties, android/.gradle, .kotlin, *.jks, ios/Pods, ios/.symlinks, ios/Flutter/ephemeral, flutter_export_environment.sh, Generated.xcconfig, GeneratedPluginRegistrant.*, docs, documentation (copied separately), packaging, node_modules and personal helper scripts. Symlinks/ephemerals are excluded and a recursive loop prunes all empty directories from the staged package. Copyright headers ("Copyright (c) 2026 Umer Waqas. All rights reserved.") are present on all Dart, Kotlin and Swift source files.

Thank you for reviewing CountLens.
```

---

## 10. Pre-Submission Rulebook Coverage (25-point checklist)

| # | Rule | Status | Evidence |
|---|---|---|---|
| 1 | Title `BrandName \| Item Classification`, no Pro/Plus | ✅ | `CountLens \| Flutter Object Counting App` |
| 2 | Title under 80–90 chars, no truncation | ✅ | 39 characters |
| 3 | Zero "Clone" mentions | ✅ | `grep -rniI "clone"` returns no matches in source, docs, description, screenshots |
| 4 | `pubspec.yaml` SDK matches `pubspec.lock` | ✅ | `sdk: ">=3.11.4 <4.0.0"`; lock `dart: ">=3.11.4 <4.0.0"`, `flutter: ">=3.41.0"` |
| 5 | Explicit Android SDKs (36 / 36 / 24) | ✅ | `android/app/build.gradle.kts` |
| 6 | Clean iOS `DEVELOPMENT_TEAM = ""` | ✅ | `ios/Runner.xcodeproj/project.pbxproj` (3 configs) |
| 7 | iOS `GADApplicationIdentifier` if AdMob bundled | ➖ N/A | No `google_mobile_ads` / AdMob dependency |
| 8 | `flutter analyze` clean, no deprecated APIs | ✅ | "No issues found!"; `withValues` used, no `withOpacity` |
| 9 | No dead C++ / NDK code | ✅ | Pure Dart engine; Kotlin `MainActivity` only; no CMake/NDK sources |
| 10 | Annotated screenshots with numbered badges & explanations | ✅ | 8 slides in `documentation/screenshots/01…08-*.png` |
| 11 | Active running state only | ✅ | Live count "Live · 45 counted", populated result, saved History record |
| 12 | Zero keyword stuffing | ✅ | Varied feature copy in `packaging/description-body.html` |
| 13 | Dedicated `<h3>Demo Instructions</h3>` with APK, credentials, guest note | ✅ | `packaging/description-body.html` |
| 14 | AdMob account & costs disclaimer | ➖ N/A (explicit statement) | No AdMob bundled; buyer responsibility if added later, stated in description & docs |
| 15 | Prominent paywall caveat at top | ➖ N/A (explicit no-paywall notice at top) | `packaging/description-body.html` first alert box |
| 16 | Paywall demo-mode UI | ➖ N/A | App has no paywall / IAP UI |
| 17 | Store fees warning ($25 Google Play, $99/yr Apple) | ✅ | Description warning box + `documentation/index.html` |
| 18 | AI Disclosure | ✅ | Description AI Disclosure section + docs section 14 |
| 19 | Exactly 10 unique tags | ✅ | Section 3 above |
| 20 | Buyer-facing feature walkthrough | ✅ | `documentation/index.html` Section 2 |
| 21 | Troubleshooting & FAQ | ✅ | `documentation/index.html` Section 13 |
| 22 | Native setup guides (`Info.plist`, `AndroidManifest.xml`, etc.) | ✅ | `documentation/index.html` Section 9 |
| 23 | Customization code snippets + icon workflows | ✅ | `documentation/index.html` Section 10 |
| 24 | Zero desktop symlinks / ephemerals in ZIP | ✅ | `packaging/build-package.sh` excludes `*ephemeral*`, `*symlinks*`, `swiftpm`, `Pods` |
| 25 | Recursive empty-dir pruning + copyright headers | ✅ | `while` prune loop in build script; headers on all Dart/Kotlin/Swift files |

---

## 10. Resubmission Notes After CodeCanyon Soft Reject

The item was soft rejected with four required fixes. All four are addressed:

1. REFACTOR CAMERA SCREEN: `_CameraScreenState` in `lib/screens/camera_screen.dart` was split into focused controllers and widgets.
   - `lib/controllers/camera_session_controller.dart` owns camera lifecycle, flash/torch, live-count loop and capture/pick.
   - `lib/controllers/count_session_controller.dart` owns the counting request, editable markers, notes, save and share.
   - `lib/widgets/camera/` contains `camera_header.dart`, `camera_live_frame.dart`, `camera_result_frame.dart`, `camera_bottom_panel.dart`, `camera_stage_body.dart`, `camera_overlays.dart` and `camera_frame_shell.dart`.
   - `camera_screen.dart` is now a thin composition/navigation layer.
   - Shared enums live in `lib/models/scan_state.dart`.

2. SECURE GEMINI API KEY: added `flutter_secure_storage ^11.2.0` and `lib/services/secure_key_store.dart`.
   - `SettingsController` reads/writes the Gemini API key only through `SecureKeyStore` (Android Keystore AES-GCM storage on Android, Keychain `first_unlock_this_device` on iOS).
   - The key is never written to SharedPreferences; any legacy plaintext copy is removed on startup.
   - Added `test/settings_controller_test.dart` proving the key goes to secure storage and not SharedPreferences.

3. PREVIEW SCREENSHOTS 1280×720: all eight annotated slides were regenerated at exactly 1280×720 (16:9) in `documentation/screenshots/*.png`; `packaging/preview-screenshots.zip` now contains eight 1280×720 JPGs. References in the documentation and packaging copy were updated to 1280×720.

4. GEMINI USAGE COST DISCLOSURE: the item description now states explicitly near the top, in the AI Vision feature bullet and in the Important Warning block that using the optional Google Gemini AI feature may cause additional usage costs for the buyer or end user, beyond the CountLens purchase price. The in-app Settings copy also notes that Google Gemini API usage may incur charges.

VERIFICATION: `flutter analyze` -> No issues found; `flutter test` -> 8/8 passing; release ZIP rebuilt with `packaging/build-package.sh`.
