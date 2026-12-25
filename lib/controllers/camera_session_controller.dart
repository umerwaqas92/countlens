// Copyright (c) 2026 Umer Waqas. All rights reserved.
// Author: Umer Waqas

import 'dart:async';

import 'package:camera/camera.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../models/count_model.dart';
import '../models/detection.dart';
import '../models/scan_state.dart';
import '../services/counting_service.dart';
import '../services/image_utils.dart';
import '../services/settings_controller.dart';

/// Owns the live camera lifecycle, flash / torch state and the on-device live
/// counting loop.
///
/// It has no widget/UI dependencies beyond [ChangeNotifier]: the camera screen
/// listens to it and renders the preview, while all camera and live-count
/// decisions live here.
class CameraSessionController extends ChangeNotifier {
  CameraSessionController({required CountModel model}) : _model = model;

  CountModel _model;
  final ImagePicker _picker = ImagePicker();

  // ── camera ──
  CameraController? _controller;
  List<CameraDescription> _cameras = const [];
  int _cameraIndex = 0;
  bool _cameraReady = false;
  bool _cameraTried = false;
  String? _cameraIssue;
  CameraFlashMode _flashMode = CameraFlashMode.auto;
  bool _torchOn = false;
  bool _flashSupported = false;

  // ── live count (on-device, while framing) ──
  bool _liveCountOn = true;
  bool _liveBusy = false;
  Timer? _liveTimer;
  int _liveToken = 0;
  List<Detection> _liveMarkers = const [];
  int _liveW = 0;
  int _liveH = 0;
  bool _liveHasResult = false;

  // ── session / capture ──
  bool _liveActive = true;
  bool _picking = false;
  bool _disposed = false;

  CameraController? get controller => _controller;
  List<CameraDescription> get cameras => _cameras;
  int get cameraIndex => _cameraIndex;
  bool get cameraReady => _cameraReady;
  bool get cameraTried => _cameraTried;
  String? get cameraIssue => _cameraIssue;
  CameraFlashMode get flashMode => _flashMode;
  bool get torchOn => _torchOn;
  bool get flashSupported => _flashSupported;

  bool get liveCountOn => _liveCountOn;
  List<Detection> get liveMarkers => _liveMarkers;
  int get liveW => _liveW;
  int get liveH => _liveH;
  bool get liveHasResult => _liveHasResult;

  bool get picking => _picking;
  bool get canFlip => _cameras.length > 1;

  /// Live inline preview works on Android/iOS and on the web (webcams and
  /// phone cameras via getUserMedia).
  bool get supportsLiveCamera =>
      kIsWeb ||
      defaultTargetPlatform == TargetPlatform.android ||
      defaultTargetPlatform == TargetPlatform.iOS;

  /// Browsers only allow camera access in a secure context (HTTPS or
  /// localhost). A LAN address over plain HTTP cannot open the camera.
  bool get isWebInsecure =>
      kIsWeb &&
      !(Uri.base.scheme == 'https' ||
          Uri.base.host == 'localhost' ||
          Uri.base.host == '127.0.0.1');

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  /// Starts the camera when the platform supports a live preview. On desktop
  /// and unsupported browsers the screen falls back to the photo picker.
  Future<void> initialize() async {
    if (supportsLiveCamera) {
      await _initCamera();
    } else {
      _cameraTried = true;
      _notify();
    }
  }

  @override
  void dispose() {
    _disposed = true;
    _stopLiveLoop();
    _controller?.dispose();
    _controller = null;
    super.dispose();
  }

  /// Keeps the next count in sync when the user switches the counting preset.
  void selectModel(CountModel model) {
    _model = model;
    _restartLiveLoop(clearMarkers: true);
    _notify();
  }

  // ───────────────────────────── camera setup ─────────────────────────────

