import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../../app/theme/app_motion.dart';
import '../../../../app/theme/app_radius.dart';
import '../../../../app/theme/app_spacing.dart';
import '../../../../app/theme/app_theme_extensions.dart';
import '../../../../core/utils/date_formatter.dart';
import '../../../../core/widgets/app_card.dart';
import '../../../../core/widgets/motion/app_haptics.dart';
import '../../../../core/widgets/motion/fade_slide_in.dart';
import '../view_models/onboarding_view_model.dart';

/// Langkah 5 Onboarding: Memilih hari kuliah aktif (Sen–Min, default Sen–Jum).
class OnboardingStepWeekdays extends StatelessWidget {
  const OnboardingStepWeekdays({super.key});

  static const List<int> _allWeekdays = [1, 2, 3, 4, 5, 6, 7];

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<OnboardingViewModel>();
    final colorScheme = context.colorScheme;
    final semantic = context.semanticColors;
    final textTheme = context.textTheme;
    final motion = context.motion;

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.pageHorizontal,
        AppSpacing.sm,
        AppSpacing.pageHorizontal,
        AppSpacing.md,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          FadeSlideIn(
            staggerIndex: 0,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Hari kuliah aktifmu', style: textTheme.headlineMedium),
                const SizedBox(height: AppSpacing.xxs),
                Text(
                  'Pilih hari-hari yang biasanya ada kelas atau praktikum. Termasuk Sabtu dan Minggu kalau kampusmu ada kelas akhir pekan.',
                  style: textTheme.bodyMedium?.copyWith(
                    color: colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.lg),

          FadeSlideIn(
            staggerIndex: 1,
            child: Wrap(
              spacing: AppSpacing.xs,
              runSpacing: AppSpacing.xs,
              children: _allWeekdays
                  .map((weekday) {
                    final selected = vm.isWeekdaySelected(weekday);
                    final shortLabel = DateFormatter.shortDayName(weekday);
                    final fullLabel = DateFormatter.fullDayName(weekday);

                    return Semantics(
                      button: true,
                      selected: selected,
                      label:
                          '$fullLabel, ${selected ? 'aktif' : 'tidak aktif'}',
                      child: InkWell(
                        onTap: () {
                          AppHaptics.selection();
                          vm.toggleWeekday(weekday);
                        },
                        borderRadius: AppRadius.circularMd,
                        child: AnimatedContainer(
                          duration: motion.duration(AppMotion.short),
                          curve: motion.curve(AppMotion.emphasized),
                          constraints: const BoxConstraints(
                            minWidth: 74,
                            minHeight: 56,
                          ),
                          padding: const EdgeInsets.symmetric(
                            horizontal: AppSpacing.sm,
                            vertical: AppSpacing.xs,
                          ),
                          decoration: BoxDecoration(
                            color: selected
                                ? colorScheme.primary
                                : colorScheme.surfaceContainerLow,
                            borderRadius: AppRadius.circularMd,
                            border: Border.all(
                              color: selected
                                  ? colorScheme.primary
                                  : colorScheme.outlineVariant,
                            ),
                          ),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Text(
                                shortLabel,
                                style: textTheme.titleSmall?.copyWith(
                                  color: selected
                                      ? colorScheme.onPrimary
                                      : colorScheme.onSurface,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Icon(
                                selected
                                    ? Icons.check_circle_rounded
                                    : Icons.circle_outlined,
                                size: 16,
                                color: selected
                                    ? colorScheme.onPrimary
                                    : colorScheme.onSurfaceVariant,
                              ),
                            ],
                          ),
                        ),
                      ),
                    );
                  })
                  .toList(growable: false),
            ),
          ),

          if (vm.weekdaysNotice != null) ...[
            const SizedBox(height: AppSpacing.sm),
            Container(
              padding: const EdgeInsets.all(AppSpacing.xs),
              decoration: BoxDecoration(
                color: semantic.warningContainer,
                borderRadius: AppRadius.circularSm,
              ),
              child: Text(
                vm.weekdaysNotice!,
                style: textTheme.bodySmall?.copyWith(
                  color: semantic.onWarningContainer,
                ),
              ),
            ),
          ],

          const SizedBox(height: AppSpacing.lg),

          FadeSlideIn(
            staggerIndex: 2,
            child: AppCard(
              variant: AppCardVariant.tonal,
              child: Row(
                children: [
                  Icon(
                    Icons.event_repeat_rounded,
                    color: colorScheme.primary,
                    size: 22,
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Hari aktif terpilih',
                          style: textTheme.labelMedium,
                        ),
                        const SizedBox(height: 2),
                        Text(
                          vm.weekdaysSummaryLabel,
                          style: textTheme.titleSmall,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
