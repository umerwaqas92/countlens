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

class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen>
    with SingleTickerProviderStateMixin {
  final PageController _pageController = PageController();
  late final AnimationController _scanController;
  int _index = 0;

  @override
  void initState() {
    super.initState();
    _scanController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2600),
    )..repeat();
  }

  @override
  void dispose() {
    _scanController.dispose();
    _pageController.dispose();
    super.dispose();
  }

  Future<void> _finish() async {
    HapticFeedback.mediumImpact();
    await context.read<SettingsController>().completeOnboarding();
  }

  void _next() {
    if (_index >= 2) {
      _finish();
      return;
    }
    HapticFeedback.selectionClick();
    _pageController.nextPage(
      duration: const Duration(milliseconds: 420),
      curve: Curves.easeOutCubic,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF060B16),
      body: Stack(
        children: [
          const Positioned.fill(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [
                    Color(0xFF060B16),
                    Color(0xFF0B1730),
                    Color(0xFF0A2B45),
                  ],
                  stops: [0.0, 0.55, 1.0],
                ),
              ),
            ),
          ),
          Positioned(
            top: -140,
            right: -120,
            child: _Glow(color: AppPalette.indigo.withValues(alpha: 0.55), size: 420),
          ),
          Positioned(
            bottom: -160,
            left: -140,
            child: _Glow(color: AppPalette.azure.withValues(alpha: 0.34), size: 440),
          ),
          SafeArea(
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(24, 10, 16, 0),
                  child: Row(
                    children: [
                      const BrandMark(size: 34),
                      const SizedBox(width: 10),
                      Text(
                        'CountLens',
                        style: TextStyle(
                          fontFamily: kDisplayFont,
                          color: Colors.white,
                          fontWeight: FontWeight.w700,
                          fontSize: 21,
                          letterSpacing: -0.6,
                        ),
                      ),
                      const Spacer(),
                      TextButton(
                        onPressed: _finish,
                        style: TextButton.styleFrom(
                          foregroundColor: Colors.white.withValues(alpha: 0.72),
                          padding: const EdgeInsets.symmetric(
                              horizontal: 14, vertical: 10),
                        ),
                        child: Text(
                          _index == 2 ? '' : 'Skip',
                          style: const TextStyle(
                            fontFamily: 'PlusJakartaSans',
                            fontWeight: FontWeight.w700,
                            fontSize: 14,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: PageView(
                    controller: _pageController,
                    onPageChanged: (i) => setState(() => _index = i),
                    physics: const BouncingScrollPhysics(),
                    children: [
                      _OnboardingPage(
                        art: _ScanArt(animation: _scanController),
                        title: 'One shot.\nEvery count.',
                        subtitle:
                            'Point at a pile, tap the shutter, and let CountLens mark every item in seconds.',
                      ),
                      const _OnboardingPage(
                        art: _ModelsArt(),
                        title: 'A model for\nevery job.',
                        subtitle:
                            'From steel pipes to blueberries — 38 tuned models in 7 categories, plus AI Vision for anything else.',
                      ),
                      const _OnboardingPage(
                        art: _SaveArt(),
                        title: 'Review. Note.\nSave. Share.',
                        subtitle:
                            'Add missed items, remove extras, attach batch notes, then save to history or export a clean report.',
                      ),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(24, 4, 24, 22),
                  child: Row(
                    children: [
                      for (var i = 0; i < 3; i++) ...[
                        AnimatedContainer(
                          duration: const Duration(milliseconds: 280),
                          curve: Curves.easeOutCubic,
                          width: i == _index ? 28 : 8,
                          height: 8,
                          decoration: BoxDecoration(
                            color: i == _index
                                ? Colors.white
                                : Colors.white.withValues(alpha: 0.28),
                            borderRadius: BorderRadius.circular(100),
                          ),
                        ),
                        const SizedBox(width: 7),
                      ],
                      const Spacer(),
                      GestureDetector(
                        onTap: _next,
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 260),
                          height: 58,
                          padding: EdgeInsets.symmetric(
                              horizontal: _index == 2 ? 22 : 26),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(100),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withValues(alpha: 0.35),
                                blurRadius: 24,
                                offset: const Offset(0, 10),
                              ),
                            ],
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                _index == 2 ? 'Get started' : 'Continue',
                                style: const TextStyle(
                                  fontFamily: 'PlusJakartaSans',
                                  color: AppPalette.ink,
                                  fontWeight: FontWeight.w800,
                                  fontSize: 15,
                                ),
                              ),
                              const SizedBox(width: 8),
                              const Icon(
                                Icons.arrow_forward_rounded,
                                color: AppPalette.ink,
                                size: 19,
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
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

class _Glow extends StatelessWidget {
  const _Glow({required this.color, required this.size});
  final Color color;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: RadialGradient(
          colors: [color, color.withValues(alpha: 0)],
        ),
      ),
    );
  }
}

class _OnboardingPage extends StatelessWidget {
  const _OnboardingPage({
    required this.art,
    required this.title,
    required this.subtitle,
  });

  final Widget art;
  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 26),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Center(
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: SizedBox(width: 320, height: 370, child: art),
              ),
            ),
          ),
          const SizedBox(height: 10),
          Text(
            title,
            style: const TextStyle(
              fontFamily: kDisplayFont,
              color: Colors.white,
              fontWeight: FontWeight.w700,
              fontSize: 36,
              height: 1.05,
              letterSpacing: -1.4,
            ),
          ),
          const SizedBox(height: 12),
          Text(
            subtitle,
            style: TextStyle(
              fontFamily: 'PlusJakartaSans',
              color: Colors.white.withValues(alpha: 0.68),
              fontWeight: FontWeight.w500,
              fontSize: 14.5,
              height: 1.52,
            ),
          ),
          const SizedBox(height: 14),
        ],
      ),
    );
  }
}

