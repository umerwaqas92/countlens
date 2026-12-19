// Copyright (c) 2026 Umer Waqas. All rights reserved.
// Author: Umer Waqas

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../data/model_catalog.dart';
import '../models/count_model.dart';
import '../services/settings_controller.dart';
import '../theme/app_theme.dart';
import '../widgets/brand_logo.dart';
import '../widgets/model_art.dart';
import '../widgets/scan_tips.dart';
import '../widgets/ui_kit.dart';
import 'camera_screen.dart';
import 'model_manager_screen.dart';
import 'model_picker.dart';
import 'settings_screen.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  Future<void> _openModel(BuildContext context, CountModel model) async {
    await context.read<SettingsController>().setLastModel(model.id);
    if (!context.mounted) return;
    await Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => CameraScreen(model: model)),
    );
  }

  Future<void> _pickAndOpen(BuildContext context,
      {String initialCategory = 'All'}) async {
    final CountModel? picked;
    if (initialCategory == 'All') {
      picked = await showModelPickerSheet(
        context,
        selectedId: context.read<SettingsController>().lastModelId,
      );
    } else {
      picked = await Navigator.of(context).push<CountModel>(
        MaterialPageRoute(
          builder: (_) => ModelManagerScreen(initialCategory: initialCategory),
        ),
      );
    }
    if (picked != null && context.mounted) {
      await _openModel(context, picked);
    }
  }

  Future<void> _openLibrary(BuildContext context) async {
    final picked = await Navigator.of(context).push<CountModel>(
      MaterialPageRoute(
        builder: (_) => ModelManagerScreen(
          autofocusSearch: true,
          selectedId: context.read<SettingsController>().lastModelId,
        ),
      ),
    );
    if (picked != null && context.mounted) {
      await _openModel(context, picked);
    }
  }

  @override
  Widget build(BuildContext context) {
    final settings = context.watch<SettingsController>();
    final recents = [
      for (final id in settings.recentIds)
        if (kModelById[id] != null) kModelById[id]!,
    ];

    return CustomScrollView(
      physics: const BouncingScrollPhysics(
          parent: AlwaysScrollableScrollPhysics()),
      slivers: [
        SliverToBoxAdapter(
          child: SafeArea(
            bottom: false,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 10, 20, 16),
                  child: Row(
                    children: [
                      const Expanded(
                        child: Align(
                          alignment: Alignment.centerLeft,
                          child: BrandWordmark(size: 38, showTagline: true),
                        ),
                      ),
                      const SizedBox(width: 8),
                      GlassIconButton(
                        icon: Icons.search_rounded,
                        size: 44,
                        radius: 14,
                        tooltip: 'Search models',
                        onTap: () => _openLibrary(context),
                      ),
                      const SizedBox(width: 8),
                      GlassIconButton(
                        icon: Icons.tune_rounded,
                        size: 44,
                        radius: 14,
                        tooltip: 'Settings',
                        onTap: () => Navigator.of(context).push(
                          MaterialPageRoute(
                              builder: (_) => const SettingsScreen()),
                        ),
                      ),
                    ],
                  ),
                ),
                _HeroBanner(onTap: () => _pickAndOpen(context)),
                const SizedBox(height: 12),
                const ScanTipsCard(),
                const SizedBox(height: 22),
                if (recents.isNotEmpty) ...[
                  const SectionHeader(
                    title: 'Continue counting',
                    subtitle: 'Your recently used models',
                  ),
                  const SizedBox(height: 12),
                  SizedBox(
                    height: 102,
                    child: ListView.separated(
                      scrollDirection: Axis.horizontal,
                      padding: const EdgeInsets.symmetric(horizontal: 20),
                      itemCount: recents.length,
                      separatorBuilder: (_, _) => const SizedBox(width: 10),
                      itemBuilder: (context, i) => _RecentCard(
                        model: recents[i],
                        onTap: () => _openModel(context, recents[i]),
                      ),
                    ),
                  ),
                  const SizedBox(height: 26),
                ],
                SectionHeader(
                  title: 'Browse models',
                  subtitle:
                      '${kCountModels.length} tuned models · ${kOrderedCategories.length} categories',
                  actionLabel: 'All models',
                  onAction: () => _openLibrary(context),
                ),
                const SizedBox(height: 16),
                for (final category in kOrderedCategories) ...[
                  SectionHeader(
                    title: category,
                    subtitle: '${modelsInCategory(category).length} models',
                    actionLabel: 'See all',
                    onAction: () =>
                        _pickAndOpen(context, initialCategory: category),
                  ),
                  const SizedBox(height: 12),
                  SizedBox(
                    height: 168,
                    child: ListView.separated(
                      scrollDirection: Axis.horizontal,
                      padding: const EdgeInsets.symmetric(horizontal: 20),
                      itemCount: modelsInCategory(category).length,
                      separatorBuilder: (_, _) => const SizedBox(width: 12),
                      itemBuilder: (context, i) {
                        final m = modelsInCategory(category)[i];
                        return ModelCard(
                          model: m,
                          onTap: () => _openModel(context, m),
                        );
                      },
                    ),
                  ),
                  const SizedBox(height: 26),
                ],
                const SizedBox(height: 100),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _HeroBanner extends StatelessWidget {
  const _HeroBanner({required this.onTap});
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Container(
        height: 208,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(28),
          gradient: AppPalette.darkBanner,
          boxShadow: [
            BoxShadow(
              color: const Color(0xFF0B1B3A).withValues(alpha: 0.30),
              blurRadius: 30,
              offset: const Offset(0, 14),
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(28),
          child: Stack(
            children: [
              const Positioned.fill(
                child: CustomPaint(painter: _HeroBackdropPainter()),
              ),
              // Copy + CTA. Right padding reserves room for the photo card.
              Positioned.fill(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(20, 18, 138, 18),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Container(
                            width: 6,
                            height: 6,
                            decoration: const BoxDecoration(
                              color: AppPalette.amber,
                              shape: BoxShape.circle,
                            ),
                          ),
                          const SizedBox(width: 7),
                          Text(
                            'SMART OBJECT COUNTING',
                            maxLines: 1,
                            overflow: TextOverflow.clip,
                            style: TextStyle(
                              fontFamily: kBodyFont,
                              color: Colors.white.withValues(alpha: 0.62),
                              fontWeight: FontWeight.w700,
                              fontSize: 8.6,
                              letterSpacing: 1.15,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: Alignment.centerLeft,
                        child: Text(
                          'Count anything',
                          maxLines: 1,
                          softWrap: false,
                          style: TextStyle(
                            fontFamily: kDisplayFont,
                            color: Colors.white,
                            fontWeight: FontWeight.w700,
                            fontSize: 26.5,
                            height: 1.06,
                            letterSpacing: -1.0,
                          ),
                        ),
                      ),
                      FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: Alignment.centerLeft,
                        child: Text(
                          'in one shot.',
                          maxLines: 1,
                          softWrap: false,
                          style: TextStyle(
                            fontFamily: kDisplayFont,
                            color: Colors.white,
                            fontWeight: FontWeight.w700,
                            fontSize: 26.5,
                            height: 1.06,
                            letterSpacing: -1.0,
                          ),
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'Snap a photo. Every item marked in seconds.',
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontFamily: kBodyFont,
                          color: Colors.white.withValues(alpha: 0.62),
                          fontWeight: FontWeight.w500,
                          fontSize: 11.5,
                          height: 1.42,
                        ),
                      ),
                      const Spacer(),
                      GestureDetector(
                        onTap: () {
                          HapticFeedback.selectionClick();
                          onTap();
                        },
                        child: Container(
                          height: 42,
                          padding: const EdgeInsets.fromLTRB(16, 0, 12, 0),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(100),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withValues(alpha: 0.22),
                                blurRadius: 14,
                                offset: const Offset(0, 6),
                              ),
                            ],
                          ),
                          child: const Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                'Start counting',
                                style: TextStyle(
                                  fontFamily: kBodyFont,
                                  color: AppPalette.ink,
                                  fontWeight: FontWeight.w700,
                                  fontSize: 13,
                                ),
                              ),
                              SizedBox(width: 7),
                              Icon(Icons.arrow_forward_rounded,
                                  color: AppPalette.ink, size: 17),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              // Photo preview card.
              Positioned(
                right: 14,
                top: 22,
                bottom: 22,
                width: 116,
                child: Transform.rotate(
                  angle: 0.055,
                  child: Container(
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(22),
                      border: Border.all(
                        color: Colors.white.withValues(alpha: 0.26),
                        width: 1.4,
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.45),
                          blurRadius: 24,
                          offset: const Offset(0, 14),
                        ),
                      ],
                    ),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(20.5),
                      child: Stack(
                        fit: StackFit.expand,
                        children: [
                          Image.asset(
                            'assets/models/steel_pipes.jpg',
                            fit: BoxFit.cover,
                            filterQuality: FilterQuality.medium,
                          ),
                          DecoratedBox(
                            decoration: BoxDecoration(
                              gradient: LinearGradient(
                                begin: Alignment.topCenter,
                                end: Alignment.bottomCenter,
                                stops: const [0.0, 0.45, 1.0],
                                colors: [
                                  Colors.black.withValues(alpha: 0.25),
                                  Colors.transparent,
                                  Colors.black.withValues(alpha: 0.86),
                                ],
                              ),
                            ),
                          ),
                          Positioned(
                            left: 10,
                            right: 8,
                            bottom: 11,
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Text(
                                  'Steel Pipes',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontFamily: kBodyFont,
                                    color: Colors.white,
                                    fontWeight: FontWeight.w700,
                                    fontSize: 11.5,
                                    height: 1.15,
                                  ),
                                ),
                                const SizedBox(height: 3),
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
                                    const SizedBox(width: 4),
                                    Flexible(
                                      child: Text(
                                        'Ready to scan',
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: TextStyle(
                                          fontFamily: kBodyFont,
                                          color: Colors.white.withValues(alpha: 0.85),
                                          fontWeight: FontWeight.w600,
                                          fontSize: 9.5,
                                          height: 1.1,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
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

class _HeroBackdropPainter extends CustomPainter {
  const _HeroBackdropPainter();

  @override
  void paint(Canvas canvas, Size size) {
    // Soft blue light behind the photo card.
    final glowCenter = Offset(size.width * 0.82, size.height * 0.35);
    final glowRect = Rect.fromCircle(center: glowCenter, radius: size.width * 0.52);
    canvas.drawCircle(
      glowCenter,
      size.width * 0.52,
      Paint()
        ..shader = RadialGradient(
          colors: [
            const Color(0xFF3B82F6).withValues(alpha: 0.42),
            const Color(0xFF0EA5E9).withValues(alpha: 0.12),
            Colors.transparent,
          ],
          stops: const [0.0, 0.5, 1.0],
        ).createShader(glowRect),
    );

    // Fine dot grid for texture.
    final dot = Paint()..color = Colors.white.withValues(alpha: 0.075);
    const gap = 18.0;
    for (double y = 14; y < size.height; y += gap) {
      for (double x = 12; x < size.width * 0.58; x += gap) {
        canvas.drawCircle(Offset(x, y), 0.9, dot);
      }
    }

    // Subtle arc line.
    final arc = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2
      ..color = Colors.white.withValues(alpha: 0.08);
    canvas.drawCircle(
      Offset(size.width * 0.90, size.height * 0.10),
      size.height * 0.62,
      arc,
    );
    canvas.drawCircle(
      Offset(size.width * 0.90, size.height * 0.10),
      size.height * 0.80,
      arc,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _RecentCard extends StatelessWidget {
  const _RecentCard({required this.model, required this.onTap});
  final CountModel model;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(20);
    return SizedBox(
      width: 178,
      height: 102,
      child: Material(
        color: context.cardBg,
        borderRadius: radius,
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: () {
            HapticFeedback.selectionClick();
            onTap();
          },
          child: Container(
            padding: const EdgeInsets.all(9),
            decoration: BoxDecoration(
              borderRadius: radius,
              border: Border.all(color: context.lineColor),
            ),
            child: Row(
              children: [
                SizedBox(
                  width: 68,
                  height: 84,
                  child: ModelArtwork(
                      model: model, borderRadius: 15, showIcon: false),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        model.name,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: context.text.titleMedium
                            ?.copyWith(fontSize: 13.5, height: 1.2),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        model.category,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: context.text.bodySmall?.copyWith(
                          color: context.mutedColor,
                          fontSize: 10.5,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Container(
                        width: 26,
                        height: 26,
                        decoration: BoxDecoration(
                          color: AppPalette.indigo.withValues(alpha: 0.10),
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(
                          Icons.arrow_forward_rounded,
                          size: 14,
                          color: AppPalette.indigo,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
