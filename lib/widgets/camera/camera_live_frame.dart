// Copyright (c) 2026 Umer Waqas. All rights reserved.
// Author: Umer Waqas

import 'package:camera/camera.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../../controllers/camera_session_controller.dart';
import '../../models/count_model.dart';
import '../../models/scan_state.dart';
import '../../theme/app_theme.dart';
import 'camera_frame_shell.dart';
import 'camera_overlays.dart';

/// Live viewfinder with the camera preview (or a model-photo fallback),
/// framing guides, live-count markers, status chips and the live-count toggle.
class CameraLiveFrame extends StatelessWidget {
  const CameraLiveFrame({
    super.key,
    required this.camera,
    required this.model,
    required this.engineShort,
    required this.onRetry,
    required this.onGallery,
    required this.onToggleLiveCount,
  });

  final CameraSessionController camera;
  final CountModel model;
  final String engineShort;
  final VoidCallback? onRetry;
  final VoidCallback onGallery;
  final VoidCallback onToggleLiveCount;

  @override
  Widget build(BuildContext context) {
    final controller = camera.controller;
    final ready = camera.cameraReady && controller != null;
    final previewReady = ready && camera.liveCountOn;
    return CameraFrameShell(
      child: Stack(
        fit: StackFit.expand,
        children: [
          if (ready)
            if (kIsWeb)
              // On the web the video element is styled with object-fit: cover,
              // so it fills the rounded frame edge-to-edge.
              controller.buildPreview()
            else
              FittedBox(
                fit: BoxFit.cover,
                child: SizedBox(
                  width: controller.value.previewSize?.height ?? 720,
                  height: controller.value.previewSize?.width ?? 1280,
                  child: CameraPreview(controller),
                ),
              )
          else
            _CameraFallback(
              model: model,
              ready: camera.cameraTried,
              issue: camera.cameraIssue,
              onRetry: camera.supportsLiveCamera ? onRetry : null,
              onGallery: onGallery,
            ),
          // Focus guide overlay — only over a live camera feed.
          IgnorePointer(
            child: CustomPaint(
              painter: CameraFocusGuidePainter(showGrid: ready),
            ),
          ),
          // Live-count markers, aligned with the cover-cropped preview.
          if (previewReady &&
              camera.liveMarkers.isNotEmpty &&
              camera.liveW > 0 &&
              camera.liveH > 0)
            Positioned.fill(
              child: IgnorePointer(
                child: CustomPaint(
                  painter: CameraLiveMarkerOverlay(
                    markers: camera.liveMarkers,
                    imageWidth: camera.liveW,
                    imageHeight: camera.liveH,
                  ),
                ),
              ),
            ),
          // Top-left status chip.
          Positioned(
            left: 12,
            top: 12,
            child: _GlassChip(
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 6,
                    height: 6,
                    decoration: BoxDecoration(
                      color: ready ? AppPalette.mint : AppPalette.amber,
                      shape: BoxShape.circle,
                    ),
                  ),
                  const SizedBox(width: 6),
                  Text(
                    _statusLabel(ready),
                    style: const TextStyle(
                      fontFamily: kBodyFont,
                      color: Colors.white,
                      fontWeight: FontWeight.w700,
                      fontSize: 11,
                    ),
                  ),
                ],
              ),
            ),
          ),
          // Top-right chip: makes the automatic torch obvious.
          if (ready &&
              camera.torchOn &&
              camera.flashMode == CameraFlashMode.auto)
            Positioned(
              right: 12,
              top: 12,
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                decoration: BoxDecoration(
                  color: AppPalette.amber.withValues(alpha: 0.92),
                  borderRadius: BorderRadius.circular(100),
                ),
                child: const Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.flash_on_rounded,
                        color: AppPalette.ink, size: 12),
                    SizedBox(width: 4),
                    Text(
                      'Auto flash · low light',
                      style: TextStyle(
                        fontFamily: kBodyFont,
                        color: AppPalette.ink,
                        fontWeight: FontWeight.w800,
                        fontSize: 10.5,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          // Bottom-left engine chip.
          Positioned(
            left: 12,
            bottom: 12,
            child: _GlassChip(
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.bolt_rounded,
                      color: AppPalette.cyan, size: 13),
                  const SizedBox(width: 4),
                  Text(
                    engineShort,
                    style: const TextStyle(
                      fontFamily: kBodyFont,
                      color: Colors.white,
                      fontWeight: FontWeight.w700,
                      fontSize: 11,
                    ),
                  ),
                ],
              ),
            ),
          ),
          // Bottom-right: Live count on/off.
          if (ready)
            Positioned(
              right: 12,
              bottom: 12,
              child: _LiveCountToggle(
                enabled: camera.liveCountOn,
                onTap: onToggleLiveCount,
              ),
            ),
          if (camera.picking)
            const Positioned.fill(child: _PickingOverlay()),
        ],
      ),
    );
  }

  String _statusLabel(bool ready) {
    if (!ready) {
      return camera.cameraIssue != null
          ? 'Camera off · photo mode'
          : 'Starting camera…';
    }
    if (!camera.liveCountOn) return 'Live · Ready to scan';
    if (camera.liveHasResult) {
      return 'Live · ${camera.liveMarkers.length} counted';
    }
    return 'Live · finding items…';
  }
}

class _GlassChip extends StatelessWidget {
  const _GlassChip({required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: Colors.black.withValues(alpha: 0.45),
        borderRadius: BorderRadius.circular(100),
        border: Border.all(color: Colors.white.withValues(alpha: 0.14)),
      ),
      child: child,
    );
  }
}

