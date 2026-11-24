import 'package:material_ui/material_ui.dart';
import '../ads/ad_manager.dart';
import '../i18n/app_strings.dart';
import '../theme/app_colors.dart';

class AdBanner extends StatelessWidget {
  final String lang;

  const AdBanner({super.key, required this.lang});

  @override
  Widget build(BuildContext context) {
    if (!kAdsEnabled) return const SizedBox.shrink();
    final t = AppStrings(lang);

    return Container(
      width: double.infinity,
      height: 52,
      decoration: const BoxDecoration(
        color: Color(0xFF0E121B),
        border: Border(top: BorderSide(color: AppColors.border)),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
            decoration: BoxDecoration(
              color: AppColors.gold,
              borderRadius: BorderRadius.circular(4),
            ),
            child: const Text(
              'AD',
              style: TextStyle(
                color: AppColors.bg,
                fontSize: 10,
                fontWeight: FontWeight.w900,
              ),
            ),
          ),
          const SizedBox(width: 8),
          Flexible(
            child: Text(
              t.adTestBanner,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: AppColors.textDim,
                fontSize: 12,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
