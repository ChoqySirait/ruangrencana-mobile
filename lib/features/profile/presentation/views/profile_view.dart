import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../../app/router/app_router.dart';
import '../../../../app/theme/app_spacing.dart';
import '../../../../app/theme/app_text_styles.dart';
import '../../../../app/theme/app_theme_extensions.dart';
import '../../../../core/widgets/app_bottom_sheet.dart';
import '../../../../core/widgets/app_card.dart';
import '../../../../core/widgets/app_snackbar.dart';
import '../../../../core/widgets/motion/fade_slide_in.dart';
import '../../../../core/widgets/section_header.dart';
import '../../../../core/widgets/settings_widgets.dart';
import '../../../../core/widgets/status_badge.dart';
import '../../../academic/grades/data/repositories/academic_repository.dart';
import '../view_models/profile_view_model.dart';

/// Halaman Profil: informasi mahasiswa yang dapat diubah, kampus & prodi,
/// konfigurasi tahun akademik & semester, akses pengaturan konversi nilai,
/// preferensi notifikasi, serta pintu masuk Pengaturan.
class ProfileView extends StatelessWidget {
  const ProfileView({super.key});

  Future<void> _showEditProfileSheet(
    BuildContext context,
    ProfileViewModel vm,
  ) async {
    final profile = vm.profile;
    final nameController = TextEditingController(text: profile.fullName);
    final nicknameController = TextEditingController(text: profile.nickname);
    final nimController = TextEditingController(text: profile.studentId);
    final emailController = TextEditingController(text: profile.email);
    final universityController = TextEditingController(
      text: profile.university,
    );
    final programController = TextEditingController(text: profile.studyProgram);

    bool? saved;
    try {
      saved = await showAppBottomSheet<bool>(
        context: context,
        title: 'Ubah Profil Akademik',
        subtitle:
            'Semester aktif (${profile.activeSemesterLabel} • ${profile.academicYear}) diatur melalui Manajemen Semester.',
        builder: (sheetContext) {
          String? sheetError;
          var isSaving = false;

          return StatefulBuilder(
            builder: (ctx, setSheetState) {
              final semantic = ctx.semanticColors;
              final textTheme = ctx.textTheme;

              return Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  TextField(
                    controller: nameController,
                    textInputAction: TextInputAction.next,
                    decoration: const InputDecoration(
                      labelText: 'Nama Lengkap',
                    ),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  TextField(
                    controller: nicknameController,
                    textInputAction: TextInputAction.next,
                    decoration: const InputDecoration(
                      labelText: 'Nama Panggilan (Opsional)',
                    ),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  TextField(
                    controller: nimController,
                    textInputAction: TextInputAction.next,
                    decoration: const InputDecoration(
                      labelText: 'NIM (Opsional)',
                    ),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  TextField(
                    controller: emailController,
                    keyboardType: TextInputType.emailAddress,
                    textInputAction: TextInputAction.next,
                    decoration: const InputDecoration(
                      labelText: 'Email Kampus (Opsional)',
                    ),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  TextField(
                    controller: universityController,
                    textInputAction: TextInputAction.next,
                    decoration: const InputDecoration(
                      labelText: 'Perguruan Tinggi',
                    ),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  TextField(
                    controller: programController,
                    textInputAction: TextInputAction.done,
                    decoration: const InputDecoration(
                      labelText: 'Program Studi',
                    ),
                  ),
                  if (sheetError != null) ...[
                    const SizedBox(height: AppSpacing.sm),
                    Text(
                      sheetError!,
                      style: textTheme.bodySmall?.copyWith(
                        color: semantic.danger,
                      ),
                    ),
                  ],
                  const SizedBox(height: AppSpacing.lg),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton(
                          onPressed: isSaving
                              ? null
                              : () => Navigator.of(ctx).pop(false),
                          child: const Text('Batal'),
                        ),
                      ),
                      const SizedBox(width: AppSpacing.sm),
                      Expanded(
                        child: FilledButton(
                          onPressed: isSaving
                              ? null
                              : () async {
                                  if (nameController.text.trim().isEmpty) {
                                    setSheetState(() {
                                      sheetError = 'Nama lengkap wajib diisi.';
                                    });
                                    return;
                                  }
                                  setSheetState(() {
                                    isSaving = true;
                                    sheetError = null;
                                  });
                                  final ok = await vm.updateProfile(
                                    fullName: nameController.text,
                                    nickname: nicknameController.text,
                                    studentId: nimController.text,
                                    email: emailController.text,
                                    university: universityController.text,
                                    studyProgram: programController.text,
                                  );
                                  if (!ctx.mounted) return;
                                  if (ok) {
                                    Navigator.of(ctx).pop(true);
                                  } else {
                                    setSheetState(() {
                                      isSaving = false;
                                      sheetError = vm.errorMessage ?? 'Gagal menyimpan perubahan profil. Silakan coba lagi.';
                                    });
                                  }
                                },
                          child: Text(isSaving ? 'Menyimpan...' : 'Simpan'),
                        ),
                      ),
                    ],
                  ),
                ],
              );
            },
          );
        },
      );
    } finally {
      nameController.dispose();
      nicknameController.dispose();
      nimController.dispose();
      emailController.dispose();
      universityController.dispose();
      programController.dispose();
    }

    if (saved == true && context.mounted) {
      AppSnackbar.show(context, 'Profil berhasil diperbarui.');
    }
  }

