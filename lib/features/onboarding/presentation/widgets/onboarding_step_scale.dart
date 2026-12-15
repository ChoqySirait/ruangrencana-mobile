import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../../app/theme/app_radius.dart';
import '../../../../app/theme/app_spacing.dart';
import '../../../../app/theme/app_text_styles.dart';
import '../../../../app/theme/app_theme_extensions.dart';
import '../../../../core/widgets/app_card.dart';
import '../../../../core/widgets/motion/app_haptics.dart';
import '../../../../core/widgets/motion/fade_slide_in.dart';
import '../../../../core/widgets/status_badge.dart';
import '../../../academic/scales/data/models/grading_scale_presets.dart';
import '../view_models/onboarding_view_model.dart';

/// Langkah 4 Onboarding: Memilih preset skala nilai kampus dengan pratinjau
/// tabel ringkas dan catatan bahwa skala dapat disesuaikan penuh di Akademik.
class OnboardingStepScale extends StatelessWidget {
  const OnboardingStepScale({super.key});

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<OnboardingViewModel>();
    final selectedPreset = vm.selectedScalePreset;
    final colorScheme = context.colorScheme;
    final textTheme = context.textTheme;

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
                Text(
                  'Skala nilai di kampusmu',
                  style: textTheme.headlineMedium,
                ),
                const SizedBox(height: AppSpacing.xxs),
                Text(
                  'Pilih yang paling dekat dengan aturan kampusmu untuk menghitung huruf mutu dan IPS.',
                  style: textTheme.bodyMedium?.copyWith(
                    color: colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.md),

          // Daftar preset skala nilai
          ...GradingScalePresets.all.indexed.map((entry) {
            final preset = entry.$2;
            final isSelected = preset.key == vm.gradingScalePresetKey;
            return Padding(
              padding: const EdgeInsets.only(bottom: AppSpacing.xs),
              child: FadeSlideIn(
                staggerIndex: entry.$1 + 1,
                child: AppCard(
                  variant: isSelected
                      ? AppCardVariant.tonal
                      : AppCardVariant.filled,
                  onTap: () {
                    AppHaptics.selection();
                    vm.setGradingScalePreset(preset.key);
                  },
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(
                        isSelected
                            ? Icons.radio_button_checked_rounded
                            : Icons.radio_button_unchecked_rounded,
                        color: isSelected
                            ? colorScheme.primary
                            : colorScheme.onSurfaceVariant,
                      ),
                      const SizedBox(width: AppSpacing.sm),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Wrap(
                              spacing: AppSpacing.xs,
                              runSpacing: AppSpacing.xxs,
                              crossAxisAlignment: WrapCrossAlignment.center,
                              children: [
                                Text(
                                  preset.name,
                                  style: textTheme.titleSmall?.copyWith(
                                    color: isSelected
                                        ? colorScheme.primary
                                        : colorScheme.onSurface,
                                  ),
                                ),
                                if (preset.key ==
                                    GradingScalePresets.keyStandardPlusMinus)
                                  const StatusBadge(
                                    label: 'Umum',
                                    tone: StatusTone.primary,
                                  ),
                              ],
                            ),
                            const SizedBox(height: 2),
                            Text(
                              preset.description,
                              style: textTheme.bodySmall,
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            );
          }),

          const SizedBox(height: AppSpacing.sm),

          // Pratinjau tabel ringkas skala terpilih
          FadeSlideIn(
            staggerIndex: 4,
            child: AppCard(
              variant: AppCardVariant.outlined,
              padding: const EdgeInsets.all(AppSpacing.sm),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(
                        Icons.table_chart_outlined,
                        size: 16,
                        color: colorScheme.primary,
                      ),
                      const SizedBox(width: AppSpacing.xxs),
                      Expanded(
                        child: Text(
                          'Pratinjau ${selectedPreset.shortLabel}',
                          style: textTheme.labelLarge?.copyWith(
                            color: colorScheme.primary,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  Wrap(
                    spacing: AppSpacing.xs,
                    runSpacing: AppSpacing.xs,
                    children: selectedPreset.rules
                        .map((rule) {
                          return Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: AppSpacing.xs,
                              vertical: 6,
                            ),
                            decoration: BoxDecoration(
                              color: colorScheme.surfaceContainer,
                              borderRadius: AppRadius.circularSm,
                            ),
                            child: Text(
                              '${rule.letter}  ≥${rule.minScore.toStringAsFixed(rule.minScore % 1 == 0 ? 0 : 1)} (${rule.gradePoint.toStringAsFixed(1)})',
                              style: AppTypography.tabular(
                                textTheme.labelSmall?.copyWith(
                                  color: colorScheme.onSurface,
                                ),
                              ),
                            ),
                          );
                        })
                        .toList(growable: false),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.sm),

          // Catatan kustomisasi lanjutan
          FadeSlideIn(
            staggerIndex: 5,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(Icons.tune_outlined, size: 16, color: colorScheme.primary),
                const SizedBox(width: AppSpacing.xs),
                Expanded(
                  child: Text(
                    'Skala kampusmu berbeda? Tenang, kamu bisa atur sendiri nanti di tab Akademik → Skala Penilaian.',
                    style: textTheme.bodySmall?.copyWith(
                      color: colorScheme.onSurfaceVariant,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
