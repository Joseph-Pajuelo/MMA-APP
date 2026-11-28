import 'package:material_ui/material_ui.dart';
import '../i18n/app_strings.dart';
import '../models/fighter.dart';
import '../theme/app_colors.dart';
import '../utils/responsive.dart';
import '../utils/text_utils.dart';
import '../widgets/country_badge.dart';
import '../widgets/fighter_avatar.dart';
import '../widgets/tale_of_tape_sheet.dart';

class RosterScreen extends StatefulWidget {
  final List<Fighter> fighters;
  final String lang;

  const RosterScreen({
    super.key,
    required this.fighters,
    required this.lang,
  });

  @override
  State<RosterScreen> createState() => _RosterScreenState();
}

class _RosterScreenState extends State<RosterScreen> {
  String _query = '';
  String _selectedDivision = 'ALL';
  bool _onlyCurrentChamps = false;
  bool _onlyTop15 = false;
  bool _onlyHistoricalChamps = false;
  bool _onlyDouble = false;

  static const List<String> _divisionKeys = [
    'ALL',
    'Flyweight',
    'Bantamweight',
    'Featherweight',
    'Lightweight',
    'Welterweight',
    'Middleweight',
    'Light Heavyweight',
    'Heavyweight',
    "Women's Strawweight",
    "Women's Flyweight",
    "Women's Bantamweight",
  ];

  List<Fighter> get _filtered {
    final q = normalizeSearchText(_query.trim());
    final items = widget.fighters.where((f) {
      if (_onlyCurrentChamps && !f.isCurrentChampion) return false;
      if (_onlyTop15 && f.rankNumber == null) return false;
      if (_onlyHistoricalChamps && !f.wasChampion) return false;
      if (_onlyDouble && !f.isDoubleChamp) return false;
      if (_selectedDivision != 'ALL' && f.division != _selectedDivision) return false;
      if (q.isEmpty) return true;
      return normalizeSearchText(f.name).contains(q) ||
          normalizeSearchText(f.nickname).contains(q) ||
          normalizeSearchText(f.countryName(widget.lang)).contains(q) ||
          normalizeSearchText(f.division).contains(q);
    }).toList();

    items.sort((a, b) {
      final rA = a.rankNumber ?? 99;
      final rB = b.rankNumber ?? 99;
      if (rA != rB) return rA.compareTo(rB);
      return a.name.compareTo(b.name);
    });
    return items;
  }

