// Copyright (c) 2026 Umer Waqas. All rights reserved.
// Author: Umer Waqas

import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:share_plus/share_plus.dart';

import '../models/count_model.dart';
import '../models/count_record.dart';
import '../models/detection.dart';
import '../models/scan_state.dart';
import '../services/counting_service.dart';
import '../services/history_controller.dart';
import '../services/image_utils.dart';
import '../services/settings_controller.dart';
import '../widgets/count_result_ui.dart' show CountNotesResult, countSummary;

/// Owns the counting session after the camera screen starts a scan:
/// counting request, editable result markers, notes, save and share.
///
/// UI concerns (sheets, snackbars, navigation) stay in the screen; this
/// controller only exposes state and operations.
class CountSessionController extends ChangeNotifier {
  CountSessionController({
    required CountModel model,
    required SettingsController settings,
    required HistoryController history,
  })  : _model = model,
        _settings = settings,
        _history = history;

  CountModel _model;
  final SettingsController _settings;
  final HistoryController _history;

  ScanStage _stage = ScanStage.live;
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
  int _runToken = 0;
  bool _disposed = false;

  CountModel get model => _model;
  ScanStage get stage => _stage;
  Uint8List? get shotBytes => _shotBytes;
  int get shotW => _shotW;
  int get shotH => _shotH;

  List<Detection> get markers => _markers;
  String get engine => _engine;
  String? get notice => _notice;

  double? get unitLengthMeters => _unitLength;
  String get company => _company;
  String get note => _note;
  CountRecord? get savedRecord => _savedRecord;
  bool get dirty => _dirty;
  bool get saving => _saving;
  bool get sharing => _sharing;
  bool get showHint => _showHint;

