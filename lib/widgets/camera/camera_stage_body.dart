// Copyright (c) 2026 Umer Waqas. All rights reserved.
// Author: Umer Waqas

import 'package:flutter/material.dart';

/// Sizes the viewfinder / captured photo inside the available stage area:
/// 3:4 in live mode, or the captured image's aspect ratio while counting.
class CameraStageBody extends StatelessWidget {
  const CameraStageBody({
    super.key,
    required this.live,
    required this.shotWidth,
    required this.shotHeight,
    required this.liveFrame,
    required this.resultFrame,
  });

  final bool live;
  final double shotWidth;
  final double shotHeight;
  final Widget liveFrame;
  final Widget resultFrame;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        double w;
        double h;
        if (live) {
          w = constraints.maxWidth;
          h = w * 4 / 3;
          if (h > constraints.maxHeight) {
            h = constraints.maxHeight;
            w = h * 3 / 4;
          }
        } else {
          final aspect =
              (shotWidth / shotHeight).clamp(0.34, 3.6).toDouble();
          w = constraints.maxWidth;
          h = w / aspect;
          if (h > constraints.maxHeight) {
            h = constraints.maxHeight;
            w = h * aspect;
          }
        }
        return Center(
          child: SizedBox(
            width: w,
            height: h,
            child: live ? liveFrame : resultFrame,
          ),
        );
      },
    );
  }
}