  Future<void> _initCamera({int? preferredIndex}) async {
    if (!supportsLiveCamera) return;
    try {
      final cameras = await availableCameras();
      if (_disposed || !_liveActive) return;
      if (cameras.isEmpty) {
        _cameraTried = true;
        _cameraReady = false;
        _cameraIssue = 'No camera was found on this device.';
        _notify();
        return;
      }
      var index = preferredIndex ?? 0;
      if (preferredIndex == null) {
        final backIdx = cameras.indexWhere(
          (c) => c.lensDirection == CameraLensDirection.back,
        );
        if (backIdx >= 0) index = backIdx;
      }
      index = index.clamp(0, cameras.length - 1);
      final controller = CameraController(
        cameras[index],
        ResolutionPreset.high,
        enableAudio: false,
        imageFormatGroup:
            kIsWeb ? ImageFormatGroup.unknown : ImageFormatGroup.jpeg,
      );
      await controller.initialize();
      if (_disposed || !_liveActive) {
        await controller.dispose();
        return;
      }
      final stale = _controller;
      if (stale != null) {
        try {
          await stale.dispose();
        } catch (_) {}
      }
      var flashOk = false;
      if (!kIsWeb) {
        try {
          await controller.setFlashMode(FlashMode.off);
          flashOk = true;
        } catch (_) {
          flashOk = false;
        }
      }
      if (_disposed) {
        await controller.dispose();
        return;
      }
      _controller = controller;
      _cameras = cameras;
      _cameraIndex = index;
      _cameraReady = true;
      _cameraTried = true;
      _flashSupported = flashOk;
      _cameraIssue = null;
      _torchOn = false;
      _notify();
      _restartLiveLoop(clearMarkers: true);
    } catch (e) {
      if (_disposed) return;
      _cameraTried = true;
      _cameraReady = false;
      _controller = null;
      _cameraIssue = _describeCameraError(e);
      _notify();
    }
  }

  String _describeCameraError(Object e) {
    if (kIsWeb) {
      if (isWebInsecure) {
        return 'Your browser only allows the live camera on HTTPS or localhost. Open the secure (https) link, or choose a photo below.';
      }
      final raw =
          e is CameraException ? '${e.code} ${e.description ?? ''}' : '$e';
      final lower = raw.toLowerCase();
      if (lower.contains('notallowed') ||
          lower.contains('permission') ||
          lower.contains('denied')) {
        return 'Camera permission was blocked. Allow camera access in your browser, then tap Retry.';
      }
      if (lower.contains('notfound') || lower.contains('no camera')) {
        return 'No camera was found on this device. You can still choose a photo below.';
      }
      if (lower.contains('notreadable') || lower.contains('trackstarterror')) {
        return 'The camera is busy in another app or tab. Close it and tap Retry.';
      }
      return 'Could not start the live camera. Tap Retry, or choose a photo below.';
    }
    return 'Could not start the camera. Tap Retry, or choose a photo below.';
  }

  /// Pauses the camera when the app goes to the background and reopens it when
  /// the user comes back to the live viewfinder.
  void handleAppLifecycleState(AppLifecycleState state) {
    if (!supportsLiveCamera) return;
    if (state == AppLifecycleState.inactive ||
        state == AppLifecycleState.paused ||
        state == AppLifecycleState.detached) {
      _stopLiveLoop();
      final controller = _controller;
      _controller = null;
      if (controller != null) {
        try {
          controller.dispose();
        } catch (_) {}
      }
      if (!_disposed && _cameraReady) {
        _cameraReady = false;
        _notify();
      }
    } else if (state == AppLifecycleState.resumed) {
      if (_liveActive && _controller == null) {
        _initCamera(preferredIndex: _cameraIndex);
      }
    }
  }

  Future<void> retryCamera() async {
    if (!supportsLiveCamera) return;
    _stopLiveLoop();
    final old = _controller;
    _controller = null;
    _cameraReady = false;
    _cameraTried = false;
    _cameraIssue = null;
    _notify();
    if (old != null) {
      try {
        await old.dispose();
      } catch (_) {}
    }
    await _initCamera(preferredIndex: _cameraIndex);
  }

