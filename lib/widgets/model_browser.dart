// Copyright (c) 2026 Umer Waqas. All rights reserved.
// Author: Umer Waqas

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../data/model_catalog.dart';
import '../models/count_model.dart';
import '../services/settings_controller.dart';
import '../theme/app_theme.dart';
import 'ui_kit.dart';

/// Searchable, filterable model list shared by the picker sheet and library.
class ModelBrowser extends StatefulWidget {
  const ModelBrowser({
    super.key,
    required this.onPick,
    this.selectedId,
    this.initialCategory = 'All',
    this.autofocus = false,
    this.bottomPadding = 24,
  });

  final ValueChanged<CountModel> onPick;
  final String? selectedId;
  final String initialCategory;
  final bool autofocus;
  final double bottomPadding;

  @override
  State<ModelBrowser> createState() => _ModelBrowserState();
}

class _ModelBrowserState extends State<ModelBrowser> {
  late final TextEditingController _searchController;
  late String _category;

  @override
  void initState() {
    super.initState();
    _searchController = TextEditingController();
    _category = widget.initialCategory;
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final settings = context.watch<SettingsController>();
    final query = _searchController.text;
    final filtered = searchModels(query, category: _category);
    final favorites = settings.favoriteIds;
    final favModels = [
      for (final id in favorites)
        if (kModelById[id] != null && filtered.contains(kModelById[id]))
          kModelById[id]!,
    ];
    final otherModels = [
      for (final m in filtered)
        if (!favorites.contains(m.id)) m,
    ];
    final showSections =
        _category == 'All' && query.trim().isEmpty && favModels.isNotEmpty;

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
          child: TextField(
            controller: _searchController,
            autofocus: widget.autofocus,
            textInputAction: TextInputAction.search,
            onChanged: (_) => setState(() {}),
            decoration: InputDecoration(
              hintText: 'Search ${kCountModels.length} models…',
              prefixIcon: Icon(Icons.search_rounded,
                  color: context.mutedColor, size: 22),
              suffixIcon: query.isEmpty
                  ? null
                  : IconButton(
                      tooltip: 'Clear search',
                      icon: Icon(Icons.close_rounded,
                          color: context.mutedColor, size: 19),
                      onPressed: () {
                        _searchController.clear();
                        setState(() {});
                      },
                    ),
            ),
          ),
        ),
        SizedBox(
          height: 36,
          child: ListView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 20),
            children: [
              _CategoryPill(
                label: 'All',
                selected: _category == 'All',
                onTap: () => setState(() => _category = 'All'),
              ),
              for (final c in kOrderedCategories)
                _CategoryPill(
                  label: c,
                  selected: _category == c,
                  onTap: () => setState(() => _category = c),
                ),
            ],
          ),
        ),
        const SizedBox(height: 10),
        Expanded(
          child: filtered.isEmpty
              ? _NoResults(query: query)
              : ListView(
                  keyboardDismissBehavior:
                      ScrollViewKeyboardDismissBehavior.onDrag,
                  padding: EdgeInsets.fromLTRB(20, 4, 20, widget.bottomPadding),
                  children: [
                    if (showSections) ...[
                      _ListLabel(
                        icon: Icons.star_rounded,
                        label: 'Favourites',
                        count: favModels.length,
                        color: AppPalette.amber,
                      ),
                      for (final m in favModels)
                        ModelTile(
                          model: m,
                          selected: widget.selectedId == m.id,
                          onTap: () => _pick(m),
                          margin: const EdgeInsets.only(bottom: 10),
                          trailing: _FavButton(
                            active: true,
                            onTap: () => settings.toggleFavorite(m.id),
                          ),
                        ),
                      const SizedBox(height: 8),
                      _ListLabel(
                        icon: Icons.grid_view_rounded,
                        label: 'All models',
                        count: otherModels.length,
                        color: AppPalette.indigo,
                      ),
                    ],
                    for (final m in (showSections ? otherModels : filtered))
                      ModelTile(
                        model: m,
                        selected: widget.selectedId == m.id,
                        onTap: () => _pick(m),
                        margin: const EdgeInsets.only(bottom: 10),
                        trailing: _FavButton(
                          active: favorites.contains(m.id),
                          onTap: () => settings.toggleFavorite(m.id),
                        ),
                      ),
                  ],
                ),
        ),
      ],
    );
  }

  void _pick(CountModel m) {
    HapticFeedback.selectionClick();
    widget.onPick(m);
  }
}

