import 'package:material_ui/material_ui.dart';
import '../i18n/app_strings.dart';
import '../models/fighter.dart';
import '../theme/app_colors.dart';
import 'country_badge.dart';
import 'fighter_avatar.dart';

Future<void> showTaleOfTapeSheet(
  BuildContext context, {
  required Fighter fighter,
  required String lang,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    isDismissible: true,
    enableDrag: true,
    backgroundColor: Colors.transparent,
    builder: (_) => _TaleOfTapeSheet(fighter: fighter, lang: lang),
  );
}

class _TaleOfTapeSheet extends StatelessWidget {
  final Fighter fighter;
  final String lang;

  const _TaleOfTapeSheet({required this.fighter, required this.lang});

  @override
  Widget build(BuildContext context) {
    final t = AppStrings(lang);
    final screenSize = MediaQuery.sizeOf(context);
    final maxH = screenSize.height * 0.88;
    final isCompact = screenSize.width < 380;

    return Center(
      heightFactor: 1,
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: 640, maxHeight: maxH),
        child: Container(
          decoration: const BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
            border: Border(top: BorderSide(color: AppColors.borderLight)),
          ),
          child: SingleChildScrollView(
            padding: EdgeInsets.fromLTRB(isCompact ? 14 : 20, 12, isCompact ? 14 : 20, 28),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    const SizedBox(width: 36),
                    Expanded(
                      child: Center(
                        child: Container(
                          width: 44,
                          height: 4,
                          decoration: BoxDecoration(
                            color: AppColors.borderLight,
                            borderRadius: BorderRadius.circular(2),
                          ),
                        ),
                      ),
                    ),
                    IconButton(
                      visualDensity: VisualDensity.compact,
                      onPressed: () => Navigator.of(context).pop(),
                      icon: const Icon(Icons.close_rounded, color: AppColors.textMuted),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    FighterAvatar(
                      fighter: fighter,
                      size: isCompact ? 78 : 102,
                      width: isCompact ? 78 : 102,
                      height: isCompact ? 104 : 138,
                      borderRadius: 20,
                      mode: FighterAvatarMode.stanceCard,
                      showChampionBadge: true,
                      showRankBadge: true,
                    ),
                    SizedBox(width: isCompact ? 12 : 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            t.taleOfTape,
                            style: const TextStyle(
                              color: AppColors.primaryBright,
                              fontSize: 11,
                              fontWeight: FontWeight.w900,
                              letterSpacing: 1.2,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            fighter.name,
                            style: TextStyle(
                              color: AppColors.text,
                              fontSize: isCompact ? 18.5 : 22,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                          if (fighter.nickname.isNotEmpty)
                            Text(
                              '“${fighter.nickname}”',
                              style: const TextStyle(
                                color: AppColors.gold,
                                fontSize: 14,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          const SizedBox(height: 8),
                          Wrap(
                            spacing: 8,
                            runSpacing: 6,
                            children: [
                              CountryBadge(
                                countryCode: fighter.countryCode,
                                label: fighter.countryName(lang),
                              ),
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                decoration: BoxDecoration(
                                  color: AppColors.surfaceElevated,
                                  borderRadius: BorderRadius.circular(8),
                                  border: Border.all(color: AppColors.borderLight),
                                ),
                                child: Text(
                                  t.divisionWithWeight(fighter),
                                  style: const TextStyle(
                                    color: AppColors.text,
                                    fontSize: 11,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                if (fighter.rankTitle(lang).isNotEmpty) ...[
                  const SizedBox(height: 14),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
                    decoration: BoxDecoration(
                      color: fighter.isCurrentChampion || fighter.wasChampion
                          ? AppColors.gold.withValues(alpha: 0.14)
                          : AppColors.surfaceElevated,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: fighter.isCurrentChampion || fighter.wasChampion
                            ? AppColors.gold.withValues(alpha: 0.45)
                            : AppColors.border,
                      ),
                    ),
                    child: Row(
                      children: [
                        Icon(
                          fighter.isCurrentChampion || fighter.wasChampion
                              ? Icons.emoji_events
                              : Icons.military_tech_rounded,
                          size: 18,
                          color: fighter.isCurrentChampion || fighter.wasChampion
                              ? AppColors.gold
                              : AppColors.cyan,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            fighter.rankTitle(lang),
                            style: const TextStyle(
                              color: AppColors.text,
                              fontSize: 13,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
                const SizedBox(height: 14),
                // Record & Win Breakdown
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: AppColors.bg,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: AppColors.border),
                  ),
                  child: Column(
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          _bigStat(t.recordLabel, fighter.recordFormatted, AppColors.text),
                          _bigStat(t.finishRateLabel, '${fighter.finishRatePct}%', AppColors.gold),
                          _bigStat(t.defensesLabel, '${fighter.titleDefenses}', AppColors.exact),
                        ],
                      ),
                      const SizedBox(height: 12),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(6),
                        child: SizedBox(
                          height: 10,
                          child: Row(
                            children: [
                              if (fighter.koWins > 0)
                                Expanded(
                                  flex: fighter.koWins,
                                  child: Container(color: AppColors.primary),
                                ),
                              if (fighter.subWins > 0)
                                Expanded(
                                  flex: fighter.subWins,
                                  child: Container(color: AppColors.cyan),
                                ),
                              if (fighter.decWins > 0)
                                Expanded(
                                  flex: fighter.decWins,
                                  child: Container(color: AppColors.textDim),
                                ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 10),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceAround,
                        children: [
                          _dotLabel(AppColors.primary, '${t.koWinsLabel}: ${fighter.koWins}'),
                          _dotLabel(AppColors.cyan, '${t.subWinsLabel}: ${fighter.subWins}'),
                          _dotLabel(AppColors.textDim, '${t.decWinsLabel}: ${fighter.decWins}'),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),
                // Tale of the tape physical grid
                GridView.count(
                  crossAxisCount: 2,
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  crossAxisSpacing: 10,
                  mainAxisSpacing: 10,
                  childAspectRatio: 2.35,
                  children: [
                    _detailTile(t.heightLabel, fighter.heightFormatted),
                    _detailTile(t.reachLabel, '${fighter.reachCm} cm (${fighter.reachImperial})'),
                    _detailTile(t.ageLabel, '${fighter.age()} ${t.yearsUnit}'),
                    _detailTile(t.stanceLabel, t.stanceLabelText(fighter.stance)),
                    _detailTile(t.styleLabel, t.styleLabelText(fighter.style)),
                    _detailTile(t.debutLabel, '${fighter.debutYear}'),
                  ],
                ),
                if (fighter.slpm > 0 || fighter.strAccPct > 0 || fighter.tdDefPct > 0) ...[
                  const SizedBox(height: 14),
                  Text(
                    t.combatStatsHeading.toUpperCase(),
                    style: const TextStyle(
                      color: AppColors.gold,
                      fontSize: 10.5,
                      fontWeight: FontWeight.w900,
                      letterSpacing: 0.8,
                    ),
                  ),
                  const SizedBox(height: 8),
                  GridView.count(
                    crossAxisCount: 3,
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    crossAxisSpacing: 8,
                    mainAxisSpacing: 8,
                    childAspectRatio: 1.55,
                    children: [
                      _detailTile('SLpM', fighter.slpm.toStringAsFixed(2)),
                      _detailTile(t.strAccLabel, '${fighter.strAccPct}%'),
                      _detailTile(t.strDefShort, '${fighter.strDefPct}%'),
                      _detailTile(t.tdAvgLabel, fighter.tdAvg.toStringAsFixed(2)),
                      _detailTile(t.tdDefLabel, '${fighter.tdDefPct}%'),
                      _detailTile(
                        t.avgTimeLabel,
                        fighter.avgFightTime.isEmpty ? '-' : fighter.avgFightTime,
                      ),
                    ],
                  ),
                ],
                if (fighter.trainingGym.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  _infoBox(t.gymLabel.toUpperCase(), fighter.trainingGym),
                ],
                if (fighter.signatureMove(lang).isNotEmpty) ...[
                  const SizedBox(height: 12),
                  _infoBox(t.signatureMoveLabel.toUpperCase(), fighter.signatureMove(lang)),
                ],
                if (fighter.image.hasAsset && fighter.image.author != null) ...[
                  const SizedBox(height: 14),
                  Text(
                    '${t.photoCreditLabel}: ${fighter.image.author}',
                    style: const TextStyle(color: AppColors.textDim, fontSize: 11),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _infoBox(String title, String body) {
    return Container(
      padding: const EdgeInsets.all(13),
      decoration: BoxDecoration(
        color: AppColors.surfaceElevated,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(
              color: AppColors.textDim,
              fontSize: 10,
              fontWeight: FontWeight.w800,
              letterSpacing: 0.8,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            body,
            style: const TextStyle(
              color: AppColors.text,
              fontSize: 13.5,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }

  Widget _bigStat(String label, String value, Color valueColor) {
    return Column(
      children: [
        Text(
          value,
          style: TextStyle(color: valueColor, fontSize: 20, fontWeight: FontWeight.w900),
        ),
        const SizedBox(height: 2),
        Text(
          label,
          style: const TextStyle(color: AppColors.textMuted, fontSize: 11, fontWeight: FontWeight.w600),
        ),
      ],
    );
  }

  Widget _dotLabel(Color color, String text) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 8,
          height: 8,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 5),
        Text(
          text,
          style: const TextStyle(color: AppColors.textMuted, fontSize: 11.5, fontWeight: FontWeight.w700),
        ),
      ],
    );
  }

  Widget _detailTile(String label, String value) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: AppColors.bg,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(color: AppColors.textDim, fontSize: 10, fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 2),
          Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(color: AppColors.text, fontSize: 13, fontWeight: FontWeight.w800),
          ),
        ],
      ),
    );
  }
}
