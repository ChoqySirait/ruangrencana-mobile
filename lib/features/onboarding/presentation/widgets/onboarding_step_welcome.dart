import 'package:material_ui/material_ui.dart';

import '../../../../app/theme/app_radius.dart';
import '../../../../app/theme/app_spacing.dart';
import '../../../../app/theme/app_theme_extensions.dart';
import '../../../../core/constants/app_constants.dart';
import '../../../../core/widgets/app_card.dart';
import '../../../../core/widgets/motion/fade_slide_in.dart';
import 'onboarding_illustration.dart';

/// Langkah 1 Onboarding: Sambutan dengan wordmark, tagline, dan 3 manfaat utama.
class OnboardingStepWelcome extends StatelessWidget {
  const OnboardingStepWelcome({super.key});

  @override
  Widget build(BuildContext context) {
    final colorScheme = context.colorScheme;
    final textTheme = context.textTheme;

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.pageHorizontal,
        AppSpacing.lg,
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
                icon: Icons.school_rounded,
                secondaryIcon: Icons.task_alt_rounded,
                tertiaryIcon: Icons.calendar_today_rounded,
                size: 116,
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          FadeSlideIn(
            staggerIndex: 1,
            child: Column(
              children: [
                Text(
                  AppConstants.appName,
                  style: textTheme.headlineLarge?.copyWith(
                    color: colorScheme.primary,
                    fontWeight: FontWeight.w800,
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: AppSpacing.xxs),
                Text(
                  AppConstants.tagline,
                  style: textTheme.titleMedium?.copyWith(
                    color: colorScheme.onSurfaceVariant,
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: AppSpacing.sm),
                Text(
                  'Hai! Kita siapkan ruang belajarmu dulu, ya. Kurang dari dua menit selesai.',
                  style: textTheme.bodyMedium,
                  textAlign: TextAlign.center,
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          const FadeSlideIn(
            staggerIndex: 2,
            child: _WelcomeBenefitTile(
              icon: Icons.calendar_view_week_rounded,
              title: 'Jadwal kuliah selalu rapi',
              description: 'Lihat kelas hari ini, ruang kuliah, dan jadwal mingguan tanpa bingung.',
            ),
          ),
          const SizedBox(height: AppSpacing.xs),
          const FadeSlideIn(
            staggerIndex: 3,
            child: _WelcomeBenefitTile(
              icon: Icons.checklist_rounded,
              title: 'Tugas dan tenggat terkendali',
              description: 'Catat tugas kuliah maupun pribadi lengkap dengan prioritas dan subtugas.',
            ),
          ),
          const SizedBox(height: AppSpacing.xs),
          const FadeSlideIn(
            staggerIndex: 4,
            child: _WelcomeBenefitTile(
              icon: Icons.insights_rounded,
              title: 'Pahami progres IPS dan IPK',
              description: 'Pantau nilai sementara per mata kuliah dan uji skenario target IPK.',
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          FadeSlideIn(
            staggerIndex: 5,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  Icons.lock_outline_rounded,
                  size: 15,
                  color: colorScheme.onSurfaceVariant,
                ),
                const SizedBox(width: AppSpacing.xxs),
                Flexible(
                  child: Text(
                    '100% offline di perangkatmu, tanpa perlu bikin akun.',
                    style: textTheme.bodySmall,
                    textAlign: TextAlign.center,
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

class _WelcomeBenefitTile extends StatelessWidget {
  const _WelcomeBenefitTile({
    required this.icon,
    required this.title,
    required this.description,
  });

  final IconData icon;
  final String title;
  final String description;

  @override
  Widget build(BuildContext context) {
    final colorScheme = context.colorScheme;
    final textTheme = context.textTheme;

    return AppCard(
      variant: AppCardVariant.filled,
      padding: const EdgeInsets.all(AppSpacing.sm),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: colorScheme.primaryContainer,
              borderRadius: AppRadius.circularSm,
            ),
            child: Icon(icon, size: 20, color: colorScheme.onPrimaryContainer),
          ),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: textTheme.titleSmall),
                const SizedBox(height: 2),
                Text(description, style: textTheme.bodySmall),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
