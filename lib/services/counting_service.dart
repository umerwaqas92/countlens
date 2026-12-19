// Copyright (c) 2026 Umer Waqas. All rights reserved.
// Author: Umer Waqas

import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui';

import 'package:image/image.dart' as img;

import '../models/count_model.dart';
import '../models/detection.dart';
import 'gemini_counting_engine.dart';
import 'local_counting_engine.dart';
import 'settings_controller.dart';

class CountingException implements Exception {
  CountingException(this.message);
  final String message;
  @override
  String toString() => message;
}

class CountRequest {
  const CountRequest({
    required this.bytes,
    required this.model,
    required this.engine,
    required this.apiKey,
    required this.crop,
    required this.masks,
  });

  /// Oriented, resized (not yet cropped) JPEG bytes.
  final Uint8List bytes;
  final CountModel model;
  final CountingEngine engine;
  final String apiKey;

  /// Crop rectangle normalised to the image (left, top, right, bottom in 0..1).
  final Rect crop;

  /// Exclude-brush strokes, normalised to the full image. Radius is relative
  /// to the shorter side of the full image.
  final List<MaskStroke> masks;
}

class CountRun {
  const CountRun({
    required this.outcome,
    required this.croppedBytes,
    required this.imageWidth,
    required this.imageHeight,
  });

  final CountOutcome outcome;
  final Uint8List croppedBytes;
  final int imageWidth;
  final int imageHeight;
}

class CountingService {
  const CountingService._();

  static const String smartName = 'Smart Count';
  static const String geminiName = 'AI Vision · Gemini';

  static Future<CountRun> run(CountRequest request) async {
    final decoded = img.decodeImage(request.bytes);
    if (decoded == null) {
      throw CountingException('This image could not be read.');
    }
    final source = img.bakeOrientation(decoded);
    final w0 = source.width;
    final h0 = source.height;
    if (w0 < 8 || h0 < 8) {
      throw CountingException('This image is too small to count.');
    }

    final crop = request.crop;
    final left = (crop.left.clamp(0.0, 1.0) * w0).floor();
    final top = (crop.top.clamp(0.0, 1.0) * h0).floor();
    final right = (crop.right.clamp(0.0, 1.0) * w0).ceil();
    final bottom = (crop.bottom.clamp(0.0, 1.0) * h0).ceil();
    final cw = math.max(8, math.min(w0 - left, right - left));
    final ch = math.max(8, math.min(h0 - top, bottom - top));

    final cropped = img.copyCrop(source, x: left, y: top, width: cw, height: ch);
    final croppedBytes = Uint8List.fromList(img.encodeJpg(cropped, quality: 92));

    // Re-map exclude-brush strokes into cropped-image coordinates.
    final cropMin = math.min(cw, ch).toDouble();
    final masks = <MaskStroke>[];
    for (final s in request.masks) {
      if (s.points.isEmpty) continue;
      final pts = <Offset>[];
      for (final p in s.points) {
        final ux = ((p.dx * w0 - left) / cw).clamp(-0.15, 1.15);
        final vy = ((p.dy * h0 - top) / ch).clamp(-0.15, 1.15);
        pts.add(Offset(ux, vy));
      }
      masks.add(MaskStroke(
        points: pts,
        radius: s.radius * math.min(w0, h0) / cropMin,
      ));
    }
    final aspect = cw / ch;

    List<Detection> raw;
    String usedEngine;
    String? notice;

    final wantsGemini = request.engine == CountingEngine.gemini;
    if (wantsGemini && request.apiKey.trim().isEmpty) {
      raw = await _smart(croppedBytes, request.model);
      usedEngine = smartName;
      notice = 'No Gemini API key found, so Smart Count ran on this device. '
          'Add a key in Settings for AI Vision.';
    } else if (wantsGemini) {
      try {
        raw = await GeminiCountingEngine.count(
          imageBytes: croppedBytes,
          model: request.model,
          apiKey: request.apiKey,
        );
        usedEngine = geminiName;
      } on GeminiException catch (e) {
        raw = await _smart(croppedBytes, request.model);
        usedEngine = smartName;
        notice = '${e.message} Smart Count was used instead.';
      }
    } else {
      raw = await _smart(croppedBytes, request.model);
      usedEngine = smartName;
    }

    var excluded = 0;
    final kept = <Detection>[];
    for (final d in raw) {
      var covered = false;
      for (final m in masks) {
        if (m.covers(d, aspect)) {
          covered = true;
          break;
        }
      }
      if (covered) {
        excluded++;
      } else {
        kept.add(d);
      }
    }

    return CountRun(
      outcome: CountOutcome(
        detections: kept,
        engine: usedEngine,
        notice: notice,
        excludedByMask: excluded,
      ),
      croppedBytes: croppedBytes,
      imageWidth: cw,
      imageHeight: ch,
    );
  }

  static Future<List<Detection>> _smart(
    Uint8List croppedBytes,
    CountModel model,
  ) async {
    try {
      return await LocalCountingEngine.count(croppedBytes, model.strategy);
    } catch (_) {
      throw CountingException(
        'Smart Count could not process this photo. Try another image.',
      );
    }
  }
}
