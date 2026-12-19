// Copyright (c) 2026 Umer Waqas. All rights reserved.
// Author: Umer Waqas

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import 'package:share_plus/share_plus.dart';

import '../data/model_catalog.dart';
import '../models/count_model.dart';
import '../models/count_record.dart';
import '../services/history_controller.dart';
import '../theme/app_theme.dart';
import '../widgets/model_art.dart';
import '../widgets/ui_kit.dart';
import 'result_screen.dart';

class HistoryScreen extends StatefulWidget {
  const HistoryScreen({super.key, this.onStartCount});

  final VoidCallback? onStartCount;

  @override
  State<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends State<HistoryScreen> {
  final TextEditingController _searchController = TextEditingController();

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final history = context.watch<HistoryController>();
    final records = history.records;
    final query = _searchController.text.trim().toLowerCase();
    final filtered = query.isEmpty
        ? records
        : records.where((r) {
            final hay = [
              r.modelName,
              r.category,
              r.company,
              r.note,
              r.measurementSummary,
            ].join(' ').toLowerCase();
            return hay.contains(query);
          }).toList();
    final totalItems = records.fold<int>(0, (a, r) => a + r.count);

    return SafeArea(
      bottom: false,
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 14, 20, 0),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'History',
                        style: context.text.headlineLarge?.copyWith(fontSize: 28),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        records.isEmpty
                            ? 'Your saved counts will live here.'
                            : '${records.length} saved ${records.length == 1 ? 'count' : 'counts'} · $totalItems items in total',
                        style: context.text.bodySmall?.copyWith(color: context.mutedColor),
                      ),
                    ],
                  ),
                ),
                if (records.isNotEmpty)
                  Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      gradient: AppPalette.brandGradient,
                      borderRadius: BorderRadius.circular(15),
                      boxShadow: [
                        BoxShadow(
                          color: AppPalette.indigo.withValues(alpha: 0.25),
                          blurRadius: 14,
                          offset: const Offset(0, 6),
                        ),
                      ],
                    ),
                    child: const Icon(Icons.history_rounded, color: Colors.white, size: 22),
                  ),
              ],
            ),
          ),
          if (records.isNotEmpty) ...[
            const SizedBox(height: 14),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: TextField(
                controller: _searchController,
                onChanged: (_) => setState(() {}),
                decoration: InputDecoration(
                  hintText: 'Search saved counts, notes, batches…',
                  prefixIcon: Icon(Icons.search_rounded, color: context.mutedColor, size: 22),
                  suffixIcon: _searchController.text.isEmpty
                      ? null
                      : IconButton(
                          tooltip: 'Clear search',
                          icon: Icon(Icons.close_rounded, color: context.mutedColor, size: 19),
                          onPressed: () {
                            _searchController.clear();
                            setState(() {});
                          },
                        ),
                ),
              ),
            ),
          ],
          Expanded(
            child: records.isEmpty
                ? _EmptyHistory(onStartCount: widget.onStartCount)
                : filtered.isEmpty
                    ? Center(
                        child: Padding(
                          padding: const EdgeInsets.all(32),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(Icons.search_off_rounded, size: 42, color: context.mutedColor),
                              const SizedBox(height: 10),
                              Text('No matching counts', style: context.text.titleMedium),
                              const SizedBox(height: 4),
                              Text(
                                'Try a different model name, batch or note.',
                                style: context.text.bodySmall?.copyWith(color: context.mutedColor),
                              ),
                            ],
                          ),
                        ),
                      )
                    : ListView.separated(
                        padding: const EdgeInsets.fromLTRB(20, 16, 20, 130),
                        itemCount: filtered.length,
                        separatorBuilder: (_, _) => const SizedBox(height: 12),
                        itemBuilder: (context, i) => _HistoryCard(
                          record: filtered[i],
                          onOpen: () => _open(context, history, filtered[i]),
                          onShare: () => _share(context, history, filtered[i]),
                          onDelete: () => _delete(context, history, filtered[i]),
                        ),
                      ),
          ),
        ],
      ),
    );
  }

  Future<void> _open(
    BuildContext context,
    HistoryController history,
    CountRecord record,
  ) async {
    final bytes = await history.readBase(record);
    if (!context.mounted) return;
    if (bytes == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('The photo for this record is no longer available.')),
      );
      return;
    }
    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => ResultScreen(
          model: modelById(record.modelId),
          imageBytes: bytes,
          initialDetections: record.markers,
          engine: record.engine,
          existingRecord: record,
        ),
      ),
    );
  }

  Future<void> _share(
    BuildContext context,
    HistoryController history,
    CountRecord record,
  ) async {
    try {
      final annotated = await history.readAnnotated(record);
      if (!context.mounted) return;
      if (annotated == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('The report image is no longer available.')),
        );
        return;
      }
      final text = [
        '${record.modelName}: ${record.count} items',
        if (record.measurementSummary.isNotEmpty) record.measurementSummary,
        if (record.company.isNotEmpty) 'Company / batch: ${record.company}',
        if (record.note.isNotEmpty) record.note,
        'Counted with CountLens',
      ].join('\n');
      String? tmp;
      if (!history.images.isWeb) {
        tmp = await history.images.writeTempPng(
          'countlens_${record.id}',
          annotated,
        );
      }
      if (tmp != null) {
        await SharePlus.instance.share(ShareParams(
          files: [XFile(tmp, mimeType: 'image/png')],
          text: text,
          subject: '${record.modelName} — CountLens report',
        ));
      } else {
        await SharePlus.instance.share(ShareParams(
          files: [
            XFile.fromData(
              annotated,
              mimeType: 'image/png',
              name: 'countlens_${record.modelId}.png',
            )
          ],
          text: text,
          subject: '${record.modelName} — CountLens report',
        ));
      }
    } catch (_) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Sharing is not available right now.')),
      );
    }
  }

  Future<void> _delete(
    BuildContext context,
    HistoryController history,
    CountRecord record,
  ) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete this count?'),
        content: Text(
          '“${record.modelName}” with ${record.count} items will be removed from your history. This cannot be undone.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: AppPalette.coral,
              foregroundColor: Colors.white,
            ),
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (ok == true) {
      HapticFeedback.mediumImpact();
      await history.delete(record.id);
    }
  }
}

