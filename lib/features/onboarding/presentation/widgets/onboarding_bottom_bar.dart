import 'package:material_ui/material_ui.dart';

import '../../../../app/theme/app_spacing.dart';
import '../../../../app/theme/app_theme_extensions.dart';

/// Bilah tombol aksi di area jempol (bawah) layar onboarding yang selalu
/// beradaptasi sesuai langkah (Sambutan, Langkah 2–6, dan Selesai).
class OnboardingBottomBar extends StatelessWidget {
  const OnboardingBottomBar({
    required this.isFirstStep,
    required this.isFinalStep,
    required this.isBusy,
    required this.isLoadingDemo,
    required this.isSubmitting,
    required this.onStart,
    required this.onTryDemo,
    required this.onBack,
    required this.onNext,
    required this.onFinishAddCourse,
    required this.onFinishLater,
    super.key,
  });

  final bool isFirstStep;
  final bool isFinalStep;
  final bool isBusy;
  final bool isLoadingDemo;
  final bool isSubmitting;
  final VoidCallback onStart;
  final VoidCallback onTryDemo;
  final VoidCallback onBack;
  final VoidCallback onNext;
  final VoidCallback onFinishAddCourse;
  final VoidCallback onFinishLater;

  @override
  Widget build(BuildContext context) {
    final colorScheme = context.colorScheme;

    return Container(
      decoration: BoxDecoration(
        color: colorScheme.surface,
        border: Border(
          top: BorderSide(
            color: colorScheme.outlineVariant.withValues(alpha: 0.55),
          ),
        ),
      ),
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.pageHorizontal,
        AppSpacing.sm,
        AppSpacing.pageHorizontal,
        AppSpacing.md,
      ),
      child: isFirstStep
          ? Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                FilledButton(
                  onPressed: isBusy ? null : onStart,
                  child: const Text('Mulai'),
                ),
                const SizedBox(height: AppSpacing.xs),
                OutlinedButton(
                  onPressed: isBusy ? null : onTryDemo,
                  child: isLoadingDemo
                      ? const SizedBox(
                          height: 18,
                          width: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Text('Coba dengan data contoh'),
                ),
              ],
            )
          : isFinalStep
          ? Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                FilledButton.icon(
                  onPressed: isBusy ? null : onFinishAddCourse,
                  icon: isSubmitting
                      ? SizedBox(
                          height: 18,
                          width: 18,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: colorScheme.onPrimary,
                          ),
                        )
                      : const Icon(Icons.add_rounded),
                  label: Text(
                    isSubmitting
                        ? 'Menyimpan...'
                        : 'Tambah mata kuliah pertama',
                  ),
                ),
                const SizedBox(height: AppSpacing.xs),
                OutlinedButton(
                  onPressed: isBusy ? null : onFinishLater,
                  child: const Text('Nanti saja'),
                ),
              ],
            )
          : Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: isBusy ? null : onBack,
                    child: const Text(
                      'Kembali',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  flex: 2,
                  child: FilledButton(
                    onPressed: isBusy ? null : onNext,
                    child: const Text(
                      'Lanjut',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ),
              ],
            ),
    );
  }
}
