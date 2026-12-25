# CountLens — Smart Object Counting

CountLens is a polished Flutter app that counts objects in a photo. Point the
camera at a pile of pipes, a bowl of blueberries, stacked boxes or anything
else, and CountLens marks every item with a numbered pin in seconds. No
paywall, no sign-up, no ads — every feature is included.

## Features

- **38 tuned counting models across 7 categories** — Construction, Everyday,
  Food & Produce, Industrial, Medical, Nature and Anything. Pick a category on
  the home screen (or in the searchable model library / picker sheet) and go
  straight to the camera.
- **One-screen scan flow** — no multi-step wizard. The camera screen handles
  everything in place:
  1. **Live inline camera** on Android, iOS and the web (webcam / phone camera
     via `getUserMedia`, camera flip when more than one camera is available,
     torch toggle on phones, flash modes Auto → On → Off). Gallery import
     works everywhere.
  2. Tap the shutter and the photo is counted **right in the same screen** — a
     scan sweep runs over the captured photo, then numbered markers and the
     total count appear in place.
  3. **Edit directly on the photo** — tap empty space to add a manual marker,
     tap a marker to remove it, pinch to zoom, or reset to the AI result.
  4. **Notes, save, share, retake** — add an optional per-item length for
     automatic metre totals plus company/batch and a note; save to History;
     export a clean annotated PNG report via the system share sheet; or retake
     immediately.
- **Live count while framing** — Live count (on by default) runs the fast
  on-device Smart Count engine on small camera frames about once a second and
  draws numbered markers plus a running total right over the live viewfinder.
  Toggle it with the pill at the bottom-right of the frame; the shutter still
  takes a full-resolution photo for the final editable result.
- **Auto flash in low light** — the flash button cycles Auto → On → Off. In
  Auto, frame brightness is measured continuously and the torch switches on by
  itself when the scene is dark ("Auto flash · low light" chip on the
  viewfinder). Torch is available on phones; browsers do not expose a torch.
- **Guidance built in** — a "For a perfect count" card on Home, a rotating tip
  under the viewfinder and a full "Scan tips" sheet cover what matters most for
  an accurate count: a plain contrasting background, even light, items kept
  apart, filling the frame and how Live count works.
- **Two counting engines**
  - **Smart Count (default, on-device):** pure Dart image analysis — gradient
    Hough circles for round objects (pipe ends, coins, bottle caps, tires) and
    Otsu + distance-transform peaks for scattered blobs, with an automatic
    fallback. Works offline and never uploads your photos.
  - **AI Vision · Gemini (optional):** bring your own Google AI Studio API key
    (stored only on the device). Best for mixed or unusual objects. Falls back
    to Smart Count automatically if the key is missing or a request fails.
- **History** — saved counts are stored on-device with their annotated report,
  searchable, re-openable, re-shareable and deletable.
- **No demo data** — the app ships with no preloaded counts or fake results;
  every count comes from your own camera or gallery photos.
- **Light / dark / system themes** with the electric-blue design system
  (Plus Jakarta Sans + Space Grotesk).

### Camera on the web

Browsers only allow `getUserMedia` in a **secure context**: `https://…` or
`http://localhost`. When the web build is opened over plain HTTP on a LAN IP
the camera cannot start, so the camera screen explains this and offers the
gallery instead. Serve the web build over HTTPS (or open it on `localhost`)
for the live inline camera.

## Tech stack

- Flutter 3.41.0+ (Dart SDK `>=3.11.4 <4.0.0`), `provider` for state.
- `camera` + `image_picker` for capture, `image` for on-device processing and
  report rendering, `shared_preferences` + `path_provider` for local data,
  `flutter_secure_storage` for the optional Gemini API key (Android Keystore /
  iOS Keychain), `share_plus` for export, `http` + `intl`.

```
lib/
  data/model_catalog.dart        # 38 models, 7 categories
  models/                        # CountModel, Detection, CountRecord, ScanStage
  controllers/
    camera_session_controller.dart  # camera lifecycle, flash/torch, live-count loop
    count_session_controller.dart   # counting flow, markers, notes, save/share
  services/
    local_counting_engine.dart   # Smart Count (Hough circles + blob peaks)
    gemini_counting_engine.dart  # AI Vision (Gemini, optional)
    counting_service.dart        # engine selection, crop, mask, fallback
    image_utils.dart             # decode/rotate/crop + report renderer
    settings_controller.dart     # preferences + Gemini key via secure storage
    secure_key_store.dart        # SecureKeyStore + platform implementation
    history_controller.dart      # saved counts + image store
  screens/                       # onboarding, home, camera (single-screen flow), history, settings…
  theme/app_theme.dart           # palette, fonts, component themes
  widgets/
    camera/                      # header, live frame, result frame, controls, overlays
    …                            # ui kit, marker painter, count result panel, scan tips, model artwork…
assets/
  models/                        # 38 model card photos
  branding/                      # app icon
  fonts/                         # Plus Jakarta Sans, Space Grotesk
```

## Run

```bash
flutter pub get
flutter run                    # pick a connected device
flutter test                   # unit + widget tests
flutter build apk --release    # Android APK
flutter build appbundle       # Google Play App Bundle
flutter build web --release    # web build in build/web
```

Android permissions (`CAMERA`, `INTERNET`) and iOS usage strings (camera,
photo library) are already configured. No other setup is required. For the
optional AI Vision engine, create a Google AI Studio API key (Google's free
tier is subject to quotas and paid usage tiers may apply — using Gemini may
cost extra beyond this purchase) and paste it in **Settings → Gemini API key**.
The key is stored in platform secure storage (Android Keystore / iOS Keychain)
via `flutter_secure_storage` and is never written to `shared_preferences`.

## Tests

`test/` contains unit tests for the on-device Smart Count engine (using the
three sample photos in `test/fixtures/`), widget tests for the app shell, and
a secure-storage test confirming the Gemini key is never kept in preferences.
Run them with `flutter test`.

## Documentation & Licensing

- Full buyer documentation: `documentation/index.html`
- Third-party licenses and photo/font credits: `LICENSES.md`
- Version history: `Changelog.html`

All model photos are royalty-free from [Pexels](https://www.pexels.com) under
the Pexels License (see `LICENSES.md` for the full photo ID list). Fonts are
Plus Jakarta Sans and Space Grotesk under the SIL Open Font License 1.1.

CountLens is an original app and is not affiliated with any other counting
app.
