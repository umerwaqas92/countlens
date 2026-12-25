// Copyright (c) 2026 Umer Waqas. All rights reserved.
// Author: Umer Waqas

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';

import '../controllers/camera_session_controller.dart';
import '../controllers/count_session_controller.dart';
import '../models/count_model.dart';
import '../models/scan_state.dart';
import '../services/history_controller.dart';
import '../services/settings_controller.dart';
import '../widgets/camera/camera_bottom_panel.dart';
import '../widgets/camera/camera_header.dart';
import '../widgets/camera/camera_live_frame.dart';
import '../widgets/camera/camera_overlays.dart';
import '../widgets/camera/camera_result_frame.dart';
import '../widgets/camera/camera_stage_body.dart';
import '../widgets/count_result_ui.dart' show showCountNotesSheet;
import 'model_picker.dart';

/// Single-screen scanning experience:
/// live camera → capture / gallery → count in place → review, save & share.
///
/// The screen only coordinates UI and navigation. Camera/live-count logic lives
/// in [CameraSessionController], while counting, markers and reports live in
/// [CountSessionController].
class CameraScreen extends StatefulWidget {
  const CameraScreen({super.key, required this.model});

  final CountModel model;

  @override
  State<CameraScreen> createState() => _CameraScreenState();
}

class _CameraScreenState extends State<CameraScreen>
    with WidgetsBindingObserver {
  late final CameraSessionController _camera;
  late final CountSessionController _session;
  final TransformationController _zoom = TransformationController();

  @override
  void initState() {
    super.initState();
    _camera = CameraSessionController(model: widget.model);
    _session = CountSessionController(
      model: widget.model,
      settings: context.read<SettingsController>(),
      history: context.read<HistoryController>(),
    );
    WidgetsBinding.instance.addObserver(this);
    unawaited(_camera.initialize());
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _camera.dispose();
    _session.dispose();
    _zoom.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    _camera.handleAppLifecycleState(state);
  }

  void _showSnack(String message, {Duration duration = const Duration(seconds: 4)}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(
        content: Text(message),
        duration: duration,
      ));
  }

  // ───────────────────────────── actions ─────────────────────────────

  Future<void> _handleCapture() async {
    if (_camera.picking || _session.stage != ScanStage.live) return;
    final hasLiveCamera = _camera.cameraReady && _camera.controller != null;
    if (!hasLiveCamera) {
      await _pickPhoto(ImageSource.camera);
      return;
    }
    HapticFeedback.mediumImpact();
    Uint8List? bytes;
    try {
      bytes = await _camera.capture();
    } catch (_) {
      _showSnack('Could not take the photo. Try choosing one from your gallery.');
      return;
    }
    if (bytes == null || !mounted) return;
    await _runCount(bytes);
  }

  Future<void> _pickPhoto(ImageSource source) async {
    if (_camera.picking || _session.stage != ScanStage.live) return;
    HapticFeedback.selectionClick();
    Uint8List? bytes;
    try {
      bytes = await _camera.pickFromSource(source);
    } catch (_) {
      _showSnack('Could not open that photo. Please try again.');
      return;
    }
    if (bytes == null || !mounted) return;
    await _runCount(bytes);
  }

  Future<void> _runCount(Uint8List bytes) async {
    if (!mounted) return;
    _zoom.value = Matrix4.identity();
    HapticFeedback.selectionClick();
    await _camera.prepareForCount();
    if (!mounted) return;
    final error = await _session.startCount(bytes);
    if (!mounted) return;
    if (error != null) {
      _showSnack(error);
      await _camera.resumeLive();
    } else if (_session.stage == ScanStage.result) {
      HapticFeedback.mediumImpact();
    }
  }

  void _handleBackToLive() {
    if (_session.stage == ScanStage.live) return;
    _zoom.value = Matrix4.identity();
    _session.backToLive();
    HapticFeedback.selectionClick();
    unawaited(_camera.resumeLive());
  }

  Future<void> _handlePickModel() async {
    if (_session.stage != ScanStage.live) return;
    final picked = await showModelPickerSheet(
      context,
      selectedId: _session.model.id,
      title: 'Switch counting model',
    );
    if (picked == null || !mounted) return;
    _session.setModel(picked);
    _camera.selectModel(picked);
    unawaited(context.read<SettingsController>().setLastModel(picked.id));
  }

  Future<void> _handleCycleFlash() async {
    HapticFeedback.selectionClick();
    final message = await _camera.cycleFlash();
    if (message != null) {
      _showSnack(message, duration: const Duration(seconds: 2));
    }
  }

  void _handleFlipCamera() {
    HapticFeedback.selectionClick();
    unawaited(_camera.flipCamera());
  }

  void _handleRetryCamera() {
    HapticFeedback.selectionClick();
    unawaited(_camera.retryCamera());
  }

  void _handleToggleLiveCount() {
    HapticFeedback.selectionClick();
    _camera.toggleLiveCount();
  }

  Future<void> _handleOpenNotes() async {
    _session.dismissHint();
    final result = await showCountNotesSheet(
      context,
      count: _session.count,
      initialLength: _session.unitLengthMeters,
      initialCompany: _session.company,
      initialNote: _session.note,
    );
    if (result == null || !mounted) return;
    _session.applyNotes(result);
  }

  Future<void> _handleSave() async {
    final message = await _session.save();
    if (message == null) return;
    _showSnack(
      message,
      duration: message.startsWith('Saved')
          ? const Duration(seconds: 2)
          : const Duration(seconds: 4),
    );
  }

  Future<void> _handleShare() async {
    final message = await _session.share();
    if (message != null) _showSnack(message);
  }

  // ───────────────────────────── UI ─────────────────────────────

  @override
  Widget build(BuildContext context) {
    final settings = context.watch<SettingsController>();
    final useGemini = settings.engine == CountingEngine.gemini;
    final engineShort = useGemini ? 'AI Vision' : 'Smart Count';

    return AnimatedBuilder(
      animation: Listenable.merge([_camera, _session]),
      builder: (context, _) => _buildScreen(engineShort),
    );
  }

  Widget _buildScreen(String engineShort) {
    final session = _session;
    final camera = _camera;
    final stage = session.stage;
    final isLive = stage == ScanStage.live;
    final shot = session.shotBytes;
    final model = session.model;

    return Scaffold(
      backgroundColor: const Color(0xFF060B16),
      body: Stack(
        children: [
          // Ambient soft-focus backdrop: the captured photo while counting /
          // reviewing, or the selected model's real photo while framing a shot
          // (decoded tiny and upscaled for a cheap, smooth blur).
          Positioned.fill(
            child: shot != null && !isLive
                ? Image.memory(
                    shot,
                    fit: BoxFit.cover,
                    cacheWidth: 24,
                    gaplessPlayback: true,
                    filterQuality: FilterQuality.medium,
                  )
                : Image.asset(
                    'assets/models/${model.id}.jpg',
                    fit: BoxFit.cover,
                    cacheWidth: 48,
                    gaplessPlayback: true,
                    filterQuality: FilterQuality.medium,
                    errorBuilder: (_, _, _) => const ColoredBox(
                      color: Color(0xFF060B16),
                    ),
                  ),
          ),
          const Positioned.fill(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  stops: [0.0, 0.16, 0.36, 0.74, 1.0],
                  colors: [
                    Color(0xE0060B16),
                    Color(0xA6060B16),
                    Color(0x80060B16),
                    Color(0x8F060B16),
                    Color(0xF2060B16),
                  ],
                ),
              ),
            ),
          ),
          SafeArea(
            bottom: false,
            child: Column(
              children: [
                CameraHeader(
                  camera: camera,
                  session: session,
                  engineShort: engineShort,
                  onClose: () => Navigator.of(context).maybePop(),
                  onPickModel: _handlePickModel,
                  onCycleFlash: _handleCycleFlash,
                  onBack: _handleBackToLive,
                  onResetToAi: session.resetToAi,
                ),
                if (stage == ScanStage.result && session.notice != null)
                  CameraNoticeBanner(message: session.notice!),
                if (stage == ScanStage.result)
                  // Fixed-height slot: the photo stays put when the hint hides.
                  SizedBox(
                    height: 44,
                    child: Center(
                      child: (session.showHint || session.markers.isEmpty)
                          ? CameraStageHintPill(
                              text: session.markers.isEmpty
                                  ? 'No clear items found — tap to add markers, or retake on a plain background in good light'
                                  : 'Tap photo to add · tap a marker to remove',
                              onClose: session.markers.isEmpty
                                  ? null
                                  : session.dismissHint,
                            )
                          : const SizedBox.shrink(),
                    ),
                  ),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 10),
                    child: CameraStageBody(
                      live: isLive,
                      shotWidth: session.shotW.toDouble(),
                      shotHeight: session.shotH.toDouble(),
                      liveFrame: CameraLiveFrame(
                        camera: camera,
                        model: model,
                        engineShort: engineShort,
                        onRetry: camera.supportsLiveCamera
                            ? _handleRetryCamera
                            : null,
                        onGallery: () => _pickPhoto(ImageSource.gallery),
                        onToggleLiveCount: _handleToggleLiveCount,
                      ),
                      resultFrame: shot == null
                          ? const SizedBox.shrink()
                          : CameraResultFrame(
                              bytes: shot,
                              counting: stage == ScanStage.counting,
                              markers: session.markers,
                              model: model,
                              zoom: _zoom,
                              onTap: session.handleTap,
                            ),
                    ),
                  ),
                ),
                CameraBottomPanel(
                  session: session,
                  canFlip: camera.canFlip,
                  picking: camera.picking,
                  onGallery: () => _pickPhoto(ImageSource.gallery),
                  onCapture: _handleCapture,
                  onFlip: _handleFlipCamera,
                  onNotes: _handleOpenNotes,
                  onRetake: _handleBackToLive,
                  onShare: _handleShare,
                  onSave: _handleSave,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