// ───────────────────────────── Art: page 1 ─────────────────────────────

class _ScanArt extends StatelessWidget {
  const _ScanArt({required this.animation});
  final Animation<double> animation;

  @override
  Widget build(BuildContext context) {
    return Transform.rotate(
      angle: -0.035,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          // Phone-like card.
          Positioned(
            left: 34,
            top: 6,
            child: Container(
              width: 248,
              height: 328,
              decoration: BoxDecoration(
                color: const Color(0xFF0E162B),
                borderRadius: BorderRadius.circular(38),
                border: Border.all(
                  color: Colors.white.withValues(alpha: 0.20),
                  width: 1.5,
                ),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.55),
                    blurRadius: 44,
                    offset: const Offset(0, 24),
                  ),
                ],
              ),
              child: Column(
                children: [
                  const SizedBox(height: 12),
                  Container(
                    width: 58,
                    height: 6,
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.14),
                      borderRadius: BorderRadius.circular(100),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    child: Row(
                      children: [
                        const Icon(Icons.bolt_rounded,
                            color: AppPalette.amber, size: 16),
                        const SizedBox(width: 5),
                        const Text(
                          'Steel Pipes',
                          style: TextStyle(
                            fontFamily: 'PlusJakartaSans',
                            color: Colors.white,
                            fontWeight: FontWeight.w800,
                            fontSize: 12.5,
                          ),
                        ),
                        const Spacer(),
                        Container(
                          width: 8,
                          height: 8,
                          decoration: const BoxDecoration(
                            color: AppPalette.mint,
                            shape: BoxShape.circle,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 10),
                  Expanded(
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(22),
                      child: Stack(
                        fit: StackFit.expand,
                        children: [
                          Image.asset(
                            'assets/models/steel_pipes.jpg',
                            fit: BoxFit.cover,
                          ),
                          AnimatedBuilder(
                            animation: animation,
                            builder: (context, _) {
                              return Positioned(
                                left: 0,
                                right: 0,
                                top: animation.value * 230,
                                child: Container(
                                  height: 2,
                                  decoration: BoxDecoration(
                                    gradient: LinearGradient(
                                      colors: [
                                        Colors.transparent,
                                        AppPalette.cyan
                                            .withValues(alpha: 0.95),
                                        Colors.transparent,
                                      ],
                                    ),
                                    boxShadow: [
                                      BoxShadow(
                                        color: AppPalette.cyan
                                            .withValues(alpha: 0.6),
                                        blurRadius: 10,
                                      ),
                                    ],
                                  ),
                                ),
                              );
                            },
                          ),
                        ],
                      ),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(14, 10, 14, 14),
                    child: Row(
                      children: [
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'ON-DEVICE',
                              style: TextStyle(
                                fontFamily: 'PlusJakartaSans',
                                fontSize: 8,
                                fontWeight: FontWeight.w700,
                                letterSpacing: 1.2,
                                color: Colors.white.withValues(alpha: 0.45),
                              ),
                            ),
                            const SizedBox(height: 2),
                            const Text(
                              'Smart Count',
                              style: TextStyle(
                                fontFamily: 'PlusJakartaSans',
                                fontSize: 14,
                                fontWeight: FontWeight.w700,
                                color: Colors.white,
                              ),
                            ),
                          ],
                        ),
                        const Spacer(),
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 12, vertical: 8),
                          decoration: BoxDecoration(
                            gradient: AppPalette.buttonGradient,
                            borderRadius: BorderRadius.circular(100),
                          ),
                          child: const Text(
                            'Count',
                            style: TextStyle(
                              fontFamily: 'PlusJakartaSans',
                              color: Colors.white,
                              fontWeight: FontWeight.w700,
                              fontSize: 11.5,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          // Floating speed chip.
          Positioned(
            right: -2,
            top: 46,
            child: _GlassChip(
              icon: Icons.auto_awesome_rounded,
              title: 'Instant markers',
              subtitle: 'every item numbered',
              color: AppPalette.cyan,
            ),
          ),
        ],
      ),
    );
  }
}

class _GlassChip extends StatelessWidget {
  const _GlassChip({
    required this.icon,
    required this.title,
    required this.subtitle,
    this.color = AppPalette.amber,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: const Color(0xFF18233F).withValues(alpha: 0.92),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: Colors.white.withValues(alpha: 0.16)),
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
          Container(
            width: 32,
            height: 32,
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.18),
              borderRadius: BorderRadius.circular(11),
            ),
            child: Icon(icon, color: color, size: 17),
          ),
          const SizedBox(width: 9),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                title,
                style: const TextStyle(
                  fontFamily: 'PlusJakartaSans',
                  color: Colors.white,
                  fontWeight: FontWeight.w800,
                  fontSize: 12.5,
                ),
              ),
              Text(
                subtitle,
                style: TextStyle(
                  fontFamily: 'PlusJakartaSans',
                  color: Colors.white.withValues(alpha: 0.58),
                  fontWeight: FontWeight.w600,
                  fontSize: 10,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

// ───────────────────────────── Art: page 2 ─────────────────────────────

class _ModelsArt extends StatelessWidget {
  const _ModelsArt();

  @override
  Widget build(BuildContext context) {
    final pipes = kModelById['steel_pipes']!;
    final berries = kModelById['blueberries']!;
    final coins = kModelById['coins']!;
    final tubes = kModelById['pencils']!;
    return Stack(
      clipBehavior: Clip.none,
      children: [
        Positioned(
          left: 40,
          top: 22,
          width: 236,
          height: 318,
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.06),
              borderRadius: BorderRadius.circular(40),
              border: Border.all(color: Colors.white.withValues(alpha: 0.14)),
            ),
          ),
        ),
        Positioned(
          left: 8,
          top: 46,
          child: _FloatingModel(model: pipes, size: 150, angle: -0.07),
        ),
        Positioned(
          right: 0,
          top: 14,
          child: _FloatingModel(model: berries, size: 140, angle: 0.06),
        ),
        Positioned(
          left: 58,
          bottom: 8,
          child: _FloatingModel(model: coins, size: 142, angle: 0.045),
        ),
        Positioned(
          right: 6,
          bottom: 34,
          child: _FloatingModel(model: tubes, size: 152, angle: -0.05),
        ),
        Positioned(
          left: 110,
          top: 146,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
            decoration: BoxDecoration(
              gradient: AppPalette.brandGradient,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: Colors.white.withValues(alpha: 0.3)),
              boxShadow: [
                BoxShadow(
                  color: AppPalette.indigo.withValues(alpha: 0.55),
                  blurRadius: 24,
                  offset: const Offset(0, 10),
                ),
              ],
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: const [
                Text(
                  '38',
                  style: TextStyle(
                    fontFamily: 'SpaceGrotesk',
                    color: Colors.white,
                    fontWeight: FontWeight.w700,
                    fontSize: 25,
                    height: 1.0,
                    letterSpacing: -0.9,
                  ),
                ),
                SizedBox(height: 3),
                Text(
                  'MODELS',
                  style: TextStyle(
                    fontFamily: 'PlusJakartaSans',
                    color: Colors.white70,
                    fontWeight: FontWeight.w700,
                    fontSize: 8.5,
                    letterSpacing: 1.4,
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

class _FloatingModel extends StatelessWidget {
  const _FloatingModel({
    required this.model,
    required this.size,
    required this.angle,
  });

  final CountModel model;
  final double size;
  final double angle;

  @override
  Widget build(BuildContext context) {
    return Transform.rotate(
      angle: angle,
      child: Container(
        width: size,
        height: size * 1.08,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(26),
          border: Border.all(color: Colors.white.withValues(alpha: 0.24), width: 1.5),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.45),
              blurRadius: 26,
              offset: const Offset(0, 14),
            ),
          ],
        ),
        child: Stack(
          fit: StackFit.expand,
          children: [
            ModelArtwork(model: model, borderRadius: 25, bottomFade: true),
            Positioned(
              left: 13,
              right: 10,
              bottom: 12,
              child: Text(
                model.name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontFamily: 'PlusJakartaSans',
                  color: Colors.white,
                  fontWeight: FontWeight.w700,
                  fontSize: 14,
                  letterSpacing: -0.2,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ───────────────────────────── Art: page 3 ─────────────────────────────

class _SaveArt extends StatelessWidget {
  const _SaveArt();

  @override
  Widget build(BuildContext context) {
    return Stack(
      clipBehavior: Clip.none,
      children: [
        Positioned(
          left: 22,
          top: 22,
          right: 22,
          child: Transform.rotate(
            angle: -0.025,
            child: Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: const Color(0xFF101A30),
                borderRadius: BorderRadius.circular(32),
                border: Border.all(color: Colors.white.withValues(alpha: 0.18)),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.5),
                    blurRadius: 36,
                    offset: const Offset(0, 18),
                  ),
                ],
              ),
              child: Column(
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(22),
                    child: AspectRatio(
                      aspectRatio: 4 / 3,
                      child: Stack(
                        fit: StackFit.expand,
                        children: [
                          Image.asset(
                            'assets/models/coins.jpg',
                            fit: BoxFit.cover,
                          ),
                        ],
                      ),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(8, 12, 8, 8),
                    child: Row(
                      children: [
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: const [
                            Text(
                              'REPORT',
                              style: TextStyle(
                                fontFamily: 'PlusJakartaSans',
                                color: Colors.white38,
                                fontSize: 8.5,
                                fontWeight: FontWeight.w700,
                                letterSpacing: 1.3,
                              ),
                            ),
                            SizedBox(height: 2),
                            Text(
                              'PNG export',
                              style: TextStyle(
                                fontFamily: 'PlusJakartaSans',
                                color: Colors.white,
                                fontSize: 14,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ],
                        ),
                        const Spacer(),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            _MiniAction(icon: Icons.sticky_note_2_rounded, label: 'Notes'),
                            const SizedBox(height: 8),
                            _MiniAction(icon: Icons.ios_share_rounded, label: 'Share'),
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
        Positioned(
          left: -2,
          bottom: 6,
          child: Transform.rotate(
            angle: -0.045,
            child: const _GlassChip(
              icon: Icons.straighten_rounded,
              title: 'Notes & totals',
              subtitle: 'Metres, batch, inspector',
              color: AppPalette.mint,
            ),
          ),
        ),
        Positioned(
          right: 4,
          top: 0,
          child: Transform.rotate(
            angle: 0.06,
            child: const _GlassChip(
              icon: Icons.check_circle_rounded,
              title: 'Saved',
              subtitle: 'History + report',
              color: AppPalette.amber,
            ),
          ),
        ),
      ],
    );
  }
}

class _MiniAction extends StatelessWidget {
  const _MiniAction({required this.icon, required this.label});
  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 13, color: Colors.white.withValues(alpha: 0.72)),
        const SizedBox(width: 5),
        Text(
          label,
          style: TextStyle(
            fontFamily: 'PlusJakartaSans',
            color: Colors.white.withValues(alpha: 0.72),
            fontWeight: FontWeight.w700,
            fontSize: 10.5,
          ),
        ),
      ],
    );
  }
}
