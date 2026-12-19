// Copyright (c) 2026 Umer Waqas. All rights reserved.
// Author: Umer Waqas

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../services/history_controller.dart';
import '../services/settings_controller.dart';
import '../theme/app_theme.dart';
import 'camera_screen.dart';
import 'history_screen.dart';
import 'home_screen.dart';
import 'model_picker.dart';

class RootShell extends StatefulWidget {
  const RootShell({super.key});

  @override
  State<RootShell> createState() => _RootShellState();
}

class _RootShellState extends State<RootShell> {
  int _index = 0;

  Future<void> _startCount() async {
    final settings = context.read<SettingsController>();
    final picked = await showModelPickerSheet(
      context,
      selectedId: settings.lastModelId,
      title: 'Start a new count',
    );
    if (picked == null || !mounted) return;
    await settings.setLastModel(picked.id);
    if (!mounted) return;
    await Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => CameraScreen(model: picked)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final saved = context.watch<HistoryController>().records.length;
    final bottomInset = MediaQuery.of(context).padding.bottom;

    return Scaffold(
      extendBody: true,
      backgroundColor: context.pageBg,
      body: IndexedStack(
        index: _index,
        children: [
          const HomeScreen(),
          HistoryScreen(onStartCount: _startCount),
        ],
      ),
      bottomNavigationBar: Padding(
        padding: EdgeInsets.only(bottom: bottomInset > 0 ? 6 : 12),
        child: SizedBox(
          height: 88,
          child: Stack(
            clipBehavior: Clip.none,
            alignment: Alignment.bottomCenter,
            children: [
              // Bar.
              Container(
                height: 66,
                margin: const EdgeInsets.symmetric(horizontal: 20),
                decoration: BoxDecoration(
                  color: context.cardBg,
                  borderRadius: BorderRadius.circular(28),
                  border: Border.all(color: context.lineColor),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: context.isDark ? 0.45 : 0.10),
                      blurRadius: 26,
                      offset: const Offset(0, 10),
                    ),
                  ],
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: _NavItem(
                        label: 'Home',
                        icon: Icons.home_rounded,
                        selected: _index == 0,
                        onTap: () {
                          HapticFeedback.selectionClick();
                          setState(() => _index = 0);
                        },
                      ),
                    ),
                    const SizedBox(width: 72),
                    Expanded(
                      child: _NavItem(
                        label: 'History',
                        icon: Icons.history_rounded,
                        selected: _index == 1,
                        badge: saved > 0 ? (saved > 99 ? '99+' : '$saved') : null,
                        onTap: () {
                          HapticFeedback.selectionClick();
                          setState(() => _index = 1);
                        },
                      ),
                    ),
                  ],
                ),
              ),
              // Center camera button.
              Positioned(
                top: 0,
                child: _CameraFab(onTap: _startCount),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _NavItem extends StatelessWidget {
  const _NavItem({
    required this.label,
    required this.icon,
    required this.selected,
    required this.onTap,
    this.badge,
  });

  final String label;
  final IconData icon;
  final bool selected;
  final VoidCallback onTap;
  final String? badge;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: Center(
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 220),
          curve: Curves.easeOutCubic,
          padding: EdgeInsets.symmetric(horizontal: selected ? 10 : 8, vertical: 10),
          decoration: BoxDecoration(
            color: selected
                ? AppPalette.indigo.withValues(alpha: context.isDark ? 0.24 : 0.10)
                : Colors.transparent,
            borderRadius: BorderRadius.circular(100),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Stack(
                clipBehavior: Clip.none,
                children: [
                  Icon(
                    icon,
                    size: 21,
                    color: selected ? AppPalette.indigo : context.mutedColor,
                  ),
                  if (badge != null)
                    Positioned(
                      right: -11,
                      top: -7,
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 4.5, vertical: 1.5),
                        decoration: BoxDecoration(
                          color: AppPalette.coral,
                          borderRadius: BorderRadius.circular(100),
                          border: Border.all(color: context.cardBg, width: 1.5),
                        ),
                        child: Text(
                          badge!,
                          style: const TextStyle(
                            fontFamily: 'PlusJakartaSans',
                            color: Colors.white,
                            fontWeight: FontWeight.w700,
                            fontSize: 8,
                            height: 1.1,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
              if (selected) ...[
                const SizedBox(width: 6),
                Flexible(
                  child: Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontFamily: 'PlusJakartaSans',
                      fontWeight: FontWeight.w700,
                      fontSize: 12.5,
                      color: context.isDark ? Colors.white : AppPalette.indigo,
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _CameraFab extends StatefulWidget {
  const _CameraFab({required this.onTap});
  final VoidCallback onTap;

  @override
  State<_CameraFab> createState() => _CameraFabState();
}

class _CameraFabState extends State<_CameraFab> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTapDown: (_) => setState(() => _pressed = true),
      onTapCancel: () => setState(() => _pressed = false),
      onTapUp: (_) {
        setState(() => _pressed = false);
        HapticFeedback.mediumImpact();
        widget.onTap();
      },
      child: AnimatedScale(
        scale: _pressed ? 0.93 : 1.0,
        duration: const Duration(milliseconds: 110),
        child: Container(
          width: 68,
          height: 68,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: context.cardBg,
            boxShadow: [
              BoxShadow(
                color: AppPalette.indigo.withValues(alpha: 0.42),
                blurRadius: 22,
                offset: const Offset(0, 10),
              ),
            ],
          ),
          padding: const EdgeInsets.all(5),
          child: Container(
            decoration: const BoxDecoration(
              shape: BoxShape.circle,
              gradient: AppPalette.brandGradient,
            ),
            child: const Icon(
              Icons.center_focus_strong_rounded,
              color: Colors.white,
              size: 28,
            ),
          ),
        ),
      ),
    );
  }
}
