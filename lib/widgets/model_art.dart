// Copyright (c) 2026 Umer Waqas. All rights reserved.
// Author: Umer Waqas

import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../models/count_model.dart';

/// Procedural artwork for a counting model. Self-contained (no network images)
/// and consistent across the home cards, pickers, library and onboarding.
class ModelArtwork extends StatelessWidget {
  const ModelArtwork({
    super.key,
    required this.model,
    this.borderRadius = 20,
    this.bottomFade = false,
    this.showIcon = false,
  });

  final CountModel model;
  final double borderRadius;

  /// Adds a dark gradient at the bottom so white labels stay readable.
  final bool bottomFade;

  /// Draws a frosted icon chip in the top-left corner.
  final bool showIcon;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(borderRadius),
      child: Stack(
        fit: StackFit.expand,
        children: [
          Image.asset(
            'assets/models/${model.id}.jpg',
            fit: BoxFit.cover,
            gaplessPlayback: true,
            filterQuality: FilterQuality.medium,
            errorBuilder: (_, _, _) => CustomPaint(
              painter: _ModelArtPainter(model),
              size: Size.infinite,
            ),
          ),
          // Slight lift at the top for badges, deeper shade under labels.
          if (bottomFade)
            Positioned.fill(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    stops: const [0.0, 0.38, 0.68, 1.0],
                    colors: [
                      Colors.black.withValues(alpha: 0.16),
                      Colors.transparent,
                      Colors.black.withValues(alpha: 0.22),
                      Colors.black.withValues(alpha: 0.80),
                    ],
                  ),
                ),
              ),
            ),
          if (showIcon)
            Positioned(
              left: 10,
              top: 10,
              child: Container(
                width: 32,
                height: 32,
                decoration: BoxDecoration(
                  color: Colors.black.withValues(alpha: 0.36),
                  borderRadius: BorderRadius.circular(11),
                  border: Border.all(
                    color: Colors.white.withValues(alpha: 0.24),
                  ),
                ),
                child: Icon(model.icon, size: 16, color: Colors.white),
              ),
            ),
        ],
      ),
    );
  }
}

class _ModelArtPainter extends CustomPainter {
  _ModelArtPainter(this.model);
  final CountModel model;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    if (w <= 0 || h <= 0) return;
    final rect = Offset.zero & size;
    final rng = math.Random(_seed(model.id));

