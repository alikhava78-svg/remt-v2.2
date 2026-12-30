import 'dart:math';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';

Future<List<int>> renderBitmap(String text, bool fontLoaded) async {
  const double fs = 120;
  final rtl = RegExp(r'[\u0600-\u06FF]').hasMatch(text);
  final tp = TextPainter(
    text: TextSpan(
      text: text,
      style: TextStyle(
        fontFamily: fontLoaded ? 'UserFont' : null,
        fontSize: fs,
        color: Colors.white,
        fontWeight: fontLoaded ? FontWeight.normal : FontWeight.w900,
      ),
    ),
    textDirection: rtl ? TextDirection.rtl : TextDirection.ltr,
  )..layout();
  final w = tp.width.ceil() + 8;
  final h = tp.height.ceil() + 8;
  final rec = ui.PictureRecorder();
  final cv = Canvas(rec);
  cv.drawRect(Rect.fromLTWH(0, 0, w.toDouble(), h.toDouble()),
      Paint()..color = Colors.black);
  tp.paint(cv, const Offset(4, 4));
  final img = await rec.endRecording().toImage(w, h);
  final bd = await img.toByteData(format: ui.ImageByteFormat.rawRgba);
  if (bd == null) return [];
  final px = bd.buffer.asUint8List();
  int minX = w, maxX = -1, minY = h, maxY = -1;
  for (var y = 0; y < h; y++) {
    for (var x = 0; x < w; x++) {
      if (px[(y * w + x) * 4] > 64) {
        if (x < minX) minX = x;
        if (x > maxX) maxX = x;
        if (y < minY) minY = y;
        if (y > maxY) maxY = y;
      }
    }
  }
  if (maxX < 0) return [];
  final bw = maxX - minX + 1;
  final bh = maxY - minY + 1;
  var scale = 10.0 / bh;
  if (bw * scale > 500) scale = 500.0 / bw;
  final n = max(1, (bw * scale).round());
  final rows = min(10, max(1, (bh * scale).round()));
  final off = (10 - rows) ~/ 2;
  final out = <int>[];
  for (var c = 0; c < n; c++) {
    final x0 = minX + (c / scale).floor();
    final x1 = max(x0 + 1, minX + ((c + 1) / scale).ceil());
    var v = 0;
    for (var r = 0; r < rows; r++) {
      final y0 = minY + (r / scale).floor();
      final y1 = max(y0 + 1, minY + ((r + 1) / scale).ceil());
      var sum = 0, cnt = 0;
      for (var y = y0; y < y1 && y < h; y++) {
        for (var x = x0; x < x1 && x < w; x++) {
          sum += px[(y * w + x) * 4];
          cnt++;
        }
      }
      if (cnt > 0 && sum / cnt / 255.0 > 0.28) v |= 1 << (r + off);
    }
    out.add(v);
  }
  return out;
}
