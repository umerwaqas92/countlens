// Copyright (c) 2026 Umer Waqas. All rights reserved.
// Author: Umer Waqas

import 'dart:math' as math;
import 'dart:typed_data';

import 'package:flutter/foundation.dart';
import 'package:image/image.dart' as img;

import '../models/count_model.dart';
import '../models/detection.dart';

/// Fast, fully on-device counting for well-separated objects.
///
/// * [CountingStrategy.circles]: gradient Hough transform for round objects
///   such as pipe ends, coins, bottle caps and round timber.
/// * [CountingStrategy.blobs]: Otsu thresholding + compact connected components
///   for scattered objects like berries, beans, tablets and boxes.
class LocalCountingEngine {
  const LocalCountingEngine._();

  static Future<List<Detection>> count(
    Uint8List imageBytes,
    CountingStrategy strategy,
  ) async {
    final args = _LocalArgs(imageBytes, strategy);
    try {
      return await compute(_runLocalCount, args);
    } catch (_) {
      // Falls back to the same isolate (web) or if spawning fails.
      return _runLocalCount(args);
    }
  }
}

class _LocalArgs {
  const _LocalArgs(this.bytes, this.strategy);
  final Uint8List bytes;
  final CountingStrategy strategy;
}

List<Detection> _runLocalCount(_LocalArgs args) {
  img.Image? decoded;
  try {
    decoded = img.decodeImage(args.bytes);
  } catch (_) {
    decoded = null;
  }
  if (decoded == null) return const [];
  decoded = img.bakeOrientation(decoded);

  List<Detection> blobs = const [];
  List<Detection> circles = const [];

  switch (args.strategy) {
    case CountingStrategy.circles:
      circles = _detectCircles(decoded);
      if (circles.length < 2) {
        blobs = _detectBlobs(decoded);
        if (blobs.length > circles.length) circles = blobs;
      }
      return _finalize(circles);
    case CountingStrategy.blobs:
      blobs = _detectBlobs(decoded);
      if (blobs.isEmpty) {
        circles = _detectCircles(decoded);
        if (circles.length > blobs.length) blobs = circles;
      }
      return _finalize(blobs);
    case CountingStrategy.auto:
      blobs = _detectBlobs(decoded);
      circles = _detectCircles(decoded);
      if (circles.length >= 2 &&
          (blobs.isEmpty || circles.length > blobs.length * 1.12)) {
        return _finalize(circles);
      }
      return _finalize(blobs.isNotEmpty ? blobs : circles);
  }
}

List<Detection> _finalize(List<Detection> input) {
  final out = <Detection>[];
  for (final d in input) {
    if (d.x.isNaN || d.y.isNaN || d.r.isNaN) continue;
    out.add(Detection(
      x: d.x.clamp(0.0, 1.0),
      y: d.y.clamp(0.0, 1.0),
      r: d.r.clamp(0.011, 0.13),
    ));
  }
  final ordered = readingOrder(out);
  if (ordered.length > 900) return ordered.sublist(0, 900);
  return ordered;
}

// ───────────────────────────── shared helpers ─────────────────────────────

img.Image _resizeMax(img.Image src, int maxSide) {
  final longest = math.max(src.width, src.height);
  if (longest <= maxSide) return src;
  final scale = maxSide / longest;
  return img.copyResize(
    src,
    width: math.max(1, (src.width * scale).round()),
    height: math.max(1, (src.height * scale).round()),
    interpolation: img.Interpolation.average,
  );
}

Uint8List _grayBytes(img.Image src) {
  final rgba = src
      .convert(format: img.Format.uint8, numChannels: 4, alpha: 255)
      .getBytes();
  final n = src.width * src.height;
  final out = Uint8List(n);
  for (var i = 0, j = 0; i < n; i++, j += 4) {
    // Integer luminance (Rec. 601).
    out[i] = (rgba[j] * 77 + rgba[j + 1] * 150 + rgba[j + 2] * 29) >> 8;
  }
  return out;
}

// ───────────────────────────── circle detection ─────────────────────────────

