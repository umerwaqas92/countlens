// Copyright (c) 2026 Umer Waqas. All rights reserved.
// Author: Umer Waqas

import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/count_record.dart';
import '../models/detection.dart';
import 'image_store.dart';

class HistoryController extends ChangeNotifier {
  HistoryController(this._prefs, this._images) {
    _load();
  }

  final SharedPreferences _prefs;
  final ImageStore _images;

  static const _kRecords = 'countlens.records.v1';

  List<CountRecord> _records = [];

  List<CountRecord> get records => List.unmodifiable(_records);
  bool get isEmpty => _records.isEmpty;
  ImageStore get images => _images;

  void _load() {
    final raw = _prefs.getString(_kRecords);
    if (raw == null || raw.isEmpty) return;
    try {
      final list = (jsonDecode(raw) as List).cast<Map>();
      _records = [for (final m in list) CountRecord.fromJson(m.cast<String, dynamic>())];
      _records.sort((a, b) => b.createdAt.compareTo(a.createdAt));
    } catch (_) {
      _records = [];
    }
  }

  Future<void> _persist() async {
    final ok = await _prefs.setString(
      _kRecords,
      jsonEncode([for (final r in _records) r.toJson()]),
    );
    if (!ok) {
      throw Exception('Could not save history on this device.');
    }
  }

  String _newId() =>
      '${DateTime.now().microsecondsSinceEpoch.toRadixString(36)}_${_records.length}';

  CountRecord? byId(String id) {
    for (final r in _records) {
      if (r.id == id) return r;
    }
    return null;
  }

  /// Creates or updates a record. Pass [existingId] to update a saved count.
  Future<CountRecord> save({
    String? existingId,
    required String modelId,
    required String modelName,
    required String category,
    required List<Detection> markers,
    required String engine,
    required Uint8List baseImageBytes,
    required Uint8List annotatedImageBytes,
    double? unitLengthMeters,
    String company = '',
    String note = '',
  }) async {
    final id = existingId ?? _newId();
    final baseRef =
        await _images.saveImage(id, 'base', baseImageBytes, png: false);
    final annotatedRef =
        await _images.saveImage(id, 'annotated', annotatedImageBytes, png: true);

    final existing = byId(id);
    final record = CountRecord(
      id: id,
      modelId: modelId,
      modelName: modelName,
      category: category,
      markers: List.unmodifiable(markers),
      engine: engine,
      createdAt: DateTime.now(),
      baseImageRef: baseRef,
      annotatedImageRef: annotatedRef,
      unitLengthMeters: unitLengthMeters,
      company: company.trim(),
      note: note.trim(),
    );

    _records.removeWhere((r) => r.id == id);
    _records.insert(0, record);
    _records.sort((a, b) => b.createdAt.compareTo(a.createdAt));

    try {
      await _persist();
    } catch (_) {
      // Roll back when storage is full (mostly a web / localStorage concern).
      if (existing != null) {
        _records.removeWhere((r) => r.id == id);
        _records.add(existing);
        _records.sort((a, b) => b.createdAt.compareTo(a.createdAt));
      } else {
        _records.removeWhere((r) => r.id == id);
        await _images.delete(baseRef);
        await _images.delete(annotatedRef);
      }
      rethrow;
    }
    notifyListeners();
    return record;
  }

  Future<void> delete(String id) async {
    final record = byId(id);
    if (record == null) return;
    _records.removeWhere((r) => r.id == id);
    await _images.delete(record.baseImageRef);
    await _images.delete(record.annotatedImageRef);
    await _persist();
    notifyListeners();
  }

  Future<void> clearAll() async {
    final old = List<CountRecord>.from(_records);
    _records = [];
    for (final r in old) {
      await _images.delete(r.baseImageRef);
      await _images.delete(r.annotatedImageRef);
    }
    await _persist();
    notifyListeners();
  }

  Future<Uint8List?> readBase(CountRecord record) =>
      _images.read(record.baseImageRef);

  Future<Uint8List?> readAnnotated(CountRecord record) =>
      _images.read(record.annotatedImageRef);
}
