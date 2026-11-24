import 'dart:math' as math;
import 'package:material_ui/material_ui.dart';
import '../theme/app_colors.dart';

/// Subtle Fight Night backdrop with crimson/gold overhead spotlight and
/// a faint octagonal cage-wire mesh texture.
class OctagonBackdrop extends StatelessWidget {
  final Widget child;

  const OctagonBackdrop({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        const Positioned.fill(child: ColoredBox(color: AppColors.bg)),
        Positioned.fill(
          child: IgnorePointer(
            child: CustomPaint(painter: _OctagonCagePainter()),
          ),
        ),
        child,
      ],
    );
  }
}

class _OctagonCagePainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    // Top arena spotlight glow (Fight Night crimson & subtle gold rim)
    final topGlow = Paint()
      ..shader = RadialGradient(
        center: const Alignment(0, -1.05),
        radius: 1.15,
        colors: [
          AppColors.primary.withValues(alpha: 0.16),
          AppColors.gold.withValues(alpha: 0.04),
          Colors.transparent,
        ],
        stops: const [0.0, 0.45, 1.0],
      ).createShader(Offset.zero & size);
    canvas.drawRect(Offset.zero & size, topGlow);

    // Subtle cage-wire diamond mesh
    final wirePaint = Paint()
      ..color = Colors.white.withValues(alpha: 0.024)
      ..strokeWidth = 1.0;

    const step = 46.0;
    for (double x = -size.height; x < size.width + size.height; x += step) {
      canvas.drawLine(Offset(x, 0), Offset(x + size.height, size.height), wirePaint);
      canvas.drawLine(Offset(x, size.height), Offset(x + size.height, 0), wirePaint);
    }

    // Center watermark octagon outline
    final center = Offset(size.width / 2, size.height * 0.42);
    final radius = math.min(size.width, size.height) * 0.36;
    final path = Path();
    for (int i = 0; i < 8; i++) {
      final angle = (math.pi / 8) + (i * math.pi / 4);
      final pt = Offset(
        center.dx + radius * math.cos(angle),
        center.dy + radius * math.sin(angle),
      );
      if (i == 0) {
        path.moveTo(pt.dx, pt.dy);
      } else {
        path.lineTo(pt.dx, pt.dy);
      }
    }
    path.close();

    canvas.drawPath(
      path,
      Paint()
        ..color = AppColors.primary.withValues(alpha: 0.06)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.0,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
