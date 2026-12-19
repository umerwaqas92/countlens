// Copyright (c) 2026 Umer Waqas. All rights reserved.
// Author: Umer Waqas

import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:image/image.dart' as img;

import '../models/detection.dart';

class PreparedImage {
  const PreparedImage({
    required this.bytes,
    required this.width,
    required this.height,
  });

  final Uint8List bytes;
  final int width;
  final int height;
}

class _PrepArgs {
  const _PrepArgs(this.bytes, this.maxSide, this.quality, this.rotate);
  final Uint8List bytes;
  final int maxSide;
  final int quality;
  final int rotate;
}

PreparedImage _prepareSync(_PrepArgs args) {
  var decoded = img.decodeImage(args.bytes);
  if (decoded == null) {
    throw const FormatException('Unsupported image file.');
  }
  decoded = img.bakeOrientation(decoded);
  if (args.rotate != 0) {
    decoded = img.copyRotate(decoded, angle: args.rotate);
  }
  final longest = math.max(decoded.width, decoded.height);
  if (longest > args.maxSide) {
    final scale = args.maxSide / longest;
    decoded = img.copyResize(
      decoded,
      width: math.max(1, (decoded.width * scale).round()),
      height: math.max(1, (decoded.height * scale).round()),
      interpolation: img.Interpolation.average,
    );
  }
  final out = img.encodeJpg(decoded, quality: args.quality);
  return PreparedImage(
    bytes: Uint8List.fromList(out),
    width: decoded.width,
    height: decoded.height,
  );
}

/// Decodes, bakes EXIF orientation, optionally rotates by 90°, constrains the
/// longest side to [maxSide] and re-encodes as JPEG.
Future<PreparedImage> prepareImage(
  Uint8List bytes, {
  int maxSide = 1600,
  int quality = 92,
  int rotate = 0,
}) {
  final args = _PrepArgs(bytes, maxSide, quality, rotate);
  return compute(_prepareSync, args);
}

/// Mean brightness (0–255) of a JPEG, sampled on a coarse grid. Used by the
/// live camera to decide when the scene is dark enough for the auto flash.
int _averageLuminanceSync(Uint8List bytes) {
  final img.Image? decoded;
  try {
    decoded = img.decodeImage(bytes);
  } catch (_) {
    return 128;
  }
  if (decoded == null || decoded.width == 0 || decoded.height == 0) {
    return 128;
  }
  final stepX = math.max(1, decoded.width ~/ 32);
  final stepY = math.max(1, decoded.height ~/ 32);
  var sum = 0.0;
  var n = 0;
  for (var y = 0; y < decoded.height; y += stepY) {
    for (var x = 0; x < decoded.width; x += stepX) {
      final p = decoded.getPixel(x, y);
      sum += 0.299 * p.r + 0.587 * p.g + 0.114 * p.b;
      n++;
    }
  }
  return n == 0 ? 128 : (sum / n).round();
}

/// Decodes a small image in a background isolate (where supported) and
/// returns its average brightness between 0 (black) and 255 (white).
Future<int> averageLuminance(Uint8List bytes) => compute(_averageLuminanceSync, bytes);

/// Renders a clean, share-ready annotated report PNG: numbered markers over the
/// photo plus a compact dark footer with brand, total, notes and timestamp.
class AnnotatedImageRenderer {
  const AnnotatedImageRenderer._();

