import 'package:material_ui/material_ui.dart';
import '../theme/app_colors.dart';

/// Vector-drawn country flag badge so country flags look crisp on Windows/Web/Android
/// instead of rendering fallback two-letter codes.
class CountryBadge extends StatelessWidget {
  final String countryCode;
  final String? label;
  final bool compact;

  const CountryBadge({
    super.key,
    required this.countryCode,
    this.label,
    this.compact = false,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: compact ? 6 : 8,
        vertical: compact ? 3 : 4,
      ),
      decoration: BoxDecoration(
        color: AppColors.surfaceElevated,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: AppColors.borderLight, width: 1),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(2.5),
            child: SizedBox(
              width: compact ? 18 : 22,
              height: compact ? 12 : 15,
              child: CustomPaint(painter: _FlagPainter(countryCode.toUpperCase())),
            ),
          ),
          if (label != null && label!.isNotEmpty) ...[
            const SizedBox(width: 6),
            Flexible(
              child: Text(
                label!,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: AppColors.text,
                  fontSize: compact ? 11 : 12,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _FlagPainter extends CustomPainter {
  final String code;
  const _FlagPainter(this.code);

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    switch (code) {
      case 'ES':
        _hStripes(canvas, size, [
          const Color(0xFFAA151B),
          const Color(0xFFF1BF00),
          const Color(0xFFF1BF00),
          const Color(0xFFAA151B),
        ]);
        break;
      case 'RU':
        _hStripes(canvas, size, [
          Colors.white,
          const Color(0xFF0039A6),
          const Color(0xFFD52B1E),
        ]);
        break;
      case 'BR':
        _fill(canvas, size, const Color(0xFF009C3B));
        final diamond = Path()
          ..moveTo(w * 0.5, h * 0.14)
          ..lineTo(w * 0.86, h * 0.5)
          ..lineTo(w * 0.5, h * 0.86)
          ..lineTo(w * 0.14, h * 0.5)
          ..close();
        canvas.drawPath(diamond, Paint()..color = const Color(0xFFFFDF00));
        canvas.drawCircle(
          Offset(w * 0.5, h * 0.5),
          h * 0.22,
          Paint()..color = const Color(0xFF002776),
        );
        break;
      case 'US':
        for (int i = 0; i < 7; i++) {
          canvas.drawRect(
            Rect.fromLTWH(0, h * i / 7, w, h / 7 + 0.5),
            Paint()..color = i.isEven ? const Color(0xFFB22234) : Colors.white,
          );
        }
        canvas.drawRect(
          Rect.fromLTWH(0, 0, w * 0.45, h * 0.56),
          Paint()..color = const Color(0xFF3C3B6E),
        );
        break;
      case 'MX':
        _vStripes(canvas, size, [
          const Color(0xFF006847),
          Colors.white,
          const Color(0xFFCE1126),
        ]);
        canvas.drawCircle(
          Offset(w * 0.5, h * 0.5),
          h * 0.14,
          Paint()..color = const Color(0xFF8B5A2B),
        );
        break;
      case 'IE':
        _vStripes(canvas, size, [
          const Color(0xFF169B62),
          Colors.white,
          const Color(0xFFFF883E),
        ]);
        break;
      case 'FR':
        _vStripes(canvas, size, [
          const Color(0xFF0055A4),
          Colors.white,
          const Color(0xFFEF4135),
        ]);
        break;
      case 'IT':
        _vStripes(canvas, size, [
          const Color(0xFF009246),
          Colors.white,
          const Color(0xFFCE2B37),
        ]);
        break;
      case 'BE':
        _vStripes(canvas, size, [
          Colors.black,
          const Color(0xFFFDDA24),
          const Color(0xFFEF3340),
        ]);
        break;
      case 'PT':
        _vStripes(canvas, size, [
          const Color(0xFF006600),
          const Color(0xFFFF0000),
          const Color(0xFFFF0000),
        ]);
        canvas.drawCircle(
          Offset(w * 0.34, h * 0.5),
          h * 0.2,
          Paint()..color = const Color(0xFFFFCC00),
        );
        break;
      case 'NG':
        _vStripes(canvas, size, [
          const Color(0xFF008751),
          Colors.white,
          const Color(0xFF008751),
        ]);
        break;
      case 'CM':
        _vStripes(canvas, size, [
          const Color(0xFF007A5E),
          const Color(0xFFCE1126),
          const Color(0xFFFCD116),
        ]);
        break;
      case 'PE':
        _vStripes(canvas, size, [
          const Color(0xFFD91023),
          Colors.white,
          const Color(0xFFD91023),
        ]);
        break;
      case 'CA':
        _vStripes(canvas, size, [
          const Color(0xFFFF0000),
          Colors.white,
          const Color(0xFFFF0000),
        ]);
        canvas.drawCircle(
          Offset(w * 0.5, h * 0.5),
          h * 0.2,
          Paint()..color = const Color(0xFFFF0000),
        );
        break;
      case 'AU':
      case 'NZ':
        _fill(canvas, size, const Color(0xFF012169));
        canvas.drawRect(
          Rect.fromLTWH(0, 0, w * 0.45, h * 0.5),
          Paint()..color = const Color(0xFFC8102E),
        );
        canvas.drawCircle(
          Offset(w * 0.75, h * 0.35),
          h * 0.1,
          Paint()..color = code == 'NZ' ? const Color(0xFFC8102E) : Colors.white,
        );
        canvas.drawCircle(
          Offset(w * 0.75, h * 0.72),
          h * 0.1,
          Paint()..color = code == 'NZ' ? const Color(0xFFC8102E) : Colors.white,
        );
        break;
      case 'GB':
        _fill(canvas, size, const Color(0xFF012169));
        final whitePaint = Paint()
          ..color = Colors.white
          ..strokeWidth = h * 0.24;
        canvas.drawLine(Offset(0, h * 0.5), Offset(w, h * 0.5), whitePaint);
        canvas.drawLine(Offset(w * 0.5, 0), Offset(w * 0.5, h), whitePaint);
        final redPaint = Paint()
          ..color = const Color(0xFFC8102E)
          ..strokeWidth = h * 0.14;
        canvas.drawLine(Offset(0, h * 0.5), Offset(w, h * 0.5), redPaint);
        canvas.drawLine(Offset(w * 0.5, 0), Offset(w * 0.5, h), redPaint);
        break;
      case 'SE':
        _fill(canvas, size, const Color(0xFF006AA7));
        final yCross = Paint()
          ..color = const Color(0xFFFECC02)
          ..strokeWidth = h * 0.2;
        canvas.drawLine(Offset(0, h * 0.5), Offset(w, h * 0.5), yCross);
        canvas.drawLine(Offset(w * 0.34, 0), Offset(w * 0.34, h), yCross);
        break;
      case 'GE':
        _fill(canvas, size, Colors.white);
        final gRed = Paint()..color = const Color(0xFFFF0000);
        canvas.drawRect(Rect.fromLTWH(w * 0.42, 0, w * 0.16, h), gRed);
        canvas.drawRect(Rect.fromLTWH(0, h * 0.4, w, h * 0.2), gRed);
        break;
      case 'CH':
        _fill(canvas, size, const Color(0xFFD52B1E));
        final wPlus = Paint()..color = Colors.white;
        canvas.drawRect(Rect.fromLTWH(w * 0.42, h * 0.2, w * 0.16, h * 0.6), wPlus);
        canvas.drawRect(Rect.fromLTWH(w * 0.28, h * 0.38, w * 0.44, h * 0.24), wPlus);
        break;
      case 'ZA':
        _hStripes(canvas, size, [
          const Color(0xFFE03C31),
          const Color(0xFF007749),
          const Color(0xFF001489),
        ]);
        final yPath = Path()
          ..moveTo(0, 0)
          ..lineTo(w * 0.42, h * 0.5)
          ..lineTo(0, h)
          ..close();
        canvas.drawPath(yPath, Paint()..color = const Color(0xFF000000));
        break;
      case 'EC':
      case 'CO':
      case 'VE':
        _hStripes(canvas, size, [
          const Color(0xFFFFDD00),
          const Color(0xFFFFDD00),
          const Color(0xFF034EA2),
          const Color(0xFFED1C24),
        ]);
        break;
      case 'AR':
        _hStripes(canvas, size, [
          const Color(0xFF74ACDF),
          Colors.white,
          const Color(0xFF74ACDF),
        ]);
        canvas.drawCircle(
          Offset(w * 0.5, h * 0.5),
          h * 0.14,
          Paint()..color = const Color(0xFFF6B40E),
        );
        break;
      case 'CL':
        _hStripes(canvas, size, [Colors.white, const Color(0xFFD52B1E)]);
        canvas.drawRect(
          Rect.fromLTWH(0, 0, w * 0.36, h * 0.52),
          Paint()..color = const Color(0xFF0039A6),
        );
        break;
      case 'PA':
        canvas.drawRect(Rect.fromLTWH(0, 0, w * 0.5, h * 0.5), Paint()..color = Colors.white);
        canvas.drawRect(
          Rect.fromLTWH(w * 0.5, 0, w * 0.5, h * 0.5),
          Paint()..color = const Color(0xFFD21034),
        );
        canvas.drawRect(
          Rect.fromLTWH(0, h * 0.5, w * 0.5, h * 0.5),
          Paint()..color = const Color(0xFF005293),
        );
        canvas.drawRect(Rect.fromLTWH(w * 0.5, h * 0.5, w * 0.5, h * 0.5), Paint()..color = Colors.white);
        break;
      case 'CU':
      case 'PR':
        _hStripes(canvas, size, [
          code == 'CU' ? const Color(0xFF002A8F) : const Color(0xFFED0000),
          Colors.white,
          code == 'CU' ? const Color(0xFF002A8F) : const Color(0xFFED0000),
          Colors.white,
          code == 'CU' ? const Color(0xFF002A8F) : const Color(0xFFED0000),
        ]);
        final cTri = Path()
          ..moveTo(0, 0)
          ..lineTo(w * 0.45, h * 0.5)
          ..lineTo(0, h)
          ..close();
        canvas.drawPath(
          cTri,
          Paint()..color = code == 'CU' ? const Color(0xFFCF142B) : const Color(0xFF0050F0),
        );
        break;
      case 'JM':
        _fill(canvas, size, const Color(0xFF009B3A));
        final d1 = Path()
          ..moveTo(0, 0)
          ..lineTo(w * 0.42, h * 0.5)
          ..lineTo(0, h)
          ..close();
        final d2 = Path()
          ..moveTo(w, 0)
          ..lineTo(w * 0.58, h * 0.5)
          ..lineTo(w, h)
          ..close();
        canvas.drawPath(d1, Paint()..color = Colors.black);
        canvas.drawPath(d2, Paint()..color = Colors.black);
        final jGold = Paint()
          ..color = const Color(0xFFFED100)
          ..strokeWidth = h * 0.14;
        canvas.drawLine(Offset.zero, Offset(w, h), jGold);
        canvas.drawLine(Offset(0, h), Offset(w, 0), jGold);
        break;
      case 'SR':
        _hStripes(canvas, size, [
          const Color(0xFF377E3F),
          Colors.white,
          const Color(0xFFB40A2D),
          Colors.white,
          const Color(0xFF377E3F),
        ]);
        canvas.drawCircle(
          Offset(w * 0.5, h * 0.5),
          h * 0.14,
          Paint()..color = const Color(0xFFECCC20),
        );
        break;
      case 'AO':
        _hStripes(canvas, size, [const Color(0xFFCC092F), Colors.black]);
        canvas.drawCircle(
          Offset(w * 0.5, h * 0.5),
          h * 0.18,
          Paint()..color = const Color(0xFFFFD100),
        );
        break;
      case 'AE':
      case 'PS':
        _hStripes(canvas, size, [
          const Color(0xFF00732F),
          Colors.white,
          Colors.black,
        ]);
        canvas.drawRect(
          Rect.fromLTWH(0, 0, w * 0.28, h),
          Paint()..color = const Color(0xFFFF0000),
        );
        break;
      case 'JP':
        _fill(canvas, size, Colors.white);
        canvas.drawCircle(
          Offset(w * 0.5, h * 0.5),
          h * 0.28,
          Paint()..color = const Color(0xFFBC002D),
        );
        break;
      case 'KR':
        _fill(canvas, size, Colors.white);
        canvas.drawCircle(
          Offset(w * 0.5, h * 0.5),
          h * 0.26,
          Paint()..color = const Color(0xFFCD2E3A),
        );
        canvas.drawArc(
          Rect.fromCircle(center: Offset(w * 0.5, h * 0.5), radius: h * 0.26),
          0,
          3.1416,
          true,
          Paint()..color = const Color(0xFF0047A0),
        );
        break;
      case 'MM':
        _hStripes(canvas, size, [
          const Color(0xFFFECB00),
          const Color(0xFF34B233),
          const Color(0xFFEA2839),
        ]);
        canvas.drawCircle(
          Offset(w * 0.5, h * 0.5),
          h * 0.2,
          Paint()..color = Colors.white,
        );
        break;
      case 'KG':
      case 'CN':
      case 'MA':
      case 'TR':
        _fill(canvas, size, const Color(0xFFDE2910));
        canvas.drawCircle(
          Offset(code == 'CN' ? w * 0.24 : w * 0.5, code == 'CN' ? h * 0.32 : h * 0.5),
          h * 0.18,
          Paint()
            ..color = (code == 'CN' || code == 'KG') ? const Color(0xFFFFDE00) : Colors.white,
        );
        break;
      case 'DE':
        _hStripes(canvas, size, [
          Colors.black,
          const Color(0xFFDD0000),
          const Color(0xFFFFCE00),
        ]);
        break;
      case 'NL':
        _hStripes(canvas, size, [
          const Color(0xFFAE1C28),
          Colors.white,
          const Color(0xFF21468B),
        ]);
        break;
      case 'RS':
        _hStripes(canvas, size, [
          const Color(0xFFC6363C),
          const Color(0xFF0C4076),
          Colors.white,
        ]);
        break;
      case 'HR':
        _hStripes(canvas, size, [
          const Color(0xFFFF0000),
          Colors.white,
          const Color(0xFF171796),
        ]);
        break;
      case 'AT':
        _hStripes(canvas, size, [
          const Color(0xFFED2939),
          Colors.white,
          const Color(0xFFED2939),
        ]);
        break;
      case 'UZ':
        _hStripes(canvas, size, [
          const Color(0xFF0099B5),
          Colors.white,
          const Color(0xFF1EB53A),
        ]);
        break;
      case 'TJ':
        _hStripes(canvas, size, [
          const Color(0xFFCC0000),
          Colors.white,
          const Color(0xFF006600),
        ]);
        break;
      case 'AZ':
        _hStripes(canvas, size, [
          const Color(0xFF00B5E2),
          const Color(0xFFEF3340),
          const Color(0xFF509E2F),
        ]);
        break;
      case 'BY':
        _hStripes(canvas, size, [
          const Color(0xFFC8313E),
          const Color(0xFFC8313E),
          const Color(0xFF4AA657),
        ]);
        break;
      case 'LT':
        _hStripes(canvas, size, [
          const Color(0xFFFDB913),
          const Color(0xFF006A44),
          const Color(0xFFC1272D),
        ]);
        break;
      case 'SK':
        _hStripes(canvas, size, [
          Colors.white,
          const Color(0xFF0B4EA2),
          const Color(0xFFEE1C25),
        ]);
        break;
      case 'CZ':
        _hStripes(canvas, size, [Colors.white, const Color(0xFFD7141A)]);
        final tri = Path()
          ..moveTo(0, 0)
          ..lineTo(w * 0.48, h * 0.5)
          ..lineTo(0, h)
          ..close();
        canvas.drawPath(tri, Paint()..color = const Color(0xFF11457E));
        break;
      case 'KZ':
        _fill(canvas, size, const Color(0xFF00AFCA));
        canvas.drawCircle(
          Offset(w * 0.54, h * 0.5),
          h * 0.2,
          Paint()..color = const Color(0xFFFEC50C),
        );
        break;
      case 'AM':
        _hStripes(canvas, size, [
          const Color(0xFFD90012),
          const Color(0xFF0033A0),
          const Color(0xFFF2A800),
        ]);
        break;
      case 'PL':
        _hStripes(canvas, size, [Colors.white, const Color(0xFFDC143C)]);
        break;
      case 'UA':
        _hStripes(canvas, size, [
          const Color(0xFF0057B7),
          const Color(0xFFFFDD00),
        ]);
        break;
      case 'MD':
        _vStripes(canvas, size, [
          const Color(0xFF0046AE),
          const Color(0xFFFFD200),
          const Color(0xFFCC092F),
        ]);
        canvas.drawCircle(
          Offset(w * 0.5, h * 0.5),
          h * 0.14,
          Paint()..color = const Color(0xFF7A4B1E),
        );
        break;
      case 'TH':
        _hStripes(canvas, size, [
          const Color(0xFFA51931),
          Colors.white,
          const Color(0xFF2D2A4A),
          Colors.white,
          const Color(0xFFA51931),
        ]);
        break;
      case 'IN':
        _hStripes(canvas, size, [
          const Color(0xFFFF9933),
          Colors.white,
          const Color(0xFF138808),
        ]);
        break;
      case 'IL':
        _fill(canvas, size, Colors.white);
        canvas.drawRect(Rect.fromLTWH(0, h * 0.14, w, h * 0.16), Paint()..color = const Color(0xFF0038B8));
        canvas.drawRect(Rect.fromLTWH(0, h * 0.70, w, h * 0.16), Paint()..color = const Color(0xFF0038B8));
        break;
      case 'IQ':
        _hStripes(canvas, size, [const Color(0xFFCE1126), Colors.white, Colors.black]);
        break;
      case 'AF':
        _vStripes(canvas, size, [Colors.black, const Color(0xFFBF0000), const Color(0xFF007A36)]);
        break;
      case 'UG':
        _hStripes(canvas, size, [
          Colors.black,
          const Color(0xFFFCDC04),
          const Color(0xFFD90000),
        ]);
        break;
      default:
        _fill(canvas, size, const Color(0xFF242938));
        canvas.drawLine(
          Offset.zero,
          Offset(w, h),
          Paint()
            ..color = AppColors.gold
            ..strokeWidth = 1.5,
        );
    }
  }

  void _fill(Canvas canvas, Size size, Color color) {
    canvas.drawRect(Offset.zero & size, Paint()..color = color);
  }

  void _hStripes(Canvas canvas, Size size, List<Color> colors) {
    final stripeH = size.height / colors.length;
    for (int i = 0; i < colors.length; i++) {
      canvas.drawRect(
        Rect.fromLTWH(0, i * stripeH, size.width, stripeH + 0.5),
        Paint()..color = colors[i],
      );
    }
  }

  void _vStripes(Canvas canvas, Size size, List<Color> colors) {
    final stripeW = size.width / colors.length;
    for (int i = 0; i < colors.length; i++) {
      canvas.drawRect(
        Rect.fromLTWH(i * stripeW, 0, stripeW + 0.5, size.height),
        Paint()..color = colors[i],
      );
    }
  }

  @override
  bool shouldRepaint(covariant _FlagPainter oldDelegate) => oldDelegate.code != code;
}
