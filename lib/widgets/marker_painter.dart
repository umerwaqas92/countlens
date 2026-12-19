// Copyright (c) 2026 Umer Waqas. All rights reserved.
// Author: Umer Waqas

import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../models/detection.dart';
import '../theme/app_theme.dart';

/// Paints numbered count markers over an image of arbitrary display size.
class MarkerPainter extends CustomPainter {
  MarkerPainter({
    required this.markers,
    this.highlightIndex = -1,
    this.showNumbers = true,
  });

  final List<Detection> markers;
  final int highlightIndex;
  final bool showNumbers;

  static const Color aiColor = AppPalette.amber;
  static const Color manualColor = AppPalette.coral;

  @override
  void paint(Canvas canvas, Size size) {
    if (markers.isEmpty || size.isEmpty) return;
    final w = size.width;
    final h = size.height;
    final minDim = math.min(w, h);

    for (var i = 0; i < markers.length; i++) {
      final d = markers[i];
      final c = Offset(d.x * w, d.y * h);
      final r = math.max(5.5, d.r * minDim);
      final color = d.manual ? manualColor : aiColor;

      // Soft dark disc for contrast — kept translucent so the photo shows through.
      canvas.drawCircle(
        c,
        r,
        Paint()..color = const Color(0x80070C16),
      );

      // Slim ring with a faint dark halo so it reads on bright objects.
      final ringWidth = math.max(1.4, r * 0.11);
      canvas.drawCircle(
        c,
        r,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = ringWidth + 1.6
          ..color = Colors.black.withValues(alpha: 0.30),
      );
      canvas.drawCircle(
        c,
        r,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = ringWidth
          ..color = color,
      );

      if (i == highlightIndex) {
        canvas.drawCircle(
          c,
          r + 4,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 2.2
            ..color = Colors.white.withValues(alpha: 0.9),
        );
      }

      if (!showNumbers) continue;
      final label = '${i + 1}';
      var fontSize = r * 0.84;
      if (label.length >= 3) fontSize = r * 0.66;
      if (label.length >= 4) fontSize = r * 0.52;
      fontSize = math.max(6.0, fontSize);
      final tp = TextPainter(
        text: TextSpan(
          text: label,
          style: TextStyle(
            color: Colors.white,
            fontSize: fontSize,
            fontWeight: FontWeight.w700,
            height: 1.0,
            letterSpacing: -0.2,
            fontFamily: 'SpaceGrotesk',
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      tp.paint(canvas, c - Offset(tp.width / 2, tp.height / 2));
    }
  }

  @override
  bool shouldRepaint(covariant MarkerPainter oldDelegate) =>
      oldDelegate.markers != markers ||
      oldDelegate.highlightIndex != highlightIndex ||
      oldDelegate.showNumbers != showNumbers;
}
