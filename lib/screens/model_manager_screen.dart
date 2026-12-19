// Copyright (c) 2026 Umer Waqas. All rights reserved.
// Author: Umer Waqas

import 'package:flutter/material.dart';

import '../data/model_catalog.dart';
import '../models/count_model.dart';
import '../theme/app_theme.dart';
import '../widgets/model_browser.dart';
import '../widgets/ui_kit.dart';

/// Full-screen model library. Pops with the selected model.
class ModelManagerScreen extends StatelessWidget {
  const ModelManagerScreen({
    super.key,
    this.initialCategory = 'All',
    this.selectedId,
    this.autofocusSearch = false,
  });

  final String initialCategory;
  final String? selectedId;
  final bool autofocusSearch;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: context.pageBg,
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            PageTopBar(
              title: 'Model library',
              subtitle:
                  '${kCountModels.length} tuned models · ${kOrderedCategories.length} categories',
            ),
            Expanded(
              child: ModelBrowser(
                initialCategory: initialCategory,
                selectedId: selectedId,
                autofocus: autofocusSearch,
                onPick: (CountModel m) => Navigator.of(context).pop(m),
                bottomPadding: 28,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