class _HistoryCard extends StatelessWidget {
  const _HistoryCard({
    required this.record,
    required this.onOpen,
    required this.onShare,
    required this.onDelete,
  });

  final CountRecord record;
  final VoidCallback onOpen;
  final VoidCallback onShare;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final df = DateFormat('d MMM yyyy · HH:mm');
    final model = modelById(record.modelId);
    final history = context.watch<HistoryController>();
    final noteLine = [
      if (record.measurementSummary.isNotEmpty) record.measurementSummary,
      if (record.company.isNotEmpty) record.company,
      if (record.note.isNotEmpty) record.note,
    ].join(' · ');
    final engineShort = record.engine.contains('Gemini') ? 'AI Vision' : 'Smart Count';

    return Material(
      color: context.cardBg,
      borderRadius: BorderRadius.circular(24),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onOpen,
        child: Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(24),
            border: Border.all(color: context.lineColor),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox(
                width: 98,
                height: 98,
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(18),
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      _HistoryThumb(record: record, history: history, model: model),
                      Positioned(
                        left: 6,
                        bottom: 6,
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                          decoration: BoxDecoration(
                            color: const Color(0xD90B1220),
                            borderRadius: BorderRadius.circular(100),
                            border: Border.all(color: AppPalette.amber.withValues(alpha: 0.6)),
                          ),
                          child: Text(
                            '${record.count}',
                            style: const TextStyle(
                              fontFamily: 'PlusJakartaSans',
                              color: AppPalette.amber,
                              fontWeight: FontWeight.w800,
                              fontSize: 11.5,
                              height: 1.1,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.only(top: 2),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              record.modelName,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: context.text.titleMedium?.copyWith(fontSize: 15.5),
                            ),
                          ),
                          SizedBox(
                            width: 28,
                            height: 28,
                            child: PopupMenuButton<String>(
                              padding: EdgeInsets.zero,
                              iconSize: 20,
                              tooltip: 'More actions',
                              icon: Icon(Icons.more_horiz_rounded, color: context.mutedColor),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(16),
                              ),
                              onSelected: (v) {
                                if (v == 'open') onOpen();
                                if (v == 'share') onShare();
                                if (v == 'delete') onDelete();
                              },
                              itemBuilder: (_) => const [
                                PopupMenuItem(
                                  value: 'open',
                                  child: _MenuRow(icon: Icons.open_in_new_rounded, label: 'Open'),
                                ),
                                PopupMenuItem(
                                  value: 'share',
                                  child: _MenuRow(icon: Icons.ios_share_rounded, label: 'Share report'),
                                ),
                                PopupMenuItem(
                                  value: 'delete',
                                  child: _MenuRow(
                                    icon: Icons.delete_outline_rounded,
                                    label: 'Delete',
                                    color: AppPalette.coral,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      Text(
                        df.format(record.createdAt),
                        style: context.text.bodySmall?.copyWith(
                          color: context.mutedColor,
                          fontSize: 11.5,
                        ),
                      ),
                      const SizedBox(height: 7),
                      Wrap(
                        spacing: 6,
                        runSpacing: 6,
                        children: [
                          PillTag(
                            label: engineShort,
                            icon: Icons.bolt_rounded,
                            dense: true,
                            color: record.engine.contains('Gemini')
                                ? AppPalette.azure
                                : AppPalette.indigo,
                          ),
                          if (record.manualCount > 0)
                            PillTag(
                              label: '+${record.manualCount} manual',
                              dense: true,
                              color: AppPalette.coral,
                            ),
                        ],
                      ),
                      if (noteLine.isNotEmpty) ...[
                        const SizedBox(height: 7),
                        Text(
                          noteLine,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: context.text.bodySmall?.copyWith(
                            color: context.inkColor.withValues(alpha: 0.78),
                            fontSize: 11.5,
                            height: 1.35,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _MenuRow extends StatelessWidget {
  const _MenuRow({required this.icon, required this.label, this.color});
  final IconData icon;
  final String label;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final c = color ?? context.inkColor;
    return Row(
      children: [
        Icon(icon, size: 18, color: c),
        const SizedBox(width: 10),
        Text(
          label,
          style: TextStyle(
            fontFamily: 'PlusJakartaSans',
            fontWeight: FontWeight.w700,
            fontSize: 13.5,
            color: c,
          ),
        ),
      ],
    );
  }
}

class _HistoryThumb extends StatelessWidget {
  const _HistoryThumb({
    required this.record,
    required this.history,
    required this.model,
  });

  final CountRecord record;
  final HistoryController history;
  final CountModel model;

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<Uint8List?>(
      future: history.readAnnotated(record),
      builder: (context, snapshot) {
        final bytes = snapshot.data;
        if (bytes != null) {
          return Image.memory(
            bytes,
            fit: BoxFit.cover,
            gaplessPlayback: true,
            errorBuilder: (_, _, _) => ModelArtwork(model: model, borderRadius: 0),
          );
        }
        return ModelArtwork(model: model, borderRadius: 0, bottomFade: true);
      },
    );
  }
}

class _EmptyHistory extends StatelessWidget {
  const _EmptyHistory({this.onStartCount});
  final VoidCallback? onStartCount;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(32, 12, 32, 120),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            SizedBox(
              width: 190,
              height: 160,
              child: Stack(
                alignment: Alignment.center,
                children: [
                  Transform.rotate(
                    angle: -0.12,
                    child: Container(
                      width: 112,
                      height: 132,
                      decoration: BoxDecoration(
                        color: AppPalette.amber.withValues(alpha: 0.16),
                        borderRadius: BorderRadius.circular(24),
                        border: Border.all(color: AppPalette.amber.withValues(alpha: 0.3)),
                      ),
                    ),
                  ),
                  Transform.rotate(
                    angle: 0.10,
                    child: Container(
                      width: 112,
                      height: 132,
                      decoration: BoxDecoration(
                        color: AppPalette.azure.withValues(alpha: 0.16),
                        borderRadius: BorderRadius.circular(24),
                        border: Border.all(color: AppPalette.azure.withValues(alpha: 0.3)),
                      ),
                    ),
                  ),
                  Container(
                    width: 116,
                    height: 136,
                    decoration: BoxDecoration(
                      gradient: AppPalette.brandGradient,
                      borderRadius: BorderRadius.circular(26),
                      boxShadow: [
                        BoxShadow(
                          color: AppPalette.indigo.withValues(alpha: 0.35),
                          blurRadius: 28,
                          offset: const Offset(0, 14),
                        ),
                      ],
                    ),
                    child: const Icon(Icons.history_rounded, color: Colors.white, size: 46),
                  ),
                  Positioned(
                    right: 12,
                    top: 8,
                    child: Transform.rotate(
                      angle: 0.3,
                      child: Container(
                        width: 46,
                        height: 46,
                        decoration: BoxDecoration(
                          color: AppPalette.amber,
                          borderRadius: BorderRadius.circular(15),
                          border: Border.all(color: Colors.white.withValues(alpha: 0.7), width: 2),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withValues(alpha: 0.18),
                              blurRadius: 12,
                              offset: const Offset(0, 6),
                            ),
                          ],
                        ),
                        child: const Icon(Icons.auto_awesome_rounded,
                            color: AppPalette.ink, size: 21),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 18),
            Text('No saved counts yet', style: context.text.headlineMedium?.copyWith(fontSize: 21)),
            const SizedBox(height: 8),
            Text(
              'Finish a count and tap Save. Your annotated photo, notes and totals will appear here for quick access.',
              textAlign: TextAlign.center,
              style: context.text.bodyMedium?.copyWith(color: context.mutedColor, height: 1.5),
            ),
            const SizedBox(height: 20),
            GradientButton(
              label: 'Start your first count',
              icon: Icons.auto_awesome_rounded,
              expand: false,
              height: 52,
              onPressed: onStartCount,
            ),
          ],
        ),
      ),
    );
  }
}