class _Candidate {
  _Candidate(this.x, this.y, this.r, this.votes);
  final int x;
  final int y;
  final double r;
  final int votes;
}

List<Detection> _detectCircles(img.Image source) {
  final work = _resizeMax(source, 520);
  final w = work.width;
  final h = work.height;
  if (w < 24 || h < 24) return const [];
  final minDim = math.min(w, h);
  final luma = _grayBytes(work);

  // Sobel gradients.
  final n = w * h;
  final gx = Int16List(n);
  final gy = Int16List(n);
  final mag = Int32List(n);
  final hist = Int32List(1601);
  for (var y = 1; y < h - 1; y++) {
    final row = y * w;
    for (var x = 1; x < w - 1; x++) {
      final i = row + x;
      final tl = luma[i - w - 1], tc = luma[i - w], tr = luma[i - w + 1];
      final ml = luma[i - 1], mr = luma[i + 1];
      final bl = luma[i + w - 1], bc = luma[i + w], br = luma[i + w + 1];
      final sx = (tr + 2 * mr + br) - (tl + 2 * ml + bl);
      final sy = (bl + 2 * bc + br) - (tl + 2 * tc + tr);
      gx[i] = sx;
      gy[i] = sy;
      final m = sx.abs() + sy.abs();
      final mc = m > 1600 ? 1600 : m;
      mag[i] = m;
      hist[mc]++;
    }
  }

  // Pick a gradient threshold so we keep strong edges without exploding.
  double? threshold;
  for (final fraction in const [0.78, 0.85, 0.90, 0.94, 0.97]) {
    var target = (n * fraction).round();
    var acc = 0;
    var thr = 1600;
    for (var m = 0; m <= 1600; m++) {
      acc += hist[m];
      if (acc >= target) {
        thr = m;
        break;
      }
    }
    final t = math.max(90, thr).toDouble();
    var count = 0;
    for (var i = 0; i < n; i++) {
      if (mag[i] >= t) {
        count++;
        if (count > 52000) break;
      }
    }
    threshold = t;
    if (count <= 52000) break;
  }
  final gradThr = threshold ?? 120.0;

  final edgeX = <int>[];
  final edgeY = <int>[];
  final edgeUx = <double>[];
  final edgeUy = <double>[];
  for (var y = 1; y < h - 1; y++) {
    final row = y * w;
    for (var x = 1; x < w - 1; x++) {
      final i = row + x;
      final m = mag[i];
      if (m < gradThr) continue;
      // Keep only strong edge pixels (relaxed local-max test).
      if (m < mag[i - 1] || m < mag[i + 1] || m < mag[i - w] || m < mag[i + w]) {
        continue;
      }
      final dx = gx[i].toDouble();
      final dy = gy[i].toDouble();
      final len = math.sqrt(dx * dx + dy * dy);
      if (len < 1e-3) continue;
      edgeX.add(x);
      edgeY.add(y);
      edgeUx.add(dx / len);
      edgeUy.add(dy / len);
    }
  }
  if (edgeX.length < 30) return const [];

  final rMin = math.max(4.5, minDim * 0.014);
  final rMax = minDim * 0.105;
  if (rMax <= rMin) return const [];
  final stepR = math.max(1.6, rMin * 0.28);
  final radii = <double>[];
  for (var r = rMin; r <= rMax + 1e-6; r += stepR) {
    radii.add(r);
  }
  final nr = radii.length;
  if (nr == 0) return const [];

  final plane = w * h;
  final acc = Int32List(nr * plane);
  final edgeCount = edgeX.length;
  for (var ri = 0; ri < nr; ri++) {
    final r = radii[ri];
    final base = ri * plane;
    for (var e = 0; e < edgeCount; e++) {
      final ox = (edgeUx[e] * r).round();
      final oy = (edgeUy[e] * r).round();
      if (ox == 0 && oy == 0) continue;
      final x = edgeX[e], y = edgeY[e];
      final x1 = x + ox, y1 = y + oy;
      if (x1 >= 0 && x1 < w && y1 >= 0 && y1 < h) {
        acc[base + y1 * w + x1]++;
      }
      final x2 = x - ox, y2 = y - oy;
      if (x2 >= 0 && x2 < w && y2 >= 0 && y2 < h) {
        acc[base + y2 * w + x2]++;
      }
    }
  }

  // Smooth each radius plane with a 3x3 box filter. Gradient directions on
  // real photos are a few degrees off radial, so votes for one circle spread
  // over a small neighbourhood instead of landing on a single pixel.
  final scratch = Int32List(plane);
  for (var ri = 0; ri < nr; ri++) {
    final base = ri * plane;
    scratch.setRange(0, plane, acc, base);
    for (var y = 1; y < h - 1; y++) {
      final row = y * w;
      for (var x = 1; x < w - 1; x++) {
        final i = row + x;
        final sum = scratch[i] +
            scratch[i - 1] +
            scratch[i + 1] +
            scratch[i - w] +
            scratch[i + w] +
            scratch[i - w - 1] +
            scratch[i - w + 1] +
            scratch[i + w - 1] +
            scratch[i + w + 1];
        acc[base + i] = sum;
      }
    }
  }

  // Collect local maxima.
  final candidates = <_Candidate>[];
  for (var ri = 0; ri < nr; ri++) {
    final r = radii[ri];
    final base = ri * plane;
    final minVotes = math.max(8, (0.85 * r).round());
    final prevBase = ri > 0 ? (ri - 1) * plane : -1;
    final nextBase = ri < nr - 1 ? (ri + 1) * plane : -1;
    for (var y = 1; y < h - 1; y++) {
      final row = y * w;
      for (var x = 1; x < w - 1; x++) {
        final idx = base + row + x;
        final v = acc[idx];
        if (v < minVotes) continue;
        // 3x3 spatial local maximum inside this radius plane.
        if (v < acc[idx - 1] ||
            v < acc[idx + 1] ||
            v < acc[idx - w] ||
            v < acc[idx + w] ||
            v < acc[idx - w - 1] ||
            v < acc[idx - w + 1] ||
            v < acc[idx + w - 1] ||
            v < acc[idx + w + 1]) {
          continue;
        }
        // Local maximum across neighbouring radii at the same pixel.
        if (prevBase >= 0 && v < acc[prevBase + row + x]) continue;
        if (nextBase >= 0 && v < acc[nextBase + row + x]) continue;
        candidates.add(_Candidate(x, y, r, v));
      }
    }
  }
  if (candidates.isEmpty) return const [];
  candidates.sort((a, b) => b.votes.compareTo(a.votes));

  // Non-maximum suppression: concentric rings and near-duplicates collapse.
  final kept = <_Candidate>[];
  for (final c in candidates) {
    var duplicate = false;
    for (final k in kept) {
      final dx = (c.x - k.x).toDouble();
      final dy = (c.y - k.y).toDouble();
      final minDist = math.max(c.r, k.r) * 1.10;
      if (dx * dx + dy * dy < minDist * minDist) {
        duplicate = true;
        break;
      }
    }
    if (!duplicate) {
      kept.add(c);
      if (kept.length >= 900) break;
    }
  }

  // Verify each candidate by measuring ring support around the circle.
  final out = <Detection>[];
  for (final c in kept) {
    var hits = 0;
    const samples = 36;
    for (var s = 0; s < samples; s++) {
      final a = s * 2 * math.pi / samples;
      final ca = math.cos(a), sa = math.sin(a);
      var hit = false;
      for (final dr in const [-1.0, 0.0, 1.0]) {
        final rr = c.r + dr;
        final px = (c.x + ca * rr).round();
        final py = (c.y + sa * rr).round();
        if (px < 1 || py < 1 || px >= w - 1 || py >= h - 1) continue;
        final i = py * w + px;
        if (mag[i] < gradThr * 0.45) continue;
        final align = (gx[i] * ca + gy[i] * sa).abs() / mag[i];
        if (align > 0.55) {
          hit = true;
          break;
        }
      }
      if (hit) hits++;
    }
    if (hits < samples * 0.28) continue;
    out.add(Detection(
      x: (c.x + 0.5) / w,
      y: (c.y + 0.5) / h,
      r: (c.r * 0.98) / minDim,
    ));
  }
  // Drop tiny stray rings relative to the dominant object size in the scene
  // (background specks, bolt holes, noise) when enough circles agree.
  if (out.length >= 5) {
    final sorted = out.map((d) => d.r).toList()..sort();
    final median = sorted[sorted.length ~/ 2];
    final minRadius = median * 0.55;
    out.removeWhere((d) => d.r < minRadius);
  }
  return out;
}

