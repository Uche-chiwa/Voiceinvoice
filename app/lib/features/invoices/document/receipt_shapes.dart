import 'package:flutter/material.dart';

import '../../../core/theme/app_theme.dart';

/// Dashed rule, like the separators on a printed receipt.
class DashedDivider extends StatelessWidget {
  const DashedDivider({super.key, this.color = AppColors.outline});

  final Color color;

  @override
  Widget build(BuildContext context) => SizedBox(
    height: 1,
    width: double.infinity,
    child: CustomPaint(painter: _DashPainter(color)),
  );
}

class _DashPainter extends CustomPainter {
  _DashPainter(this.color);

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    const dash = 5.0;
    const gap = 4.0;
    final paint = Paint()
      ..color = color
      ..strokeWidth = 1;
    for (var x = 0.0; x < size.width; x += dash + gap) {
      canvas.drawLine(Offset(x, 0), Offset(x + dash, 0), paint);
    }
  }

  @override
  bool shouldRepaint(_DashPainter old) => old.color != color;
}

/// Saw-tooth bottom edge of a torn-off receipt.
class ReceiptEdgeClipper extends CustomClipper<Path> {
  const ReceiptEdgeClipper({this.tooth = 10});

  final double tooth;

  @override
  Path getClip(Size size) {
    final path = Path()
      ..lineTo(size.width, 0)
      ..lineTo(size.width, size.height - tooth / 2);
    var x = size.width;
    var down = false;
    while (x > 0) {
      x -= tooth / 2;
      path.lineTo(
        x.clamp(0, size.width),
        down ? size.height - tooth / 2 : size.height,
      );
      down = !down;
    }
    return path..close();
  }

  @override
  bool shouldReclip(ReceiptEdgeClipper old) => old.tooth != tooth;
}
