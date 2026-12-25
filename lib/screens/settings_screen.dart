// Copyright (c) 2026 Umer Waqas. All rights reserved.
// Author: Umer Waqas

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';

import '../services/history_controller.dart';
import '../services/settings_controller.dart';
import '../theme/app_theme.dart';
import '../widgets/ui_kit.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  late final TextEditingController _keyController;
  bool _obscure = true;

  @override
  void initState() {
    super.initState();
    _keyController = TextEditingController(
      text: context.read<SettingsController>().geminiKey,
    );
  }

  @override
  void dispose() {
    _keyController.dispose();
    super.dispose();
  }

  void _snack(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _saveKey() async {
    FocusScope.of(context).unfocus();
    try {
      await context.read<SettingsController>().setGeminiKey(_keyController.text);
    } catch (_) {
      if (!mounted) return;
      _snack('Could not save the key in secure storage on this device.');
      return;
    }
    if (!mounted) return;
    HapticFeedback.selectionClick();
    _snack(_keyController.text.trim().isEmpty
        ? 'Gemini key removed. Smart Count will be used.'
        : 'Gemini key saved securely on this device.');
  }

  static final Uri _privacyPolicyUri = Uri.parse(
    'https://umerwaqas92.github.io/countlens/landing/privacy.html',
  );

  Future<void> _openPrivacyPolicy() async {
    var opened = false;
    try {
      opened = await launchUrl(_privacyPolicyUri, mode: LaunchMode.externalApplication);
    } catch (_) {
      opened = false;
    }
    if (!opened && mounted) {
      _snack('Could not open the privacy policy link.');
    }
  }

  Future<void> _clearHistory(HistoryController history) async {
    if (history.isEmpty) return;
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Clear all history?'),
        content: Text(
          'This removes all ${history.records.length} saved counts and their images from this device. It cannot be undone.',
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
            child: const Text('Clear all'),
          ),
        ],
      ),
    );
    if (ok == true) {
      await history.clearAll();
      if (!mounted) return;
      HapticFeedback.mediumImpact();
      _snack('History cleared.');
    }
  }

  @override
  Widget build(BuildContext context) {
    final settings = context.watch<SettingsController>();
    final history = context.watch<HistoryController>();

    return Scaffold(
      backgroundColor: context.pageBg,
      body: SafeArea(
        child: Column(
          children: [
            const PageTopBar(
              title: 'Settings',
              subtitle: 'Tune how CountLens looks and counts',
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(20, 4, 20, 36),
                children: [
                  const _SectionLabel('Appearance'),
                  _SettingsCard(
                    child: Row(
                      children: [
                        Expanded(
                          child: _ThemeOption(
                            label: 'System',
                            icon: Icons.brightness_auto_rounded,
                            selected: settings.themeMode == ThemeMode.system,
                            onTap: () => settings.setThemeMode(ThemeMode.system),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: _ThemeOption(
                            label: 'Light',
                            icon: Icons.light_mode_rounded,
                            selected: settings.themeMode == ThemeMode.light,
                            onTap: () => settings.setThemeMode(ThemeMode.light),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: _ThemeOption(
                            label: 'Dark',
                            icon: Icons.dark_mode_rounded,
                            selected: settings.themeMode == ThemeMode.dark,
                            onTap: () => settings.setThemeMode(ThemeMode.dark),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 22),
                  const _SectionLabel('Counting engine'),
                  _EngineCard(
                    icon: Icons.bolt_rounded,
                    iconColors: const [Color(0xFF2F6BFF), Color(0xFF1D4ED8)],
                    title: 'Smart Count',
                    badge: 'On-device',
                    description:
                        'Fast, private and works offline. Tuned circle and blob detection for round, scattered and boxed items.',
                    selected: settings.engine == CountingEngine.smart,
                    onTap: () {
                      HapticFeedback.selectionClick();
                      settings.setEngine(CountingEngine.smart);
                    },
                  ),
                  const SizedBox(height: 10),
                  _EngineCard(
                    icon: Icons.auto_awesome_rounded,
                    iconColors: const [Color(0xFF0EA5E9), Color(0xFF2563EB)],
                    title: 'AI Vision · Gemini',
                    badge: 'Any object',
                    description:
                        'Most accurate for mixed or unusual items. Sends the cropped photo to Google Gemini and returns a marker for every object.',
                    selected: settings.engine == CountingEngine.gemini,
                    onTap: () {
                      HapticFeedback.selectionClick();
                      settings.setEngine(CountingEngine.gemini);
                    },
                  ),
                  if (settings.engine == CountingEngine.gemini &&
                      !settings.hasGeminiKey) ...[
                    const SizedBox(height: 10),
                    const InfoBanner(
                      message:
                          'Add your Gemini API key below. Until then, counts automatically fall back to Smart Count.',
                      icon: Icons.key_rounded,
                      color: AppPalette.amber,
                    ),
                  ],
                  const SizedBox(height: 22),
                  const _SectionLabel('Gemini API key'),
                  _SettingsCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        TextField(
                          controller: _keyController,
                          obscureText: _obscure,
                          autocorrect: false,
                          enableSuggestions: false,
                          keyboardType: TextInputType.visiblePassword,
                          decoration: InputDecoration(
                            hintText: 'Paste your Gemini API key (AIza…)',
                            prefixIcon: Icon(Icons.key_rounded,
                                color: context.mutedColor, size: 20),
                            suffixIcon: IconButton(
                              tooltip: _obscure ? 'Show key' : 'Hide key',
                              icon: Icon(
                                _obscure
                                    ? Icons.visibility_rounded
                                    : Icons.visibility_off_rounded,
                                size: 20,
                                color: context.mutedColor,
                              ),
                              onPressed: () => setState(() => _obscure = !_obscure),
                            ),
                          ),
                        ),
                        const SizedBox(height: 10),
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.center,
                          children: [
                            Expanded(
                              child: Text(
                                'Create a key at aistudio.google.com/apikey. Stored in this device\'s secure storage (Keystore / Keychain) and sent directly to Google. Google Gemini API usage may incur charges.',
                                style: context.text.bodySmall?.copyWith(
                                  color: context.mutedColor,
                                  height: 1.4,
                                ),
                              ),
                            ),
                            const SizedBox(width: 10),
                            GradientButton(
                              label: 'Save key',
                              icon: Icons.check_rounded,
                              height: 44,
                              expand: false,
                              onPressed: _saveKey,
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 22),
                  const _SectionLabel('Feedback & data'),
                  _SettingsCard(
                    padding: EdgeInsets.zero,
                    child: Column(
                      children: [
                        SwitchListTile.adaptive(
                          value: settings.haptics,
                          onChanged: settings.setHaptics,
                          title: Text('Haptic feedback', style: context.text.titleMedium),
                          subtitle: Text(
                            'A light tap when adding, removing or saving markers.',
                            style: context.text.bodySmall?.copyWith(color: context.mutedColor),
                          ),
                          secondary: _RowIcon(icon: Icons.vibration_rounded),
                          contentPadding:
                              const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
                        ),
                        Divider(height: 1, color: context.lineColor),
                        ListTile(
                          onTap: history.isEmpty ? null : () => _clearHistory(history),
                          contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 2),
                          leading: const _RowIcon(icon: Icons.delete_sweep_rounded),
                          title: Text('Clear saved history', style: context.text.titleMedium),
                          subtitle: Text(
                            history.isEmpty
                                ? 'No saved counts yet.'
                                : '${history.records.length} saved ${history.records.length == 1 ? 'count' : 'counts'} stored on this device.',
                            style: context.text.bodySmall?.copyWith(color: context.mutedColor),
                          ),
                          trailing: Icon(Icons.chevron_right_rounded, color: context.mutedColor),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 22),
                  const _SectionLabel('About'),
                  _SettingsCard(
                    padding: EdgeInsets.zero,
                    child: Column(
                      children: [
                        ListTile(
                          contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 2),
                          leading: const _RowIcon(icon: Icons.replay_rounded),
                          title: Text('Replay intro', style: context.text.titleMedium),
                          subtitle: Text(
                            'Show the welcome tour again.',
                            style: context.text.bodySmall?.copyWith(color: context.mutedColor),
                          ),
                          onTap: () {
                            settings.resetOnboarding();
                            Navigator.of(context).popUntil((r) => r.isFirst);
                          },
                        ),
                        Divider(height: 1, color: context.lineColor),
                        ListTile(
                          contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 2),
                          leading: const _RowIcon(icon: Icons.privacy_tip_outlined),
                          title: Text('Privacy policy', style: context.text.titleMedium),
                          subtitle: Text(
                            'How CountLens handles your photos and data.',
                            style: context.text.bodySmall?.copyWith(color: context.mutedColor),
                          ),
                          trailing: Icon(Icons.open_in_new_rounded, size: 18, color: context.mutedColor),
                          onTap: _openPrivacyPolicy,
                        ),
                        Divider(height: 1, color: context.lineColor),
                        ListTile(
                          contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 2),
                          leading: const _RowIcon(icon: Icons.info_outline_rounded),
                          title: Text('CountLens', style: context.text.titleMedium),
                          subtitle: Text(
                            'Version 1.0.1 · 38 models · 7 categories',
                            style: context.text.bodySmall?.copyWith(color: context.mutedColor),
                          ),
                          trailing: Text(
                            'No paywall',
                            style: TextStyle(
                              fontFamily: 'PlusJakartaSans',
                              fontWeight: FontWeight.w700,
                              fontSize: 11.5,
                              color: AppPalette.mint,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 18),
                  Center(
                    child: Text(
                      'Made for fast, accurate counting.',
                      style: context.text.bodySmall?.copyWith(color: context.mutedColor),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SectionLabel extends StatelessWidget {
  const _SectionLabel(this.text);
  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(left: 4, bottom: 9),
      child: Text(
        text.toUpperCase(),
        style: TextStyle(
          fontFamily: 'PlusJakartaSans',
          fontWeight: FontWeight.w700,
          fontSize: 10.5,
          letterSpacing: 1.35,
          color: context.mutedColor,
        ),
      ),
    );
  }
}

class _SettingsCard extends StatelessWidget {
  const _SettingsCard({
    required this.child,
    this.padding = const EdgeInsets.all(14),
  });
  final Widget child;
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: context.cardBg,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: context.lineColor),
      ),
      clipBehavior: Clip.antiAlias,
      child: Padding(padding: padding, child: child),
    );
  }
}

class _RowIcon extends StatelessWidget {
  const _RowIcon({required this.icon});
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 38,
      height: 38,
      decoration: BoxDecoration(
        color: AppPalette.indigo.withValues(alpha: 0.10),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Icon(icon, size: 19, color: AppPalette.indigo),
    );
  }
}

class _ThemeOption extends StatelessWidget {
  const _ThemeOption({
    required this.label,
    required this.icon,
    required this.selected,
    required this.onTap,
  });
  final String label;
  final IconData icon;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () {
        HapticFeedback.selectionClick();
        onTap();
      },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(vertical: 13),
        decoration: BoxDecoration(
          color: selected
              ? AppPalette.indigo.withValues(alpha: context.isDark ? 0.22 : 0.09)
              : context.softFill,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: selected ? AppPalette.indigo : Colors.transparent,
            width: 1.5,
          ),
        ),
        child: Column(
          children: [
            Icon(
              icon,
              size: 21,
              color: selected ? AppPalette.indigo : context.mutedColor,
            ),
            const SizedBox(height: 6),
            Text(
              label,
              style: TextStyle(
                fontFamily: 'PlusJakartaSans',
                fontWeight: FontWeight.w700,
                fontSize: 12,
                color: selected
                    ? (context.isDark ? Colors.white : AppPalette.indigo)
                    : context.mutedColor,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _EngineCard extends StatelessWidget {
  const _EngineCard({
    required this.icon,
    required this.iconColors,
    required this.title,
    required this.badge,
    required this.description,
    required this.selected,
    required this.onTap,
  });

  final IconData icon;
  final List<Color> iconColors;
  final String title;
  final String badge;
  final String description;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: context.cardBg,
      borderRadius: BorderRadius.circular(24),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(24),
            border: Border.all(
              color: selected ? AppPalette.indigo : context.lineColor,
              width: selected ? 1.7 : 1,
            ),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 46,
                height: 46,
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: iconColors,
                  ),
                  borderRadius: BorderRadius.circular(15),
                  boxShadow: [
                    BoxShadow(
                      color: iconColors.first.withValues(alpha: 0.28),
                      blurRadius: 12,
                      offset: const Offset(0, 5),
                    ),
                  ],
                ),
                child: Icon(icon, color: Colors.white, size: 23),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Flexible(
                          child: Text(
                            title,
                            style: context.text.titleMedium?.copyWith(fontSize: 15.5),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        const SizedBox(width: 7),
                        PillTag(
                          label: badge,
                          dense: true,
                          color: selected ? AppPalette.indigo : context.mutedColor,
                        ),
                      ],
                    ),
                    const SizedBox(height: 5),
                    Text(
                      description,
                      style: context.text.bodySmall?.copyWith(
                        color: context.mutedColor,
                        height: 1.42,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              AnimatedContainer(
                duration: const Duration(milliseconds: 180),
                width: 24,
                height: 24,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: selected ? AppPalette.indigo : Colors.transparent,
                  border: Border.all(
                    color: selected ? AppPalette.indigo : context.mutedColor.withValues(alpha: 0.5),
                    width: 1.8,
                  ),
                ),
                child: selected
                    ? const Icon(Icons.check_rounded, color: Colors.white, size: 16)
                    : null,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
