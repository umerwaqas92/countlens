// Copyright (c) 2026 Umer Waqas. All rights reserved.
// Author: Umer Waqas

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../theme/app_theme.dart';

/// One piece of counting guidance shown in the live-camera ticker and the
/// "Scan tips" sheet (and summarised on the home card).
class ScanTip {
  const ScanTip({
    required this.icon,
    required this.tip,
    required this.title,
    required this.body,
  });

  final IconData icon;

  /// Short one-line coach line for the live camera ticker.
  final String tip;

  /// Heading inside the tips sheet.
  final String title;

  /// Explanation inside the tips sheet.
  final String body;
}

const List<ScanTip> kScanTips = [
  ScanTip(
    icon: Icons.wallpaper_rounded,
    tip: 'Plain, contrasting background counts best',
    title: 'Use a plain, contrasting background',
    body:
        'Lay items on a plain surface that differs from them — a white sheet '
        'for dark items, a dark table for light ones. Busy, patterned or '
        'same-coloured backgrounds cause missed or extra counts.',
  ),
  ScanTip(
    icon: Icons.light_mode_rounded,
    tip: 'Even light helps · auto flash in the dark',
    title: 'Give it even, soft light',
    body:
        'Bright, even light with few hard shadows gives the cleanest count. '
        'In a dark room the flash turns on automatically on phones with a '
        'torch — no need to switch it on yourself.',
  ),
  ScanTip(
    icon: Icons.scatter_plot_rounded,
    tip: 'Spread items apart — no overlaps',
    title: 'Keep items separate',
    body:
        'Leave a little space between items. Stacks, touching edges and '
        'overlapping objects look like one shape to the counter. Keep every '
        'item fully inside the frame too.',
  ),
  ScanTip(
    icon: Icons.center_focus_strong_rounded,
    tip: 'Fill the frame · hold steady',
    title: 'Fill the frame and hold steady',
    body:
        'Hold the phone flat above the items, 20–30 cm away, and let the '
        'items fill most of the frame. Avoid glare and reflections on shiny '
        'surfaces by tilting slightly.',
  ),
  ScanTip(
    icon: Icons.motion_photos_on_rounded,
    tip: 'Live count updates as you move',
    title: 'Let Live count guide you',
    body:
        'With Live count on, numbered markers update while you move the '
        'camera — use it to find the best angle. Tap the shutter to freeze '
        'the frame; you can add or remove markers before saving.',
  ),
];

