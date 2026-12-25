// Copyright (c) 2026 Umer Waqas. All rights reserved.
// Author: Umer Waqas

import 'package:countlens/services/secure_key_store.dart';
import 'package:countlens/services/settings_controller.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

Future<void> _flushAsyncWork() async {
  for (var i = 0; i < 5; i++) {
    await Future<void>.delayed(Duration.zero);
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('Gemini API key is stored only in secure storage', () async {
    SharedPreferences.setMockInitialValues({
      // A legacy plaintext key must not be loaded or kept in preferences.
      'countlens.geminiKey': 'legacy-plain-key',
    });
    final prefs = await SharedPreferences.getInstance();
    final secure = InMemorySecureKeyStore();
    final settings = SettingsController(prefs, secureStore: secure);
    addTearDown(settings.dispose);
    await _flushAsyncWork();

    expect(settings.geminiKey, isEmpty);
    expect(prefs.getString('countlens.geminiKey'), isNull);

    await settings.setGeminiKey('  AIza-secret-key  ');
    expect(settings.geminiKey, 'AIza-secret-key');
    expect(settings.hasGeminiKey, isTrue);
    expect(secure.values['countlens.geminiKey'], 'AIza-secret-key');
    expect(prefs.getString('countlens.geminiKey'), isNull);

    final reloaded = SettingsController(prefs, secureStore: secure);
    addTearDown(reloaded.dispose);
    await _flushAsyncWork();
    expect(reloaded.geminiKey, 'AIza-secret-key');

    await reloaded.setGeminiKey('   ');
    expect(reloaded.geminiKey, isEmpty);
    expect(reloaded.hasGeminiKey, isFalse);
    expect(secure.values.containsKey('countlens.geminiKey'), isFalse);
    expect(prefs.getString('countlens.geminiKey'), isNull);
  });
}