  static Future<Uint8List> render({
    required Uint8List baseBytes,
    required List<Detection> markers,
    required String modelName,
    String summary = '',
    String company = '',
    String note = '',
    DateTime? time,
  }) async {
    final codec = await ui.instantiateImageCodec(baseBytes);
    final frame = await codec.getNextFrame();
    final base = frame.image;
    final w = base.width.toDouble();
    final h = base.height.toDouble();
    final minDim = math.min(w, h);
    final s = (w / 1200).clamp(0.7, 1.6).toDouble();
    final footerH = (148 * s).clamp(104.0, 200.0);

    final recorder = ui.PictureRecorder();
    final canvas = Canvas(recorder);
    canvas.drawImage(base, Offset.zero, Paint());

    // Markers.
    for (var i = 0; i < markers.length; i++) {
      final d = markers[i];
      final c = Offset(d.x * w, d.y * h);
      final radius = math.max(6.0 * s, d.r * minDim);
      final color = d.manual
          ? const Color(0xFFFF6B57)
          : const Color(0xFFFFC83D);
      final fill = Paint()..color = const Color(0xB30A101C);
      canvas.drawCircle(c, radius, fill);
      final stroke = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = math.max(1.6, radius * 0.15)
        ..color = color;
      canvas.drawCircle(c, radius, stroke);
      final label = '${i + 1}';
      var fontSize = radius * 0.95;
      if (label.length >= 3) fontSize = radius * 0.72;
      if (label.length >= 4) fontSize = radius * 0.58;
      final tp = TextPainter(
        text: TextSpan(
          text: label,
          style: TextStyle(
            color: Colors.white,
            fontSize: math.max(7, fontSize),
            fontWeight: FontWeight.w800,
            height: 1.0,
            fontFamily: 'PlusJakartaSans',
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      tp.paint(canvas, c - Offset(tp.width / 2, tp.height / 2));
    }

    // Footer panel.
    final footerTop = h;
    final footerRect = Rect.fromLTWH(0, footerTop, w, footerH);
    canvas.drawRect(footerRect, Paint()..color = const Color(0xFF0B1220));
    final accent = Paint()
      ..shader = const LinearGradient(
        colors: [Color(0xFF6366F1), Color(0xFF0EA5E9)],
      ).createShader(Rect.fromLTWH(0, footerTop, w, 4 * s));
    canvas.drawRect(Rect.fromLTWH(0, footerTop, w, 4 * s), accent);

    final pad = 34.0 * s;
    final brandTop = footerTop + 26 * s;
    // Brand mark.
    final markRect = RRect.fromRectAndRadius(
      Rect.fromLTWH(pad, brandTop, 34 * s, 34 * s),
      Radius.circular(10 * s),
    );
    canvas.drawRRect(
      markRect,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF4F46E5), Color(0xFF0EA5E9)],
        ).createShader(markRect.outerRect),
    );
    final bracket = Paint()
      ..color = Colors.white
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.2 * s
      ..strokeCap = StrokeCap.round;
    final m = markRect.outerRect;
    final inset = 9 * s;
    final bl = 7 * s;
    // 4 corner brackets.
    for (final corner in [
      [m.left + inset, m.top + inset, 1.0, 1.0],
      [m.right - inset, m.top + inset, -1.0, 1.0],
      [m.left + inset, m.bottom - inset, 1.0, -1.0],
      [m.right - inset, m.bottom - inset, -1.0, -1.0],
    ]) {
      final dx = corner[2], dy = corner[3];
      final p = Offset(corner[0], corner[1]);
      canvas.drawLine(p, p + Offset(bl * dx, 0), bracket);
      canvas.drawLine(p, p + Offset(0, bl * dy), bracket);
    }
    canvas.drawCircle(
      m.center,
      2.6 * s,
      Paint()..color = Colors.white,
    );

    _drawText(
      canvas,
      'CountLens',
      Offset(pad + 46 * s, brandTop - 1 * s),
      TextStyle(
        color: Colors.white,
        fontSize: 20 * s,
        fontWeight: FontWeight.w800,
        fontFamily: 'PlusJakartaSans',
        letterSpacing: -0.3,
      ),
    );
    _drawText(
      canvas,
      modelName,
      Offset(pad + 46 * s, brandTop + 23 * s),
      TextStyle(
        color: const Color(0xFF94A3B8),
        fontSize: 11.5 * s,
        fontWeight: FontWeight.w600,
        fontFamily: 'PlusJakartaSans',
      ),
    );

    // Right: target count.
    final countText = '${markers.length}';
    final countTp = TextPainter(
      text: TextSpan(
        text: countText,
        style: TextStyle(
          color: const Color(0xFFFFC83D),
          fontSize: 34 * s,
          fontWeight: FontWeight.w800,
          fontFamily: 'PlusJakartaSans',
          height: 1.0,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    countTp.paint(canvas, Offset(w - pad - countTp.width, brandTop + 10 * s));
    final targetTp = TextPainter(
      text: TextSpan(
        text: 'TARGET',
        style: TextStyle(
          color: const Color(0xFF94A3B8),
          fontSize: 9.5 * s,
          fontWeight: FontWeight.w800,
          fontFamily: 'PlusJakartaSans',
          letterSpacing: 1.4 * s,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    targetTp.paint(
      canvas,
      Offset(w - pad - targetTp.width, brandTop - 7 * s),
    );

    // Context line(s).
    final detailParts = <String>[
      if (summary.trim().isNotEmpty) summary.trim(),
      if (company.trim().isNotEmpty) company.trim(),
      if (note.trim().isNotEmpty) note.trim(),
    ];
    if (detailParts.isNotEmpty) {
      final detail = detailParts.join('  ·  ');
      _drawText(
        canvas,
        detail,
        Offset(pad, footerTop + 86 * s),
        TextStyle(
          color: const Color(0xFFE2E8F0),
          fontSize: 14 * s,
          fontWeight: FontWeight.w600,
          fontFamily: 'PlusJakartaSans',
        ),
        maxWidth: w - pad * 2 - 150 * s,
        maxLines: 2,
      );
    }

    final t = time ?? DateTime.now();
    final stamp = '${_two(t.day)}/${_two(t.month)}/${t.year}  ${_two(t.hour)}:${_two(t.minute)}';
    final stampTp = TextPainter(
      text: TextSpan(
        text: stamp,
        style: TextStyle(
          color: const Color(0xFF64748B),
          fontSize: 11.5 * s,
          fontWeight: FontWeight.w600,
          fontFamily: 'PlusJakartaSans',
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    stampTp.paint(
      canvas,
      Offset(w - pad - stampTp.width, footerTop + footerH - 30 * s),
    );

    final picture = recorder.endRecording();
    final outImage = await picture.toImage(
      w.round(),
      (h + footerH).round(),
    );
    final data = await outImage.toByteData(format: ui.ImageByteFormat.png);
    picture.dispose();
    outImage.dispose();
    base.dispose();
    if (data == null) {
      throw StateError('Could not render the annotated image.');
    }
    return data.buffer.asUint8List();
  }

  static String _two(int v) => v.toString().padLeft(2, '0');

  static void _drawText(
    Canvas canvas,
    String text,
    Offset offset,
    TextStyle style, {
    double? maxWidth,
    int maxLines = 1,
  }) {
    final tp = TextPainter(
      text: TextSpan(text: text, style: style),
      textDirection: TextDirection.ltr,
      maxLines: maxLines,
      ellipsis: '…',
    )..layout(maxWidth: maxWidth ?? double.infinity);
    tp.paint(canvas, offset);
  }
}
