// Copyright (c) 2026 Umer Waqas. All rights reserved.
// Author: Umer Waqas

import 'package:flutter/material.dart';

/// How the on-device Smart Count engine looks for objects.
enum CountingStrategy {
  /// Gradient Hough transform for round objects (pipe ends, coins, caps...).
  circles,

  /// Otsu threshold + compact connected components for scattered items.
  blobs,

  /// Tries circles first, then blobs, and keeps the stronger result.
  auto,
}

/// Visual pattern used for a model's artwork.
enum ArtStyle { rings, grid, strands, scatter, vials, custom }

@immutable
class CountModel {
  const CountModel({
    required this.id,
    required this.name,
    required this.category,
    required this.tagline,
    required this.strategy,
    required this.art,
    required this.colorA,
    required this.colorB,
    required this.icon,
    required this.promptHint,
  });

  final String id;
  final String name;
  final String category;
  final String tagline;
  final CountingStrategy strategy;
  final ArtStyle art;
  final Color colorA;
  final Color colorB;
  final IconData icon;

  /// Description sent to the cloud vision model.
  final String promptHint;

  @override
  bool operator ==(Object other) => other is CountModel && other.id == id;

  @override
  int get hashCode => id.hashCode;
}
