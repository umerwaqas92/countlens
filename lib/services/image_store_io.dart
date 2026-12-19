// Copyright (c) 2026 Umer Waqas. All rights reserved.
// Author: Umer Waqas

import 'dart:io';
import 'dart:typed_data';

import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import 'image_store.dart';

ImageStore createImageStore() => _IoImageStore();

class _IoImageStore implements ImageStore {
  Directory? _dir;

  @override
  bool get isWeb => false;

  Future<Directory> _recordsDir() async {
    if (_dir != null) return _dir!;
    final docs = await getApplicationDocumentsDirectory();
    final dir = Directory(p.join(docs.path, 'countlens', 'records'));
    if (!await dir.exists()) await dir.create(recursive: true);
    _dir = dir;
    return dir;
  }

  @override
  Future<String> saveImage(String id, String suffix, Uint8List bytes,
      {required bool png}) async {
    final dir = await _recordsDir();
    final file = File(p.join(dir.path, '${id}_$suffix.${png ? 'png' : 'jpg'}'));
    await file.writeAsBytes(bytes, flush: true);
    return file.path;
  }

  @override
  Future<Uint8List?> read(String? ref) async {
    if (ref == null || ref.isEmpty) return null;
    final file = File(ref);
    if (!await file.exists()) return null;
    return file.readAsBytes();
  }

  @override
  Future<void> delete(String? ref) async {
    if (ref == null || ref.isEmpty) return;
    final file = File(ref);
    try {
      if (await file.exists()) await file.delete();
    } catch (_) {
      // Ignore cleanup failures.
    }
  }

  @override
  Future<String?> writeTempPng(String name, Uint8List bytes) async {
    final tmp = await getTemporaryDirectory();
    final safe = name.replaceAll(RegExp(r'[^A-Za-z0-9_\-]'), '_');
    final file = File(p.join(tmp.path, '$safe.png'));
    await file.writeAsBytes(bytes, flush: true);
    return file.path;
  }
}
