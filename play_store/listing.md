# Google Play listing — CountLens

Play Console app: **CountLens: AI Object Counter** (`com.countlens.app`)
Developer account: **Quickai.dev** (`7504084166147440862`, um.waqas.khan@gmail.com)
App ID: `4973480931126911379`
Package: `com.countlens.app`

## Store listing (en-US)

**App name (28/30)**
```
CountLens: AI Object Counter
```

**Short description (71/80)**
```
Count objects from photos with AI. Scan pipes, bricks, timber and more.
```

**Full description (below 4,000 characters)**
```
Count objects from photos with CountLens, your AI-powered object counter for construction materials, inventory and everyday items.

Stop counting items one by one. Take a photo, choose a counting model and let CountLens identify and mark objects directly in your image.

SMART OBJECT COUNTING
• 38 specialized counting models across 7 categories.
• AI Vision for additional object types.
• Visual markers to help verify your results.
• Searchable history of saved counts.
• Quick access to recently used and favorite models.

BUILT FOR CONSTRUCTION
Count steel pipes, PVC pipes, rebar bundles, timber logs, square tubes, scaffolding frames and bricks from photos.

SIMPLIFY YOUR INVENTORY
Use your phone camera to count visible stock and materials. Save your results for future reference.

HOW IT WORKS
1. Choose a counting model.
2. Capture a photo of your objects.
3. Review the detected items and total count.
4. Save your result.

CountLens makes repetitive counting tasks simpler, whether you're working on a construction site, in a warehouse or at home.

Start your first count today.
```

**Category:** Tools (Apps)
**Tags:** Tools, Productivity (select if offered)
**Contact email:** vovokhan@gmail.com
**Website:** https://umerwaqas92.github.io/countlens/
**Privacy policy:** https://umerwaqas92.github.io/countlens/landing/privacy.html

## Graphic assets

| Asset | File | Size |
|---|---|---|
| App icon | `play_store/icon-512.png` | 512×512 32-bit PNG (alpha) |
| Feature graphic | `play_store/feature-graphic-1024x500.png` | 1024×500 PNG (RGB) |
| Screenshot 1 | `play_store/screenshots/01-count-objects-with-ai.png` | 1080×1920 PNG (RGB) |
| Screenshot 2 | `play_store/screenshots/02-count-pipes-bricks-more.png` | 1080×1920 PNG (RGB) |
| Screenshot 3 | `play_store/screenshots/03-38-smart-counting-models.png` | 1080×1920 PNG (RGB) |
| Screenshot 4 | `play_store/screenshots/04-snap-scan-count.png` | 1080×1920 PNG (RGB) |
| Screenshot 5 | `play_store/screenshots/05-see-every-detected-item.png` | 1080×1920 PNG (RGB) |
| Screenshot 6 | `play_store/screenshots/06-built-for-everyday-counting.png` | 1080×1920 PNG (RGB) |
| Screenshot 7 | `play_store/screenshots/07-keep-track-of-your-counts.png` | 1080×1920 PNG (RGB) |
| Screenshot 8 | `play_store/screenshots/08-ai-vision-for-more-objects.png` | 1080×1920 PNG (RGB) |

All screenshots use real app results captured from the Android build:
- Steel Pipes result: 67 items
- Coins result: 45 items
- Blueberries result: 68 items
- History: 3 saved counts, 180 items total

Rebuild them with `python3 play_store/build_assets.py` (source screens in
`play_store/screens/`).

## Release

- **AAB:** `build/app/outputs/bundle/release/app-release.aab`
- **Version:** 1.0.1 (versionCode 2)
- **Package:** `com.countlens.app`
- **Upload key:** `/Users/umerwaqas/Downloads/keystore/countlens-upload.jks`, alias `countlens`
- **Key properties:** `android/key.properties` (local only, git-ignored)
- **Signing config:** `android/app/build.gradle.kts` reads `android/key.properties`
  when present and falls back to debug signing for the out-of-the-box source build.
