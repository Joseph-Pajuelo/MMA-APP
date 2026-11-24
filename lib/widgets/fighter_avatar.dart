import 'dart:ui';
import 'package:material_ui/material_ui.dart';
import '../models/fighter.dart';
import '../theme/app_colors.dart';

enum FighterAvatarMode {
  upperBody,
  stanceCard,
}

/// Renders the fighter's combat-stance fight gear image (with shorts & gloves)
/// either in an upper-body close crop (`upperBody`) or full broadcast stance
/// card (`stanceCard`), with optional champion/rank badges.
class FighterAvatar extends StatelessWidget {
  final Fighter fighter;
  final double size;
  final double? width;
  final double? height;
  final double borderRadius;
  final double blurSigma;
  final bool mystery;
  final bool showChampionBadge;
  final bool showRankBadge;
  final FighterAvatarMode mode;

  const FighterAvatar({
    super.key,
    required this.fighter,
    required this.size,
    this.width,
    this.height,
    this.borderRadius = 18,
    this.blurSigma = 0,
    this.mystery = false,
    this.showChampionBadge = false,
    this.showRankBadge = false,
    this.mode = FighterAvatarMode.upperBody,
  });

  String _initials(String name) {
    final parts = name.trim().split(RegExp(r'\s+'));
    if (parts.length == 1) {
      return parts.first.substring(0, parts.first.length >= 2 ? 2 : 1).toUpperCase();
    }
    return '${parts.first[0]}${parts.last[0]}'.toUpperCase();
  }