  int get count => _markers.length;
  int get aiCount => _markers.where((m) => !m.manual).length;
  int get manualCount => _markers.where((m) => m.manual).length;
  String get summary => countSummary(count, _unitLength);
  bool get hasNotes =>
      summary.isNotEmpty ||
      _company.trim().isNotEmpty ||
      _note.trim().isNotEmpty;
  bool get canReset =>
      _markers.any((m) => m.manual) || _markers.length != _originalAi.length;

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    _hintTimer?.cancel();
    _runToken++;
    super.dispose();
  }

  void setModel(CountModel model) {
    _model = model;
    _notify();
  }

  /// Counts [rawBytes] and puts the editable markers on the same screen.
  ///
  /// Returns null when the count completed, or an error message when the
  /// session went back to live (so the screen can show it and resume the
  /// camera).
  Future<String?> startCount(Uint8List rawBytes) async {
    final token = ++_runToken;
    _hintTimer?.cancel();
    _stage = ScanStage.counting;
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
    _notify();

    try {
      final prepared = await prepareImage(rawBytes, maxSide: 1600, quality: 92);
      if (_disposed || token != _runToken) return null;
      _shotBytes = prepared.bytes;
      _shotW = prepared.width;
      _shotH = prepared.height;
      _notify();
      final run = await CountingService.run(CountRequest(
        bytes: prepared.bytes,
        model: _model,
        engine: _settings.engine,
        apiKey: _settings.geminiKey,
        crop: const Rect.fromLTRB(0, 0, 1, 1),
        masks: const [],
      ));
      await _settings.markRecent(_model.id);
      if (_disposed || token != _runToken) return null;
      final detections = List<Detection>.from(run.outcome.detections);
      _stage = ScanStage.result;
      _shotBytes = run.croppedBytes;
      _shotW = run.imageWidth;
      _shotH = run.imageHeight;
      _markers = detections;
      _originalAi = detections.where((d) => !d.manual).toList();
      _engine = run.outcome.engine;
      _notice = run.outcome.notice;
      _showHint = true;
      _notify();
      _startHintTimer();
      return null;
    } on CountingException catch (e) {
      if (_disposed || token != _runToken) return null;
      return _abortCount(e.message);
    } catch (_) {
      if (_disposed || token != _runToken) return null;
      return _abortCount('Something went wrong while counting. Please try again.');
    }
  }

  String _abortCount(String message) {
    _hintTimer?.cancel();
    _stage = ScanStage.live;
    _shotBytes = null;
    _markers = [];
    _originalAi = [];
    _notify();
    return message;
  }

  /// Returns to the live viewfinder and clears the in-place result.
  void backToLive() {
    _runToken++;
    _hintTimer?.cancel();
    _stage = ScanStage.live;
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
    _notify();
  }

  void _startHintTimer() {
    final token = _runToken;
    _hintTimer?.cancel();
    _hintTimer = Timer(const Duration(seconds: 8), () {
      if (!_disposed &&
          token == _runToken &&
          _stage == ScanStage.result &&
          _showHint) {
        _showHint = false;
        _notify();
      }
    });
  }

  void dismissHint() {
    _hintTimer?.cancel();
    if (_showHint) {
      _showHint = false;
      _notify();
    }
  }

  // ───────────────────────────── marker editing ─────────────────────────────

  /// Removes a marker when tapping on it (topmost first), otherwise adds a
  /// manual marker at the tap position.
  void handleTap(Offset local, Size size) {
    if (_stage != ScanStage.result || size.isEmpty) return;
    final minDim = math.min(size.width, size.height);
    dismissHint();

    for (var i = _markers.length - 1; i >= 0; i--) {
      final d = _markers[i];
      final c = Offset(d.x * size.width, d.y * size.height);
      final r = math.max(13.0, d.r * minDim + 4);
      if ((c - local).distance <= r) {
        HapticFeedback.lightImpact();
        _markers.removeAt(i);
        _dirty = true;
        _notify();
        return;
      }
    }

    double radius = 0.038;
    if (_markers.isNotEmpty) {
      final sum = _markers.fold<double>(0, (a, d) => a + d.r);
      radius = (sum / _markers.length).clamp(0.02, 0.06).toDouble();
    }
    HapticFeedback.selectionClick();
    _markers.add(Detection(
      x: (local.dx / size.width).clamp(0.0, 1.0),
      y: (local.dy / size.height).clamp(0.0, 1.0),
      r: radius,
      manual: true,
    ));
    _dirty = true;
    _notify();
  }

  void resetToAi() {
    if (_stage != ScanStage.result) return;
    HapticFeedback.selectionClick();
    dismissHint();
    _markers = List<Detection>.from(_originalAi);
    _dirty = true;
    _notify();
  }

  /// Applies the values returned by the notes sheet.
  void applyNotes(CountNotesResult result) {
    _unitLength = result.unitLength;
    _company = result.company;
    _note = result.note;
    _dirty = true;
    _notify();
  }

  // ───────────────────────────── reports / persistence ─────────────────────────────

  Future<Uint8List> _renderAnnotated() {
    return AnnotatedImageRenderer.render(
      baseBytes: _shotBytes!,
      markers: _markers,
      modelName: _model.name,
      summary: summary,
      company: _company,
      note: _note,
      time: DateTime.now(),
    );
  }

  /// Saves the current result to History. Returns a message to show, or null
  /// when there was nothing to save.
  Future<String?> save() async {
    if (_saving || _stage != ScanStage.result || _shotBytes == null) {
      return null;
    }
    HapticFeedback.mediumImpact();
    dismissHint();
    _saving = true;
    _notify();
    try {
      final annotated = await _renderAnnotated();
      if (_disposed) return null;
      final record = await _history.save(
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
      if (_disposed) return null;
      _savedRecord = record;
      _dirty = false;
      _saving = false;
      _notify();
      HapticFeedback.mediumImpact();
      return 'Saved to History · $count items';
    } catch (_) {
      if (_disposed) return null;
      _saving = false;
      _notify();
      return 'Could not save this count. Storage may be full.';
    }
  }

  /// Shares the annotated report. Returns an error message on failure, or null
  /// on success / when there is nothing to share.
  Future<String?> share() async {
    if (_sharing || _stage != ScanStage.result || _shotBytes == null) {
      return null;
    }
    dismissHint();
    _sharing = true;
    _notify();
    try {
      final annotated = await _renderAnnotated();
      if (_disposed) return null;
      final text = [
        '${_model.name}: $count items',
        if (summary.isNotEmpty) summary,
        if (_company.trim().isNotEmpty) 'Company / batch: ${_company.trim()}',
        if (_note.trim().isNotEmpty) _note.trim(),
        'Counted with CountLens',
      ].join('\n');

      String? tmpPath;
      if (!_history.images.isWeb) {
        tmpPath = await _history.images.writeTempPng(
          'countlens_${_model.id}_${count}_${DateTime.now().millisecondsSinceEpoch}',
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
      if (_disposed) return null;
      _sharing = false;
      _notify();
      return null;
    } catch (_) {
      if (_disposed) return null;
      _sharing = false;
      _notify();
      return 'Sharing is not available right now.';
    }
  }
}
