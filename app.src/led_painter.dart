import 'dart:math';
import 'package:flutter/material.dart';

class LedPainter extends CustomPainter {
  final List<int> cols;
  LedPainter(this.cols);

  @override
  void paint(Canvas canvas, Size size) {
    if (cols.isEmpty) return;
    final cell = min(size.width / max(cols.length, 60), size.height / 10);
    final ox = cols.length >= 60 ? 0.0 : (size.width - cols.length * cell) / 2;
    final oy = (size.height - 10 * cell) / 2;
    final on = Paint()..color = const Color(0xFFFF3B30);
    for (var c = 0; c < cols.length; c++) {
      for (var r = 0; r < 10; r++) {
        if ((cols[c] >> r) & 1 == 1) {
          canvas.drawCircle(
              Offset(ox + c * cell + cell / 2, oy + r * cell + cell / 2),
              cell * 0.4,
              on);
        }
      }
    }
  }

  @override
  bool shouldRepaint(covariant LedPainter old) => true;
}