  @override
  Widget build(BuildContext context) {
    final w = width ?? size;
    final h = height ?? (mode == FighterAvatarMode.stanceCard ? size * 1.32 : size);
    final borderColor = mystery
        ? AppColors.borderLight
        : fighter.isCurrentChampion
            ? AppColors.gold
            : fighter.accentColor;

    Widget content;
    if (fighter.image.hasAsset) {
      final useStanceFit = mode == FighterAvatarMode.stanceCard && fighter.image.isFullBody;
      Widget img = Image.asset(
        fighter.assetPath,
        width: w,
        height: h,
        fit: useStanceFit ? BoxFit.contain : BoxFit.cover,
        alignment: useStanceFit
            ? Alignment.bottomCenter
            : fighter.image.isFullBody
                ? const Alignment(0, -0.92)
                : const Alignment(0, -0.45),
        errorBuilder: (_, _, _) => _stylizedFallback(w, h),
      );
      if (useStanceFit) {
        img = Padding(
          padding: const EdgeInsets.only(top: 4, left: 2, right: 2),
          child: img,
        );
      }
      if (blurSigma > 0.2) {
        img = Transform.scale(
          scale: 1.08,
          child: ImageFiltered(
            imageFilter: ImageFilter.blur(sigmaX: blurSigma, sigmaY: blurSigma),
            child: img,
          ),
        );
      }
      content = Stack(
        fit: StackFit.expand,
        children: [
          Container(
            decoration: BoxDecoration(
              gradient: RadialGradient(
                center: const Alignment(0, -0.25),
                radius: 0.95,
                colors: [
                  fighter.accentColor.withValues(alpha: mode == FighterAvatarMode.stanceCard ? 0.34 : 0.22),
                  const Color(0xFF0D1017),
                  const Color(0xFF07080C),
                ],
              ),
            ),
          ),
          img,
          if (mode == FighterAvatarMode.stanceCard)
            Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              height: h * 0.2,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      Colors.transparent,
                      Colors.black.withValues(alpha: 0.55),
                    ],
                  ),
                ),
              ),
            ),
        ],
      );
    } else {
      content = _stylizedFallback(w, h);
    }

    final rankLabel = fighter.rankBadgeText;

    return SizedBox(
      width: w,
      height: h,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Container(
            width: w,
            height: h,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(borderRadius),
              border: Border.all(
                color: borderColor,
                width: fighter.isCurrentChampion ? 2.2 : 1.8,
              ),
              color: AppColors.surfaceElevated,
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular((borderRadius - 2).clamp(2.0, 99.0)),
              child: Stack(
                fit: StackFit.expand,
                children: [
                  content,
                  if (mystery)
                    Container(
                      color: const Color(0x88080A0E),
                      alignment: Alignment.center,
                      child: Text(
                        '?',
                        style: TextStyle(
                          color: AppColors.text,
                          fontSize: (w * 0.36).clamp(20.0, 52.0),
                          fontWeight: FontWeight.w900,
                          shadows: const [
                            Shadow(color: Colors.black87, blurRadius: 8),
                          ],
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
          if (showRankBadge && rankLabel.isNotEmpty && !mystery)
            Positioned(
              left: -3,
              top: -3,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 2),
                decoration: BoxDecoration(
                  color: fighter.isCurrentChampion ? AppColors.gold : AppColors.primary,
                  borderRadius: BorderRadius.circular(7),
                  border: Border.all(color: AppColors.bg, width: 1.5),
                ),
                child: Text(
                  rankLabel,
                  style: TextStyle(
                    color: fighter.isCurrentChampion ? AppColors.bg : AppColors.text,
                    fontSize: 9.5,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ),
            ),
          if (showChampionBadge && fighter.wasChampion && !mystery)
            Positioned(
              right: -4,
              top: -4,
              child: Container(
                padding: const EdgeInsets.all(4),
                decoration: BoxDecoration(
                  color: AppColors.gold,
                  shape: BoxShape.circle,
                  border: Border.all(color: AppColors.bg, width: 2),
                ),
                child: Icon(
                  fighter.isDoubleChamp ? Icons.workspace_premium : Icons.emoji_events,
                  size: (w * 0.17).clamp(11.0, 17.0),
                  color: AppColors.bg,
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _stylizedFallback(double w, double h) {
    return Container(
      decoration: BoxDecoration(
        gradient: RadialGradient(
          center: const Alignment(0, -0.35),
          radius: 0.95,
          colors: [
            mystery ? AppColors.surfaceElevated : fighter.accentColor.withValues(alpha: 0.72),
            const Color(0xFF10141F),
            AppColors.bg,
          ],
        ),
      ),
      child: Stack(
        fit: StackFit.expand,
        children: [
          if (!mystery)
            Positioned(
              right: -w * 0.14,
              bottom: -h * 0.12,
              child: Icon(
                Icons.sports_mma,
                size: (w * 0.62).clamp(24.0, 92.0),
                color: Colors.white.withValues(alpha: 0.08),
              ),
            ),
          Center(
            child: Padding(
              padding: EdgeInsets.symmetric(horizontal: w >= 40 ? 4 : 1),
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      mystery ? '?' : _initials(fighter.name),
                      style: TextStyle(
                        color: AppColors.text,
                        fontSize: (w * 0.36).clamp(8.5, 44.0),
                        height: 1.05,
                        fontWeight: FontWeight.w900,
                        letterSpacing: w >= 40 ? 1.1 : 0.3,
                        shadows: const [
                          Shadow(color: Colors.black87, blurRadius: 8, offset: Offset(0, 2)),
                        ],
                      ),
                    ),
                    if (!mystery && w >= 54) ...[
                      const SizedBox(height: 2),
                      Text(
                        fighter.countryCode,
                        style: TextStyle(
                          color: AppColors.textMuted,
                          fontSize: (w * 0.14).clamp(9.5, 13.0),
                          fontWeight: FontWeight.w900,
                          letterSpacing: 0.8,
                        ),
                      ),
                    ],
                    if (!mystery && w >= 68 && fighter.divisionWeightLb.isNotEmpty) ...[
                      const SizedBox(height: 4),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1.5),
                        decoration: BoxDecoration(
                          color: Colors.black.withValues(alpha: 0.45),
                          borderRadius: BorderRadius.circular(6),
                          border: Border.all(
                            color: Colors.white.withValues(alpha: 0.18),
                            width: 0.8,
                          ),
                        ),
                        child: Text(
                          fighter.divisionWeightLb,
                          style: const TextStyle(
                            color: AppColors.gold,
                            fontSize: 9.5,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