  @override
  Widget build(BuildContext context) {
    final t = AppStrings(widget.lang);
    final items = _filtered;

    return LayoutBuilder(
      builder: (context, constraints) {
        final w = constraints.maxWidth;
        final pad = Responsive.horizontalPadding(w);
        final maxW = Responsive.contentMaxWidth(w, maxDesktop: 1100);
        final isCompact = w < 380;
        final cols = w >= 1060 ? 3 : (w >= 740 ? 2 : 1);

        return Center(
          child: ConstrainedBox(
            constraints: BoxConstraints(maxWidth: maxW),
            child: CustomScrollView(
              slivers: [
                SliverPadding(
                  padding: EdgeInsets.fromLTRB(pad, 12, pad, 12),
                  sliver: SliverToBoxAdapter(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    t.rosterTitle(widget.fighters.length),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      color: AppColors.text,
                                      fontSize: isCompact ? 18.5 : 21,
                                      fontWeight: FontWeight.w900,
                                    ),
                                  ),
                              const SizedBox(height: 3),
                              Text(
                                t.tapForStats,
                                style: const TextStyle(color: AppColors.textMuted, fontSize: 12),
                              ),
                            ],
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                          decoration: BoxDecoration(
                            color: AppColors.surface,
                            borderRadius: BorderRadius.circular(999),
                            border: Border.all(color: AppColors.borderLight),
                          ),
                          child: Text(
                            '${items.length}',
                            style: const TextStyle(
                              color: AppColors.gold,
                              fontSize: 12,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      onChanged: (v) => setState(() => _query = v),
                      style: const TextStyle(color: AppColors.text, fontSize: 14),
                      decoration: InputDecoration(
                        filled: true,
                        fillColor: AppColors.surface,
                        hintText: t.rosterSearchHint,
                        hintStyle: const TextStyle(color: AppColors.textDim, fontSize: 13),
                        prefixIcon: const Icon(Icons.search, color: AppColors.textMuted),
                        contentPadding: const EdgeInsets.symmetric(vertical: 12),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(14),
                          borderSide: const BorderSide(color: AppColors.borderLight),
                        ),
                        focusedBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(14),
                          borderSide: const BorderSide(color: AppColors.primary, width: 1.5),
                        ),
                      ),
                    ),
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: [
                        _filterChip(
                          label: t.filterCurrentChamps,
                          selected: _onlyCurrentChamps,
                          color: AppColors.gold,
                          onSelected: (v) => setState(() => _onlyCurrentChamps = v),
                        ),
                        _filterChip(
                          label: t.filterTop15,
                          selected: _onlyTop15,
                          color: AppColors.primaryBright,
                          onSelected: (v) => setState(() => _onlyTop15 = v),
                        ),
                        _filterChip(
                          label: t.filterChampions,
                          selected: _onlyHistoricalChamps,
                          color: AppColors.cyan,
                          onSelected: (v) => setState(() => _onlyHistoricalChamps = v),
                        ),
                        _filterChip(
                          label: t.filterDouble,
                          selected: _onlyDouble,
                          color: AppColors.purple,
                          onSelected: (v) => setState(() => _onlyDouble = v),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    SizedBox(
                      height: 36,
                      child: ListView.separated(
                        scrollDirection: Axis.horizontal,
                        itemCount: _divisionKeys.length,
                        separatorBuilder: (_, _) => const SizedBox(width: 6),
                        itemBuilder: (_, idx) {
                          final key = _divisionKeys[idx];
                          final selected = _selectedDivision == key;
                          return ChoiceChip(
                            label: Text(key == 'ALL' ? t.allDivisions : t.divisionShort(key)),
                            selected: selected,
                            onSelected: (_) => setState(() => _selectedDivision = key),
                            backgroundColor: AppColors.surface,
                            selectedColor: AppColors.primary,
                            labelStyle: TextStyle(
                              color: selected ? AppColors.text : AppColors.textMuted,
                              fontSize: 12,
                              fontWeight: FontWeight.w800,
                            ),
                            side: BorderSide(
                              color: selected ? AppColors.primary : AppColors.border,
                            ),
                          );
                        },
                      ),
                    ),
                  ],
                ),
              ),
            ),
            if (cols == 1)
              SliverPadding(
                padding: EdgeInsets.fromLTRB(pad, 0, pad, 24),
                sliver: SliverList.builder(
                  itemCount: items.length,
                  itemBuilder: (_, idx) => Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: _buildFighterCard(items[idx], t),
                  ),
                ),
              )
            else
              SliverPadding(
                padding: EdgeInsets.fromLTRB(pad, 0, pad, 24),
                sliver: SliverGrid(
                  gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: cols,
                    mainAxisExtent: 104,
                    crossAxisSpacing: 10,
                    mainAxisSpacing: 10,
                  ),
                  delegate: SliverChildBuilderDelegate(
                    (_, idx) => _buildFighterCard(items[idx], t),
                    childCount: items.length,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  },
  );
  }

  Widget _buildFighterCard(Fighter f, AppStrings t) {
    return InkWell(
      onTap: () => showTaleOfTapeSheet(
        context,
        fighter: f,
        lang: widget.lang,
      ),
      borderRadius: BorderRadius.circular(16),
      child: Container(
        padding: const EdgeInsets.all(11),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: f.isCurrentChampion
                ? AppColors.gold.withValues(alpha: 0.5)
                : AppColors.border,
          ),
        ),
        child: Row(
          children: [
            FighterAvatar(
              fighter: f,
              size: 62,
              width: 58,
              height: 74,
              borderRadius: 14,
              mode: FighterAvatarMode.stanceCard,
              showChampionBadge: true,
              showRankBadge: true,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    f.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: AppColors.text,
                      fontSize: 15,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    f.nickname.isNotEmpty
                        ? '“${f.nickname}” • ${t.divisionWithWeight(f)}'
                        : t.divisionWithWeight(f),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: AppColors.textMuted,
                      fontSize: 12,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Row(
                    children: [
                      CountryBadge(countryCode: f.countryCode, compact: true),
                      const SizedBox(width: 8),
                      Flexible(
                        child: Text(
                          '${f.recordFormatted} • ${f.finishRatePct}% FIN',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: AppColors.gold,
                            fontSize: 11.5,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const Icon(Icons.chevron_right, color: AppColors.textDim),
          ],
        ),
      ),
    );
  }

  Widget _filterChip({
    required String label,
    required bool selected,
    required Color color,
    required void Function(bool) onSelected,
  }) {
    return FilterChip(
      label: Text(label),
      selected: selected,
      onSelected: onSelected,
      backgroundColor: AppColors.surface,
      selectedColor: color.withValues(alpha: 0.22),
      checkmarkColor: color,
      labelStyle: TextStyle(
        color: selected ? color : AppColors.textMuted,
        fontSize: 11.5,
        fontWeight: FontWeight.w700,
      ),
      side: BorderSide(color: selected ? color : AppColors.border),
      visualDensity: VisualDensity.compact,
    );
  }
}
