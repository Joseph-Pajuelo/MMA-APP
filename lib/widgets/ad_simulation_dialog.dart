import 'dart:async';
import 'package:material_ui/material_ui.dart';
import '../ads/ad_manager.dart';
import '../i18n/app_strings.dart';
import '../theme/app_colors.dart';

class AdSimulationDialog extends StatefulWidget {
  final String lang;
  final SimulatedAdRequest request;

  const AdSimulationDialog({
    super.key,
    required this.lang,
    required this.request,
  });

  @override
  State<AdSimulationDialog> createState() => _AdSimulationDialogState();
}

class _AdSimulationDialogState extends State<AdSimulationDialog> {
  late int _secondsLeft;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _secondsLeft = widget.request.kind == SimulatedAdKind.rewarded ? 3 : 2;
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) return;
      setState(() {
        if (_secondsLeft > 0) _secondsLeft -= 1;
        if (_secondsLeft <= 0) timer.cancel();
      });
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final t = AppStrings(widget.lang);
    final isRewarded = widget.request.kind == SimulatedAdKind.rewarded;
    final ready = _secondsLeft <= 0;

    return Dialog(
      backgroundColor: AppColors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(22),
        side: const BorderSide(color: AppColors.borderLight),
      ),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 360),
        child: Padding(
          padding: const EdgeInsets.all(22),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                    decoration: BoxDecoration(
                      color: AppColors.gold.withValues(alpha: 0.16),
                      borderRadius: BorderRadius.circular(6),
                      border: Border.all(color: AppColors.gold),
                    ),
                    child: const Text(
                      'ADMOB TEST PREVIEW',
                      style: TextStyle(
                        color: AppColors.gold,
                        fontSize: 10,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  if (isRewarded)
                    IconButton(
                      visualDensity: VisualDensity.compact,
                      onPressed: () {
                        Navigator.of(context).pop(false);
                      },
                      icon: const Icon(Icons.close, color: AppColors.textMuted),
                    ),
                ],
              ),
              const SizedBox(height: 12),
              Icon(
                isRewarded ? Icons.card_giftcard_rounded : Icons.tv_rounded,
                size: 46,
                color: AppColors.gold,
              ),
              const SizedBox(height: 12),
              Text(
                isRewarded ? t.adSimRewardTitle : t.adSimInterstitialTitle,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: AppColors.text,
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                t.adSimDesc,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: AppColors.textMuted,
                  fontSize: 13,
                  height: 1.45,
                ),
              ),
              const SizedBox(height: 20),
              SizedBox(
                width: double.infinity,
                height: 48,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: ready ? AppColors.primary : AppColors.surfaceElevated,
                    foregroundColor: AppColors.text,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                  onPressed: ready ? () => Navigator.of(context).pop(true) : null,
                  child: Text(
                    ready
                        ? (isRewarded ? t.adClaim : t.adClose)
                        : '$_secondsLeft s...',
                    style: const TextStyle(fontWeight: FontWeight.w800),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
