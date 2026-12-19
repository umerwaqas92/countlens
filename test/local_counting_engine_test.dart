// Copyright (c) 2026 Umer Waqas. All rights reserved.
// Author: Umer Waqas

import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:countlens/models/count_model.dart';
import 'package:countlens/services/local_counting_engine.dart';

void main() {
  Future<List<dynamic>> countSample(String name, CountingStrategy strategy) async {
    final bytes = await File('test/fixtures/$name').readAsBytes();
    return LocalCountingEngine.count(bytes, strategy);
  }

  test('counts pipe ends in the sample photo (67 actual)', () async {
    final res = await countSample('sample_pipes.png', CountingStrategy.circles);
    expect(res.length, inInclusiveRange(64, 71));
  });

  test('counts coins in the sample photo (45 actual)', () async {
    final res = await countSample('sample_coins.png', CountingStrategy.circles);
    expect(res.length, inInclusiveRange(43, 46));
  });

  test('counts blueberries in the sample photo (68 actual)', () async {
    final res =
        await countSample('sample_blueberries.png', CountingStrategy.circles);
    expect(res.length, inInclusiveRange(64, 71));
  });

  test('blob strategy handles separated objects', () async {
    final res =
        await countSample('sample_blueberries.png', CountingStrategy.blobs);
    // Dense/touching berries are best handled by circle Hough; the blob
    // fallback should still find a substantial number of objects.
    expect(res.length, greaterThan(40));
  });

  test('falls back gracefully for tiny or invalid data', () async {
    expect(
      await LocalCountingEngine.count(
          Uint8List.fromList([1, 2, 3, 4]), CountingStrategy.circles),
      isEmpty,
    );
  });
}
