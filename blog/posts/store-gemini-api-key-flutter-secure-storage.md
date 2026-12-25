---
title: "How to Store a Gemini API Key Safely in Flutter (flutter_secure_storage)"
slug: "store-gemini-api-key-flutter-secure-storage"
description: "Store a Gemini API key in Flutter safely with flutter_secure_storage: protect it from SharedPreferences, clean up old plaintext, and prove it with a test."
primary_keyword: "store Gemini API key Flutter"
secondary_keywords: ["flutter_secure_storage example", "hide API key Flutter", "Android Keystore", "iOS Keychain"]
tags: ["flutter", "dart", "security", "tutorial"]
medium_tags: ["Flutter", "Security", "Programming", "Mobile App Development", "Tutorial"]
platform: "devto"
hero: "https://umerwaqas92.github.io/countlens/blog/assets/api-key-security.png"
hero_alt: "Diagram showing how CountLens stores the Gemini API key through SecureKeyStore using Android Keystore or iOS Keychain"
---

Your Flutter app has an optional AI feature, and the user pastes their own Google AI Studio key into Settings. Saving it with SharedPreferences works in testing, but the key is sitting in plaintext. To store the Gemini API key safely in Flutter, use `flutter_secure_storage` and delete any old copy from preferences. CountLens uses that pattern for its optional AI Vision · Gemini engine.

## Why SharedPreferences is the wrong place for an API key

SharedPreferences is designed for ordinary settings like a theme, an onboarding flag, or the selected counting engine. The legacy API uses app-private XML preferences on Android and user defaults backed by a preferences plist on iOS. App-private storage limits routine access from other apps. The preference values themselves are unencrypted and may be exposed through backups, debugging tools with access to app data, or a rooted or jailbroken device. Keep API keys and access tokens in a credential store.

| Value | Where to save it |
| --- | --- |
| Theme, haptics, selected engine | SharedPreferences |
| User-provided Gemini API key | SecureKeyStore |

