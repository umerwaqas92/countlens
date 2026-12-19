// Copyright (c) 2026 Umer Waqas. All rights reserved.
// Author: Umer Waqas

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

enum CountingEngine {
  /// Fast, private, offline on-device computer vision.
  smart,

  /// Gemini vision — most accurate for arbitrary objects, needs an API key.
  gemini,
}

class SettingsController extends ChangeNotifier {
  SettingsController(this._prefs) {
    _load();
  }

  final SharedPreferences _prefs;

  static const _kOnboarded = 'countlens.onboarded';
  static const _kTheme = 'countlens.theme';
  static const _kEngine = 'countlens.engine';
  static const _kGeminiKey = 'countlens.geminiKey';
  static const _kHaptics = 'countlens.haptics';
  static const _kFavorites = 'countlens.favoriteIds';
  static const _kRecents = 'countlens.recentIds';
  static const _kLastModel = 'countlens.lastModelId';

  bool _onboarded = false;
  ThemeMode _themeMode = ThemeMode.system;
  CountingEngine _engine = CountingEngine.smart;
  String _geminiKey = '';
  bool _haptics = true;
  List<String> _favoriteIds = [];
  List<String> _recentIds = [];
  String? _lastModelId;

  bool get onboarded => _onboarded;
  ThemeMode get themeMode => _themeMode;
  CountingEngine get engine => _engine;
  String get geminiKey => _geminiKey;
  bool get haptics => _haptics;
  List<String> get favoriteIds => List.unmodifiable(_favoriteIds);
  List<String> get recentIds => List.unmodifiable(_recentIds);
  String? get lastModelId => _lastModelId;

  bool get hasGeminiKey => _geminiKey.trim().isNotEmpty;

  void _load() {
    _onboarded = _prefs.getBool(_kOnboarded) ?? false;
    _themeMode = switch (_prefs.getString(_kTheme)) {
      'light' => ThemeMode.light,
      'dark' => ThemeMode.dark,
      _ => ThemeMode.system,
    };
    _engine = _prefs.getString(_kEngine) == 'gemini'
        ? CountingEngine.gemini
        : CountingEngine.smart;
    _geminiKey = _prefs.getString(_kGeminiKey) ?? '';
    _haptics = _prefs.getBool(_kHaptics) ?? true;
    _favoriteIds = _prefs.getStringList(_kFavorites) ?? [];
    _recentIds = _prefs.getStringList(_kRecents) ?? [];
    _lastModelId = _prefs.getString(_kLastModel);
  }

  Future<void> completeOnboarding() async {
    _onboarded = true;
    notifyListeners();
    await _prefs.setBool(_kOnboarded, true);
  }

  void resetOnboarding() {
    _onboarded = false;
    notifyListeners();
    _prefs.setBool(_kOnboarded, false);
  }

  Future<void> setThemeMode(ThemeMode mode) async {
    _themeMode = mode;
    notifyListeners();
    await _prefs.setString(
      _kTheme,
      switch (mode) {
        ThemeMode.light => 'light',
        ThemeMode.dark => 'dark',
        ThemeMode.system => 'system',
      },
    );
  }

  Future<void> setEngine(CountingEngine engine) async {
    _engine = engine;
    notifyListeners();
    await _prefs.setString(
        _kEngine, engine == CountingEngine.gemini ? 'gemini' : 'smart');
  }

  Future<void> setGeminiKey(String key) async {
    _geminiKey = key.trim();
    notifyListeners();
    await _prefs.setString(_kGeminiKey, _geminiKey);
  }

  Future<void> setHaptics(bool value) async {
    _haptics = value;
    notifyListeners();
    await _prefs.setBool(_kHaptics, value);
  }

  bool isFavorite(String id) => _favoriteIds.contains(id);

  Future<void> toggleFavorite(String id) async {
    if (_favoriteIds.contains(id)) {
      _favoriteIds.remove(id);
    } else {
      _favoriteIds.insert(0, id);
    }
    notifyListeners();
    await _prefs.setStringList(_kFavorites, _favoriteIds);
  }

  Future<void> setLastModel(String id) async {
    _lastModelId = id;
    notifyListeners();
    await _prefs.setString(_kLastModel, id);
  }

  Future<void> markRecent(String id) async {
    _recentIds.remove(id);
    _recentIds.insert(0, id);
    if (_recentIds.length > 8) _recentIds = _recentIds.sublist(0, 8);
    _lastModelId = id;
    notifyListeners();
    await _prefs.setStringList(_kRecents, _recentIds);
    await _prefs.setString(_kLastModel, id);
  }
}
