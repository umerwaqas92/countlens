// Copyright (c) 2026 Umer Waqas. All rights reserved.
// Author: Umer Waqas

import 'package:flutter/material.dart';

import '../models/count_model.dart';
import '../theme/app_theme.dart';
import '../widgets/model_browser.dart';
import '../widgets/ui_kit.dart';

/// Bottom sheet for picking a counting model. Pops with the selected [CountModel].
Future<CountModel?> showModelPickerSheet(
  BuildContext context, {
  String? selectedId,
  String title = 'What are you counting?',
  String subtitle = 'Pick a tuned model, or use AI Vision for anything else.',
}) {
  return showModalBottomSheet<CountModel>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: Colors.transparent,
    barrierColor: Colors.black.withValues(alpha: 0.55),
    builder: (ctx) {
      final h = MediaQuery.of(ctx).size.height;
      return Padding(
        padding: EdgeInsets.only(bottom: MediaQuery.of(ctx).viewInsets.bottom),
        child: Container(
          height: h * 0.88,
          decoration: BoxDecoration(
            color: ctx.pageBg,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(30)),
          ),
          child: Column(
            children: [
              const SizedBox(height: 10),
              Container(
                width: 42,
                height: 5,
                decoration: BoxDecoration(
                  color: ctx.mutedColor.withValues(alpha: 0.3),
                  borderRadius: BorderRadius.circular(100),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 14, 14, 14),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(title, style: ctx.text.headlineMedium),
                          const SizedBox(height: 3),
                          Text(
                            subtitle,
                            style: ctx.text.bodySmall
                                ?.copyWith(color: ctx.mutedColor),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    GlassIconButton(
                      icon: Icons.close_rounded,
                      size: 40,
                      tooltip: 'Close',
                      onTap: () => Navigator.of(ctx).pop(),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: ModelBrowser(
                  selectedId: selectedId,
                  onPick: (m) => Navigator.of(ctx).pop(m),
                  bottomPadding: 20,
                ),
              ),
            ],
          ),
        ),
      );
    },
  );
}
