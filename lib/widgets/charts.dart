import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../theme/app_theme.dart';

/// قطعة في الرسم الدائري أو شريط في الرسم الأفقي
class ChartItem {
  final String label;
  final int value;
  final Color color;
  const ChartItem(this.label, this.value, this.color);
}

/// رسم دائري (Donut) مع مفتاح الألوان تحته
class DonutChart extends StatelessWidget {
  final List<ChartItem> items;
  final String centerLabel;
  const DonutChart({super.key, required this.items, required this.centerLabel});

  @override
  Widget build(BuildContext context) {
    final total = items.fold<int>(0, (a, b) => a + b.value);
    return Row(
      children: [
        SizedBox(
          width: 110,
          height: 110,
          child: Stack(alignment: Alignment.center, children: [
            CustomPaint(size: const Size(110, 110), painter: _DonutPainter(items, total)),
            Column(mainAxisSize: MainAxisSize.min, children: [
              Text('$total', style: GoogleFonts.tajawal(fontSize: 22, fontWeight: FontWeight.w800, color: AppColors.textPrimary)),
              Text(centerLabel, style: GoogleFonts.tajawal(fontSize: 10, color: AppColors.textMuted)),
            ]),
          ]),
        ),
        const SizedBox(width: 16),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              for (final it in items)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 3),
                  child: Row(children: [
                    Container(width: 10, height: 10, decoration: BoxDecoration(color: it.color, shape: BoxShape.circle)),
                    const SizedBox(width: 8),
                    Expanded(child: Text(it.label, style: GoogleFonts.tajawal(fontSize: 11.5, color: AppColors.textSecondary))),
                    Text('${it.value}', style: GoogleFonts.tajawal(fontSize: 12, fontWeight: FontWeight.w800)),
                  ]),
                ),
            ],
          ),
        ),
      ],
    );
  }
}

class _DonutPainter extends CustomPainter {
  final List<ChartItem> items;
  final int total;
  _DonutPainter(this.items, this.total);

  @override
  void paint(Canvas canvas, Size size) {
    const stroke = 16.0;
    final rect = Rect.fromLTWH(stroke / 2, stroke / 2, size.width - stroke, size.height - stroke);
    final bg = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..color = AppColors.primaryLight;
    canvas.drawArc(rect, 0, math.pi * 2, false, bg);
    if (total == 0) return;
    var start = -math.pi / 2;
    for (final it in items) {
      if (it.value == 0) continue;
      final sweep = math.pi * 2 * it.value / total;
      final p = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = stroke
        ..color = it.color;
      canvas.drawArc(rect, start, math.max(sweep - 0.03, 0.01), false, p);
      start += sweep;
    }
  }

  @override
  bool shouldRepaint(covariant _DonutPainter old) => true;
}

/// أشرطة أفقية، طول كل شريط نسبةً لأكبر قيمة
class HBarChart extends StatelessWidget {
  final List<ChartItem> items;
  const HBarChart({super.key, required this.items});

  @override
  Widget build(BuildContext context) {
    final maxV = items.fold<int>(1, (a, b) => b.value > a ? b.value : a);
    return Column(
      children: [
        for (final it in items)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 4),
            child: Row(children: [
              SizedBox(width: 118, child: Text(it.label, style: GoogleFonts.tajawal(fontSize: 11, color: AppColors.textSecondary))),
              Expanded(
                child: LayoutBuilder(builder: (context, c) {
                  return Stack(children: [
                    Container(height: 12, decoration: BoxDecoration(color: AppColors.primaryLight, borderRadius: BorderRadius.circular(6))),
                    Container(
                      height: 12,
                      width: it.value == 0 ? 0 : math.max(c.maxWidth * it.value / maxV, 8),
                      decoration: BoxDecoration(color: it.color, borderRadius: BorderRadius.circular(6)),
                    ),
                  ]);
                }),
              ),
              const SizedBox(width: 8),
              SizedBox(width: 22, child: Text('${it.value}', textAlign: TextAlign.end, style: GoogleFonts.tajawal(fontSize: 12, fontWeight: FontWeight.w800))),
            ]),
          ),
      ],
    );
  }
}
