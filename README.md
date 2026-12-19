# CountLens — Smart Object Counting

CountLens is a polished Flutter app that counts objects in a photo. Point the
camera at a pile of pipes, a bowl of blueberries, stacked boxes or anything
else, and CountLens marks every item with a numbered pin in seconds. No
paywall, no sign-up, every feature included.

## Features

- **38 tuned counting models across 7 categories** — Construction, Everyday,
  Food & Produce, Industrial, Medical, Nature and Anything. Pick a category on
  the home screen (or in the searchable model library / picker sheet) and go
  straight to the camera.
- **One-screen scan flow** — no multi-step wizard. The camera screen handles
  everything in place:
  1. **Live inline camera** on Android, iOS and the web (webcams / phone
     cameras via `getUserMedia`, with camera flip when more than one camera is
     available and a torch toggle on phones). Gallery import works everywhere.
  2. Tap the shutter and the photo is counted **right in the same screen** — a
     scan sweep runs over the captured photo, then numbered markers and the
     total count appear in place.
  3. **Edit directly on the photo** — tap empty space to add a manual marker,
     tap a marker to remove it, pinch to zoom, or reset to the AI result.
  4. **Notes, save, share, retake** — add a per-item length for automatic metre
     totals plus company/batch and a note; save to History; export a clean
     annotated PNG report via the system share sheet; or retake immediately.
- **Live count while framing** — Live count (on by default) runs the fast
  on-device Smart Count engine on small camera frames about once a second and
  draws numbered markers plus a running total right over the live viewfinder.
  Toggle it with the pill at the bottom-right of the frame; the shutter still
  takes a full-resolution photo for the final editable result.
- **Auto flash in low light** — the flash button cycles Auto → On → Off. In
  Auto, frame brightness is measured continuously and the torch switches on by
  itself when the scene is dark ("Auto flash · low light" chip on the
  viewfinder). Torch is available on phones; the browser build leaves it off.
- **Guidance built in** — a "For a perfect count" card on Home, a rotating tip
  under the viewfinder and a full "Scan tips" sheet cover the things that
  matter most for an accurate count: a plain contrasting background, even
  light, items kept apart, filling the frame and how Live count works.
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
- **No demo data** — the app ships with no sample photos or fake results; every
  count comes from your own camera or gallery photos.
- **Light / dark / system themes** with the electric-blue design system
  (Plus Jakarta Sans + Space Grotesk).

### Camera on the web

Browsers only allow `getUserMedia` in a **secure context**: `https://…` or
`http://localhost`. When the web build is opened over plain HTTP on a LAN IP
the camera cannot start, so the camera screen explains this and offers the
gallery instead. Serve `build/web` over HTTPS (or open it on `localhost`) for
the live inline camera.

## Tech stack

- Flutter 3 (Dart 3), `provider` for state.
- `camera` + `image_picker` for capture, `image` for on-device processing and
  report rendering, `shared_preferences` + `path_provider` for local storage,
  `share_plus` for export, `http` + `intl`.

```
lib/
  data/model_catalog.dart        # 38 models, 7 categories
  models/                        # CountModel, Detection, CountRecord
  services/
    local_counting_engine.dart   # Smart Count (Hough circles + blob peaks)
    gemini_counting_engine.dart  # AI Vision (Gemini, optional)
    counting_service.dart        # engine selection, crop, mask, fallback
    image_utils.dart             # decode/rotate/crop + report renderer
    settings_controller.dart     # engine, key, theme, recents, favourites
    history_controller.dart      # saved counts + image store
  screens/                       # onboarding, home, camera (single-screen flow), history…
  theme/app_theme.dart           # palette, fonts, component themes
  widgets/                       # ui kit, marker painter, count result panel, scan tips, model artwork…
  serve.sh (repo root)           # one-command local HTTP + HTTPS server launcher
assets/
  models/                        # 38 model card photos
  branding/                      # app icon
  fonts/                         # Plus Jakarta Sans, Space Grotesk
```

## Run

```bash
export PATH=/Users/umerwaqas/flutter/bin:$PATH
flutter pub get
flutter run                    # pick a connected device
flutter test                   # unit + widget tests
flutter build apk --release    # Android APK
flutter build web --release    # web build in build/web
```

Android permissions (`CAMERA`, `INTERNET`) and iOS usage strings (camera,
photo library) are already configured. No other setup is required.

### Serve the web build to phones on your network

`./serve.sh` starts the HTTP server (port 53317) and an HTTPS server (port
53318, needed for the live camera on phone browsers). It detects the Mac's
current LAN IP, re-issues the self-signed certificate whenever DHCP changes
that IP, restarts both servers and prints the links (plus the APK download).

### Smart Count accuracy on the test fixtures (`test/fixtures/`)

| Sample | Actual items | Smart Count result |
| --- | --- | --- |
| Steel pipes (Hough circles) | 67 | 67–69 |
| Gold coins (Hough circles) | 45 | 45 |
| Blueberries (circle-seeded blobs) | 68 | 68 |

## Photos & licence

All photos are royalty-free from [Pexels](https://www.pexels.com) and used
under the Pexels licence (free to use, no attribution required — credited here
as a courtesy):

steel_pipes 12951634 · pvc_pipes 29301874 · round_timber 5505546 ·
rebar_bundles 35598610 · square_tubes 15508177 · scaffold_frames 11464702 ·
bricks 11022180 · concrete_piles 29417483 · coins 9648243 ·
bottle_caps 7829471 · buttons 18221241 · pencils 220325 · books 3847658 ·
lighters 14315013 · blueberries 19650387 · beans 40241793 · eggs 7804963 ·
coffee_beans 14929936 · strawberries 39574306 · almonds 5254824 ·
corn_kernels 12408945 · screws 259958 · nuts_bolts 28119519 ·
tires 1301410 · cardboard_boxes 17260158 · solar_panels 9799766 ·
bearings 39994421 · tablets 3683112 · capsules 19497086 · vials 37548861 ·
cotton_swabs 6682974 · flowers 4622950 · seashells 7232505 · leaves 797797 ·
any_round 8669981 · any_scattered 5469042 · any_square 40080972 ·
any_object 6192506

Fonts: Plus Jakarta Sans and Space Grotesk via Google Fonts (SIL Open Font
License 1.1).

CountLens is an original app and is not affiliated with any other counting
app.
