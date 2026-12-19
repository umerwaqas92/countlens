// Copyright (c) 2026 Umer Waqas. All rights reserved.
// Author: Umer Waqas

import 'dart:async';
import 'dart:math' as math;

import 'package:camera/camera.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';
import 'package:share_plus/share_plus.dart';

import '../models/count_model.dart';
import '../models/count_record.dart';
import '../models/detection.dart';
import '../services/counting_service.dart';
import '../services/history_controller.dart';
import '../services/image_utils.dart';
import '../services/settings_controller.dart';
import '../theme/app_theme.dart';
import '../widgets/count_result_ui.dart';
import '../widgets/marker_painter.dart';
import '../widgets/scan_tips.dart';
import '../widgets/ui_kit.dart';
import 'model_picker.dart';

/// Single-screen scanning experience:
/// live camera → capture / gallery → count in place → review, save & share —
/// everything happens on this one screen with no extra steps.
class CameraScreen extends StatefulWidget {
  const CameraScreen({super.key, required this.model});

  final CountModel model;

  @override
  State<CameraScreen> createState() => _CameraScreenState();
}

enum _Stage { live, counting, result }

/// Flash button cycles Auto → On → Off. Auto lights the torch by itself in
/// low light so photos taken in the dark still count well.
enum _FlashPref { auto, on, off }

class _CameraScreenState extends State<CameraScreen> with WidgetsBindingObserver {
  late CountModel _model;
  final ImagePicker _picker = ImagePicker();
  final TransformationController _zoom = TransformationController();

  // ── camera ──
  CameraController? _controller;
  List<CameraDescription> _cameras = const [];
  int _cameraIndex = 0;
  bool _cameraReady = false;
  bool _cameraTried = false;
  String? _cameraIssue;
  _FlashPref _flashPref = _FlashPref.auto;
  bool _torchOn = false;
  bool _flashSupported = false;

  // ── live count (on-device, while framing) ──
  bool _liveCountOn = true;
  bool _liveBusy = false;
  Timer? _liveTimer;
  int _liveToken = 0;
  List<Detection> _liveMarkers = [];
  int _liveW = 0;
  int _liveH = 0;
  bool _liveHasResult = false;

  // ── flow ──
  _Stage _stage = _Stage.live;
  bool _picking = false;
  int _runToken = 0;

  // ── in-place result state ──
  Uint8List? _shotBytes;
  int _shotW = 4;
  int _shotH = 3;
  List<Detection> _markers = [];
  List<Detection> _originalAi = [];
  String _engine = CountingService.smartName;
  String? _notice;
  double? _unitLength;
  String _company = '';
  String _note = '';
  CountRecord? _savedRecord;
  bool _dirty = false;
  bool _saving = false;
  bool _sharing = false;
  bool _showHint = true;
  Timer? _hintTimer;

  /// Live inline preview works on Android/iOS and on the web (webcams and
  /// phone cameras via getUserMedia).
  bool get _supportsLiveCamera =>
      kIsWeb ||
      defaultTargetPlatform == TargetPlatform.android ||
      defaultTargetPlatform == TargetPlatform.iOS;

  /// Browsers only allow camera access in a secure context (HTTPS or
  /// localhost). A LAN address over plain HTTP cannot open the camera.
  bool get _isWebInsecure =>
      kIsWeb &&
      !(Uri.base.scheme == 'https' ||
          Uri.base.host == 'localhost' ||
          Uri.base.host == '127.0.0.1');

  @override
  void initState() {
    super.initState();
    _model = widget.model;
    WidgetsBinding.instance.addObserver(this);
    if (_supportsLiveCamera) {
      _initCamera();
    } else {
      _cameraTried = true;
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _hintTimer?.cancel();
    _stopLiveLoop();
    _controller?.dispose();
    _zoom.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (!_supportsLiveCamera) return;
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
      if (mounted && _cameraReady) {
        setState(() => _cameraReady = false);
      }
    } else if (state == AppLifecycleState.resumed) {
      if (_stage == _Stage.live && _controller == null) {
        _initCamera(preferredIndex: _cameraIndex);
      }
    }
  }

  // ───────────────────────────── camera setup ─────────────────────────────