  void _showGradeScalePreview(BuildContext context) {
    final overview = context.read<AcademicRepository>().getAcademicOverview();
    showAppBottomSheet<void>(
      context: context,
      title: 'Skala Konversi Nilai',
      subtitle: overview.gradingScaleName,
      builder: (sheetContext) {
        final textTheme = sheetContext.textTheme;
        return Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            ConstrainedBox(
              constraints: const BoxConstraints(maxHeight: 300),
              child: ListView.separated(
                shrinkWrap: true,
                itemCount: overview.gradingScale.length,
                separatorBuilder: (_, _) => const Divider(),
                itemBuilder: (_, index) {
                  final rule = overview.gradingScale[index];
                  return ListTile(
                    dense: true,
                    contentPadding: EdgeInsets.zero,
                    leading: StatusBadge(
                      label: rule.letter,
                      tone: StatusTone.primary,
                    ),
                    title: Text(
                      'Rentang ${rule.minScore.toStringAsFixed(0)} – ${rule.maxScore.toStringAsFixed(2)}',
                      style: AppTypography.tabular(textTheme.bodyMedium),
                    ),
                    trailing: Text(
                      'Mutu ${rule.gradePoint.toStringAsFixed(2)}',
                      style: AppTypography.tabular(textTheme.labelLarge),
                    ),
                  );
                },
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () {
                      Navigator.of(sheetContext).pop();
                      context.pushNamed(AppRoutes.gradingScaleList);
                    },
                    child: const Text('Kelola Skala'),
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: FilledButton(
                    onPressed: () => Navigator.of(sheetContext).pop(),
                    child: const Text('Tutup'),
                  ),
                ),
              ],
            ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<ProfileViewModel>();
    final profile = vm.profile;
    final colorScheme = context.colorScheme;
    final textTheme = context.textTheme;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Profil'),
        actions: [
          TextButton.icon(
            onPressed: () => _showEditProfileSheet(context, vm),
            icon: const Icon(Icons.edit_outlined, size: 18),
            label: const Text('Ubah'),
          ),
          IconButton(
            onPressed: () => context.pushNamed(AppRoutes.settings),
            icon: const Icon(Icons.settings_outlined),
            tooltip: 'Pengaturan',
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.pageHorizontal,
          vertical: AppSpacing.xs,
        ),
        children: [
          // Kartu identitas mahasiswa
          FadeSlideIn(
            staggerIndex: 0,
            child: AppCard(
              child: Row(
                children: [
                  CircleAvatar(
                    radius: 28,
                    backgroundColor: colorScheme.primary,
                    child: Text(
                      profile.displayNickname.isNotEmpty
                          ? profile.displayNickname[0].toUpperCase()
                          : 'M',
                      style: textTheme.headlineMedium?.copyWith(
                        color: colorScheme.onPrimary,
                      ),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          profile.fullName,
                          style: textTheme.titleMedium,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        if (profile.studentId.isNotEmpty) ...[
                          const SizedBox(height: AppSpacing.xxs),
                          Text(
                            'NIM ${profile.studentId}',
                            style: AppTypography.tabular(textTheme.bodySmall),
                          ),
                        ],
                        if (profile.email.isNotEmpty)
                          Text(
                            profile.email,
                            style: textTheme.bodySmall,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),

          const SizedBox(height: AppSpacing.lg),

          // Informasi perguruan tinggi & konfigurasi semester
          const SectionHeader(title: 'Informasi Akademik'),
          const SizedBox(height: AppSpacing.xs),
          FadeSlideIn(
            staggerIndex: 1,
            child: AppCard(
              padding: EdgeInsets.zero,
              child: Column(
                children: [
                  _ProfileDetailTile(
                    icon: Icons.account_balance_outlined,
                    label: 'Perguruan Tinggi',
                    value: profile.university,
                  ),
                  const Divider(),
                  _ProfileDetailTile(
                    icon: Icons.menu_book_outlined,
                    label: 'Program Studi',
                    value: profile.studyProgram,
                  ),
                  const Divider(),
                  _ProfileDetailTile(
                    icon: Icons.date_range_outlined,
                    label: 'Tahun Akademik',
                    value: profile.academicYear,
                  ),
                  const Divider(),
                  _ProfileDetailTile(
                    icon: Icons.layers_outlined,
                    label: 'Semester Aktif',
                    value: profile.activeSemesterLabel,
                  ),
                ],
              ),
            ),
          ),

          const SizedBox(height: AppSpacing.lg),

          // Pengaturan & Penilaian
          const SectionHeader(title: 'Pengaturan & Penilaian'),
          const SizedBox(height: AppSpacing.xs),
          FadeSlideIn(
            staggerIndex: 2,
            child: SettingsSection(
              children: [
                SettingsTile(
                  leadingIcon: Icons.palette_outlined,
                  title: 'Pengaturan Aplikasi',
                  subtitle:
                      'Tema terang/gelap, warna aksen, ukuran teks, animasi',
                  onTap: () => context.pushNamed(AppRoutes.settings),
                ),
                SettingsTile(
                  leadingIcon: Icons.tune_rounded,
                  title: 'Skala Konversi Nilai Kampus',
                  subtitle: 'Tinjau dan kelola aturan rentang nilai huruf & bobot mutu',
                  onTap: () => _showGradeScalePreview(context),
                ),
              ],
            ),
          ),

          const SizedBox(height: AppSpacing.lg),

          // Preferensi notifikasi
          const SectionHeader(title: 'Preferensi Notifikasi'),
          const SizedBox(height: AppSpacing.xs),
          FadeSlideIn(
            staggerIndex: 3,
            child: AppCard(
              padding: EdgeInsets.zero,
              child: Column(
                children: [
                  SwitchListTile(
                    value: profile.notifyClassReminder,
                    onChanged: vm.setClassReminder,
                    title: Text('Pengingat Kelas', style: textTheme.titleSmall),
                    subtitle: Text(
                      'Notifikasi sebelum jadwal kuliah dimulai',
                      style: textTheme.bodySmall,
                    ),
                  ),
                  const Divider(),
                  SwitchListTile(
                    value: profile.notifyDeadlineReminder,
                    onChanged: vm.setDeadlineReminder,
                    title: Text(
                      'Pengingat Tenggat Tugas',
                      style: textTheme.titleSmall,
                    ),
                    subtitle: Text(
                      'Peringatan untuk tugas yang mendekati batas waktu',
                      style: textTheme.bodySmall,
                    ),
                  ),
                  const Divider(),
                  SwitchListTile(
                    value: profile.notifyWeeklySummary,
                    onChanged: vm.setWeeklySummary,
                    title: Text(
                      'Ringkasan Mingguan',
                      style: textTheme.titleSmall,
                    ),
                    subtitle: Text(
                      'Rekap jadwal dan progres tugas setiap akhir pekan',
                      style: textTheme.bodySmall,
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
        ],
      ),
    );
  }
}

class _ProfileDetailTile extends StatelessWidget {
  const _ProfileDetailTile({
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

    return ListTile(
      leading: Icon(icon, color: colorScheme.primary),
      title: Text(label, style: textTheme.labelMedium),
      subtitle: Text(
        value.isNotEmpty ? value : 'Belum diisi',
        style: value.isNotEmpty
            ? textTheme.bodyLarge
            : textTheme.bodyMedium?.copyWith(
                color: colorScheme.onSurfaceVariant,
              ),
      ),
    );
  }
}