/// A compact, tappable card on the home screen that opens [showScanTipsSheet].
class ScanTipsCard extends StatelessWidget {
  const ScanTipsCard({super.key});

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(20);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Material(
        color: context.cardBg,
        borderRadius: radius,
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: () {
            HapticFeedback.selectionClick();
            showScanTipsSheet(context);
          },
          child: Container(
            padding: const EdgeInsets.fromLTRB(12, 11, 12, 11),
            decoration: BoxDecoration(
              borderRadius: radius,
              border: Border.all(color: context.lineColor),
            ),
            child: Row(
              children: [
                Container(
                  width: 38,
                  height: 38,
                  decoration: BoxDecoration(
                    color: AppPalette.amber.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Icon(
                    Icons.tips_and_updates_rounded,
                    color: AppPalette.amber,
                    size: 20,
                  ),
                ),
                const SizedBox(width: 11),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'For a perfect count',
                        style: context.text.titleMedium?.copyWith(fontSize: 13.5),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'Plain background · even light · no overlaps',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: context.text.bodySmall?.copyWith(
                          color: context.mutedColor,
                          fontSize: 11.5,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 6),
                Icon(
                  Icons.chevron_right_rounded,
                  color: context.mutedColor,
                  size: 20,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Rotating one-line coach mark shown under the live camera frame.
/// Tapping it opens the full tips sheet.
class ScanTipTicker extends StatefulWidget {
  const ScanTipTicker({
    super.key,
    this.interval = const Duration(seconds: 4),
  });

  final Duration interval;

  @override
  State<ScanTipTicker> createState() => _ScanTipTickerState();
}

class _ScanTipTickerState extends State<ScanTipTicker> {
  int _index = 0;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(widget.interval, (_) {
      if (!mounted) return;
      setState(() => _index = (_index + 1) % kScanTips.length);
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final tip = kScanTips[_index];
    return Center(
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () {
          HapticFeedback.selectionClick();
          showScanTipsSheet(context);
        },
        child: Container(
          padding: const EdgeInsets.fromLTRB(11, 7, 9, 7),
          decoration: BoxDecoration(
            color: const Color(0x8C0B1220),
            borderRadius: BorderRadius.circular(100),
            border: Border.all(color: Colors.white.withValues(alpha: 0.12)),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(tip.icon, color: AppPalette.amber, size: 14),
              const SizedBox(width: 7),
              Flexible(
                child: AnimatedSwitcher(
                  duration: const Duration(milliseconds: 260),
                  child: Text(
                    tip.tip,
                    key: ValueKey(_index),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    softWrap: false,
                    style: TextStyle(
                      fontFamily: kBodyFont,
                      color: Colors.white.withValues(alpha: 0.86),
                      fontWeight: FontWeight.w600,
                      fontSize: 11.5,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 4),
              Icon(
                Icons.info_outline_rounded,
                color: Colors.white.withValues(alpha: 0.55),
                size: 14,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Modal sheet with the full "how to get an accurate count" guidance.
Future<void> showScanTipsSheet(BuildContext context) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    backgroundColor: Theme.of(context).colorScheme.surface,
    builder: (sheetContext) {
      final maxH = MediaQuery.of(sheetContext).size.height * 0.88;
      return ConstrainedBox(
        constraints: BoxConstraints(maxHeight: maxH),
        child: SafeArea(
          top: false,
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  children: [
                    Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                        color: AppPalette.amber.withValues(alpha: 0.14),
                        borderRadius: BorderRadius.circular(13),
                      ),
                      child: const Icon(
                        Icons.tips_and_updates_rounded,
                        color: AppPalette.amber,
                        size: 21,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Scan tips for a perfect count',
                            style: sheetContext.text.titleLarge?.copyWith(
                              fontSize: 18,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            'A clean setup matters more than a steady hand.',
                            style: sheetContext.text.bodySmall?.copyWith(
                              color: sheetContext.mutedColor,
                              fontSize: 12,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                for (var i = 0; i < kScanTips.length; i++) ...[
                  _TipRow(index: i + 1, tip: kScanTips[i]),
                  const SizedBox(height: 10),
                ],
                const SizedBox(height: 4),
                FilledButton(
                  onPressed: () => Navigator.of(sheetContext).pop(),
                  style: FilledButton.styleFrom(
                    minimumSize: const Size.fromHeight(48),
                    shape: const StadiumBorder(),
                  ),
                  child: const Text('Got it'),
                ),
              ],
            ),
          ),
        ),
      );
    },
  );
}

class _TipRow extends StatelessWidget {
  const _TipRow({required this.index, required this.tip});

  final int index;
  final ScanTip tip;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(12, 12, 12, 12),
      decoration: BoxDecoration(
        color: AppPalette.amber.withValues(alpha: 0.07),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: AppPalette.amber.withValues(alpha: 0.20),
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 32,
            height: 32,
            decoration: BoxDecoration(
              color: AppPalette.amber.withValues(alpha: 0.16),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(tip.icon, color: AppPalette.amber, size: 17),
          ),
          const SizedBox(width: 11),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Text(
                        tip.title,
                        style: context.text.titleMedium?.copyWith(fontSize: 13.5),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 3),
                Text(
                  tip.body,
                  style: context.text.bodySmall?.copyWith(
                    color: context.mutedColor,
                    fontSize: 12,
                    height: 1.4,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
