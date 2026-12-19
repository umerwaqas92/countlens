// Copyright (c) 2026 Umer Waqas. All rights reserved.
// Author: Umer Waqas

import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import 'package:share_plus/share_plus.dart';

import '../models/count_model.dart';
import '../models/count_record.dart';
import '../models/detection.dart';
import '../services/history_controller.dart';
import '../services/image_utils.dart';
import '../theme/app_theme.dart';
import '../widgets/count_result_ui.dart';
import '../widgets/marker_painter.dart';
import '../widgets/ui_kit.dart';
import 'camera_screen.dart';

class ResultScreen extends StatefulWidget {
  const ResultScreen({
    super.key,
    required this.model,
    required this.imageBytes,
    required this.initialDetections,
    required this.engine,
    this.notice,
    this.excludedByMask = 0,
    this.existingRecord,
  });

  final CountModel model;
  final Uint8List imageBytes;
  final List<Detection> initialDetections;
  final String engine;
  final String? notice;
  final int excludedByMask;

  /// Non-null when reopening a saved count from History.
  final CountRecord? existingRecord;

  @override
  State<ResultScreen> createState() => _ResultScreenState();
}

class _ResultScreenState extends State<ResultScreen> {
  late List<Detection> _markers;
  late final List<Detection> _originalAi;
  final TransformationController _transform = TransformationController();

  late double? _unitLength;
  late String _company;
  late String _note;
  late DateTime _createdAt;

  CountRecord? _savedRecord;
  bool _dirty = false;
  bool _saving = false;
  bool _sharing = false;
  bool _showHint = true;
  Timer? _hintTimer;
  int? _imgW;
  int? _imgH;

  @override
  void initState() {
    super.initState();
    _readDimensions();
    _markers = List<Detection>.from(widget.initialDetections);
    _originalAi = widget.initialDetections.where((d) => !d.manual).toList();
    final rec = widget.existingRecord;
    _savedRecord = rec;
    _unitLength = rec?.unitLengthMeters;
    _company = rec?.company ?? '';
    _note = rec?.note ?? '';
    _createdAt = rec?.createdAt ?? DateTime.now();
    _hintTimer = Timer(const Duration(seconds: 8), () {
      if (mounted) setState(() => _showHint = false);
    });
  }

  Future<void> _readDimensions() async {
    try {
      final codec = await ui.instantiateImageCodec(widget.imageBytes);
      final frame = await codec.getNextFrame();
      final w = frame.image.width;
      final h = frame.image.height;
      frame.image.dispose();
      codec.dispose();
      if (!mounted) return;
      setState(() {
        _imgW = w;
        _imgH = h;
      });
    } catch (_) {
      // Fall back to a 4:3 frame if dimensions cannot be decoded.
      if (mounted) {
        setState(() {
          _imgW = 4;
          _imgH = 3;
        });
      }
    }
  }

  @override
  void dispose() {
    _hintTimer?.cancel();
    _transform.dispose();
    super.dispose();
  }

  int get _count => _markers.length;
  int get _aiCount => _markers.where((m) => !m.manual).length;
  int get _manualCount => _markers.where((m) => m.manual).length;

  String get _summary => countSummary(_count, _unitLength);

  bool get _hasNotes =>
      _summary.isNotEmpty || _company.trim().isNotEmpty || _note.trim().isNotEmpty;

  void _dismissHint() {
    _hintTimer?.cancel();
    if (_showHint) setState(() => _showHint = false);
  }

