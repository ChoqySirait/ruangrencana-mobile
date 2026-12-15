import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../../app/theme/app_spacing.dart';
import '../../../../app/theme/app_theme_extensions.dart';
import '../../../../core/widgets/motion/fade_slide_in.dart';
import '../view_models/onboarding_view_model.dart';

/// Langkah 2 Onboarding: Tentang kamu (Nama panggilan wajib; Nama lengkap,
/// Kampus, dan Prodi opsional; NIM tidak diminta di sini).
class OnboardingStepProfile extends StatefulWidget {
  const OnboardingStepProfile({required this.onSubmittedLastField, super.key});

  final VoidCallback onSubmittedLastField;

  @override
  State<OnboardingStepProfile> createState() => _OnboardingStepProfileState();
}

class _OnboardingStepProfileState extends State<OnboardingStepProfile> {
  late final TextEditingController _nicknameController;
  late final TextEditingController _fullNameController;
  late final TextEditingController _universityController;
  late final TextEditingController _studyProgramController;

  @override
  void initState() {
    super.initState();
    final vm = context.read<OnboardingViewModel>();
    _nicknameController = TextEditingController(text: vm.nickname);
    _fullNameController = TextEditingController(text: vm.fullName);
    _universityController = TextEditingController(text: vm.university);
    _studyProgramController = TextEditingController(text: vm.studyProgram);
  }

  @override
  void dispose() {
    _nicknameController.dispose();
    _fullNameController.dispose();
    _universityController.dispose();
    _studyProgramController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final nicknameError = context.select<OnboardingViewModel, String?>(
      (vm) => vm.nicknameError,
    );
    final vm = context.read<OnboardingViewModel>();
    final textTheme = context.textTheme;
    final colorScheme = context.colorScheme;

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
                Text('Kenalan dulu, yuk', style: textTheme.headlineMedium),
                const SizedBox(height: AppSpacing.xxs),
                Text(
                  'Cukup isi nama panggilanmu dulu. Sisanya opsional dan bisa dilengkapi kapan saja di Profil.',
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
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Nama panggilan *', style: textTheme.labelLarge),
                const SizedBox(height: AppSpacing.xs),
                TextField(
                  controller: _nicknameController,
                  textCapitalization: TextCapitalization.words,
                  textInputAction: TextInputAction.next,
                  decoration: InputDecoration(
                    hintText: 'Contoh: Aulia',
                    prefixIcon: const Icon(Icons.person_outline_rounded),
                    errorText: nicknameError,
                  ),
                  onChanged: vm.setNickname,
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          FadeSlideIn(
            staggerIndex: 2,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Nama lengkap (opsional)', style: textTheme.labelLarge),
                const SizedBox(height: AppSpacing.xs),
                TextField(
                  controller: _fullNameController,
                  textCapitalization: TextCapitalization.words,
                  textInputAction: TextInputAction.next,
                  decoration: const InputDecoration(
                    hintText: 'Contoh: Aulia Pratama',
                    prefixIcon: Icon(Icons.badge_outlined),
                  ),
                  onChanged: vm.setFullName,
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          FadeSlideIn(
            staggerIndex: 3,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Kampus (opsional)', style: textTheme.labelLarge),
                const SizedBox(height: AppSpacing.xs),
                TextField(
                  controller: _universityController,
                  textCapitalization: TextCapitalization.words,
                  textInputAction: TextInputAction.next,
                  decoration: const InputDecoration(
                    hintText: 'Contoh: Universitas Nusantara',
                    prefixIcon: Icon(Icons.account_balance_outlined),
                  ),
                  onChanged: vm.setUniversity,
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          FadeSlideIn(
            staggerIndex: 4,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Program studi (opsional)', style: textTheme.labelLarge),
                const SizedBox(height: AppSpacing.xs),
                TextField(
                  controller: _studyProgramController,
                  textCapitalization: TextCapitalization.words,
                  textInputAction: TextInputAction.done,
                  decoration: const InputDecoration(
                    hintText: 'Contoh: S1 Sistem Informasi',
                    prefixIcon: Icon(Icons.menu_book_outlined),
                  ),
                  onChanged: vm.setStudyProgram,
                  onSubmitted: (_) => widget.onSubmittedLastField(),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
