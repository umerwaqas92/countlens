// Copyright (c) 2026 Umer Waqas. All rights reserved.
// Author: Umer Waqas

import 'dart:typed_data';

import 'image_store.dart';

ImageStore createImageStore() => _MemoryImageStore();

class _MemoryImageStore implements ImageStore {
  final Map<String, Uint8List> _mem = {};
  int _seq = 0;

  @override
  bool get isWeb => false;

  @override
  Future<String> saveImage(String id, String suffix, Uint8List bytes,
      {required bool png}) async {
    final ref = 'mem://$id-$suffix-${_seq++}';
    _mem[ref] = bytes;
    return ref;
  }

  @override
  Future<Uint8List?> read(String? ref) async => ref == null ? null : _mem[ref];

  @override
  Future<void> delete(String? ref) async {
    if (ref != null) _mem.remove(ref);
  }

  @override
  Future<String?> writeTempPng(String name, Uint8List bytes) async => null;
}