  void _handleTap(Offset local, Size size) {
    if (size.isEmpty) return;
    final minDim = math.min(size.width, size.height);
    _dismissHint();

    // Delete a marker when tapping on it (topmost first).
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
      baseBytes: widget.imageBytes,
      markers: _markers,
      modelName: widget.model.name,
      summary: _summary,
      company: _company,
      note: _note,
      time: _createdAt,
    );
  }

  Future<void> _save() async {
    if (_saving) return;
    HapticFeedback.mediumImpact();
    _dismissHint();
    setState(() => _saving = true);
    try {
      final annotated = await _renderAnnotated();
      if (!mounted) return;
      final history = context.read<HistoryController>();
      final record = await history.save(
        existingId: _savedRecord?.id,
        modelId: widget.model.id,
        modelName: widget.model.name,
        category: widget.model.category,
        markers: List<Detection>.from(_markers),
        engine: widget.engine,
        baseImageBytes: widget.imageBytes,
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
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text('Saved to History · $_count items'),
            duration: const Duration(seconds: 2),
          ),
        );
    } catch (_) {
      if (!mounted) return;
      setState(() => _saving = false);
      _showSnack('Could not save this count. Storage may be full.');
    }
  }

  Future<void> _share() async {
    if (_sharing) return;
    _dismissHint();
    setState(() => _sharing = true);
    try {
      final annotated = await _renderAnnotated();
      if (!mounted) return;
      final history = context.read<HistoryController>();
      final text = [
        '${widget.model.name}: $_count items',
        if (_summary.isNotEmpty) _summary,
        if (_company.trim().isNotEmpty) 'Company / batch: ${_company.trim()}',
        if (_note.trim().isNotEmpty) _note.trim(),
        'Counted with CountLens',
      ].join('\n');

      String? tmpPath;
      if (!history.images.isWeb) {
        tmpPath = await history.images.writeTempPng(
          'countlens_${widget.model.id}_${_count}_${DateTime.now().millisecondsSinceEpoch}',
          annotated,
        );
      }

      final params = tmpPath != null
          ? ShareParams(
              files: [XFile(tmpPath, mimeType: 'image/png')],
              text: text,
              subject: '${widget.model.name} — CountLens report',
            )
          : ShareParams(
              files: [
                XFile.fromData(
                  annotated,
                  mimeType: 'image/png',
                  name: 'countlens_${widget.model.id}.png',
                )
              ],
              text: text,
              subject: '${widget.model.name} — CountLens report',
            );
      await SharePlus.instance.share(params);
      if (mounted) setState(() => _sharing = false);
    } catch (_) {
      if (!mounted) return;
      setState(() => _sharing = false);
      _showSnack('Sharing is not available right now.');
    }
  }

  void _reshoot() {
    HapticFeedback.selectionClick();
    Navigator.of(context).pushReplacement(
      MaterialPageRoute(
        builder: (_) => CameraScreen(model: widget.model),
      ),
    );
  }

  void _showSnack(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    final df = DateFormat('d MMM · HH:mm');
    final subtitle = '${widget.engine} · ${df.format(_createdAt)}';
    final canReset = _markers.any((m) => m.manual) ||
        _markers.length != _originalAi.length;

    // The result view is always a dark, photo-first canvas: a heavily blurred
    // copy of the photo provides ambient colour behind the crisp framed image.
    return Theme(
      data: AppTheme.dark,
      child: Scaffold(
        backgroundColor: const Color(0xFF060A13),
        body: Stack(
          fit: StackFit.expand,
          children: [
            // Ambient soft-focus copy of the photo: decoded tiny and scaled up
            // so it reads as a smooth blur without any expensive filters.
            Positioned.fill(
              child: Image.memory(
                widget.imageBytes,
                fit: BoxFit.cover,
                cacheWidth: 24,
                gaplessPlayback: true,
                filterQuality: FilterQuality.medium,
              ),
            ),
            DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  stops: const [0.0, 0.16, 0.36, 0.74, 1.0],
                  colors: [
                    const Color(0xFF060A13).withValues(alpha: 0.86),
                    const Color(0xFF060A13).withValues(alpha: 0.60),
                    const Color(0xFF060A13).withValues(alpha: 0.38),
                    const Color(0xFF060A13).withValues(alpha: 0.50),
                    const Color(0xFF060A13).withValues(alpha: 0.94),
                  ],
                ),
              ),
            ),
            Builder(
              builder: (ctx) => SafeArea(
                bottom: false,
                child: Column(
                  children: [
                    PageTopBar(
                      title: widget.model.name,
                      subtitle: subtitle,
                      trailing: [
                        GlassIconButton(
                          icon: Icons.restart_alt_rounded,
                          size: 42,
                          tooltip: 'Reset to AI result',
                          onTap: canReset ? _resetToAi : null,
                        ),
                      ],
                    ),
                    if (widget.notice != null)
                      Padding(
                        padding: const EdgeInsets.fromLTRB(20, 0, 20, 10),
                        child: InfoBanner(
                          message: widget.notice!,
                          icon: Icons.info_rounded,
                          color: AppPalette.amber,
                        ),
                      ),
                    if (widget.excludedByMask > 0 && widget.notice == null)
                      Padding(
                        padding: const EdgeInsets.fromLTRB(20, 0, 20, 10),
                        child: InfoBanner(
                          message:
                              '${widget.excludedByMask} masked ${widget.excludedByMask == 1 ? 'item was' : 'items were'} skipped.',
                          icon: Icons.brush_rounded,
                          color: AppPalette.coral,
                        ),
                      ),
                    Expanded(child: _buildCanvas(ctx)),
                    _buildBottomPanel(ctx),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCanvas(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 2, 16, 16),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final aspect = (_imgW ?? 4) / (_imgH ?? 3);
          var sw = constraints.maxWidth;
          var sh = sw / aspect;
          if (sh > constraints.maxHeight) {
            sh = constraints.maxHeight;
            sw = sh * aspect;
          }
          final sceneSize = Size(sw, sh);
          return DecoratedBox(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(28),
              border: Border.all(color: Colors.white.withValues(alpha: 0.12)),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.55),
                  blurRadius: 34,
                  offset: const Offset(0, 18),
                ),
              ],
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(27),
              child: ColoredBox(
                color: const Color(0x33060A13),
                child: Stack(
                  children: [
                    Positioned.fill(
                      child: InteractiveViewer(
                        transformationController: _transform,
                        minScale: 1,
                        maxScale: 5,
                        boundaryMargin: const EdgeInsets.all(80),
                        clipBehavior: Clip.none,
                        child: SizedBox(
                          width: constraints.maxWidth,
                          height: constraints.maxHeight,
                          child: Center(
                            child: SizedBox(
                              width: sw,
                              height: sh,
                              child: ClipRRect(
                                borderRadius: BorderRadius.circular(18),
                                child: Stack(
                                  fit: StackFit.expand,
                                  children: [
                                    Image.memory(
                                      widget.imageBytes,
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
                                        onTapUp: (details) => _handleTap(
                                            details.localPosition, sceneSize),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                    if (_showHint || _markers.isEmpty)
                      Positioned(
                        left: 12,
                        right: 12,
                        top: 12,
                        child: Center(
                          child: _HintPill(
                            text: _markers.isEmpty
                                ? 'No clear items found — tap the photo to add markers, or go back and try AI Vision.'
                                : 'Tap empty space to add a marker · Tap a marker to remove it',
                            onClose: _markers.isEmpty ? null : _dismissHint,
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildBottomPanel(BuildContext context) {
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
      retakeLabel: 'Reshoot',
      onNotes: _openNotes,
      onRetake: _reshoot,
      onShare: _share,
      onSave: _save,
    );
  }
}

class _HintPill extends StatelessWidget {
  const _HintPill({required this.text, this.onClose});
  final String text;
  final VoidCallback? onClose;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(12, 9, 10, 9),
      decoration: BoxDecoration(
        color: const Color(0xFF0B1220).withValues(alpha: 0.82),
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
                fontFamily: 'PlusJakartaSans',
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
