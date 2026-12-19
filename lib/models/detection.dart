// Copyright (c) 2026 Umer Waqas. All rights reserved.
// Author: Umer Waqas

import 'dart:ui';

import 'package:flutter/foundation.dart';

/// A counted item marker. Coordinates are normalised (0..1) against the image
/// width / height; [r] is the circle radius relative to the shorter image side.
@immutable
class Detection {
  const Detection({
    required this.x,
    required this.y,
    required this.r,
    this.manual = false,
  });

  final double x;
  final double y;
  final double r;

  /// True when the user added this marker by tapping the result image.
  final bool manual;

  Detection copyWith({double? x, double? y, double? r, bool? manual}) =>
      Detection(
        x: x ?? this.x,
        y: y ?? this.y,
        r: r ?? this.r,
        manual: manual ?? this.manual,
      );

  Map<String, dynamic> toJson() => {
        'x': double.parse(x.toStringAsFixed(5)),
        'y': double.parse(y.toStringAsFixed(5)),
        'r': double.parse(r.toStringAsFixed(5)),
        if (manual) 'm': 1,
      };

  factory Detection.fromJson(Map<String, dynamic> json) => Detection(
        x: (json['x'] as num).toDouble(),
        y: (json['y'] as num).toDouble(),
        r: (json['r'] as num?)?.toDouble() ?? 0.04,
        manual: json['m'] == 1 || json['m'] == true,
      );
}

/// Sorts markers in a natural reading order: rows from top to bottom, then
/// left to right inside each row. Rows are grouped with a tolerance relative
/// to the marker radius so slight vertical jitter does not scramble numbers.
List<Detection> readingOrder(Iterable<Detection> input) {
  final sorted = input.toList()
    ..sort((a, b) {
      final byY = a.y.compareTo(b.y);
      return byY != 0 ? byY : a.x.compareTo(b.x);
    });
  final rows = <List<Detection>>[];
  final tops = <double>[];
  final radii = <double>[];
  for (final d in sorted) {
    if (rows.isEmpty || d.y - tops.last > radii.last * 0.62) {
      rows.add([d]);
      tops.add(d.y);
      radii.add(d.r);
    } else {
      rows.last.add(d);
      if (d.r > radii.last) radii[radii.length - 1] = d.r;
    }
  }
  final out = <Detection>[];
  for (final row in rows) {
    row.sort((a, b) => a.x.compareTo(b.x));
    out.addAll(row);
  }
  return out;
}

/// A brush stroke painted in the Adjust screen to exclude items from counting.
/// Points are normalised to the cropped image; [radius] is relative to the
/// shorter side of the cropped image.
@immutable
class MaskStroke {
  const MaskStroke({required this.points, required this.radius});

  final List<Offset> points;
  final double radius;

  /// Returns true when [d] overlaps the stroke.
  bool covers(Detection d, double aspect) {
    final sx = aspect >= 1 ? aspect : 1.0;
    final sy = aspect >= 1 ? 1.0 : 1.0 / aspect;
    final reach = radius + d.r * 0.55;
    for (var i = 0; i < points.length; i++) {
      final p = points[i];
      final dx = (d.x - p.dx) * sx;
      final dy = (d.y - p.dy) * sy;
      if (dx * dx + dy * dy <= reach * reach) return true;
      if (i > 0) {
        final q = points[i - 1];
        final ax = (p.dx - q.dx) * sx;
        final ay = (p.dy - q.dy) * sy;
        final len2 = ax * ax + ay * ay;
        final px = (d.x - q.dx) * sx;
        final py = (d.y - q.dy) * sy;
        final t = len2 == 0 ? 0.0 : ((px * ax + py * ay) / len2).clamp(0.0, 1.0);
        final cx = px - ax * t;
        final cy = py - ay * t;
        if (cx * cx + cy * cy <= reach * reach) return true;
      }
    }
    return false;
  }
}

/// Result of a counting run.
@immutable
class CountOutcome {
  const CountOutcome({
    required this.detections,
    required this.engine,
    this.notice,
    this.excludedByMask = 0,
  });

  /// AI detections only, sorted top-to-bottom and already mask-filtered.
  final List<Detection> detections;

  /// Human readable engine name shown in the UI and saved with the record.
  final String engine;
  final String? notice;
  final int excludedByMask;
}
