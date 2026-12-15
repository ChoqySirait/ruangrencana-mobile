import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../../app/theme/app_radius.dart';
import '../../../../app/theme/app_spacing.dart';
import '../../../../app/theme/app_theme_extensions.dart';
import '../../../../core/errors/error_mapper.dart';
import '../../../../core/widgets/app_bottom_sheet.dart';
import '../../../../core/widgets/app_snackbar.dart';
import '../../../../core/widgets/motion/app_haptics.dart';
import '../../../onboarding/data/repositories/onboarding_repository.dart';

/// Banner di Beranda yang muncul ketika aplikasi sedang berjalan dalam mode
/// data contoh, menyediakan satu aksi cepat untuk menghapus bersih data contoh
/// dan mulai ulang dengan data pengguna sendiri.
class DashboardDemoBanner extends StatefulWidget {
  const DashboardDemoBanner({super.key});

  @override
  State<DashboardDemoBanner> createState() => _DashboardDemoBannerState();
}

class _DashboardDemoBannerState extends State<DashboardDemoBanner> {
  bool _isResetting = false;

  Future<void> _confirmAndReset() async {
    if (_isResetting) return;

    final confirmed = await showConfirmSheet(
      context: context,
      title: 'Mulai dengan Data Sendiri?',
      message: 'Seluruh data contoh (profil, semester, mata kuliah, jadwal, tugas, dan nilai contoh) akan dihapus bersih agar kamu bisa menyiapkan RuangRencana dengan datamu sendiri.',
      confirmLabel: 'Hapus Data Contoh',
      cancelLabel: 'Tetap Jelajahi',
      isDestructive: true,
      icon: Icons.restart_alt_rounded,
    );

    if (!confirmed || !mounted) return;

    setState(() => _isResetting = true);
    try {
      AppHaptics.medium();
      await context
          .read<OnboardingRepository>()
          .clearDemoDataAndResetToOnboarding();
    } catch (e, st) {
      AppLogger.error(
        'DashboardDemoBanner',
        'Gagal menghapus data contoh',
        e,
        st,
      );
      if (!mounted) return;
      AppSnackbar.show(
        context,
        ErrorMapper.toUserMessage(
          e,
          fallback: 'Gagal menghapus data contoh. Silakan coba lagi.',
        ),
        isError: true,
      );
    } finally {
      if (mounted) {
        setState(() => _isResetting = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final semantic = context.semanticColors;
    final textTheme = context.textTheme;

    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: semantic.infoContainer,
        borderRadius: AppRadius.circularMd,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(
                Icons.explore_outlined,
                size: 20,
                color: semantic.onInfoContainer,
              ),
              const SizedBox(width: AppSpacing.xs),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Kamu sedang memakai data contoh',
                      style: textTheme.titleSmall?.copyWith(
                        color: semantic.onInfoContainer,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Jelajahi semua fitur sepuasnya. Kapan pun siap, hapus data contoh ini dan mulai dengan datamu sendiri.',
                      style: textTheme.bodySmall?.copyWith(
                        color: semantic.onInfoContainer,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          SizedBox(
            width: double.infinity,
            child: FilledButton.tonalIcon(
              onPressed: _isResetting ? null : _confirmAndReset,
              icon: _isResetting
                  ? const SizedBox(
                      height: 16,
                      width: 16,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.auto_fix_high_rounded, size: 18),
              label: Text(
                _isResetting
                    ? 'Membersihkan data contoh...'
                    : 'Mulai dengan data sendiri',
              ),
            ),
          ),
        ],
      ),
    );
  }
}
