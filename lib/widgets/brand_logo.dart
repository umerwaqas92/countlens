// Copyright (c) 2026 Umer Waqas. All rights reserved.
// Author: Umer Waqas

import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

/// CountLens mark: gradient rounded square, focus brackets and a lens arc over
/// three counted dots.
class BrandMark extends StatelessWidget {
  const BrandMark({super.key, this.size = 36, this.radius});

  final double size;
  final double? radius;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        gradient: AppPalette.brandGradient,
        borderRadius: BorderRadius.circular(radius ?? size * 0.30),
        boxShadow: [
          BoxShadow(
            color: AppPalette.indigo.withValues(alpha: 0.28),
            blurRadius: size * 0.45,
            offset: Offset(0, size * 0.16),
          ),
        ],
      ),
      child: CustomPaint(painter: _BrandMarkPainter()),
    );
  }
}

class _BrandMarkPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final s = size.width;
    final stroke = Paint()
      ..color = Colors.white
      ..style = PaintingStyle.stroke
      ..strokeWidth = s * 0.075
      ..strokeCap = StrokeCap.round;
    final inset = s * 0.19;
    final len = s * 0.15;

    void corner(Offset p, double sx, double sy) {
      canvas.drawLine(p, p + Offset(sx * len, 0), stroke);
      canvas.drawLine(p, p + Offset(0, sy * len), stroke);
    }

    corner(Offset(inset, inset), 1, 1);
    corner(Offset(s - inset, inset), -1, 1);
    corner(Offset(inset, s - inset), 1, -1);
    corner(Offset(s - inset, s - inset), -1, -1);

    final cy = s * 0.54;
    final dot = Paint()..color = Colors.white;
    canvas.drawCircle(Offset(s * 0.365, cy), s * 0.058, dot);
    canvas.drawCircle(Offset(s * 0.50, cy), s * 0.075, dot);
    canvas.drawCircle(Offset(s * 0.635, cy), s * 0.058, dot);

    final arcPaint = Paint()
      ..color = Colors.white.withValues(alpha: 0.62)
      ..style = PaintingStyle.stroke
      ..strokeWidth = s * 0.06
      ..strokeCap = StrokeCap.round;
    final arcRect = Rect.fromCircle(center: Offset(s * 0.5, cy), radius: s * 0.25);
    canvas.drawArc(arcRect, -2.35, 2.35, false, arcPaint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class BrandWordmark extends StatelessWidget {
  const BrandWordmark({super.key, this.size = 36, this.showTagline = false});

  final double size;
  final bool showTagline;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        BrandMark(size: size),
        SizedBox(width: size * 0.30),
        Flexible(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                'CountLens',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontFamily: kDisplayFont,
                  fontWeight: FontWeight.w700,
                  fontSize: size * 0.60,
                  letterSpacing: -0.9,
                  height: 1.02,
                  color: context.inkColor,
                ),
              ),
              if (showTagline)
                Padding(
                  padding: const EdgeInsets.only(top: 2),
                  child: Text(
                    'Smart object counting',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontFamily: 'PlusJakartaSans',
                      fontWeight: FontWeight.w600,
                      fontSize: size * 0.285,
                      color: context.mutedColor,
                    ),
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }
}