  Future<void> flipCamera() async {
    if (_cameras.length < 2 || !_liveActive) return;
    _stopLiveLoop();
    final next = (_cameraIndex + 1) % _cameras.length;
    final old = _controller;
    _controller = null;
    _cameraReady = false;
    _cameraTried = false;
    _flashSupported = false;
    _cameraIssue = null;
    _torchOn = false;
    _liveMarkers = const [];
    _liveHasResult = false;
    _notify();
    if (old != null) {
      try {
        await old.dispose();
      } catch (_) {}
    }
    await _initCamera(preferredIndex: next);
  }

  /// Cycles Auto → On → Off. Returns a short status message for the UI.
  Future<String?> cycleFlash() async {
    if (!_cameraReady || !_flashSupported) return null;
    final next = switch (_flashMode) {
      CameraFlashMode.auto => CameraFlashMode.on,
      CameraFlashMode.on => CameraFlashMode.off,
      CameraFlashMode.off => CameraFlashMode.auto,
    };
    _flashMode = next;
    _notify();
    await _applyTorch(next == CameraFlashMode.on);
    return switch (next) {
      CameraFlashMode.auto => 'Flash: Auto — turns on by itself in low light',
      CameraFlashMode.on => 'Flash: On',
      CameraFlashMode.off => 'Flash: Off',
    };
  }

  // ───────────────────────────── live count & auto flash ─────────────────────────────

  Future<void> _applyTorch(bool on) async {
    final controller = _controller;
    if (controller == null || !_cameraReady || !_flashSupported) return;
    if (_torchOn == on) return;
    try {
      await controller.setFlashMode(on ? FlashMode.torch : FlashMode.off);
      if (_disposed) return;
      _torchOn = on;
      _notify();
    } catch (_) {
      if (_disposed) return;
      _flashSupported = false;
      _torchOn = false;
      _notify();
    }
  }

  /// Auto flash: switches the torch on when the scene is dark. It then stays
  /// on for the rest of this live session so brightness cannot flicker.
  void _updateAutoTorch(int luma) {
    if (!_flashSupported) return;
    switch (_flashMode) {
      case CameraFlashMode.on:
        _applyTorch(true);
      case CameraFlashMode.off:
        _applyTorch(false);
      case CameraFlashMode.auto:
        if (!_torchOn && luma < 64) _applyTorch(true);
    }
  }

  bool get _canRunLiveLoop =>
      !_disposed && _liveActive && _cameraReady && _controller != null;

  void _stopLiveLoop() {
    _liveTimer?.cancel();
    _liveTimer = null;
    _liveToken++;
  }

  /// (Re)starts the live loop. Each tick grabs a small frame, measures its
  /// brightness (for auto flash) and — while Live count is on — refreshes the
  /// markers over the viewfinder using the fast on-device engine.
  void _restartLiveLoop({bool clearMarkers = false}) {
    _liveTimer?.cancel();
    _liveTimer = null;
    final token = ++_liveToken;
    if ((clearMarkers || !_liveCountOn) &&
        (_liveMarkers.isNotEmpty || _liveHasResult) &&
        !_disposed) {
      _liveMarkers = const [];
      _liveHasResult = false;
      _liveW = 0;
      _liveH = 0;
      _notify();
    }
    if (!_canRunLiveLoop) return;
    _liveTimer =
        Timer(const Duration(milliseconds: 550), () => _liveTick(token));
  }

