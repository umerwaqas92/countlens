// Copyright (c) 2026 Umer Waqas. All rights reserved.
// Author: Umer Waqas

import 'package:flutter/material.dart';

import '../../controllers/camera_session_controller.dart';
import '../../controllers/count_session_controller.dart';
import '../../models/count_model.dart';
import '../../models/scan_state.dart';
import '../../theme/app_theme.dart';
import '../ui_kit.dart';

/// Top bar of the camera screen: live model / flash controls, or the
/// counting / result title with back and reset actions.
class CameraHeader extends StatelessWidget {
  const CameraHeader({
    super.key,
    required this.camera,
    required this.session,
    required this.engineShort,
    required this.onClose,
    required this.onPickModel,
    required this.onCycleFlash,
    required this.onBack,
    required this.onResetToAi,
  });

  final CameraSessionController camera;
  final CountSessionController session;
  final String engineShort;
  final VoidCallback onClose;
  final VoidCallback onPickModel;
  final VoidCallback onCycleFlash;
  final VoidCallback onBack;
  final VoidCallback onResetToAi;

  @override
  Widget build(BuildContext context) {
    if (session.stage == ScanStage.live) return _buildLive(context);
    return _buildCapture(context);
  }

  Widget _buildLive(BuildContext context) {
    final flashReady = camera.cameraReady && camera.flashSupported;
    final torchActive =
        camera.torchOn || camera.flashMode == CameraFlashMode.on;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 6),
      child: Row(
        children: [
          GlassIconButton(
            icon: Icons.close_rounded,
            size: 44,
            onDark: true,
            tooltip: 'Close camera',
            onTap: onClose,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Center(
              child: CameraModelPill(
                model: session.model,
                engineName: engineShort,
                onTap: onPickModel,
              ),
            ),
          ),
          const SizedBox(width: 10),
          GlassIconButton(
            icon: switch (camera.flashMode) {
              CameraFlashMode.auto => Icons.flash_auto_rounded,
              CameraFlashMode.on => Icons.flash_on_rounded,
              CameraFlashMode.off => Icons.flash_off_rounded,
            },
            size: 44,
            onDark: true,
            tooltip: switch (camera.flashMode) {
              CameraFlashMode.auto => 'Flash: Auto (on in low light)',
              CameraFlashMode.on => 'Flash: On',
              CameraFlashMode.off => 'Flash: Off',
            },
            iconColor: !flashReady
                ? Colors.white.withValues(alpha: 0.35)
                : (torchActive ? AppPalette.amber : Colors.white),
            onTap: flashReady ? onCycleFlash : null,
          ),
        ],
      ),
    );
  }

  Widget _buildCapture(BuildContext context) {
    final counting = session.stage == ScanStage.counting;
    final title = counting ? 'Counting…' : session.model.name;
    final subtitle = counting
        ? '${session.model.name} · $engineShort'
        : '${session.engine} · tap markers to edit';
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 6),
      child: Row(
        children: [
          GlassIconButton(
            icon: Icons.arrow_back_rounded,
            size: 44,
            onDark: true,
            tooltip: counting ? 'Cancel' : 'Back to camera',
            onTap: onBack,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontFamily: kDisplayFont,
                    color: Colors.white,
                    fontWeight: FontWeight.w700,
                    fontSize: 19,
                    letterSpacing: -0.4,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontFamily: kBodyFont,
                    color: Colors.white.withValues(alpha: 0.58),
                    fontWeight: FontWeight.w500,
                    fontSize: 11.5,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 10),
          if (!counting)
            GlassIconButton(
              icon: Icons.restart_alt_rounded,
              size: 44,
              onDark: true,
              tooltip: 'Reset to AI result',
              iconColor: session.canReset
                  ? Colors.white
                  : Colors.white.withValues(alpha: 0.30),
              onTap: session.canReset ? onResetToAi : null,
            )
          else
            const SizedBox(width: 44),
        ],
      ),
    );
  }
}

/// Compact pill that shows the active counting preset and opens the picker.
class CameraModelPill extends StatelessWidget {
  const CameraModelPill({
    super.key,
    required this.model,
    required this.engineName,
    required this.onTap,
  });

  final CountModel model;
  final String engineName;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        constraints: const BoxConstraints(maxWidth: 240),
        padding: const EdgeInsets.fromLTRB(6, 6, 10, 6),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.10),
          borderRadius: BorderRadius.circular(100),
          border: Border.all(color: Colors.white.withValues(alpha: 0.16)),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            ClipOval(
              child: Image.asset(
                'assets/models/${model.id}.jpg',
                width: 32,
                height: 32,
                fit: BoxFit.cover,
                gaplessPlayback: true,
                errorBuilder: (_, _, _) => Container(
                  width: 32,
                  height: 32,
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [model.colorA, model.colorB],
                    ),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(model.icon, color: Colors.white, size: 16),
                ),
              ),
            ),
            const SizedBox(width: 9),
            Flexible(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    model.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontFamily: kBodyFont,
                      color: Colors.white,
                      fontWeight: FontWeight.w700,
                      fontSize: 13,
                      letterSpacing: -0.1,
                      height: 1.15,
                    ),
                  ),
                  Text(
                    engineName,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontFamily: kBodyFont,
                      color: Colors.white.withValues(alpha: 0.58),
                      fontWeight: FontWeight.w500,
                      fontSize: 10,
                      height: 1.2,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 4),
            Icon(
              Icons.keyboard_arrow_down_rounded,
              color: Colors.white.withValues(alpha: 0.7),
              size: 19,
            ),
          ],
        ),
      ),
    );
  }
}
