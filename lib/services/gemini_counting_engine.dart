// Copyright (c) 2026 Umer Waqas. All rights reserved.
// Author: Umer Waqas

import 'dart:convert';
import 'dart:typed_data';

import 'package:http/http.dart' as http;

import '../models/count_model.dart';
import '../models/detection.dart';

class GeminiException implements Exception {
  GeminiException(this.message);
  final String message;
  @override
  String toString() => message;
}

/// Uses Google Gemini's vision model with a strict JSON schema to locate every
/// instance of the selected object and return normalised marker coordinates.
class GeminiCountingEngine {
  const GeminiCountingEngine._();

  static const List<String> _models = [
    'gemini-2.5-flash',
    'gemini-2.0-flash',
  ];

  static Future<List<Detection>> count({
    required Uint8List imageBytes,
    required CountModel model,
    required String apiKey,
  }) async {
    final key = apiKey.trim();
    if (key.isEmpty) {
      throw GeminiException('Add a Gemini API key in Settings to use AI Vision.');
    }

    final prompt = '''
You are a precise visual object counter. Count every instance of: ${model.promptHint}.

Rules:
- Inspect the whole image carefully, including partially visible objects at edges.
- Count each distinct object once. Do not count shadows, reflections, logos or holes as separate objects.
- Return one marker per object, placed at the visual centre of that object.
- x and y are normalised coordinates from 0.0 to 1.0 (x from left to right, y from top to bottom).
- r is the marker radius normalised to the shorter image side, between 0.012 and 0.09. Choose the radius that fits the object.
- If no matching objects are visible, return an empty list.
- Return between 0 and 300 markers, never more than 300.
''';

    final body = jsonEncode({
      'contents': [
        {
          'role': 'user',
          'parts': [
            {'text': prompt},
            {
              'inline_data': {
                'mime_type': 'image/jpeg',
                'data': base64Encode(imageBytes),
              }
            }
          ],
        }
      ],
      'generationConfig': {
        'temperature': 0,
        'responseMimeType': 'application/json',
        'responseSchema': {
          'type': 'OBJECT',
          'properties': {
            'points': {
              'type': 'ARRAY',
              'items': {
                'type': 'OBJECT',
                'properties': {
                  'x': {'type': 'NUMBER'},
                  'y': {'type': 'NUMBER'},
                  'r': {'type': 'NUMBER'},
                },
                'required': ['x', 'y', 'r'],
              },
            },
          },
          'required': ['points'],
        },
      },
    });

    http.Response? response;
    Object? lastError;
    for (final modelName in _models) {
      try {
        final uri = Uri.parse(
          'https://generativelanguage.googleapis.com/v1beta/models/$modelName:generateContent',
        );
        response = await http
            .post(
              uri,
              headers: {
                'Content-Type': 'application/json',
                'x-goog-api-key': key,
              },
              body: body,
            )
            .timeout(const Duration(seconds: 70));
        if (response.statusCode == 404) {
          // Model not available for this key / region — try the next one.
          continue;
        }
        break;
      } catch (e) {
        lastError = e;
        break;
      }
    }

    if (response == null) {
      throw GeminiException(
        lastError == null
            ? 'Could not reach Gemini. Check your internet connection.'
            : 'Could not reach Gemini. Check your internet connection.',
      );
    }

    if (response.statusCode != 200) {
      throw GeminiException(_errorFor(response));
    }

    try {
      final decoded = jsonDecode(utf8.decode(response.bodyBytes));
      final candidates = decoded['candidates'] as List?;
      if (candidates == null || candidates.isEmpty) {
        final block = decoded['promptFeedback']?['blockReason'];
        if (block != null) {
          throw GeminiException('Gemini blocked this image ($block).');
        }
        throw GeminiException('Gemini returned no result.');
      }
      final parts = candidates.first['content']?['parts'] as List? ?? const [];
      final buffer = StringBuffer();
      for (final p in parts) {
        final t = p['text'];
        if (t is String) buffer.write(t);
      }
      final text = buffer.toString().trim();
      final jsonStart = text.indexOf('{');
      final jsonEnd = text.lastIndexOf('}');
      if (jsonStart < 0 || jsonEnd <= jsonStart) {
        throw GeminiException('Gemini returned an unexpected response.');
      }
      final parsed = jsonDecode(text.substring(jsonStart, jsonEnd + 1));
      final points = parsed['points'] as List? ?? const [];
      final out = <Detection>[];
      for (final raw in points) {
        if (raw is! Map) continue;
        final x = (raw['x'] as num?)?.toDouble();
        final y = (raw['y'] as num?)?.toDouble();
        if (x == null || y == null) continue;
        if (x < -0.02 || x > 1.02 || y < -0.02 || y > 1.02) continue;
        final r = (raw['r'] as num?)?.toDouble() ?? 0.035;
        out.add(Detection(
          x: x.clamp(0.0, 1.0),
          y: y.clamp(0.0, 1.0),
          r: r.clamp(0.012, 0.095),
        ));
      }
      final ordered = readingOrder(out);
      if (ordered.length > 300) return ordered.sublist(0, 300);
      return ordered;
    } on GeminiException {
      rethrow;
    } catch (_) {
      throw GeminiException('Gemini returned an unexpected response.');
    }
  }

  static String _errorFor(http.Response response) {
    String? detail;
    try {
      final body = jsonDecode(utf8.decode(response.bodyBytes));
      detail = body['error']?['message'] as String?;
    } catch (_) {}
    switch (response.statusCode) {
      case 400:
        return detail == null
            ? 'Gemini rejected the request.'
            : 'Gemini rejected the request. Check the API key and try again.';
      case 401:
      case 403:
        return 'Gemini rejected the API key. Check it in Settings.';
      case 429:
        return 'Gemini rate limit reached. Wait a moment and try again.';
      default:
        if (response.statusCode >= 500) {
          return 'Gemini is busy right now. Try again in a moment.';
        }
        return 'Gemini error (${response.statusCode}). Please try again.';
    }
  }
}
