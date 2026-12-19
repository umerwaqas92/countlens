// Copyright (c) 2026 Umer Waqas. All rights reserved.
// Author: Umer Waqas

import 'package:flutter/material.dart';

import '../theme/app_theme.dart';
import 'ui_kit.dart';

/// Formats "N pcs × L m = total m" and returns '' when no length is set.
String countSummary(int count, double? len, {String sep = ' × ', String sepEq = ' = '}) {
  if (len == null || len <= 0) return '';
  return '$count pcs$sep${_trimNum(len)} m$sepEq${_trimNum(len * count)} m';
}

String _trimNum(double v) {
  if (v == v.roundToDouble()) return v.toStringAsFixed(0);
  return v
      .toStringAsFixed(2)
      .replaceFirst(RegExp(r'0+$'), '')
      .replaceFirst(RegExp(r'\.$'), '');
}

/// Dark result panel shown both inside the camera screen and when reopening a
/// saved count from History.
class CountResultPanel extends StatelessWidget {
  const CountResultPanel({
    super.key,
    required this.count,
    required this.aiCount,
    required this.manualCount,
    required this.summary,
    required this.company,
    required this.note,
    required this.hasSavedRecord,
    required this.savedClean,
    required this.saving,
    required this.sharing,
    required this.hasNotes,
    required this.onNotes,
    required this.onRetake,
    required this.onShare,
    required this.onSave,
    this.retakeLabel = 'Retake',
  });