// ───────────────────────────── blob detection ─────────────────────────────

class _Blob {
  _Blob(this.cx, this.cy, this.radius, this.fill);
  final double cx;
  final double cy;
  final double radius;
  final double fill;
}

List<Detection> _detectBlobs(img.Image source) {
  final work = _resizeMax(source, 680);
  final w = work.width;
  final h = work.height;
  if (w < 24 || h < 24) return const [];
  final minDim = math.min(w, h);
  final luma = _grayBytes(work);
  final n = w * h;

  // Otsu threshold.
  final hist = Int32List(256);
  for (var i = 0; i < n; i++) {
    hist[luma[i]]++;
  }
  double sumAll = 0;
  for (var t = 0; t < 256; t++) {
    sumAll += t * hist[t];
  }
  double sumB = 0;
  var weightB = 0;
  double bestVar = -1;
  var threshold = 128;
  for (var t = 0; t < 256; t++) {
    weightB += hist[t];
    if (weightB == 0) continue;
    final weightF = n - weightB;
    if (weightF == 0) break;
    sumB += t * hist[t];
    final mB = sumB / weightB;
    final mF = (sumAll - sumB) / weightF;
    final between = weightB * weightF * (mB - mF) * (mB - mF);
    if (between > bestVar) {
      bestVar = between;
      threshold = t;
    }
  }

  // Locate the dominant background brightness (smoothed histogram mode) so
  // thresholds sit just outside normal background variation. This keeps bright
  // highlights and dark contact shadows out of the mask instead of merging
  // touching objects.
  var bgMode = 0;
  var bgBest = -1;
  for (var v = 0; v < 256; v++) {
    var sum = 0;
    for (var d = -6; d <= 6; d++) {
      final j = v + d;
      if (j >= 0 && j < 256) sum += hist[j];
    }
    if (sum > bgBest) {
      bgBest = sum;
      bgMode = v;
    }
  }
  final contrast = (threshold - bgMode).abs();
  final margin = math.max(8, (0.075 * contrast).round());
  final darkThreshold = (bgMode - margin).clamp(1, 254).toInt();
  final lightThreshold = (bgMode + margin).clamp(1, 254).toInt();

  final objectsAreDark = bgMode >= threshold;
  final chosen = objectsAreDark
      ? _findBlobs(luma, w, h, darkThreshold, true, minDim)
      : _findBlobs(luma, w, h, lightThreshold, false, minDim);
  if (chosen.isEmpty) return const [];
  return [
    for (final b in chosen)
      Detection(x: b.cx / w, y: b.cy / h, r: (b.radius * 1.02) / minDim),
  ];
}