    // Background gradient.
    final bg = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [model.colorA, model.colorB],
      ).createShader(rect);
    canvas.drawRect(rect, bg);

    // Soft glow top-left and bottom-right.
    canvas.drawCircle(
      Offset(w * 0.15, h * 0.08),
      math.max(w, h) * 0.55,
      Paint()
        ..shader = RadialGradient(
          colors: [
            Colors.white.withValues(alpha: 0.26),
            Colors.white.withValues(alpha: 0.0),
          ],
        ).createShader(Rect.fromCircle(
          center: Offset(w * 0.15, h * 0.08),
          radius: math.max(w, h) * 0.55,
        )),
    );
    canvas.drawCircle(
      Offset(w * 0.95, h * 0.95),
      math.max(w, h) * 0.6,
      Paint()
        ..shader = RadialGradient(
          colors: [
            Colors.black.withValues(alpha: 0.25),
            Colors.black.withValues(alpha: 0.0),
          ],
        ).createShader(Rect.fromCircle(
          center: Offset(w * 0.95, h * 0.95),
          radius: math.max(w, h) * 0.6,
        )),
    );

    canvas.save();
    canvas.clipRect(rect);
    switch (model.art) {
      case ArtStyle.rings:
        _paintRings(canvas, w, h, rng);
        break;
      case ArtStyle.grid:
        _paintGrid(canvas, w, h, rng);
        break;
      case ArtStyle.strands:
        _paintStrands(canvas, w, h, rng);
        break;
      case ArtStyle.scatter:
        _paintScatter(canvas, w, h, rng);
        break;
      case ArtStyle.vials:
        _paintVials(canvas, w, h, rng);
        break;
      case ArtStyle.custom:
        _paintCustom(canvas, w, h, rng);
        break;
    }
    canvas.restore();
  }

  int _seed(String s) {
    var hash = 7;
    for (final c in s.codeUnits) {
      hash = (hash * 31 + c) & 0x7fffffff;
    }
    return hash;
  }

  void _paintRings(Canvas canvas, double w, double h, math.Random rng) {
    final minSide = math.min(w, h);
    final r = minSide * 0.15;
    final dx = r * 2.02;
    final dy = r * 1.76;
    final rows = (h / dy).ceil() + 2;
    final cols = (w / dx).ceil() + 2;
    for (var row = -1; row < rows; row++) {
      for (var col = -1; col < cols; col++) {
        final cx = col * dx + (row.isOdd ? dx / 2 : 0) + dx * 0.15;
        final cy = row * dy + dy * 0.10;
        final rr = r * (0.94 + rng.nextDouble() * 0.1);
        final c = Offset(cx, cy);

        // Outer body.
        canvas.drawCircle(
          c,
          rr,
          Paint()..color = Colors.black.withValues(alpha: 0.20),
        );
        // Metallic rim.
        final rim = Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = rr * 0.24
          ..shader = SweepGradient(
            startAngle: 0,
            endAngle: math.pi * 2,
            colors: const [
              Color(0xFFFFFFFF),
              Color(0xB3FFFFFF),
              Color(0x66FFFFFF),
              Color(0xE6FFFFFF),
              Color(0xFFFFFFFF),
            ],
            stops: const [0.0, 0.28, 0.55, 0.8, 1.0],
            transform: const GradientRotation(-0.7),
          ).createShader(Rect.fromCircle(center: c, radius: rr));
        canvas.drawCircle(c, rr * 0.90, rim);

        // Inner hole.
        canvas.drawCircle(
          c,
          rr * 0.66,
          Paint()
            ..shader = RadialGradient(
              colors: [
                Colors.black.withValues(alpha: 0.48),
                Colors.black.withValues(alpha: 0.18),
              ],
            ).createShader(Rect.fromCircle(center: c, radius: rr * 0.66)),
        );
        // Highlight arc on upper-left of hole.
        final arcPaint = Paint()
          ..color = Colors.white.withValues(alpha: 0.30)
          ..style = PaintingStyle.stroke
          ..strokeWidth = rr * 0.09
          ..strokeCap = StrokeCap.round;
        canvas.drawArc(
          Rect.fromCircle(center: c, radius: rr * 0.53),
          math.pi * 0.95,
          math.pi * 0.55,
          false,
          arcPaint,
        );
      }
    }
  }

  void _paintGrid(Canvas canvas, double w, double h, math.Random rng) {
    final minSide = math.min(w, h);
    final s = minSide * 0.235;
    final gap = s * 0.18;
    final stepX = s + gap;
    final stepY = s * 0.92 + gap;
    final cols = (w / stepX).ceil() + 2;
    final rows = (h / stepY).ceil() + 2;
    for (var row = -1; row < rows; row++) {
      for (var col = -1; col < cols; col++) {
        final left = col * stepX + (row.isOdd ? stepX * 0.42 : 0) - s * 0.2;
        final top = row * stepY - s * 0.2;
        final rect = RRect.fromRectAndRadius(
          Rect.fromLTWH(left, top, s, s),
          Radius.circular(s * 0.16),
        );
        final bright = rng.nextDouble() > 0.55;
        canvas.drawRRect(
          rect,
          Paint()
            ..color = (bright ? Colors.white : Colors.black)
                .withValues(alpha: bright ? 0.22 : 0.18),
        );
        canvas.drawRRect(
          rect,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = math.max(1.4, s * 0.065)
            ..color = Colors.white.withValues(alpha: bright ? 0.9 : 0.62),
        );
        // Inner square cut-out highlight.
        final inner = rect.outerRect.deflate(s * 0.30);
        canvas.drawRRect(
          RRect.fromRectAndRadius(inner, Radius.circular(s * 0.06)),
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = math.max(1.0, s * 0.045)
            ..color = Colors.white.withValues(alpha: 0.40),
        );
      }
    }
  }

  void _paintStrands(Canvas canvas, double w, double h, math.Random rng) {
    final minSide = math.min(w, h);
    final spacing = minSide * 0.155;
    final strokeW = minSide * 0.085;
    final diag = math.sqrt(w * w + h * h);
    canvas.save();
    canvas.translate(w / 2, h / 2);
    canvas.rotate(-0.62);
    final count = (diag / spacing).ceil() + 2;
    for (var i = 0; i < count; i++) {
      final y = (i - count / 2) * spacing;
      final bright = i.isEven;
      final color = bright
          ? Colors.white.withValues(alpha: 0.88)
          : Colors.white.withValues(alpha: 0.32);
      final len = diag * 0.72;
      final x0 = -len / 2 + (bright ? 0 : spacing * 0.6) + rng.nextDouble() * 6;
      final x1 = x0 + len;
      // Shadow / body.
      canvas.drawLine(
        Offset(x0 + strokeW * 0.25, y + strokeW * 0.45),
        Offset(x1 + strokeW * 0.25, y + strokeW * 0.45),
        Paint()
          ..color = Colors.black.withValues(alpha: 0.22)
          ..strokeWidth = strokeW
          ..strokeCap = StrokeCap.round,
      );
      canvas.drawLine(
        Offset(x0 + strokeW * 0.25, y + strokeW * 0.45),
        Offset(x1 + strokeW * 0.25, y + strokeW * 0.45),
        Paint()
          ..color = color
          ..strokeWidth = strokeW
          ..strokeCap = StrokeCap.round,
      );
      // Tip accent (wood/lead suggestion).
      if (bright) {
        canvas.drawLine(
          Offset(x0 + strokeW * 0.25, y + strokeW * 0.45),
          Offset(x0 + strokeW * 0.25 + strokeW * 1.1, y + strokeW * 0.45),
          Paint()
            ..color = model.colorA.withValues(alpha: 0.95)
            ..strokeWidth = strokeW
            ..strokeCap = StrokeCap.round,
        );
      }
      // Specular highlight.
      if (bright) {
        canvas.drawLine(
          Offset(x0 + strokeW, y - strokeW * 0.12),
          Offset(x1 - strokeW, y - strokeW * 0.12),
          Paint()
            ..color = Colors.white.withValues(alpha: 0.22)
            ..strokeWidth = strokeW * 0.2
            ..strokeCap = StrokeCap.round,
        );
      }
    }
    canvas.restore();
  }

  void _paintScatter(Canvas canvas, double w, double h, math.Random rng) {
    final minSide = math.min(w, h);
    final area = w * h;
    final count = (area / (minSide * minSide * 0.030)).round().clamp(10, 34);
    final placed = <Offset>[];
    final radii = <double>[];
    var attempts = 0;
    while (placed.length < count && attempts < count * 14) {
      attempts++;
      final r = minSide * (0.045 + rng.nextDouble() * 0.055);
      final c = Offset(
        r + rng.nextDouble() * (w - 2 * r),
        r + rng.nextDouble() * (h - 2 * r),
      );
      var ok = true;
      for (var i = 0; i < placed.length; i++) {
        final d = (placed[i] - c).distance;
        if (d < (radii[i] + r) * 0.88) {
          ok = false;
          break;
        }
      }
      if (!ok) continue;
      placed.add(c);
      radii.add(r);
    }

    for (var i = 0; i < placed.length; i++) {
      final c = placed[i];
      final r = radii[i];
      // Shadow.
      canvas.drawOval(
        Rect.fromCenter(
          center: c + Offset(r * 0.14, r * 0.22),
          width: r * 2.0,
          height: r * 2.0 * 0.86,
        ),
        Paint()..color = Colors.black.withValues(alpha: 0.20),
      );

      final variant = rng.nextDouble();
      late final Color fill;
      if (variant < 0.48) {
        fill = Colors.white.withValues(alpha: 0.92);
      } else if (variant < 0.80) {
        fill = Color.lerp(model.colorA, Colors.white, 0.34)!
            .withValues(alpha: 0.95);
      } else {
        fill = const Color(0xFFFFC83D).withValues(alpha: 0.95);
      }

      // Slight ellipse variation gives a natural "produce" feel.
      final aspect = rng.nextDouble() < 0.35 ? 0.82 : 1.0;
      final oval = Rect.fromCenter(
        center: c,
        width: r * 2 * aspect,
        height: r * 2,
      );
      canvas.drawOval(oval, Paint()..color = fill);
      canvas.drawOval(
        oval,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = math.max(1.2, r * 0.09)
          ..color = Colors.black.withValues(alpha: 0.16),
      );

      // Glossy highlight.
      canvas.drawOval(
        Rect.fromCenter(
          center: c + Offset(-r * 0.30 * aspect, -r * 0.34),
          width: r * 0.72 * aspect,
          height: r * 0.46,
        ),
        Paint()..color = Colors.white.withValues(alpha: 0.55),
      );
      if (rng.nextDouble() < 0.18) {
        // Tiny centre dot details.
        for (final o in [
          Offset(-r * 0.16, -r * 0.06),
          Offset(r * 0.16, r * 0.08),
        ]) {
          canvas.drawCircle(
            c + o,
            r * 0.075,
            Paint()..color = Colors.black.withValues(alpha: 0.25),
          );
        }
      }
    }
  }

  void _paintVials(Canvas canvas, double w, double h, math.Random rng) {
    final minSide = math.min(w, h);
    final bodyW = minSide * 0.135;
    final bodyH = minSide * 0.64;
    final spacing = bodyW * 1.65;
    final cols = (w / spacing).ceil() + 2;
    for (var row = 0; row < 2; row++) {
      final baseY = h * (row == 0 ? 0.99 : 0.72);
      final offset = row == 0 ? 0.0 : spacing * 0.45;
      final scale = row == 0 ? 1.0 : 0.82;
      for (var col = -1; col < cols; col++) {
        final cx = col * spacing + offset + spacing * (0.1 + rng.nextDouble() * 0.12);
        final bw = bodyW * scale;
        final bh = bodyH * scale;
        final top = baseY - bh;
        final rect = RRect.fromRectAndRadius(
          Rect.fromLTWH(cx - bw / 2, top, bw, bh),
          Radius.circular(bw * 0.46),
        );
        // Shadow.
        canvas.drawRRect(
          rect.shift(Offset(bw * 0.07, bw * 0.07)),
          Paint()..color = Colors.black.withValues(alpha: 0.20),
        );
        // Body.
        canvas.drawRRect(
          rect,
          Paint()
            ..shader = LinearGradient(
              begin: Alignment.centerLeft,
              end: Alignment.centerRight,
              colors: [
                Colors.white.withValues(alpha: 0.92),
                Colors.white.withValues(alpha: 0.58),
                Colors.white.withValues(alpha: 0.30),
              ],
            ).createShader(rect.outerRect),
        );
        // Cap.
        final capH = bh * 0.22;
        final cap = RRect.fromRectAndRadius(
          Rect.fromLTWH(cx - bw / 2, top - capH * 0.30, bw, capH),
          Radius.circular(bw * 0.22),
        );
        final capColor = rng.nextBool()
            ? const Color(0xFFFFC83D)
            : Color.lerp(model.colorA, Colors.white, 0.2)!;
        canvas.drawRRect(cap, Paint()..color = capColor.withValues(alpha: 0.95));
        // Shine.
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromLTWH(cx - bw * 0.28, top + bh * 0.30, bw * 0.12, bh * 0.46),
            Radius.circular(bw * 0.06),
          ),
          Paint()..color = Colors.white.withValues(alpha: 0.62),
        );
        // Label strip.
        if (row == 0) {
          canvas.drawRRect(
            RRect.fromRectAndRadius(
              Rect.fromLTWH(cx - bw * 0.40, top + bh * 0.55, bw * 0.80, bh * 0.20),
              Radius.circular(bw * 0.10),
            ),
            Paint()..color = model.colorB.withValues(alpha: 0.30),
          );
        }
      }
    }
  }

  void _paintCustom(Canvas canvas, double w, double h, math.Random rng) {
    final minSide = math.min(w, h);
    final c = Offset(w * 0.5, h * 0.50);
    // Big lens rings.
    for (var i = 3; i >= 1; i--) {
      canvas.drawCircle(
        c,
        minSide * 0.13 * i,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.6
          ..color = Colors.white.withValues(alpha: 0.12 + (3 - i) * 0.07),
      );
    }
    final lens = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = minSide * 0.038
      ..strokeCap = StrokeCap.round
      ..color = Colors.white.withValues(alpha: 0.92);
    canvas.drawArc(
      Rect.fromCircle(center: c, radius: minSide * 0.18),
      -2.3,
      3.3,
      false,
      lens,
    );
    // Sparkles.
    void sparkle(Offset center, double r, Color color) {
      final path = Path()
        ..moveTo(center.dx, center.dy - r)
        ..quadraticBezierTo(center.dx + r * 0.16, center.dy - r * 0.16,
            center.dx + r, center.dy)
        ..quadraticBezierTo(center.dx + r * 0.16, center.dy + r * 0.16,
            center.dx, center.dy + r)
        ..quadraticBezierTo(center.dx - r * 0.16, center.dy + r * 0.16,
            center.dx - r, center.dy)
        ..quadraticBezierTo(center.dx - r * 0.16, center.dy - r * 0.16,
            center.dx, center.dy - r)
        ..close();
      canvas.drawPath(path, Paint()..color = color);
    }

    sparkle(Offset(w * 0.74, h * 0.25), minSide * 0.10, Colors.white);
    sparkle(Offset(w * 0.25, h * 0.68), minSide * 0.065,
        Colors.white.withValues(alpha: 0.75));
    sparkle(Offset(w * 0.78, h * 0.72), minSide * 0.045,
        const Color(0xFFFFC83D).withValues(alpha: 0.95));

    // Floating counted dots.
    final dots = [
      (Offset(w * 0.30, h * 0.27), minSide * 0.045),
      (Offset(w * 0.67, h * 0.48), minSide * 0.055),
      (Offset(w * 0.22, h * 0.48), minSide * 0.035),
      (Offset(w * 0.56, h * 0.80), minSide * 0.04),
    ];
    for (final d in dots) {
      canvas.drawCircle(
        d.$1,
        d.$2,
        Paint()..color = Colors.white.withValues(alpha: 0.22),
      );
      canvas.drawCircle(
        d.$1,
        d.$2,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2
          ..color = Colors.white.withValues(alpha: 0.85),
      );
    }

    // Corner brackets.
    final bp = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = minSide * 0.028
      ..strokeCap = StrokeCap.round
      ..color = Colors.white.withValues(alpha: 0.55);
    final inset = minSide * 0.10;
    final len = minSide * 0.10;
    for (final corner in [
      [Offset(inset, inset), 1.0, 1.0],
      [Offset(w - inset, inset), -1.0, 1.0],
      [Offset(inset, h - inset), 1.0, -1.0],
      [Offset(w - inset, h - inset), -1.0, -1.0],
    ]) {
      final p = corner[0] as Offset;
      final sx = corner[1] as double, sy = corner[2] as double;
      canvas.drawLine(p, p + Offset(sx * len, 0), bp);
      canvas.drawLine(p, p + Offset(0, sy * len), bp);
    }
  }

  @override
  bool shouldRepaint(covariant _ModelArtPainter oldDelegate) =>
      oldDelegate.model.id != model.id;
}
