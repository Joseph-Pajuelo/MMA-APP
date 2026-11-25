import 'package:material_ui/material_ui.dart';
import '../theme/app_colors.dart';

class LanguageSelectorButton extends StatelessWidget {
  final String currentLang;
  final ValueChanged<String> onSelected;
  final bool compact;

  const LanguageSelectorButton({
    super.key,
    required this.currentLang,
    required this.onSelected,
    this.compact = false,
  });

  static const _options = [
    ('es', 'ES', 'Español'),
    ('pt', 'PT', 'Português'),
    ('en', 'EN', 'English'),
  ];

  @override
  Widget build(BuildContext context) {
    return PopupMenuButton<String>(
      tooltip: 'ES / PT / EN',
      color: AppColors.surfaceElevated,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: const BorderSide(color: AppColors.borderLight),
      ),
      initialValue: currentLang,
      onSelected: onSelected,
      itemBuilder: (context) => [
        for (final opt in _options)
          PopupMenuItem<String>(
            value: opt.$1,
            child: Row(
              children: [
                Text(
                  opt.$2,
                  style: TextStyle(
                    color: opt.$1 == currentLang ? AppColors.gold : AppColors.textMuted,
                    fontSize: 12,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    opt.$3,
                    style: TextStyle(
                      color: opt.$1 == currentLang ? AppColors.text : AppColors.textMuted,
                      fontSize: 13,
                      fontWeight: opt.$1 == currentLang ? FontWeight.w800 : FontWeight.w600,
                    ),
                  ),
                ),
                if (opt.$1 == currentLang)
                  const Icon(Icons.check_rounded, size: 16, color: AppColors.gold),
              ],
            ),
          ),
      ],
      child: Container(
        padding: EdgeInsets.symmetric(horizontal: compact ? 8 : 10, vertical: compact ? 6 : 8),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: AppColors.borderLight),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.language, size: 16, color: AppColors.text),
            const SizedBox(width: 5),
            Text(
              currentLang.toUpperCase(),
              style: const TextStyle(
                color: AppColors.text,
                fontSize: 12,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(width: 2),
            const Icon(Icons.arrow_drop_down, size: 16, color: AppColors.textMuted),
          ],
        ),
      ),
    );
  }
}