  final int count;
  final int aiCount;
  final int manualCount;
  final String summary;
  final String company;
  final String note;
  final bool hasSavedRecord;
  final bool savedClean;
  final bool saving;
  final bool sharing;
  final bool hasNotes;
  final VoidCallback onNotes;
  final VoidCallback onRetake;
  final VoidCallback onShare;
  final VoidCallback onSave;
  final String retakeLabel;

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.of(context).padding.bottom;
    final companyText = company.trim();
    final noteText = note.trim();
    return Container(
      decoration: BoxDecoration(
        color: const Color(0xFF0B1322),
        borderRadius: const BorderRadius.vertical(top: Radius.circular(30)),
        border: Border.all(color: Colors.white.withValues(alpha: 0.08)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.50),
            blurRadius: 32,
            offset: const Offset(0, -8),
          ),
        ],
      ),
      padding: EdgeInsets.fromLTRB(20, 16, 20, 12 + bottomInset),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          width: 5,
                          height: 5,
                          decoration: const BoxDecoration(
                            color: AppPalette.amber,
                            shape: BoxShape.circle,
                          ),
                        ),
                        const SizedBox(width: 6),
                        Text(
                          'TOTAL COUNT',
                          style: TextStyle(
                            fontFamily: kBodyFont,
                            fontWeight: FontWeight.w700,
                            fontSize: 10,
                            letterSpacing: 1.5,
                            color: Colors.white.withValues(alpha: 0.50),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 2),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.baseline,
                      textBaseline: TextBaseline.alphabetic,
                      children: [
                        TweenAnimationBuilder<int>(
                          tween: IntTween(begin: 0, end: count),
                          duration: const Duration(milliseconds: 420),
                          curve: Curves.easeOutCubic,
                          builder: (context, value, _) => Text(
                            '$value',
                            style: const TextStyle(
                              fontFamily: kDisplayFont,
                              fontWeight: FontWeight.w700,
                              fontSize: 46,
                              height: 1.0,
                              letterSpacing: -1.8,
                              color: Colors.white,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Padding(
                          padding: const EdgeInsets.only(bottom: 5),
                          child: Text(
                            count == 1 ? 'item' : 'items',
                            style: TextStyle(
                              fontFamily: kBodyFont,
                              fontWeight: FontWeight.w600,
                              fontSize: 14,
                              color: Colors.white.withValues(alpha: 0.56),
                            ),
                          ),
                        ),
                      ],
                    ),
                    if (summary.isNotEmpty)
                      Padding(
                        padding: const EdgeInsets.only(top: 3),
                        child: Text(
                          summary,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontFamily: kBodyFont,
                            fontWeight: FontWeight.w700,
                            fontSize: 12.5,
                            color: Color(0xFF7CA8FF),
                          ),
                        ),
                      ),
                    if (companyText.isNotEmpty || noteText.isNotEmpty)
                      Padding(
                        padding: const EdgeInsets.only(top: 5),
                        child: Row(
                          children: [
                            Icon(
                              companyText.isNotEmpty
                                  ? Icons.business_rounded
                                  : Icons.sticky_note_2_rounded,
                              size: 13,
                              color: Colors.white.withValues(alpha: 0.50),
                            ),
                            const SizedBox(width: 5),
                            Expanded(
                              child: Text(
                                [
                                  if (companyText.isNotEmpty) companyText,
                                  if (noteText.isNotEmpty) noteText,
                                ].join(' · '),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontFamily: kBodyFont,
                                  fontWeight: FontWeight.w500,
                                  fontSize: 12,
                                  color: Colors.white.withValues(alpha: 0.55),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  _Legend(
                    icon: Icons.auto_awesome_rounded,
                    color: AppPalette.amber,
                    text: 'AI $aiCount',
                  ),
                  const SizedBox(height: 6),
                  _Legend(
                    icon: Icons.touch_app_rounded,
                    color: AppPalette.coral,
                    text: 'Manual $manualCount',
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 13),
          Divider(color: Colors.white.withValues(alpha: 0.08), height: 1),
          const SizedBox(height: 13),
          Row(
            children: [
              _ActionButton(
                icon: Icons.sticky_note_2_rounded,
                label: 'Notes',
                active: hasNotes,
                onTap: onNotes,
              ),
              const SizedBox(width: 4),
              _ActionButton(
                icon: Icons.photo_camera_back_rounded,
                label: retakeLabel,
                onTap: onRetake,
              ),
              const SizedBox(width: 4),
              _ActionButton(
                icon: Icons.ios_share_rounded,
                label: sharing ? 'Exporting' : 'Share',
                busy: sharing,
                onTap: sharing ? null : onShare,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: GradientButton(
                  height: 54,
                  label: savedClean
                      ? 'Saved'
                      : (hasSavedRecord ? 'Update' : 'Save'),
                  icon: savedClean
                      ? Icons.check_circle_rounded
                      : Icons.bookmark_add_rounded,
                  busy: saving,
                  gradient: savedClean
                      ? const LinearGradient(
                          colors: [Color(0xFF10B981), Color(0xFF059669)],
                        )
                      : AppPalette.buttonGradient,
                  onPressed: onSave,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _Legend extends StatelessWidget {
  const _Legend({required this.icon, required this.color, required this.text});
  final IconData icon;
  final Color color;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.16),
        borderRadius: BorderRadius.circular(100),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 12, color: color),
          const SizedBox(width: 4),
          Text(
            text,
            style: const TextStyle(
              fontFamily: kBodyFont,
              fontWeight: FontWeight.w700,
              fontSize: 11,
              color: Colors.white,
            ),
          ),
        ],
      ),
    );
  }
}

class _ActionButton extends StatelessWidget {
  const _ActionButton({
    required this.icon,
    required this.label,
    this.onTap,
    this.active = false,
    this.busy = false,
  });

  final IconData icon;
  final String label;
  final VoidCallback? onTap;
  final bool active;
  final bool busy;

  @override
  Widget build(BuildContext context) {
    final enabled = onTap != null;
    final fg = active ? const Color(0xFF7CA8FF) : Colors.white;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: SizedBox(
        width: 50,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 42,
              height: 42,
              decoration: BoxDecoration(
                color: active
                    ? AppPalette.indigo.withValues(alpha: 0.22)
                    : const Color(0xFF162235),
                borderRadius: BorderRadius.circular(14),
              ),
              alignment: Alignment.center,
              child: busy
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(
                        strokeWidth: 2.2,
                        valueColor: AlwaysStoppedAnimation(Colors.white),
                      ),
                    )
                  : Icon(
                      icon,
                      size: 20,
                      color: enabled
                          ? fg
                          : Colors.white.withValues(alpha: 0.3),
                    ),
            ),
            const SizedBox(height: 5),
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.clip,
              style: TextStyle(
                fontFamily: kBodyFont,
                fontWeight: FontWeight.w700,
                fontSize: 10.5,
                color: active
                    ? const Color(0xFF7CA8FF)
                    : Colors.white.withValues(alpha: 0.55),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ───────────────────────────── Notes sheet ─────────────────────────────

class CountNotesResult {
  const CountNotesResult({
    required this.unitLength,
    required this.company,
    required this.note,
  });
  final double? unitLength;
  final String company;
  final String note;
}

Future<CountNotesResult?> showCountNotesSheet(
  BuildContext context, {
  required int count,
  double? initialLength,
  String initialCompany = '',
  String initialNote = '',
}) {
  return showModalBottomSheet<CountNotesResult>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: Colors.transparent,
    builder: (_) => _NotesSheet(
      count: count,
      initialLength: initialLength,
      initialCompany: initialCompany,
      initialNote: initialNote,
    ),
  );
}

class _NotesSheet extends StatefulWidget {
  const _NotesSheet({
    required this.count,
    required this.initialLength,
    required this.initialCompany,
    required this.initialNote,
  });

  final int count;
  final double? initialLength;
  final String initialCompany;
  final String initialNote;

  @override
  State<_NotesSheet> createState() => _NotesSheetState();
}

class _NotesSheetState extends State<_NotesSheet> {
  late final TextEditingController _lengthController;
  late final TextEditingController _companyController;
  late final TextEditingController _noteController;

  @override
  void initState() {
    super.initState();
    _lengthController = TextEditingController(
      text: widget.initialLength == null ? '' : _trimNum(widget.initialLength!),
    );
    _companyController = TextEditingController(text: widget.initialCompany);
    _noteController = TextEditingController(text: widget.initialNote);
  }

  @override
  void dispose() {
    _lengthController.dispose();
    _companyController.dispose();
    _noteController.dispose();
    super.dispose();
  }

  double? get _length {
    final raw = _lengthController.text.trim().replaceAll(',', '.');
    if (raw.isEmpty) return null;
    final v = double.tryParse(raw);
    if (v == null || v <= 0) return null;
    return v;
  }

  String get _summary => countSummary(widget.count, _length);

  void _clear() {
    setState(() {
      _lengthController.clear();
      _companyController.clear();
      _noteController.clear();
    });
  }

  void _apply() {
    FocusScope.of(context).unfocus();
    Navigator.of(context).pop(CountNotesResult(
      unitLength: _length,
      company: _companyController.text.trim(),
      note: _noteController.text.trim(),
    ));
  }

  @override
  Widget build(BuildContext context) {
    final insets = MediaQuery.of(context).viewInsets.bottom;
    final bottom = MediaQuery.of(context).padding.bottom;
    final summary = _summary;
    return Padding(
      padding: EdgeInsets.only(bottom: insets),
      child: Container(
        decoration: BoxDecoration(
          color: context.cardBg,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(30)),
        ),
        padding: EdgeInsets.fromLTRB(20, 10, 20, 16 + bottom),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 42,
                  height: 5,
                  decoration: BoxDecoration(
                    color: context.mutedColor.withValues(alpha: 0.3),
                    borderRadius: BorderRadius.circular(100),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Container(
                    width: 42,
                    height: 42,
                    decoration: BoxDecoration(
                      color: AppPalette.indigo.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: const Icon(Icons.sticky_note_2_rounded,
                        color: AppPalette.indigo, size: 21),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Count notes', style: context.text.titleLarge),
                        const SizedBox(height: 2),
                        Text(
                          'Add context so the saved record makes sense later.',
                          style: context.text.bodySmall
                              ?.copyWith(color: context.mutedColor),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 18),
              TextField(
                controller: _lengthController,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                onChanged: (_) => setState(() {}),
                decoration: const InputDecoration(
                  labelText: 'Single length (optional)',
                  hintText: 'e.g. 3',
                  prefixIcon: Icon(Icons.straighten_rounded),
                  suffixText: 'm',
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _companyController,
                textCapitalization: TextCapitalization.words,
                onChanged: (_) => setState(() {}),
                decoration: const InputDecoration(
                  labelText: 'Company / batch / location',
                  hintText: 'e.g. North Yard · Batch A-1042',
                  prefixIcon: Icon(Icons.business_rounded),
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _noteController,
                maxLines: 3,
                minLines: 2,
                textCapitalization: TextCapitalization.sentences,
                onChanged: (_) => setState(() {}),
                decoration: const InputDecoration(
                  labelText: 'Custom note',
                  hintText: 'Spec, grade, inspector, anything useful…',
                  prefixIcon: Padding(
                    padding: EdgeInsets.only(bottom: 22),
                    child: Icon(Icons.notes_rounded),
                  ),
                  alignLabelWithHint: true,
                ),
              ),
              const SizedBox(height: 14),
              AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                width: double.infinity,
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [
                      AppPalette.indigo.withValues(alpha: context.isDark ? 0.24 : 0.09),
                      AppPalette.azure.withValues(alpha: context.isDark ? 0.16 : 0.07),
                    ],
                  ),
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: AppPalette.indigo.withValues(alpha: 0.16)),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.calculate_rounded,
                        color: AppPalette.indigo, size: 21),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            summary.isEmpty
                                ? 'Add a single length to calculate total metres.'
                                : summary,
                            style: context.text.titleMedium?.copyWith(
                              fontSize: 14.5,
                              color: summary.isEmpty
                                  ? context.mutedColor
                                  : context.inkColor,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            'This summary is printed on saved and shared reports.',
                            style: context.text.bodySmall
                                ?.copyWith(color: context.mutedColor),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  TextButton(
                    onPressed: _clear,
                    style: TextButton.styleFrom(
                      foregroundColor: context.mutedColor,
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
                    ),
                    child: const Text(
                      'Clear',
                      style: TextStyle(fontFamily: kBodyFont, fontWeight: FontWeight.w700),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: GradientButton(
                      label: 'Apply notes',
                      icon: Icons.check_rounded,
                      height: 54,
                      onPressed: _apply,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
