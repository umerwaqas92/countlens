// Copyright (c) 2026 Umer Waqas. All rights reserved.
// Author: Umer Waqas

import 'dart:typed_data';

import 'image_store_stub.dart'
    if (dart.library.io) 'image_store_io.dart'
    if (dart.library.js_interop) 'image_store_web.dart' as impl;

/// Stores base / annotated image bytes for saved count records.
///
/// On mobile & desktop this writes files into the app documents directory.
/// On web, data URLs are kept in local storage instead.
abstract class ImageStore {
  bool get isWeb;

  Future<String> saveImage(String id, String suffix, Uint8List bytes,
      {required bool png});

  Future<Uint8List?> read(String? ref);

  Future<void> delete(String? ref);

  /// Writes a temporary PNG for native sharing. Returns null on web.
  Future<String?> writeTempPng(String name, Uint8List bytes);
}

ImageStore createImageStore() => impl.createImageStore();