![How to store a Gemini API key in Flutter through SecureKeyStore, Android Keystore, and iOS Keychain](https://umerwaqas92.github.io/countlens/blog/assets/api-key-security.png)
*SecureKeyStore routes the credential to platform secure storage.*

## Add flutter_secure_storage to your project

Run `flutter pub add flutter_secure_storage` from your project root. CountLens specifies `flutter_secure_storage: ^11.2.0` in its pubspec. On Android, the default options use Keystore-backed encrypted storage with AES-GCM for the stored data and RSA-OAEP to wrap the encryption key. On iOS, the plugin uses Keychain. If you instantiate the controller before `runApp`, initialize Flutter bindings first so the plugin can use its platform channels. [flutter_secure_storage package documentation](https://pub.dev/packages/flutter_secure_storage)

## Step 1. Put secure storage behind a small interface

Put the three operations your controller needs in `lib/services/secure_key_store.dart`. The platform implementation forwards them to the plugin. The in-memory implementation gives tests a fresh store per test and exposes a read-only snapshot for assertions.

```dart
import 'package:flutter/foundation.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

abstract class SecureKeyStore {
  Future<String?> read(String key);
  Future<void> write(String key, String value);
  Future<void> delete(String key);
}

class PlatformSecureKeyStore implements SecureKeyStore {
  const PlatformSecureKeyStore();

  static const FlutterSecureStorage _storage = FlutterSecureStorage(
    aOptions: AndroidOptions(),
    iOptions: IOSOptions(
      accessibility: KeychainAccessibility.first_unlock_this_device,
    ),
  );

  @override
  Future<String?> read(String key) => _storage.read(key: key);

  @override
  Future<void> write(String key, String value) =>
      _storage.write(key: key, value: value);

  @override
  Future<void> delete(String key) => _storage.delete(key: key);
}

class InMemorySecureKeyStore implements SecureKeyStore {
  final Map<String, String> _values = {};

  @visibleForTesting
  Map<String, String> get values => Map.unmodifiable(_values);

  @override
  Future<String?> read(String key) async => _values[key];

  @override
  Future<void> write(String key, String value) async {
    _values[key] = value;
  }

  @override
  Future<void> delete(String key) async {
    _values.remove(key);
  }
}
```

## Step 2. Use it from your settings controller

The controller starts reading the key when it is created. Settings can listen for changes and use `hasGeminiKey` to show whether a credential is configured without displaying the value. Saving trims whitespace from the pasted text. A blank input deletes the entry, so the same method can handle both Save and Clear. Await the write or delete before showing a success message.

Here is a shortened version of `lib/services/settings_controller.dart` for this tutorial. It omits unrelated settings and exposes `geminiKeyLoaded` so the test can await startup explicitly. The setter awaits that same future so a pending startup read cannot overwrite the key the user just entered.

```dart
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'secure_key_store.dart';

class SettingsController extends ChangeNotifier {
  SettingsController(
    this._prefs, {
    SecureKeyStore secureStore = const PlatformSecureKeyStore(),
  }) : _secureStore = secureStore {
    geminiKeyLoaded = _loadGeminiKey();
  }

  static const _kGeminiKey = 'countlens.geminiKey';

  final SharedPreferences _prefs;
  final SecureKeyStore _secureStore;
  late final Future<void> geminiKeyLoaded;
  String _geminiKey = '';
  bool _disposed = false;

  String get geminiKey => _geminiKey;
  bool get hasGeminiKey => _geminiKey.isNotEmpty;

  Future<void> _loadGeminiKey() async {
    try {
      _geminiKey = (await _secureStore.read(_kGeminiKey))?.trim() ?? '';
    } catch (_) {
      // The optional feature can remain unconfigured.
    }
    try {
      if (_prefs.getString(_kGeminiKey) != null) {
        await _prefs.remove(_kGeminiKey);
      }
    } catch (_) {
      // Best-effort cleanup of the old plaintext entry.
    }
    if (!_disposed) notifyListeners();
  }

  Future<void> setGeminiKey(String key) async {
    await geminiKeyLoaded;
    final trimmed = key.trim();
    if (trimmed.isEmpty) {
      await _secureStore.delete(_kGeminiKey);
    } else {
      await _secureStore.write(_kGeminiKey, trimmed);
    }
    _geminiKey = trimmed;
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
```

## Step 3. Clean up any legacy plaintext copy

Older versions used the same key name in SharedPreferences. Adding a secure store only changes where subsequent writes go. An upgrading user could keep the original plaintext entry indefinitely unless the app removes it. In `_loadGeminiKey`, read the secure store first, then check preferences and remove the legacy entry inside its own try/catch. That lets cleanup proceed even if secure storage is temporarily unavailable.

CountLens discards the old value. If a user has only the plaintext copy, they can paste their key again to set up the optional engine. Removing the entry clears the current preferences record. A backup made before the upgrade can still contain that credential.

## Step 4. Prove it with a test

Start with empty mock preferences to verify that a fresh save writes only to the injected store. Then seed mock preferences with an old key and await startup to verify that the app removes it.

```dart
import 'package:countlens/services/secure_key_store.dart';
import 'package:countlens/services/settings_controller.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const name = 'countlens.geminiKey';

  test('saves and clears the key only in secure storage', () async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final secure = InMemorySecureKeyStore();
    final controller = SettingsController(prefs, secureStore: secure);
    addTearDown(controller.dispose);

    await controller.setGeminiKey('AIza-test-key');
    expect(prefs.getString(name), isNull);
    expect(secure.values[name], 'AIza-test-key');
    expect(controller.hasGeminiKey, isTrue);
    await controller.setGeminiKey(' ');
    expect(secure.values[name], isNull);
    expect(controller.hasGeminiKey, isFalse);
  });

  test('deletes the legacy plaintext key on startup', () async {
    SharedPreferences.setMockInitialValues({name: 'legacy-key'});
    final prefs = await SharedPreferences.getInstance();
    final secure = InMemorySecureKeyStore();
    final controller = SettingsController(prefs, secureStore: secure);
    addTearDown(controller.dispose);
    await controller.geminiKeyLoaded;
    expect(prefs.getString(name), isNull);
    expect(secure.values[name], isNull);
  });
}
```

## Platform notes

- **Android** uses encrypted storage backed by Android Keystore. Review the plugin's backup configuration for your app so restored encrypted data does not depend on unavailable Keystore keys.
- **iOS** uses Keychain with `first_unlock_this_device`. After a restart, the app can read the item once the user has unlocked the device for the first time. The item is tied to that device.
- **Web and desktop** have different storage and access models. Keep long-lived keys out of production web clients and proxy calls through your server. Where direct calls are appropriate, use a restricted key and treat it as visible to the client. Keep your own key out of the app bundle. [Google's Gemini API key guidance](https://ai.google.dev/gemini-api/docs/api-key)

## How CountLens uses this

CountLens defaults to Smart Count, which runs on-device without an API key. Buyers who want to use AI Vision · Gemini can create a key on the [Google AI Studio API key page](https://aistudio.google.com/apikey) and paste it into Settings. CountLens stores it via `SecureKeyStore`. The saved key stays on the device and is sent to Google's Gemini API over HTTPS only when the optional engine runs.

![CountLens settings slide showing Smart Count and optional AI Vision with Gemini](https://umerwaqas92.github.io/countlens/landing/assets/screenshots/08-settings-engines.jpg)
*Settings offers Smart Count and optional AI Vision · Gemini.*

The engine sends the cropped photo to `gemini-2.5-flash` and tries `gemini-2.0-flash` if the first model is unavailable. It requests strict JSON marker coordinates `(x, y, r)` at temperature 0, with up to 300 markers. When a key is missing or a request fails, CountLens falls back to on-device Smart Count.

See [what's inside the CountLens source code](https://umerwaqas92.github.io/countlens/blog/flutter-object-counting-app-source-code/), [how Smart Count works without TensorFlow](https://umerwaqas92.github.io/countlens/blog/count-objects-without-tensorflow/), and [why CountLens has no paywall, sign-up or ads](https://umerwaqas92.github.io/countlens/blog/countlens-flutter-object-counting-app/).

## Frequently asked questions

### Can I store an API key in SharedPreferences?

Use a credential store for API keys. SharedPreferences is suitable for settings such as whether the AI feature is enabled, since that flag can be read without exposing the user's credential.

### Is flutter_secure_storage safe on Android and iOS?

It's an appropriate way to store a Gemini API key in Flutter on Android and iOS. It uses platform protections for data at rest, but your app still handles the key in memory when it makes an authenticated request. Keep the value out of logs and crash reports.

### How do I hide a Gemini API key in a Flutter web app?

Keep the app's credential on a server and send requests through an authenticated backend endpoint. A key that the browser can use directly is accessible to the client, even if you encrypt its stored copy.

### How do I delete a saved API key?

Call `setGeminiKey('')` and await it, then update the UI to show that the device has no saved key. To invalidate the credential itself, manage it in Google AI Studio.

Try the [live CountLens web demo](https://umerwaqas92.github.io/countlens/) or explore the [CountLens product page](https://umerwaqas92.github.io/countlens/landing/). The full Flutter source code is $18 with a [CodeCanyon Regular License](https://codecanyon.net/item/countlens-flutter-ai-object-counting-app/66494292) or $18 as a [one-time Gumroad purchase](https://quickaidev.gumroad.com/l/countlens-flutter-object-counting-app).

Google AI Studio's free tier is subject to quotas, paid usage tiers may apply, and optional Gemini usage may cost extra beyond the CountLens purchase price. [Gemini API pricing](https://ai.google.dev/gemini-api/docs/pricing)
