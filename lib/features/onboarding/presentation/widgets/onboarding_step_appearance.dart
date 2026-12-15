import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../../app/theme/app_accent.dart';
import '../../../../app/theme/app_radius.dart';
import '../../../../app/theme/app_spacing.dart';
import '../../../../app/theme/app_theme_extensions.dart';
import '../../../../core/widgets/app_card.dart';
import '../../../../core/widgets/color_swatch_picker.dart';
import '../../../../core/widgets/course_color_widgets.dart';
import '../../../../core/widgets/motion/app_haptics.dart';
import '../../../../core/widgets/motion/fade_slide_in.dart';
import '../../../../core/widgets/status_badge.dart';
import '../view_models/onboarding_view_model.dart';

/// Langkah 6 Onboarding: Pilihan tema terang/gelap/sistem dan warna aksen
/// dengan pratinjau langsung memakai komponen Design System F02.
class OnboardingStepAppearance extends StatelessWidget {
  const OnboardingStepAppearance({super.key});

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<OnboardingViewModel>();
    final colorScheme = context.colorScheme;
    final textTheme = context.textTheme;
    final showSegmentIcons =
        MediaQuery.textScalerOf(context).scale(1.0) <= 1.25;

    final accentOptions = AppAccent.values
        .map(
          (accent) => ColorSwatchOption<AppAccent>(
            value: accent,
            label: accent.label,
            color: accent.swatchColor,
          ),
        )
        .toList(growable: false);

    final greetingName = vm.nickname.trim().isNotEmpty
        ? vm.nickname.trim()
        : 'Kamu';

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
                Text('Pilih nuansa favoritmu', style: textTheme.headlineMedium),
                const SizedBox(height: AppSpacing.xxs),
                Text(
                  'Boleh langsung dilewati kalau mau pakai tampilan bawaan. Bisa diubah kapan saja di Pengaturan.',
                  style: textTheme.bodyMedium?.copyWith(
                    color: colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.md),

          // Kartu pratinjau langsung yang ikut berubah seketika
          FadeSlideIn(
            staggerIndex: 1,
            child: AppCard(
              variant: AppCardVariant.tonal,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(
                        Icons.auto_awesome_outlined,
                        size: 16,
                        color: colorScheme.primary,
                      ),
                      const SizedBox(width: AppSpacing.xxs),
                      Text(
                        'Pratinjau langsung',
                        style: textTheme.labelMedium?.copyWith(
                          color: colorScheme.primary,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  AppCard(
                    variant: AppCardVariant.filled,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Halo, $greetingName',
                          style: textTheme.titleMedium,
                        ),
                        const SizedBox(height: 2),
                        Text(
                          vm.formattedSemesterPreview,
                          style: textTheme.bodySmall,
                        ),
                        const SizedBox(height: AppSpacing.sm),
                        Wrap(
                          spacing: AppSpacing.xs,
                          runSpacing: AppSpacing.xs,
                          children: [
                            const CourseChip(
                              label: 'IF101',
                              courseCode: 'IF101',
                            ),
                            StatusBadge(
                              label: vm.appearanceSummaryLabel,
                              tone: StatusTone.primary,
                            ),
                            const StatusBadge(
                              label: 'Selesai',
                              tone: StatusTone.success,
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.md),

          // Pilihan Mode Tema
          FadeSlideIn(
            staggerIndex: 2,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text('Mode tema', style: textTheme.labelLarge),
                const SizedBox(height: AppSpacing.xs),
                SegmentedButton<ThemeMode>(
                  showSelectedIcon: false,
                  segments: [
                    ButtonSegment<ThemeMode>(
                      value: ThemeMode.light,
                      icon: showSegmentIcons
                          ? const Icon(Icons.light_mode_outlined, size: 18)
                          : null,
                      label: const Text(
                        'Terang',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    ButtonSegment<ThemeMode>(
                      value: ThemeMode.dark,
                      icon: showSegmentIcons
                          ? const Icon(Icons.dark_mode_outlined, size: 18)
                          : null,
                      label: const Text(
                        'Gelap',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    ButtonSegment<ThemeMode>(
                      value: ThemeMode.system,
                      icon: showSegmentIcons
                          ? const Icon(Icons.brightness_auto_outlined, size: 18)
                          : null,
                      label: const Text(
                        'Sistem',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                  selected: {vm.themeMode},
                  onSelectionChanged: (selection) {
                    if (selection.isEmpty) return;
                    AppHaptics.selection();
                    vm.setThemeMode(selection.first);
                  },
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.md),

          // Pilihan Warna Aksen
          FadeSlideIn(
            staggerIndex: 3,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Warna aksen', style: textTheme.labelLarge),
                const SizedBox(height: AppSpacing.xs),
                if (vm.isDynamicColorSupported) ...[
                  AppCard(
                    padding: EdgeInsets.zero,
                    borderRadius: AppRadius.circularMd,
                    child: SwitchListTile(
                      value: vm.useDynamicColor,
                      onChanged: (enabled) {
                        AppHaptics.selection();
                        vm.setUseDynamicColor(enabled);
                      },
                      title: Text(
                        'Material You (Warna Dinamis)',
                        style: textTheme.titleSmall,
                      ),
                      subtitle: Text(
                        'Ikuti warna wallpaper perangkat Android kamu',
                        style: textTheme.bodySmall,
                      ),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                ],
                AppCard(
                  child: ColorSwatchPicker<AppAccent>(
                    options: accentOptions,
                    selectedValue: vm.selectedAccent,
                    enabled:
                        !(vm.isDynamicColorSupported && vm.useDynamicColor),
                    onSelected: vm.setAccent,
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
