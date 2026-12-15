import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../../app/theme/app_spacing.dart';
import '../../../../app/theme/app_theme_extensions.dart';
import '../../../../core/widgets/app_card.dart';
import '../../../../core/widgets/motion/fade_slide_in.dart';
import '../view_models/onboarding_view_model.dart';
import 'onboarding_illustration.dart';

/// Langkah 7 Onboarding: Ringkasan pengaturan sebelum commit atomik ke database.
class OnboardingStepFinish extends StatelessWidget {
  const OnboardingStepFinish({super.key});

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<OnboardingViewModel>();
    final colorScheme = context.colorScheme;
    final textTheme = context.textTheme;
    final nickname = vm.nickname.trim().isNotEmpty
        ? vm.nickname.trim()
        : 'Kamu';

    final profileParts = <String>[
      if (vm.fullName.trim().isNotEmpty) vm.fullName.trim() else nickname,
      if (vm.studyProgram.trim().isNotEmpty) vm.studyProgram.trim(),
      if (vm.university.trim().isNotEmpty) vm.university.trim(),
    ];

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.pageHorizontal,
        AppSpacing.md,
        AppSpacing.pageHorizontal,
        AppSpacing.md,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const FadeSlideIn(
            staggerIndex: 0,
            child: Center(
              child: OnboardingIllustration(
                icon: Icons.check_rounded,
                secondaryIcon: Icons.auto_awesome_rounded,
                tertiaryIcon: Icons.school_outlined,
                size: 104,
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          FadeSlideIn(
            staggerIndex: 1,
            child: Column(
              children: [
                Text(
                  'Siap kuliah, $nickname!',
                  style: textTheme.headlineMedium,
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: AppSpacing.xxs),
                Text(
                  'Ruang belajarmu sudah siap dipakai. Berikut ringkasan yang akan disimpan:',
                  style: textTheme.bodyMedium?.copyWith(
                    color: colorScheme.onSurfaceVariant,
                  ),
                  textAlign: TextAlign.center,
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          FadeSlideIn(
            staggerIndex: 2,
            child: AppCard(
              padding: EdgeInsets.zero,
              child: Column(
                children: [
                  _SummaryRow(
                    icon: Icons.person_outline_rounded,
                    label: 'Profil',
                    value: profileParts.join(' • '),
                  ),
                  const Divider(),
                  _SummaryRow(
                    icon: Icons.school_outlined,
                    label: 'Semester aktif',
                    value: vm.formattedSemesterPreview,
                  ),
                  const Divider(),
                  _SummaryRow(
                    icon: Icons.tune_outlined,
                    label: 'Skala nilai',
                    value: vm.selectedScalePreset.name,
                  ),
                  const Divider(),
                  _SummaryRow(
                    icon: Icons.calendar_view_week_outlined,
                    label: 'Hari kuliah',
                    value: vm.weekdaysSummaryLabel,
                  ),
                  const Divider(),
                  _SummaryRow(
                    icon: Icons.palette_outlined,
                    label: 'Tampilan',
                    value: vm.appearanceSummaryLabel,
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

class _SummaryRow extends StatelessWidget {
  const _SummaryRow({
    required this.icon,
    required this.label,
    required this.value,
  });

  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final colorScheme = context.colorScheme;
    final textTheme = context.textTheme;

    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: AppSpacing.sm,
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 20, color: colorScheme.primary),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label, style: textTheme.labelSmall),
                const SizedBox(height: 2),
                Text(value, style: textTheme.titleSmall),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