- **Release notes (en-US):**
```
Count objects from photos with AI. 38 counting models across 7 categories,
including steel pipes, PVC pipes, rebar, timber, bricks and more.
```

## App content answers

- **App access:** All functionality is available without special access.
  No account or login is required. Optional AI Vision uses the user's own
  Gemini API key; without it, Smart Count works fully on-device.
- **Ads:** No, the app does not contain ads.
- **Content rating:** Utility. No violence, sexuality, profanity, drugs,
  gambling, user-generated content, location sharing or data sharing.
  Expected rating: Everyone / 3+.
- **Target audience:** 18 and over.
- **Government apps:** No.
- **Financial features:** No.
- **Health:** No (not a health or medical app).
- **Ads ID:** No advertising ID used.
- **Data safety:** See below.

### Data safety

- **Data collected and shared:** Photos (optional — only when the user
  explicitly runs AI Vision).
  - Purpose: App functionality (for both collection and sharing).
  - Optional: Yes — users can choose whether this data is collected; Smart
    Count works fully without it.
  - Ephemeral: No.
  - Shared with third parties: Yes — the photo goes directly from the device
    to Google's Gemini API using the user's own API key. The developer does
    not receive or store it.
  - Encrypted in transit: Yes (HTTPS).
- **Data not collected:** Personal info, location, financial info, messages,
  contacts, calendar, app activity, web browsing, app info & performance,
  device or other IDs.
- **Security practices:** Data is encrypted in transit.
- **Data deletion:** Yes — request URL is the privacy policy page, which
  lists in-app deletion (Settings → Clear saved history) and contact email.
- **No account creation:** no account deletion flow needed.
- **No ads / analytics SDKs.**
- **Advertising ID declaration:** No, the app does not use advertising ID.

## Product status (aligned with ASO plan)

Already implemented in the app:
- Manually add or remove detected objects
- Pinch-to-zoom to verify individual objects
- Offline counting for supported Smart Count models
- Searchable count history
- Share/export annotated PNG report
- 38 specialized models across 7 categories
- Optional AI Vision (Gemini) with user-supplied API key
- In-app Privacy policy link (Settings → Privacy policy) via `url_launcher`

Not in this release (candidates for next iteration):
- Select a specific counting area
- Export results as CSV or PDF
- Combine counts into batches
- Adjustable detection sensitivity

## Submission record

Submitted to Google Play for review on **Dec 25, 2026** from the
Quickai.dev Play Console account:
- Production release **2 (1.0.1)**, app bundle built from this repo
- **178 countries / regions** targeted
- Default store listing (en-US) with title, short/full description,
  512 px icon, 1024×500 feature graphic and 8 phone screenshots
- App content completed: privacy policy, sign-in details, ads, content
  ratings (IARC / ESRB Everyone / PEGI 3), target audience (18+),
  data safety, government apps, financial features, health, advertising ID
- Play Console status after submitting: **Changes in review** (quick checks
  running; Google Play review typically completes within 7 days)

Privacy policy (live, linked from the app and the store listing):
https://umerwaqas92.github.io/countlens/landing/privacy.html

Play Console screenshot of the submitted state:
`play_store/play-console-submitted.jpg`

## Pending / owners-only steps

- Play Console asks the account owner to **Declare trader status** (deadline
  Feb 2027). Only the account owner can complete that declaration.
- Watch the Play Console submission for review approval, rejection or
  requested changes; address any reviewer feedback.
- After approval: check the live listing, set up keyword ranking tracking,
  create construction/inventory/timber custom store listings, run screenshot
  A/B experiments and localization per the 30-day ASO plan.
- The AAB was signed with a new upload key. Back it up:
  `/Users/umerwaqas/Downloads/keystore/countlens-upload.jks` (alias
  `countlens`; password in `android/key.properties`). It is required for
  every future update to this Play listing.