class _CategoryPill extends StatelessWidget {
  const _CategoryPill({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: GestureDetector(
        onTap: () {
          HapticFeedback.selectionClick();
          onTap();
        },
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          alignment: Alignment.center,
          padding: const EdgeInsets.symmetric(horizontal: 15),
          decoration: BoxDecoration(
            color: selected ? AppPalette.indigo : context.cardBg,
            borderRadius: BorderRadius.circular(100),
            border: Border.all(
              color: selected ? AppPalette.indigo : context.lineColor,
            ),
            boxShadow: selected
                ? [
                    BoxShadow(
                      color: AppPalette.indigo.withValues(alpha: 0.25),
                      blurRadius: 12,
                      offset: const Offset(0, 5),
                    ),
                  ]
                : null,
          ),
          child: Text(
            label,
            style: TextStyle(
              fontFamily: 'PlusJakartaSans',
              fontWeight: FontWeight.w700,
              fontSize: 12,
              color: selected ? Colors.white : context.mutedColor,
            ),
          ),
        ),
      ),
    );
  }
}

class _FavButton extends StatelessWidget {
  const _FavButton({required this.active, required this.onTap});
  final bool active;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return IconButton(
      tooltip: active ? 'Remove from favourites' : 'Add to favourites',
      visualDensity: VisualDensity.compact,
      onPressed: () {
        HapticFeedback.selectionClick();
        onTap();
      },
      icon: Icon(
        active ? Icons.star_rounded : Icons.star_border_rounded,
        color: active ? AppPalette.amber : context.mutedColor,
        size: 24,
      ),
    );
  }
}

class _ListLabel extends StatelessWidget {
  const _ListLabel({
    required this.icon,
    required this.label,
    required this.count,
    required this.color,
  });

  final IconData icon;
  final String label;
  final int count;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(left: 2, bottom: 10, top: 2),
      child: Row(
        children: [
          Icon(icon, size: 17, color: color),
          const SizedBox(width: 6),
          Text(
            label.toUpperCase(),
            style: TextStyle(
              fontFamily: 'PlusJakartaSans',
              fontWeight: FontWeight.w700,
              fontSize: 10.5,
              letterSpacing: 1.25,
              color: context.mutedColor,
            ),
          ),
          const SizedBox(width: 7),
          Text(
            '$count',
            style: TextStyle(
              fontFamily: 'PlusJakartaSans',
              fontWeight: FontWeight.w700,
              fontSize: 11,
              color: context.mutedColor.withValues(alpha: 0.7),
            ),
          ),
        ],
      ),
    );
  }
}

class _NoResults extends StatelessWidget {
  const _NoResults({required this.query});
  final String query;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 72,
              height: 72,
              decoration: BoxDecoration(
                color: context.softFill,
                shape: BoxShape.circle,
              ),
              child: Icon(Icons.search_off_rounded,
                  size: 32, color: context.mutedColor),
            ),
            const SizedBox(height: 16),
            Text('No models found', style: context.text.titleMedium),
            const SizedBox(height: 6),
            Text(
              query.trim().isEmpty
                  ? 'Try another category.'
                  : 'Nothing matches “${query.trim()}”. Try another name or use AI Vision with any photo.',
              textAlign: TextAlign.center,
              style: context.text.bodySmall?.copyWith(color: context.mutedColor),
            ),
          ],
        ),
      ),
    );
  }
}