/// Finds blob centres using the distance transform of the foreground mask.
/// Touching objects (e.g. berries in a bowl) still produce one local maximum
/// each, which a plain connected-components pass would merge into one region.
List<_Blob> _findBlobs(
  Uint8List luma,
  int w,
  int h,
  int threshold,
  bool dark,
  int minDim,
) {
  final n = w * h;
  const inf = 1 << 28;
  final dist = Int32List(n);
  final isFg = Uint8List(n);
  for (var i = 0; i < n; i++) {
    final fg = dark ? luma[i] < threshold : luma[i] >= threshold;
    if (fg) {
      isFg[i] = 1;
      dist[i] = inf;
    }
  }

  // Forward chamfer pass (3-4 distance).
  for (var y = 0; y < h; y++) {
    final row = y * w;
    for (var x = 0; x < w; x++) {
      final i = row + x;
      if (isFg[i] == 0) continue;
      var d = dist[i];
      if (x > 0) {
        final c = dist[i - 1] + 3;
        if (c < d) d = c;
      }
      if (y > 0) {
        final c = dist[i - w] + 3;
        if (c < d) d = c;
        if (x > 0) {
          final cd = dist[i - w - 1] + 4;
          if (cd < d) d = cd;
        }
        if (x < w - 1) {
          final cd = dist[i - w + 1] + 4;
          if (cd < d) d = cd;
        }
      }
      dist[i] = d;
    }
  }
  // Backward chamfer pass.
  for (var y = h - 1; y >= 0; y--) {
    final row = y * w;
    for (var x = w - 1; x >= 0; x--) {
      final i = row + x;
      if (isFg[i] == 0) continue;
      var d = dist[i];
      if (x < w - 1) {
        final c = dist[i + 1] + 3;
        if (c < d) d = c;
      }
      if (y < h - 1) {
        final c = dist[i + w] + 3;
        if (c < d) d = c;
        if (x < w - 1) {
          final cd = dist[i + w + 1] + 4;
          if (cd < d) d = cd;
        }
        if (x > 0) {
          final cd = dist[i + w - 1] + 4;
          if (cd < d) d = cd;
        }
      }
      dist[i] = d;
    }
  }

  final rMin = math.max(4.0, minDim * 0.0115);
  final rMax = minDim * 0.112;
  final minD = (rMin * 3).floor();
  final maxD = (rMax * 3).ceil();

  // Local maxima of the distance map.
  final peaks = <_Blob>[];
  for (var y = 1; y < h - 1; y++) {
    final row = y * w;
    for (var x = 1; x < w - 1; x++) {
      final i = row + x;
      if (isFg[i] == 0) continue;
      final d = dist[i];
      if (d < minD || d > maxD) continue;
      if (d < dist[i - 1] ||
          d < dist[i + 1] ||
          d < dist[i - w] ||
          d < dist[i + w] ||
          d < dist[i - w - 1] ||
          d < dist[i - w + 1] ||
          d < dist[i + w - 1] ||
          d < dist[i + w + 1]) {
        continue;
      }
      peaks.add(_Blob(x.toDouble(), y.toDouble(), d / 3.0, 1.0));
    }
  }
  if (peaks.isEmpty) return const [];
  peaks.sort((a, b) => b.radius.compareTo(a.radius));

  // Suppress plateau duplicates and overlapping peaks (keep one per object).
  final kept = <_Blob>[];
  for (final p in peaks) {
    var duplicate = false;
    for (final k in kept) {
      final dx = p.cx - k.cx;
      final dy = p.cy - k.cy;
      final minDist = 0.80 * (p.radius + k.radius);
      if (dx * dx + dy * dy < minDist * minDist) {
        duplicate = true;
        break;
      }
    }
    if (!duplicate) {
      kept.add(p);
      if (kept.length >= 900) break;
    }
  }
  if (kept.isEmpty) return const [];

  bool fgAt(int x, int y) => isFg[y * w + x] != 0;

  // Verify compactness: a real object is mostly filled around its centre.
  final out = <_Blob>[];
  for (final p in kept) {
    final cx = p.cx.round();
    final cy = p.cy.round();
    if (cx < 1 || cy < 1 || cx >= w - 1 || cy >= h - 1) continue;
    if (!fgAt(cx, cy)) continue;
    final r = p.radius;
    var inside = 0;
    var total = 0;
    const samples = 16;
    for (var s = 0; s < samples; s++) {
      final a = s * 2 * math.pi / samples;
      for (final f in const [0.45, 0.72]) {
        final px = (cx + math.cos(a) * r * f).round();
        final py = (cy + math.sin(a) * r * f).round();
        if (px < 1 || py < 1 || px >= w - 1 || py >= h - 1) continue;
        total++;
        if (fgAt(px, py)) inside++;
      }
    }
    final fill = total == 0 ? 0.0 : inside / total;
    if (fill < 0.68) continue;
    out.add(_Blob(p.cx, p.cy, r * 1.02, fill));
  }
  return out;
}
