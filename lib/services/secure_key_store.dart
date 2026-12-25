// Copyright (c) 2026 Umer Waqas. All rights reserved.
// Author: Umer Waqas

import 'package:flutter/foundation.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// Minimal key/value boundary for sensitive credentials (for example the
/// optional Gemini API key).
///
/// Keeping this behind an interface lets SettingsController use real
/// platform secure storage in the app while tests can inject an in-memory
/// implementation without touching the Keychain / Keystore.
abstract class SecureKeyStore {
  Future<String?> read(String key);
  Future<void> write(String key, String value);
  Future<void> delete(String key);
}

/// Stores credentials in the platform's secure store:
/// - Android: Keystore-backed encrypted storage (AES-GCM, RSA-OAEP key wrap).
/// - iOS: Keychain, available after first unlock on this device only.
/// - Web / desktop: flutter_secure_storage's encrypted platform storage.
///
/// Credentials written here are never stored in SharedPreferences.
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

/// Small in-memory secure store. Useful for tests and previews.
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