class _LiveCountToggle extends StatelessWidget {
  const _LiveCountToggle({required this.enabled, required this.onTap});
  final bool enabled;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          color: enabled
              ? AppPalette.indigo.withValues(alpha: 0.88)
              : Colors.black.withValues(alpha: 0.45),
          borderRadius: BorderRadius.circular(100),
          border: Border.all(
            color: Colors.white.withValues(alpha: enabled ? 0.28 : 0.14),
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              enabled
                  ? Icons.motion_photos_on_rounded
                  : Icons.motion_photos_off_rounded,
              color:
                  enabled ? Colors.white : Colors.white.withValues(alpha: 0.7),
              size: 13,
            ),
            const SizedBox(width: 5),
            Text(
              enabled ? 'Live count ON' : 'Live count off',
              style: TextStyle(
                fontFamily: kBodyFont,
                color:
                    enabled ? Colors.white : Colors.white.withValues(alpha: 0.75),
                fontWeight: FontWeight.w700,
                fontSize: 11,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _PickingOverlay extends StatelessWidget {
  const _PickingOverlay();

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: Colors.black.withValues(alpha: 0.52),
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: const [
            SizedBox(
              width: 30,
              height: 30,
              child: CircularProgressIndicator(
                strokeWidth: 2.8,
                valueColor: AlwaysStoppedAnimation(Colors.white),
              ),
            ),
            SizedBox(height: 12),
            Text(
              'Opening photo…',
              style: TextStyle(
                fontFamily: kBodyFont,
                color: Colors.white,
                fontWeight: FontWeight.w700,
                fontSize: 12.5,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ───────────────────────────── live fallback ─────────────────────────────

class _CameraFallback extends StatelessWidget {
  const _CameraFallback({
    required this.model,
    required this.ready,
    required this.onGallery,
    this.issue,
    this.onRetry,
  });

  final CountModel model;
  final bool ready;
  final String? issue;
  final VoidCallback? onRetry;
  final VoidCallback onGallery;

  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: StackFit.expand,
      children: [
        Image.asset(
          'assets/models/${model.id}.jpg',
          fit: BoxFit.cover,
          gaplessPlayback: true,
          filterQuality: FilterQuality.medium,
          errorBuilder: (_, _, _) => const ColoredBox(color: Color(0xFF0B1730)),
        ),
        DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              stops: const [0.0, 0.36, 0.72, 1.0],
              colors: [
                Colors.black.withValues(alpha: 0.42),
                Colors.black.withValues(alpha: 0.10),
                Colors.black.withValues(alpha: 0.48),
                Colors.black.withValues(alpha: 0.88),
              ],
            ),
          ),
        ),
        Align(
          alignment: Alignment.bottomCenter,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 44, 20, 46),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
                  decoration: BoxDecoration(
                    color: Colors.black.withValues(alpha: 0.40),
                    borderRadius: BorderRadius.circular(100),
                    border: Border.all(
                      color: Colors.white.withValues(alpha: 0.16),
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(Icons.photo_camera_rounded,
                          color: Colors.white, size: 13),
                      const SizedBox(width: 6),
                      Text(
                        !ready
                            ? 'STARTING CAMERA…'
                            : (issue == null
                                ? model.name.toUpperCase()
                                : 'CAMERA UNAVAILABLE'),
                        style: const TextStyle(
                          fontFamily: kBodyFont,
                          color: Colors.white,
                          fontWeight: FontWeight.w700,
                          fontSize: 9.5,
                          letterSpacing: 1.0,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  !ready
                      ? 'Opening your camera…'
                      : (issue == null
                          ? 'No camera here — choose a photo'
                          : 'Live camera is off'),
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontFamily: kDisplayFont,
                    color: Colors.white,
                    fontWeight: FontWeight.w700,
                    fontSize: 22,
                    height: 1.12,
                    letterSpacing: -0.7,
                  ),
                ),
                const SizedBox(height: 7),
                Text(
                  issue ??
                      'Choose a photo from your gallery and it will be counted right here.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontFamily: kBodyFont,
                    color: Colors.white.withValues(alpha: 0.72),
                    fontWeight: FontWeight.w500,
                    fontSize: 12.5,
                    height: 1.45,
                  ),
                ),
                const SizedBox(height: 16),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  alignment: WrapAlignment.center,
                  children: [
                    _FallbackButton(
                      icon: Icons.photo_library_rounded,
                      label: 'Choose photo',
                      primary: true,
                      onTap: onGallery,
                    ),
                    if (issue != null && onRetry != null)
                      _FallbackButton(
                        icon: Icons.refresh_rounded,
                        label: 'Retry camera',
                        onTap: onRetry!,
                      ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _FallbackButton extends StatelessWidget {
  const _FallbackButton({
    required this.icon,
    required this.label,
    required this.onTap,
    this.primary = false,
  });
  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final bool primary;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: primary ? Colors.white : Colors.white.withValues(alpha: 0.12),
      borderRadius: BorderRadius.circular(100),
      child: InkWell(
        borderRadius: BorderRadius.circular(100),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 9),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 15, color: primary ? AppPalette.ink : Colors.white),
              const SizedBox(width: 6),
              Text(
                label,
                style: TextStyle(
                  fontFamily: kBodyFont,
                  fontWeight: FontWeight.w700,
                  fontSize: 11.5,
                  color: primary ? AppPalette.ink : Colors.white,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
