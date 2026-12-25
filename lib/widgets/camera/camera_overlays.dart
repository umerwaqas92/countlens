// Copyright (c) 2026 Umer Waqas. All rights reserved.
// Author: Umer Waqas

import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../models/count_model.dart';
import '../../models/detection.dart';
import '../../theme/app_theme.dart';
import '../marker_painter.dart';

/// Corner brackets and a faint rule-of-thirds grid over the live preview.
class CameraFocusGuidePainter extends CustomPainter {
  CameraFocusGuidePainter({this.showGrid = true});
  final bool showGrid;

  @override
  void paint(Canvas canvas, Size size) {
    // The fallback preview shows the real model photo — keep it clean, with no
    // fake viewfinder guides.
    if (!showGrid) return;
    final rect = Rect.fromLTWH(
      size.width * 0.10,
      size.height * 0.13,
      size.width * 0.80,
      size.height * 0.74,
    );
    final grid = Paint()
      ..color = Colors.white.withValues(alpha: 0.12)
      ..strokeWidth = 1;
    for (var i = 1; i <= 2; i++) {
      final x = rect.left + rect.width * i / 3;
      final y = rect.top + rect.height * i / 3;
      canvas.drawLine(Offset(x, rect.top), Offset(x, rect.bottom), grid);
      canvas.drawLine(Offset(rect.left, y), Offset(rect.right, y), grid);
    }
    final len = size.width * 0.085;
    final paint = Paint()
      ..color = Colors.white.withValues(alpha: 0.86)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3.2
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    final corners = [
      [rect.topLeft, 1.0, 1.0],
      [rect.topRight, -1.0, 1.0],
      [rect.bottomRight, -1.0, -1.0],
      [rect.bottomLeft, 1.0, -1.0],
    ];
    for (final c in corners) {
      final p = c[0] as Offset;
      final sx = c[1] as double, sy = c[2] as double;
      final path = Path()
        ..moveTo(p.dx + sx * len, p.dy)
        ..lineTo(p.dx, p.dy)
        ..lineTo(p.dx, p.dy + sy * len);
      canvas.drawPath(path, paint);
    }
  }

  @override
  bool shouldRepaint(covariant CameraFocusGuidePainter oldDelegate) =>
      oldDelegate.showGrid != showGrid;
}

/// Scan sweep shown over the captured photo while the count is running.
class CameraScanningOverlay extends StatefulWidget {
  const CameraScanningOverlay({super.key, required this.model});
  final CountModel model;

  @override
  State<CameraScanningOverlay> createState() => _CameraScanningOverlayState();
}

class _CameraScanningOverlayState extends State<CameraScanningOverlay>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1500),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: StackFit.expand,
      children: [
        ColoredBox(color: Colors.black.withValues(alpha: 0.34)),
        AnimatedBuilder(
          animation: _controller,
          builder: (context, _) {
            return Align(
              alignment: Alignment(0, -0.92 + _controller.value * 1.84),
              child: Container(
                height: 2.5,
                margin: const EdgeInsets.symmetric(horizontal: 14),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(100),
                  gradient: const LinearGradient(
                    colors: [
                      Colors.transparent,
                      AppPalette.cyan,
                      Colors.transparent,
                    ],
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: AppPalette.cyan.withValues(alpha: 0.75),
                      blurRadius: 14,
                    ),
                  ],
                ),
              ),
            );
          },
        ),
        Center(
          child: Container(
            padding: const EdgeInsets.fromLTRB(16, 12, 18, 12),
            decoration: BoxDecoration(
              color: const Color(0xE60B1322),
              borderRadius: BorderRadius.circular(100),
              border: Border.all(color: Colors.white.withValues(alpha: 0.14)),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.4),
                  blurRadius: 24,
                  offset: const Offset(0, 10),
                ),
              ],
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(
                    strokeWidth: 2.4,
                    valueColor: AlwaysStoppedAnimation(AppPalette.cyan),
                  ),
                ),
                const SizedBox(width: 11),
                Text(
                  'Counting ${widget.model.name.toLowerCase()}…',
                  style: const TextStyle(
                    fontFamily: kBodyFont,
                    color: Colors.white,
                    fontWeight: FontWeight.w700,
                    fontSize: 13,
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

/// Hint pill above the captured photo ("Tap photo to add…").
class CameraStageHintPill extends StatelessWidget {
  const CameraStageHintPill({super.key, required this.text, this.onClose});
  final String text;
  final VoidCallback? onClose;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(12, 9, 10, 9),
      decoration: BoxDecoration(
        color: const Color(0xFF0B1220).withValues(alpha: 0.86),
        borderRadius: BorderRadius.circular(100),
        border: Border.all(color: Colors.white.withValues(alpha: 0.14)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.25),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.touch_app_rounded, color: AppPalette.amber, size: 15),
          const SizedBox(width: 7),
          Flexible(
            child: Text(
              text,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontFamily: kBodyFont,
                color: Colors.white,
                fontWeight: FontWeight.w600,
                fontSize: 11.5,
                height: 1.3,
              ),
            ),
          ),
          if (onClose != null)
            GestureDetector(
              onTap: onClose,
              child: Padding(
                padding: const EdgeInsets.only(left: 6),
                child: Icon(
                  Icons.close_rounded,
                  color: Colors.white.withValues(alpha: 0.65),
                  size: 15,
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// Amber notice banner shown when the optional AI engine falls back or warns.
class CameraNoticeBanner extends StatelessWidget {
  const CameraNoticeBanner({super.key, required this.message});
  final String message;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 0, 16, 8),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
      decoration: BoxDecoration(
        color: AppPalette.amber.withValues(alpha: 0.16),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppPalette.amber.withValues(alpha: 0.32)),
      ),
      child: Row(
        children: [
          const Icon(Icons.info_rounded, color: AppPalette.amber, size: 16),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              message,
              style: const TextStyle(
                fontFamily: kBodyFont,
                color: Colors.white,
                fontWeight: FontWeight.w500,
                fontSize: 11.5,
                height: 1.35,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Paints live-count markers over the viewfinder. Markers are normalised to
/// the captured frame (4:3 or 16:9), while the preview crops it with
/// BoxFit.cover — so the same cover transform is applied here to line the
/// markers up with the preview. Front-camera mirroring is already baked into
/// web captures; native back-camera frames need no mirroring either.
class CameraLiveMarkerOverlay extends CustomPainter {
  CameraLiveMarkerOverlay({
    required this.markers,
    required this.imageWidth,
    required this.imageHeight,
  });

  final List<Detection> markers;
  final int imageWidth;
  final int imageHeight;

  @override
  void paint(Canvas canvas, Size size) {
    if (markers.isEmpty ||
        size.isEmpty ||
        imageWidth <= 0 ||
        imageHeight <= 0) {
      return;
    }
    final iw = imageWidth.toDouble();
    final ih = imageHeight.toDouble();
    final scale = math.max(size.width / iw, size.height / ih);
    final dx = (size.width - iw * scale) / 2;
    final dy = (size.height - ih * scale) / 2;
    canvas.save();
    canvas.clipRect(Offset.zero & size);
    canvas.translate(dx, dy);
    canvas.scale(scale);
    MarkerPainter(markers: markers).paint(canvas, Size(iw, ih));
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant CameraLiveMarkerOverlay oldDelegate) =>
      oldDelegate.markers != markers ||
      oldDelegate.imageWidth != imageWidth ||
      oldDelegate.imageHeight != imageHeight;
}
