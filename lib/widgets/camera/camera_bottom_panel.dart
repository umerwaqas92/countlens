// Copyright (c) 2026 Umer Waqas. All rights reserved.
// Author: Umer Waqas

import 'package:flutter/material.dart';

import '../../controllers/count_session_controller.dart';
import '../../models/scan_state.dart';
import '../../theme/app_theme.dart';
import '../count_result_ui.dart';
import '../scan_tips.dart';
import '../ui_kit.dart';

/// Bottom area of the camera screen: shutter + gallery/flip controls while
/// live, a short status while counting, and the editable result panel when
/// done.
class CameraBottomPanel extends StatelessWidget {
  const CameraBottomPanel({
    super.key,
    required this.session,
    required this.canFlip,
    required this.picking,
    required this.onGallery,
    required this.onCapture,
    required this.onFlip,
    required this.onNotes,
    required this.onRetake,
    required this.onShare,
    required this.onSave,
  });

  final CountSessionController session;
  final bool canFlip;
  final bool picking;
  final VoidCallback onGallery;
  final VoidCallback onCapture;
  final VoidCallback onFlip;
  final VoidCallback onNotes;
  final VoidCallback onRetake;
  final VoidCallback onShare;
  final VoidCallback onSave;

  @override
  Widget build(BuildContext context) {
    if (session.stage == ScanStage.result) {
      return CountResultPanel(
        count: session.count,
        aiCount: session.aiCount,
        manualCount: session.manualCount,
        summary: session.summary,
        company: session.company,
        note: session.note,
        hasSavedRecord: session.savedRecord != null,
        savedClean: session.savedRecord != null && !session.dirty,
        saving: session.saving,
        sharing: session.sharing,
        hasNotes: session.hasNotes,
        retakeLabel: 'Retake',
        onNotes: onNotes,
        onRetake: onRetake,
        onShare: onShare,
        onSave: onSave,
      );
    }

    final bottomInset = MediaQuery.of(context).padding.bottom;
    if (session.stage == ScanStage.counting) {
      return Padding(
        padding: EdgeInsets.fromLTRB(30, 2, 30, 18 + bottomInset),
        child: Text(
          'Analysing your photo — tap back to cancel',
          textAlign: TextAlign.center,
          style: TextStyle(
            fontFamily: kBodyFont,
            color: Colors.white.withValues(alpha: 0.55),
            fontWeight: FontWeight.w500,
            fontSize: 12,
          ),
        ),
      );
    }

    return Padding(
      padding: EdgeInsets.fromLTRB(30, 2, 30, 14 + bottomInset),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              GlassIconButton(
                icon: Icons.photo_library_rounded,
                size: 54,
                onDark: true,
                tooltip: 'Choose from gallery',
                onTap: picking ? null : onGallery,
              ),
              CameraShutterButton(onTap: onCapture),
              if (canFlip)
                GlassIconButton(
                  icon: Icons.flip_camera_ios_rounded,
                  size: 54,
                  onDark: true,
                  tooltip: 'Flip camera',
                  onTap: onFlip,
                )
              else
                const SizedBox(width: 54, height: 54),
            ],
          ),
          const SizedBox(height: 12),
          const ScanTipTicker(),
        ],
      ),
    );
  }
}

/// Large circular shutter button with a subtle press animation.
class CameraShutterButton extends StatefulWidget {
  const CameraShutterButton({super.key, required this.onTap});
  final VoidCallback onTap;

  @override
  State<CameraShutterButton> createState() => _CameraShutterButtonState();
}

class _CameraShutterButtonState extends State<CameraShutterButton> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTapDown: (_) => setState(() => _pressed = true),
      onTapCancel: () => setState(() => _pressed = false),
      onTapUp: (_) {
        setState(() => _pressed = false);
        widget.onTap();
      },
      child: AnimatedScale(
        scale: _pressed ? 0.92 : 1.0,
        duration: const Duration(milliseconds: 110),
        child: Container(
          width: 84,
          height: 84,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: Colors.white.withValues(alpha: 0.10),
            border: Border.all(color: Colors.white, width: 3),
            boxShadow: [
              BoxShadow(
                color: AppPalette.indigo.withValues(alpha: 0.45),
                blurRadius: 26,
                offset: const Offset(0, 8),
              ),
            ],
          ),
          alignment: Alignment.center,
          child: Container(
            width: 64,
            height: 64,
            decoration: const BoxDecoration(
              shape: BoxShape.circle,
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [Colors.white, Color(0xFFDCE7FF)],
              ),
            ),
            alignment: Alignment.center,
            child: const Icon(
              Icons.center_focus_strong_rounded,
              color: AppPalette.ink,
              size: 25,
            ),
          ),
        ),
      ),
    );
  }
}
