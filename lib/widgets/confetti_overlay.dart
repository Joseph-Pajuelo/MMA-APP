import 'dart:math' as math;
import 'package:material_ui/material_ui.dart';
import '../theme/app_colors.dart';

class ConfettiController extends ChangeNotifier {
  bool _mega = false;
  int _triggerCount = 0;

  bool get mega => _mega;
  int get triggerCount => _triggerCount;

  void burst({bool mega = false}) {
    _mega = mega;
    _triggerCount += 1;
    notifyListeners();
  }
}

class ConfettiOverlay extends StatefulWidget {
  final ConfettiController controller;
  final Widget child;

  const ConfettiOverlay({
    super.key,
    required this.controller,
    required this.child,
  });

  @override
  State<ConfettiOverlay> createState() => _ConfettiOverlayState();
}

class _ConfettiOverlayState extends State<ConfettiOverlay>
    with SingleTickerProviderStateMixin {
  late final AnimationController _anim;
  final List<_Particle> _particles = [];
  final math.Random _rand = math.Random();

  static const _palette = [
    AppColors.gold,
    AppColors.primaryBright,
    AppColors.exact,
    Colors.white,
    AppColors.blueCorner,
  ];

  @override
  void initState() {
    super.initState();
    _anim = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1250),
    )..addListener(() {
        if (mounted) setState(() {});
      });
    widget.controller.addListener(_onBurst);
  }

  @override
  void didUpdateWidget(covariant ConfettiOverlay oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.controller != widget.controller) {
      oldWidget.controller.removeListener(_onBurst);
      widget.controller.addListener(_onBurst);
    }
  }

  @override
  void dispose() {
    widget.controller.removeListener(_onBurst);
    _anim.dispose();
    super.dispose();
  }

  void _onBurst() {
    final count = widget.controller.mega ? 75 : 42;
    _particles.clear();
    for (int i = 0; i < count; i++) {
      final angle = -math.pi / 2 + (_rand.nextDouble() - 0.5) * 2.2;
      final speed = (widget.controller.mega ? 420 : 310) + _rand.nextDouble() * 340;
      _particles.add(
        _Particle(
          xFrac: 0.5 + (_rand.nextDouble() - 0.5) * 0.25,
          yFrac: widget.controller.mega ? 0.35 : 0.42,
          vx: math.cos(angle) * speed,
          vy: math.sin(angle) * speed - 60,
          size: 6 + _rand.nextDouble() * 6,
          rotation: _rand.nextDouble() * math.pi * 2,
          rotSpeed: (_rand.nextDouble() - 0.5) * 14,
          color: _palette[_rand.nextInt(_palette.length)],
          isDiamond: _rand.nextBool(),
        ),
      );
    }
    _anim.forward(from: 0);
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        widget.child,
        if (_anim.isAnimating)
          Positioned.fill(
            child: IgnorePointer(
              child: CustomPaint(
                painter: _ConfettiPainter(
                  particles: _particles,
                  progress: _anim.value,
                ),
              ),
            ),
          ),
      ],
    );
  }
}

class _Particle {
  final double xFrac;
  final double yFrac;
  final double vx;
  final double vy;
  final double size;
  final double rotation;
  final double rotSpeed;
  final Color color;
  final bool isDiamond;

  const _Particle({
    required this.xFrac,
    required this.yFrac,
    required this.vx,
    required this.vy,
    required this.size,
    required this.rotation,
    required this.rotSpeed,
    required this.color,
    required this.isDiamond,
  });
}

class _ConfettiPainter extends CustomPainter {
  final List<_Particle> particles;
  final double progress;

  const _ConfettiPainter({required this.particles, required this.progress});

  @override
  void paint(Canvas canvas, Size size) {
    final t = progress * 1.25;
    final opacity = (1.0 - ((progress - 0.65).clamp(0.0, 0.35) / 0.35)).clamp(0.0, 1.0);
    const gravity = 640.0;

    for (final p in particles) {
      final px = (p.xFrac * size.width) + p.vx * t;
      final py = (p.yFrac * size.height) + p.vy * t + 0.5 * gravity * t * t;
      if (py > size.height + 20) continue;

      canvas.save();
      canvas.translate(px, py);
      canvas.rotate(p.rotation + p.rotSpeed * t);
      final paint = Paint()..color = p.color.withValues(alpha: opacity);

      if (p.isDiamond) {
        final path = Path()
          ..moveTo(0, -p.size * 0.6)
          ..lineTo(p.size * 0.45, 0)
          ..lineTo(0, p.size * 0.6)
          ..lineTo(-p.size * 0.45, 0)
          ..close();
        canvas.drawPath(path, paint);
      } else {
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromCenter(center: Offset.zero, width: p.size, height: p.size * 0.52),
            const Radius.circular(1.5),
          ),
          paint,
        );
      }
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(covariant _ConfettiPainter oldDelegate) =>
      oldDelegate.progress != progress;
}
