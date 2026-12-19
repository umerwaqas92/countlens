// Copyright (c) 2026 Umer Waqas. All rights reserved.
// Author: Umer Waqas

import 'package:flutter/foundation.dart';

import 'detection.dart';

@immutable
class CountRecord {
  const CountRecord({
    required this.id,
    required this.modelId,
    required this.modelName,
    required this.category,
    required this.markers,
    required this.engine,
    required this.createdAt,
    required this.baseImageRef,
    this.annotatedImageRef,
    this.unitLengthMeters,
    this.company = '',
    this.note = '',
  });

  final String id;
  final String modelId;
  final String modelName;
  final String category;
  final List<Detection> markers;
  final String engine;
  final DateTime createdAt;

  /// Storage references: file paths on mobile/desktop, data URLs on web.
  final String baseImageRef;
  final String? annotatedImageRef;

  final double? unitLengthMeters;
  final String company;
  final String note;

  int get count => markers.length;
  int get manualCount => markers.where((m) => m.manual).length;

  /// e.g. `169 pcs × 3 m = 507 m`
  String get measurementSummary {
    final len = unitLengthMeters;
    if (len == null || len <= 0) return '';
    final total = len * count;
    String fmt(double v) {
      if (v == v.roundToDouble()) return v.toStringAsFixed(0);
      return v.toStringAsFixed(2).replaceFirst(RegExp(r'0+$'), '').replaceFirst(RegExp(r'\.$'), '');
    }

    return '$count pcs × ${fmt(len)} m = ${fmt(total)} m';
  }

  bool get hasNotes =>
      company.trim().isNotEmpty ||
      note.trim().isNotEmpty ||
      (unitLengthMeters ?? 0) > 0;

  CountRecord copyWith({
    List<Detection>? markers,
    String? engine,
    double? unitLengthMeters,
    bool clearLength = false,
    String? company,
    String? note,
    String? annotatedImageRef,
    String? baseImageRef,
    DateTime? createdAt,
  }) =>
      CountRecord(
        id: id,
        modelId: modelId,
        modelName: modelName,
        category: category,
        markers: markers ?? this.markers,
        engine: engine ?? this.engine,
        createdAt: createdAt ?? this.createdAt,
        baseImageRef: baseImageRef ?? this.baseImageRef,
        annotatedImageRef: annotatedImageRef ?? this.annotatedImageRef,
        unitLengthMeters:
            clearLength ? null : (unitLengthMeters ?? this.unitLengthMeters),
        company: company ?? this.company,
        note: note ?? this.note,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'modelId': modelId,
        'modelName': modelName,
        'category': category,
        'markers': markers.map((m) => m.toJson()).toList(),
        'engine': engine,
        'createdAt': createdAt.millisecondsSinceEpoch,
        'baseRef': baseImageRef,
        if (annotatedImageRef != null) 'annotatedRef': annotatedImageRef,
        if (unitLengthMeters != null) 'unitLength': unitLengthMeters,
        if (company.isNotEmpty) 'company': company,
        if (note.isNotEmpty) 'note': note,
      };

  factory CountRecord.fromJson(Map<String, dynamic> json) => CountRecord(
        id: json['id'] as String,
        modelId: json['modelId'] as String? ?? 'any_object',
        modelName: json['modelName'] as String? ?? 'Objects',
        category: json['category'] as String? ?? 'Generic',
        markers: [
          for (final m in (json['markers'] as List? ?? const []))
            Detection.fromJson((m as Map).cast<String, dynamic>()),
        ],
        engine: json['engine'] as String? ?? 'Smart Count',
        createdAt: DateTime.fromMillisecondsSinceEpoch(
          (json['createdAt'] as num?)?.toInt() ?? 0,
        ),
        baseImageRef: json['baseRef'] as String,
        annotatedImageRef: json['annotatedRef'] as String?,
        unitLengthMeters: (json['unitLength'] as num?)?.toDouble(),
        company: json['company'] as String? ?? '',
        note: json['note'] as String? ?? '',
      );
}
