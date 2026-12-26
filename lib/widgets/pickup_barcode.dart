import 'package:flutter/material.dart';
import '../theme/app_theme.dart';

class PickupBarcode extends StatelessWidget {
  final String codeText;

  const PickupBarcode({super.key, required this.codeText});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      constraints: const BoxConstraints(maxWidth: 230),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: AppTheme.surface,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppTheme.border),
      ),
      child: Column(
        children: [
          SizedBox(
            height: 46,
            width: double.infinity,
            child: CustomPaint(
              painter: _BarcodePainter(seed: codeText),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            codeText,
            style: const TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w700,
              letterSpacing: 1.8,
              color: AppTheme.text,
            ),
          ),
        ],
      ),
    );
  }
}

class _BarcodePainter extends CustomPainter {
  final String seed;

  _BarcodePainter({required this.seed});

  static const List<double> _pattern = [
    3, 1.5, 4.5, 1.5, 3, 6, 1.5, 3, 1.5, 4.5, 3, 1.5, 6, 1.5, 3, 4.5,
    1.5, 3, 1.5, 6, 3, 1.5, 4.5, 1.5, 3, 1.5, 4.5, 3,
  ];

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = AppTheme.text
      ..style = PaintingStyle.fill;

    double totalWidth = 0;
    for (int i = 0; i < _pattern.length; i++) {
      totalWidth += _pattern[i] + 2.2;
    }

    double x = (size.width - totalWidth) / 2;
    if (x < 0) x = 0;

    for (int i = 0; i < _pattern.length; i++) {
      final barWidth = _pattern[i];
      if (x + barWidth > size.width) break;
      canvas.drawRect(
        Rect.fromLTWH(x, 0, barWidth, size.height),
        paint,
      );
      x += barWidth + 2.2;
    }
  }

  @override
  bool shouldRepaint(covariant _BarcodePainter oldDelegate) =>
      oldDelegate.seed != seed;
}