  Future<void> _liveTick(int token) async {
    if (token != _liveToken) return;
    final controller = _controller;
    if (_disposed || !_liveActive || !_cameraReady || controller == null) {
      return;
    }
    if (_picking || _liveBusy) {
      _liveTimer =
          Timer(const Duration(milliseconds: 300), () => _liveTick(token));
      return;
    }
    _liveBusy = true;
    try {
      final file = await controller.takePicture();
      final raw = await file.readAsBytes();
      if (_disposed || token != _liveToken) return;
      final model = _model;
      final prepared = await prepareImage(raw, maxSide: 512, quality: 74);
      if (_disposed || token != _liveToken) return;
      final luma = await averageLuminance(prepared.bytes);
      if (_disposed || token != _liveToken) return;
      _updateAutoTorch(luma);
      if (!_liveCountOn) return;
      final run = await CountingService.run(CountRequest(
        bytes: prepared.bytes,
        model: model,
        engine: CountingEngine.smart,
        apiKey: '',
        crop: const Rect.fromLTRB(0, 0, 1, 1),
        masks: const [],
      ));
      if (_disposed || token != _liveToken || !_liveActive) return;
      _liveMarkers = List<Detection>.from(run.outcome.detections);
      _liveW = run.imageWidth;
      _liveH = run.imageHeight;
      _liveHasResult = true;
      _notify();
    } catch (_) {
      // A dropped frame is harmless — the loop simply tries again.
    } finally {
      _liveBusy = false;
      if (!_disposed && token == _liveToken && _liveActive) {
        _liveTimer = Timer(
          const Duration(milliseconds: 120),
          () => _liveTick(token),
        );
      }
    }
  }

  /// Waits until an in-flight live frame finishes so the camera is free for a
  /// full-resolution capture.
  Future<void> waitLiveIdle() async {
    var waited = 0;
    while (_liveBusy && waited < 4000) {
      await Future<void>.delayed(const Duration(milliseconds: 25));
      waited += 25;
    }
  }

  void toggleLiveCount() {
    if (!_liveActive) return;
    _liveCountOn = !_liveCountOn;
    _liveMarkers = const [];
    _liveHasResult = false;
    _notify();
    _restartLiveLoop();
  }

  // ───────────────────────────── capture / session transitions ─────────────────────────────

  /// Stops the live viewfinder before a count: pauses the preview and turns
  /// the torch off.
  Future<void> prepareForCount() async {
    _liveActive = false;
    _stopLiveLoop();
    await _applyTorch(false);
    final controller = _controller;
    if (controller != null && _cameraReady) {
      try {
        await controller.pausePreview();
      } catch (_) {}
    }
  }

  /// Returns to the live viewfinder after a count is finished or cancelled.
  Future<void> resumeLive() async {
    _liveActive = true;
    final controller = _controller;
    if (controller == null) {
      if (supportsLiveCamera) {
        await _initCamera(preferredIndex: _cameraIndex);
      }
      return;
    }
    try {
      await controller.resumePreview();
      _restartLiveLoop(clearMarkers: true);
    } catch (_) {
      if (supportsLiveCamera && !_disposed) {
        await _initCamera(preferredIndex: _cameraIndex);
      }
    }
  }

  /// Takes a photo with the live camera. Throws on camera errors so the screen
  /// can show a retry message.
  Future<Uint8List?> capture() async {
    if (_picking) return null;
    final controller = _controller;
    if (controller != null && _cameraReady) {
      _stopLiveLoop();
      await waitLiveIdle();
      if (_disposed) return null;
      _picking = true;
      _notify();
      try {
        final file = await controller.takePicture();
        final bytes = await file.readAsBytes();
        if (_disposed) return null;
        _picking = false;
        _notify();
        return bytes;
      } catch (_) {
        if (!_disposed) {
          _picking = false;
          _restartLiveLoop();
          _notify();
        }
        rethrow;
      }
    }
    return pickFromSource(ImageSource.camera);
  }

  /// Opens the system photo picker / camera picker and returns the selected
  /// image bytes. Returns null when the user cancels.
  Future<Uint8List?> pickFromSource(ImageSource source) async {
    if (_picking) return null;
    _stopLiveLoop();
    await waitLiveIdle();
    if (_disposed) return null;
    _picking = true;
    _notify();
    try {
      final file = await _picker.pickImage(
        source: source,
        maxWidth: 2048,
        maxHeight: 2048,
        imageQuality: 92,
      );
      if (_disposed) return null;
      _picking = false;
      _notify();
      if (file == null) {
        _restartLiveLoop();
        return null;
      }
      final bytes = await file.readAsBytes();
      if (_disposed) return null;
      return bytes;
    } catch (_) {
      if (!_disposed) {
        _picking = false;
        _restartLiveLoop();
        _notify();
      }
      rethrow;
    }
  }
}