  Future<void> _initCamera({int? preferredIndex}) async {
    if (!_supportsLiveCamera) return;
    try {
      final cameras = await availableCameras();
      if (!mounted) return;
      if (_stage != _Stage.live) return;
      if (cameras.isEmpty) {
        setState(() {
          _cameraTried = true;
          _cameraReady = false;
          _cameraIssue = 'No camera was found on this device.';
        });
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
      if (!mounted || _stage != _Stage.live) {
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
      if (!mounted) return;
      setState(() {
        _controller = controller;
        _cameras = cameras;
        _cameraIndex = index;
        _cameraReady = true;
        _cameraTried = true;
        _flashSupported = flashOk;
        _cameraIssue = null;
        _torchOn = false;
      });
      _restartLiveLoop(clearMarkers: true);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _cameraTried = true;
        _cameraReady = false;
        _controller = null;
        _cameraIssue = _describeCameraError(e);
      });
    }
  }

  String _describeCameraError(Object e) {
    if (kIsWeb) {
      if (_isWebInsecure) {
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

  Future<void> _retryCamera() async {
    if (!_supportsLiveCamera) return;
    HapticFeedback.selectionClick();
    _stopLiveLoop();
    final old = _controller;
    setState(() {
      _controller = null;
      _cameraReady = false;
      _cameraTried = false;
      _cameraIssue = null;
    });
    if (old != null) {
      try {
        await old.dispose();
      } catch (_) {}
    }
    await _initCamera(preferredIndex: _cameraIndex);
  }

  Future<void> _flipCamera() async {
    if (_cameras.length < 2 || _stage != _Stage.live) return;
    HapticFeedback.selectionClick();
    _stopLiveLoop();
    final next = (_cameraIndex + 1) % _cameras.length;
    final old = _controller;
    setState(() {
      _controller = null;
      _cameraReady = false;
      _cameraTried = false;
      _flashSupported = false;
      _cameraIssue = null;
      _torchOn = false;
      _liveMarkers = [];
      _liveHasResult = false;
    });
    if (old != null) {
      try {
        await old.dispose();
      } catch (_) {}
    }
    await _initCamera(preferredIndex: next);
  }

  Future<void> _cycleFlash() async {
    if (!_cameraReady || !_flashSupported) return;
    HapticFeedback.selectionClick();
    final next = switch (_flashPref) {
      _FlashPref.auto => _FlashPref.on,
      _FlashPref.on => _FlashPref.off,
      _FlashPref.off => _FlashPref.auto,
    };
    setState(() => _flashPref = next);
    await _applyTorch(next == _FlashPref.on);
    if (!mounted) return;
    _showSnack(
      switch (next) {
        _FlashPref.auto => 'Flash: Auto — turns on by itself in low light',
        _FlashPref.on => 'Flash: On',
        _FlashPref.off => 'Flash: Off',
      },
      duration: const Duration(seconds: 2),
    );
  }

  // ───────────────────────────── live count & auto flash ─────────────────────────────

  Future<void> _applyTorch(bool on) async {
    final controller = _controller;
    if (controller == null || !_cameraReady || !_flashSupported) return;
    if (_torchOn == on) return;
    try {
      await controller.setFlashMode(on ? FlashMode.torch : FlashMode.off);
      if (!mounted) return;
      setState(() => _torchOn = on);
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _flashSupported = false;
        _torchOn = false;
      });
    }
  }

  /// Auto flash: switches the torch on when the scene is dark. It then stays
  /// on for the rest of this live session so brightness cannot flicker.
  void _updateAutoTorch(int luma) {
    if (!_flashSupported) return;
    switch (_flashPref) {
      case _FlashPref.on:
        _applyTorch(true);
      case _FlashPref.off:
        _applyTorch(false);
      case _FlashPref.auto:
        if (!_torchOn && luma < 64) _applyTorch(true);
    }
  }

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
        mounted) {
      setState(() {
        _liveMarkers = [];
        _liveHasResult = false;
        _liveW = 0;
        _liveH = 0;
      });
    }
    if (!mounted ||
        _stage != _Stage.live ||
        !_cameraReady ||
        _controller == null) {
      return;
    }
    _liveTimer = Timer(const Duration(milliseconds: 550), () => _liveTick(token));
  }

  Future<void> _liveTick(int token) async {
    if (token != _liveToken) return;
    final controller = _controller;
    if (!mounted ||
        _stage != _Stage.live ||
        !_cameraReady ||
        controller == null) {
      return;
    }
    if (_picking || _liveBusy) {
      _liveTimer = Timer(const Duration(milliseconds: 300), () => _liveTick(token));
      return;
    }
    _liveBusy = true;
    try {
      final file = await controller.takePicture();
      final raw = await file.readAsBytes();
      if (!mounted || token != _liveToken) return;
      final model = _model;
      final prepared = await prepareImage(raw, maxSide: 512, quality: 74);
      if (!mounted || token != _liveToken) return;
      final luma = await averageLuminance(prepared.bytes);
      if (!mounted || token != _liveToken) return;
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
      if (!mounted || token != _liveToken || _stage != _Stage.live) return;
      setState(() {
        _liveMarkers = List<Detection>.from(run.outcome.detections);
        _liveW = run.imageWidth;
        _liveH = run.imageHeight;
        _liveHasResult = true;
      });
    } catch (_) {
      // A dropped frame is harmless — the loop simply tries again.
    } finally {
      _liveBusy = false;
      if (mounted && token == _liveToken && _stage == _Stage.live) {
        _liveTimer = Timer(const Duration(milliseconds: 120), () => _liveTick(token));
      }
    }
  }

  Future<void> _waitLiveIdle() async {
    var waited = 0;
    while (_liveBusy && waited < 4000) {
      await Future<void>.delayed(const Duration(milliseconds: 25));
      waited += 25;
    }
  }

  void _toggleLiveCount() {
    if (_stage != _Stage.live) return;
    HapticFeedback.selectionClick();
    setState(() {
      _liveCountOn = !_liveCountOn;
      _liveMarkers = [];
      _liveHasResult = false;
    });
    _restartLiveLoop();
  }

  Future<void> _pickModel() async {
    if (_stage != _Stage.live) return;
    final picked = await showModelPickerSheet(
      context,
      selectedId: _model.id,
      title: 'Switch counting model',
    );
    if (picked == null || !mounted) return;
    setState(() => _model = picked);
    _restartLiveLoop(clearMarkers: true);
    await context.read<SettingsController>().setLastModel(picked.id);
  }

  // ───────────────────────────── capture / count ─────────────────────────────

  Future<void> _capture() async {
    if (_picking || _stage != _Stage.live) return;
    HapticFeedback.mediumImpact();
    _stopLiveLoop();
    await _waitLiveIdle();
    if (!mounted || _stage != _Stage.live) return;
    final controller = _controller;
    if (controller != null && _cameraReady) {
      setState(() => _picking = true);
      try {
        final file = await controller.takePicture();
        final bytes = await file.readAsBytes();
        if (!mounted) return;
        setState(() => _picking = false);
        await _startCount(bytes);
      } catch (_) {
        if (!mounted) return;
        setState(() => _picking = false);
        _showSnack('Could not take the photo. Try choosing one from your gallery.');
      }
    } else {
      await _pickFromSource(ImageSource.camera);
    }
  }

  Future<void> _pickFromSource(ImageSource source) async {
    if (_picking || _stage != _Stage.live) return;
    HapticFeedback.selectionClick();
    _stopLiveLoop();
    await _waitLiveIdle();
    if (!mounted || _stage != _Stage.live) return;
    setState(() => _picking = true);
    try {
      final file = await _picker.pickImage(
        source: source,
        maxWidth: 2048,
        maxHeight: 2048,
        imageQuality: 92,
      );
      if (!mounted) return;
      setState(() => _picking = false);
      if (file == null) {
        _restartLiveLoop();
        return;
      }
      final bytes = await file.readAsBytes();
      if (!mounted) return;
      await _startCount(bytes);
    } catch (_) {
      if (!mounted) return;
      setState(() => _picking = false);
      _restartLiveLoop();
      _showSnack('Could not open that photo. Please try again.');
    }
  }

  /// Counts [rawBytes] in place and shows markers straight in this screen.
  Future<void> _startCount(Uint8List rawBytes) async {
    final settings = context.read<SettingsController>();
    final token = ++_runToken;
    _hintTimer?.cancel();
    _stopLiveLoop();
    HapticFeedback.selectionClick();

    final controller = _controller;
    if (controller != null && _cameraReady) {
      await _applyTorch(false);
      try {
        await controller.pausePreview();
      } catch (_) {}
    }
    if (!mounted) return;
    _zoom.value = Matrix4.identity();
    setState(() {
      _stage = _Stage.counting;
      _shotBytes = rawBytes;
      _shotW = 4;
      _shotH = 3;
      _markers = [];
      _originalAi = [];
      _notice = null;
      _unitLength = null;
      _company = '';
      _note = '';
      _savedRecord = null;
      _dirty = false;
      _saving = false;
      _sharing = false;
      _showHint = true;
    });

    try {
      final prepared = await prepareImage(rawBytes, maxSide: 1600, quality: 92);
      if (!mounted || token != _runToken) return;
      setState(() {
        _shotBytes = prepared.bytes;
        _shotW = prepared.width;
        _shotH = prepared.height;
      });
      final run = await CountingService.run(CountRequest(
        bytes: prepared.bytes,
        model: _model,
        engine: settings.engine,
        apiKey: settings.geminiKey,
        crop: const Rect.fromLTRB(0, 0, 1, 1),
        masks: const [],
      ));
      await settings.markRecent(_model.id);
      if (!mounted || token != _runToken) return;
      HapticFeedback.mediumImpact();
      final detections = List<Detection>.from(run.outcome.detections);
      setState(() {
        _stage = _Stage.result;
        _shotBytes = run.croppedBytes;
        _shotW = run.imageWidth;
        _shotH = run.imageHeight;
        _markers = detections;
        _originalAi = detections.where((d) => !d.manual).toList();
        _engine = run.outcome.engine;
        _notice = run.outcome.notice;
        _showHint = true;
      });
      _hintTimer?.cancel();
      _hintTimer = Timer(const Duration(seconds: 8), () {
        if (mounted && _stage == _Stage.result) {
          setState(() => _showHint = false);
        }
      });
    } on CountingException catch (e) {
      if (!mounted || token != _runToken) return;
      _abortCount(e.message);
    } catch (_) {
      if (!mounted || token != _runToken) return;
      _abortCount('Something went wrong while counting. Please try again.');
    }
  }

  void _abortCount(String message) {
    _stopLiveLoop();
    setState(() {
      _stage = _Stage.live;
      _shotBytes = null;
      _markers = [];
      _originalAi = [];
    });
    _showSnack(message);
    _resumeLiveCamera();
  }

  /// Returns to the live viewfinder and clears the in-place result.
  void _backToLive() {
    _runToken++;
    _hintTimer?.cancel();
    _stopLiveLoop();
    HapticFeedback.selectionClick();
    setState(() {
      _stage = _Stage.live;
      _shotBytes = null;
      _markers = [];
      _originalAi = [];
      _notice = null;
      _unitLength = null;
      _company = '';
      _note = '';
      _savedRecord = null;
      _dirty = false;
      _saving = false;
      _sharing = false;
      _showHint = true;
    });
    _zoom.value = Matrix4.identity();
    _resumeLiveCamera();
  }

  Future<void> _resumeLiveCamera() async {
    final controller = _controller;
    if (controller == null) {
      if (_supportsLiveCamera) {
        await _initCamera(preferredIndex: _cameraIndex);
      }
      return;
    }
    try {
      await controller.resumePreview();
      _restartLiveLoop(clearMarkers: true);
    } catch (_) {
      if (_supportsLiveCamera && mounted) {
        await _initCamera(preferredIndex: _cameraIndex);
      }
    }
  }

  // ───────────────────────────── marker editing ─────────────────────────────

  int get _count => _markers.length;
  int get _aiCount => _markers.where((m) => !m.manual).length;
  int get _manualCount => _markers.where((m) => m.manual).length;
  String get _summary => countSummary(_count, _unitLength);
  bool get _hasNotes =>
      _summary.isNotEmpty ||
      _company.trim().isNotEmpty ||
      _note.trim().isNotEmpty;
  bool get _canReset =>
      _markers.any((m) => m.manual) || _markers.length != _originalAi.length;

  void _dismissHint() {
    _hintTimer?.cancel();
    if (_showHint) setState(() => _showHint = false);
  }

  void _handleTap(Offset local, Size size) {
    if (size.isEmpty) return;
    final minDim = math.min(size.width, size.height);
    _dismissHint();

    // Remove a marker when tapping on it (topmost first).
    for (var i = _markers.length - 1; i >= 0; i--) {
      final d = _markers[i];
      final c = Offset(d.x * size.width, d.y * size.height);
      final r = math.max(13.0, d.r * minDim + 4);
      if ((c - local).distance <= r) {
        HapticFeedback.lightImpact();
        setState(() {
          _markers.removeAt(i);
          _dirty = true;
        });
        return;
      }
    }

    // Otherwise add a manual marker at the tap position.
    double radius = 0.038;
    if (_markers.isNotEmpty) {
      final sum = _markers.fold<double>(0, (a, d) => a + d.r);
      radius = (sum / _markers.length).clamp(0.02, 0.06).toDouble();
    }
    HapticFeedback.selectionClick();
    setState(() {
      _markers.add(Detection(
        x: (local.dx / size.width).clamp(0.0, 1.0),
        y: (local.dy / size.height).clamp(0.0, 1.0),
        r: radius,
        manual: true,
      ));
      _dirty = true;
    });
  }

  void _resetToAi() {
    HapticFeedback.selectionClick();
    _dismissHint();
    setState(() {
      _markers = List<Detection>.from(_originalAi);
      _dirty = true;
    });
  }

  Future<void> _openNotes() async {
    _dismissHint();
    final result = await showCountNotesSheet(
      context,
      count: _count,
      initialLength: _unitLength,
      initialCompany: _company,
      initialNote: _note,
    );
    if (result == null || !mounted) return;
    setState(() {
      _unitLength = result.unitLength;
      _company = result.company;
      _note = result.note;
      _dirty = true;
    });
  }

  Future<Uint8List> _renderAnnotated() {
    return AnnotatedImageRenderer.render(
      baseBytes: _shotBytes!,
      markers: _markers,
      modelName: _model.name,
      summary: _summary,
      company: _company,
      note: _note,
      time: DateTime.now(),
    );
  }

  Future<void> _save() async {
    if (_saving || _stage != _Stage.result || _shotBytes == null) return;
    HapticFeedback.mediumImpact();
    _dismissHint();
    setState(() => _saving = true);
    try {
      final annotated = await _renderAnnotated();
      if (!mounted) return;
      final history = context.read<HistoryController>();
      final record = await history.save(
        existingId: _savedRecord?.id,
        modelId: _model.id,
        modelName: _model.name,
        category: _model.category,
        markers: List<Detection>.from(_markers),
        engine: _engine,
        baseImageBytes: _shotBytes!,
        annotatedImageBytes: annotated,
        unitLengthMeters: _unitLength,
        company: _company,
        note: _note,
      );
      if (!mounted) return;
      setState(() {
        _savedRecord = record;
        _dirty = false;
        _saving = false;
      });
      HapticFeedback.mediumImpact();
      _showSnack('Saved to History · $_count items', duration: const Duration(seconds: 2));
    } catch (_) {
      if (!mounted) return;
      setState(() => _saving = false);
      _showSnack('Could not save this count. Storage may be full.');
    }
  }

  Future<void> _share() async {
    if (_sharing || _stage != _Stage.result || _shotBytes == null) return;
    _dismissHint();
    setState(() => _sharing = true);
    try {
      final annotated = await _renderAnnotated();
      if (!mounted) return;
      final history = context.read<HistoryController>();
      final text = [
        '${_model.name}: $_count items',
        if (_summary.isNotEmpty) _summary,
        if (_company.trim().isNotEmpty) 'Company / batch: ${_company.trim()}',
        if (_note.trim().isNotEmpty) _note.trim(),
        'Counted with CountLens',
      ].join('\n');

      String? tmpPath;
      if (!history.images.isWeb) {
        tmpPath = await history.images.writeTempPng(
          'countlens_${_model.id}_${_count}_${DateTime.now().millisecondsSinceEpoch}',
          annotated,
        );
      }
      final params = tmpPath != null
          ? ShareParams(
              files: [XFile(tmpPath, mimeType: 'image/png')],
              text: text,
              subject: '${_model.name} — CountLens report',
            )
          : ShareParams(
              files: [
                XFile.fromData(
                  annotated,
                  mimeType: 'image/png',
                  name: 'countlens_${_model.id}.png',
                ),
              ],
              text: text,
              subject: '${_model.name} — CountLens report',
            );
      await SharePlus.instance.share(params);
      if (mounted) setState(() => _sharing = false);
    } catch (_) {
      if (!mounted) return;
      setState(() => _sharing = false);
      _showSnack('Sharing is not available right now.');
    }
  }

  void _showSnack(String message, {Duration duration = const Duration(seconds: 4)}) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(
        content: Text(message),
        duration: duration,
      ));
  }

  // ───────────────────────────── UI ─────────────────────────────

  @override
  Widget build(BuildContext context) {
    final settings = context.watch<SettingsController>();
    final useGemini = settings.engine == CountingEngine.gemini;
    final engineShort = useGemini ? 'AI Vision' : 'Smart Count';
    final isLive = _stage == _Stage.live;
    final shot = _shotBytes;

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
                    'assets/models/${_model.id}.jpg',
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
                _buildHeader(engineShort),
                if (_stage == _Stage.result && _notice != null)
                  _buildNotice(_notice!),
                if (_stage == _Stage.result)
                  // Fixed-height slot: the photo stays put when the hint hides.
                  SizedBox(
                    height: 44,
                    child: Center(
                      child: (_showHint || _markers.isEmpty)
                          ? _StageHintPill(
                              text: _markers.isEmpty
                                  ? 'No clear items found — tap to add markers, or retake on a plain background in good light'
                                  : 'Tap photo to add · tap a marker to remove',
                              onClose: _markers.isEmpty ? null : _dismissHint,
                            )
                          : const SizedBox.shrink(),
                    ),
                  ),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 10),
                    child: _buildStageBody(engineShort),
                  ),
                ),
                _buildBottom(engineShort),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildNotice(String message) {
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

  Widget _buildHeader(String engineShort) {
    if (_stage == _Stage.live) {
      return Padding(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 6),
        child: Row(
          children: [
            GlassIconButton(
              icon: Icons.close_rounded,
              size: 44,
              onDark: true,
              tooltip: 'Close camera',
              onTap: () => Navigator.of(context).maybePop(),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Center(
                child: _ModelPill(
                  model: _model,
                  engineName: engineShort,
                  onTap: _pickModel,
                ),
              ),
            ),
            const SizedBox(width: 10),
            GlassIconButton(
              icon: switch (_flashPref) {
                _FlashPref.auto => Icons.flash_auto_rounded,
                _FlashPref.on => Icons.flash_on_rounded,
                _FlashPref.off => Icons.flash_off_rounded,
              },
              size: 44,
              onDark: true,
              tooltip: switch (_flashPref) {
                _FlashPref.auto => 'Flash: Auto (on in low light)',
                _FlashPref.on => 'Flash: On',
                _FlashPref.off => 'Flash: Off',
              },
              iconColor: !(_cameraReady && _flashSupported)
                  ? Colors.white.withValues(alpha: 0.35)
                  : (_torchOn || _flashPref == _FlashPref.on
                      ? AppPalette.amber
                      : Colors.white),
              onTap: (_cameraReady && _flashSupported) ? _cycleFlash : null,
            ),
          ],
        ),
      );
    }

    final counting = _stage == _Stage.counting;
    final title = counting ? 'Counting…' : _model.name;
    final subtitle = counting
        ? '${_model.name} · $engineShort'
        : '$_engine · tap markers to edit';
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 6),
      child: Row(
        children: [
          GlassIconButton(
            icon: Icons.arrow_back_rounded,
            size: 44,
            onDark: true,
            tooltip: counting ? 'Cancel' : 'Back to camera',
            onTap: _backToLive,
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
              iconColor: _canReset
                  ? Colors.white
                  : Colors.white.withValues(alpha: 0.30),
              onTap: _canReset ? _resetToAi : null,
            )
          else
            const SizedBox(width: 44),
        ],
      ),
    );
  }

  Widget _buildStageBody(String engineShort) {
    return LayoutBuilder(
      builder: (context, constraints) {
        double w;
        double h;
        if (_stage == _Stage.live) {
          w = constraints.maxWidth;
          h = w * 4 / 3;
          if (h > constraints.maxHeight) {
            h = constraints.maxHeight;
            w = h * 3 / 4;
          }
        } else {
          final aspect = (_shotW / _shotH).clamp(0.34, 3.6).toDouble();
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
            child: _stage == _Stage.live
                ? _buildLiveFrame(engineShort)
                : _buildResultFrame(),
          ),
        );
      },
    );
  }

  Widget _buildFrameShell(Widget child) {
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(30),
        border: Border.all(color: Colors.white.withValues(alpha: 0.14), width: 1.4),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.5),
            blurRadius: 40,
            offset: const Offset(0, 20),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(29),
        child: child,
      ),
    );
  }

  Widget _buildLiveFrame(String engineShort) {
    final controller = _controller;
    final ready = _cameraReady && controller != null;
    return _buildFrameShell(
      Stack(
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
              model: _model,
              ready: _cameraTried,
              issue: _cameraIssue,
              onRetry: _supportsLiveCamera ? _retryCamera : null,
              onGallery: () => _pickFromSource(ImageSource.gallery),
            ),
          // Focus guide overlay — only over a live camera feed.
          IgnorePointer(
            child: CustomPaint(painter: _FocusGuidePainter(showGrid: ready)),
          ),
          // Live-count markers, aligned with the cover-cropped preview.
          if (ready &&
              _liveCountOn &&
              _liveMarkers.isNotEmpty &&
              _liveW > 0 &&
              _liveH > 0)
            Positioned.fill(
              child: IgnorePointer(
                child: CustomPaint(
                  painter: _LiveMarkerOverlay(
                    markers: _liveMarkers,
                    imageWidth: _liveW,
                    imageHeight: _liveH,
                  ),
                ),
              ),
            ),
          // Top-left status chip.
          Positioned(
            left: 12,
            top: 12,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              decoration: BoxDecoration(
                color: Colors.black.withValues(alpha: 0.45),
                borderRadius: BorderRadius.circular(100),
                border: Border.all(color: Colors.white.withValues(alpha: 0.14)),
              ),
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
                    !ready
                        ? (_cameraIssue != null
                            ? 'Camera off · photo mode'
                            : 'Starting camera…')
                        : !_liveCountOn
                            ? 'Live · Ready to scan'
                            : _liveHasResult
                                ? 'Live · ${_liveMarkers.length} counted'
                                : 'Live · finding items…',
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
          if (ready && _torchOn && _flashPref == _FlashPref.auto)
            Positioned(
              right: 12,
              top: 12,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                decoration: BoxDecoration(
                  color: AppPalette.amber.withValues(alpha: 0.92),
                  borderRadius: BorderRadius.circular(100),
                ),
                child: const Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.flash_on_rounded, color: AppPalette.ink, size: 12),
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
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              decoration: BoxDecoration(
                color: Colors.black.withValues(alpha: 0.45),
                borderRadius: BorderRadius.circular(100),
                border: Border.all(color: Colors.white.withValues(alpha: 0.14)),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.bolt_rounded, color: AppPalette.cyan, size: 13),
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
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: _toggleLiveCount,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                  decoration: BoxDecoration(
                    color: _liveCountOn
                        ? AppPalette.indigo.withValues(alpha: 0.88)
                        : Colors.black.withValues(alpha: 0.45),
                    borderRadius: BorderRadius.circular(100),
                    border: Border.all(
                      color: Colors.white
                          .withValues(alpha: _liveCountOn ? 0.28 : 0.14),
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        _liveCountOn
                            ? Icons.motion_photos_on_rounded
                            : Icons.motion_photos_off_rounded,
                        color: _liveCountOn
                            ? Colors.white
                            : Colors.white.withValues(alpha: 0.7),
                        size: 13,
                      ),
                      const SizedBox(width: 5),
                      Text(
                        _liveCountOn ? 'Live count ON' : 'Live count off',
                        style: TextStyle(
                          fontFamily: kBodyFont,
                          color: _liveCountOn
                              ? Colors.white
                              : Colors.white.withValues(alpha: 0.75),
                          fontWeight: FontWeight.w700,
                          fontSize: 11,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          if (_picking)
            Positioned.fill(
              child: ColoredBox(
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
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildResultFrame() {
    final bytes = _shotBytes;
    if (bytes == null) return const SizedBox.shrink();
    final counting = _stage == _Stage.counting;

    return _buildFrameShell(
      Stack(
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
              transformationController: _zoom,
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
                          painter: MarkerPainter(markers: _markers),
                        ),
                      ),
                      Positioned.fill(
                        child: GestureDetector(
                          behavior: HitTestBehavior.opaque,
                          onTapUp: (d) => _handleTap(d.localPosition, sceneSize),
                        ),
                      ),
                    ],
                  );
                },
              ),
            ),
          if (counting) _ScanningOverlay(model: _model),
        ],
      ),
    );
  }

  Widget _buildBottom(String engineShort) {
    if (_stage == _Stage.result) {
      return CountResultPanel(
        count: _count,
        aiCount: _aiCount,
        manualCount: _manualCount,
        summary: _summary,
        company: _company,
        note: _note,
        hasSavedRecord: _savedRecord != null,
        savedClean: _savedRecord != null && !_dirty,
        saving: _saving,
        sharing: _sharing,
        hasNotes: _hasNotes,
        retakeLabel: 'Retake',
        onNotes: _openNotes,
        onRetake: _backToLive,
        onShare: _share,
        onSave: _save,
      );
    }

    final bottomInset = MediaQuery.of(context).padding.bottom;
    if (_stage == _Stage.counting) {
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
                onTap: _picking ? null : () => _pickFromSource(ImageSource.gallery),
              ),
              _ShutterButton(onTap: _capture),
              if (_cameras.length > 1)
                GlassIconButton(
                  icon: Icons.flip_camera_ios_rounded,
                  size: 54,
                  onDark: true,
                  tooltip: 'Flip camera',
                  onTap: _flipCamera,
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

// ───────────────────────────── header pieces ─────────────────────────────

class _ModelPill extends StatelessWidget {
  const _ModelPill({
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

class _ShutterButton extends StatefulWidget {
  const _ShutterButton({required this.onTap});
  final VoidCallback onTap;

  @override
  State<_ShutterButton> createState() => _ShutterButtonState();
}

class _ShutterButtonState extends State<_ShutterButton> {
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
                  padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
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

// ───────────────────────────── painters & overlays ─────────────────────────────

class _FocusGuidePainter extends CustomPainter {
  _FocusGuidePainter({this.showGrid = true});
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
    // Faint thirds.
    final grid = Paint()
      ..color = Colors.white.withValues(alpha: 0.12)
      ..strokeWidth = 1;
    for (var i = 1; i <= 2; i++) {
      final x = rect.left + rect.width * i / 3;
      final y = rect.top + rect.height * i / 3;
      canvas.drawLine(Offset(x, rect.top), Offset(x, rect.bottom), grid);
      canvas.drawLine(Offset(rect.left, y), Offset(rect.right, y), grid);
    }
    // Corner brackets.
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
  bool shouldRepaint(covariant _FocusGuidePainter oldDelegate) =>
      oldDelegate.showGrid != showGrid;
}

/// Scan sweep shown over the captured photo while the count is running.
class _ScanningOverlay extends StatefulWidget {
  const _ScanningOverlay({required this.model});
  final CountModel model;

  @override
  State<_ScanningOverlay> createState() => _ScanningOverlayState();
}

class _ScanningOverlayState extends State<_ScanningOverlay>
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

class _StageHintPill extends StatelessWidget {
  const _StageHintPill({required this.text, this.onClose});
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
                child: Icon(Icons.close_rounded,
                    color: Colors.white.withValues(alpha: 0.65), size: 15),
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
class _LiveMarkerOverlay extends CustomPainter {
  _LiveMarkerOverlay({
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
  bool shouldRepaint(covariant _LiveMarkerOverlay oldDelegate) =>
      oldDelegate.markers != markers ||
      oldDelegate.imageWidth != imageWidth ||
      oldDelegate.imageHeight != imageHeight;
}
