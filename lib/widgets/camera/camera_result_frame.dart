// Copyright (c) 2026 Umer Waqas. All rights reserved.
// Author: Umer Waqas

import 'dart:typed_data';

import 'package:flutter/material.dart';

import '../../models/count_model.dart';
import '../../models/detection.dart';
import '../marker_painter.dart';
import 'camera_frame_shell.dart';
import 'camera_overlays.dart';

/// Captured photo while counting (with the scan sweep) or while reviewing the
/// result (zoomable image + editable numbered markers).
class CameraResultFrame extends StatelessWidget {
  const CameraResultFrame({
    super.key,
    required this.bytes,
    required this.counting,
    required this.markers,
    required this.model,
    required this.zoom,
    required this.onTap,
  });

  final Uint8List bytes;
  final bool counting;
  final List<Detection> markers;
  final CountModel model;
  final TransformationController zoom;
  final void Function(Offset local, Size size) onTap;

  @override
  Widget build(BuildContext context) {
    return CameraFrameShell(
      child: Stack(
        fit: StackFit.expand,
        children: [
          if (counting)
            Image.memory(
              bytes,
              fit: BoxFit.cover,
              gaplessPlayback: true,
              filterQuality: FilterQuality.medium,
            )
          else
            InteractiveViewer(
              transformationController: zoom,
              minScale: 1,
              maxScale: 5,
              boundaryMargin: const EdgeInsets.all(60),
              clipBehavior: Clip.none,
              child: LayoutBuilder(
                builder: (context, box) {
                  final sceneSize = Size(box.maxWidth, box.maxHeight);
                  return Stack(
                    fit: StackFit.expand,
                    children: [
                      Image.memory(
                        bytes,
                        fit: BoxFit.fill,
                        gaplessPlayback: true,
                        filterQuality: FilterQuality.medium,
                      ),
                      IgnorePointer(
                        child: CustomPaint(
                          painter: MarkerPainter(markers: markers),
                        ),
                      ),
                      Positioned.fill(
                        child: GestureDetector(
                          behavior: HitTestBehavior.opaque,
                          onTapUp: (d) => onTap(d.localPosition, sceneSize),
                        ),
                      ),
                    ],
                  );
                },
              ),
            ),
          if (counting) CameraScanningOverlay(model: model),
        ],
      ),
    );
  }
}
