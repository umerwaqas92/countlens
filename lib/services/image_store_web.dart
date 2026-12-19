// Copyright (c) 2026 Umer Waqas. All rights reserved.
// Author: Umer Waqas

import 'dart:convert';
import 'dart:typed_data';

import 'image_store.dart';

ImageStore createImageStore() => _WebImageStore();

/// Web has no filesystem: images are stored as data URLs inside the record
/// JSON in SharedPreferences (localStorage).
class _WebImageStore implements ImageStore {
  @override
  bool get isWeb => true;

  @override
  Future<String> saveImage(String id, String suffix, Uint8List bytes,
      {required bool png}) async {
    final mime = png ? 'image/png' : 'image/jpeg';
    return 'data:$mime;base64,${base64Encode(bytes)}';
  }

  @override
  Future<Uint8List?> read(String? ref) async {
    if (ref == null || !ref.startsWith('data:')) return null;
    final comma = ref.indexOf(',');
    if (comma < 0) return null;
    try {
      return base64Decode(ref.substring(comma + 1));
    } catch (_) {
      return null;
    }
  }

  @override
  Future<void> delete(String? ref) async {}

  @override
  Future<String?> writeTempPng(String name, Uint8List bytes) async => null;
}
