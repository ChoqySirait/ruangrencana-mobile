import 'dart:async';

import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../../app/router/app_router.dart';
import '../../../../app/theme/app_motion.dart';
import '../../../../app/theme/app_radius.dart';
import '../../../../app/theme/app_spacing.dart';
import '../../../../app/theme/app_theme.dart';
import '../../../../app/theme/app_theme_extensions.dart';
import '../../../../core/platform/dynamic_color_service.dart';
import '../../../../core/settings/settings_repository.dart';
import '../../../../core/utils/clock.dart';
import '../../../../core/widgets/app_snackbar.dart';
import '../../../../core/widgets/motion/app_haptics.dart';
import '../../data/repositories/onboarding_repository.dart';
import '../view_models/onboarding_view_model.dart';
import '../widgets/onboarding_bottom_bar.dart';
import '../widgets/onboarding_step_appearance.dart';
import '../widgets/onboarding_step_finish.dart';
import '../widgets/onboarding_step_profile.dart';
import '../widgets/onboarding_step_scale.dart';
import '../widgets/onboarding_step_term.dart';
import '../widgets/onboarding_step_weekdays.dart';
import '../widgets/onboarding_step_welcome.dart';

/// Halaman utama Onboarding 7 langkah di luar shell navigasi.
///
/// Menyajikan satu [PageView] dengan indikator progres, geser horizontal yang
/// hanya mengizinkan maju bila langkah valid, pratinjau tema langsung di memori,
/// serta penyimpanan atomik satu transaksi saat selesai.
class OnboardingView extends StatelessWidget {
  const OnboardingView({super.key});

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider<OnboardingViewModel>(
      create: (ctx) => OnboardingViewModel(
        onboardingRepository: ctx.read<OnboardingRepository>(),
        settingsRepository: ctx.read<SettingsRepository>(),
        dynamicColorService: ctx.read<DynamicColorService>(),
        clock: ctx.read<Clock>(),
      ),
      child: const _OnboardingBody(),
    );
  }
}

class _OnboardingBody extends StatefulWidget {
  const _OnboardingBody();

  @override
  State<_OnboardingBody> createState() => _OnboardingBodyState();
}

class _OnboardingBodyState extends State<_OnboardingBody> {
  late final PageController _pageController;

  @override
  void initState() {
    super.initState();
    _pageController = PageController();
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  void _dismissKeyboard() {
    FocusScope.of(context).unfocus();
  }

  Future<void> _goToStep(int targetStep) async {
    if (targetStep < 0 || targetStep >= OnboardingViewModel.totalSteps) return;
    _dismissKeyboard();
    final vm = context.read<OnboardingViewModel>();
    vm.setCurrentStep(targetStep);

    final motion = AppMotion.of(context);
    if (motion.isReduced) {
      _pageController.jumpToPage(targetStep);
    } else {
      await _pageController.animateToPage(
        targetStep,
        duration: AppMotion.medium,
        curve: AppMotion.emphasized,
      );
    }
  }

  Future<void> _handleNext() async {
    final vm = context.read<OnboardingViewModel>();
    if (!vm.validateCurrentStep()) {
      AppHaptics.medium();
      return;
    }
    AppHaptics.selection();
    await _goToStep(vm.currentStep + 1);
  }

  Future<void> _handleBack() async {
    final vm = context.read<OnboardingViewModel>();
    if (vm.currentStep <= 0 || vm.isBusy) return;
    AppHaptics.selection();
    await _goToStep(vm.currentStep - 1);
  }

  Future<void> _handleTryDemo() async {
    final vm = context.read<OnboardingViewModel>();
    AppHaptics.light();
    final ok = await vm.startWithDemoData();
    if (!mounted) return;
    if (!ok) {
      AppSnackbar.show(
        context,
        vm.errorMessage ?? 'Gagal memuat data contoh.',
        isError: true,
      );
      return;
    }
    final startPath = context
        .read<SettingsRepository>()
        .current
        .startTab
        .routePath;
    context.go(startPath);
  }

  Future<void> _handleFinish({required bool openAddCourse}) async {
    final vm = context.read<OnboardingViewModel>();
    AppHaptics.light();
    final ok = await vm.submitOnboarding();
    if (!mounted) return;
    if (!ok) {
      AppSnackbar.show(
        context,
        vm.errorMessage ?? 'Gagal menyelesaikan pengaturan awal.',
        isError: true,
      );
      return;
    }

    final router = GoRouter.of(context);
    final startPath = context
        .read<SettingsRepository>()
        .current
        .startTab
        .routePath;
    router.go(startPath);

    if (openAddCourse) {
      // Dorong form mata kuliah di atas tab awal pada frame berikutnya
      // agar tombol kembali mendarat rapi di Beranda.
      WidgetsBinding.instance.addPostFrameCallback((_) {
        unawaited(router.pushNamed(AppRoutes.addCourse));
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<OnboardingViewModel>();
    final motion = AppMotion.of(context);
    final platformBrightness = MediaQuery.platformBrightnessOf(context);
    final effectiveBrightness = switch (vm.themeMode) {
      ThemeMode.light => Brightness.light,
      ThemeMode.dark => Brightness.dark,
      ThemeMode.system => platformBrightness,
    };

    // Pratinjau tema langsung di memori tanpa menulis ke DB sebelum Langkah 7 selesai.
    final previewTheme = AppTheme.forAccent(
      brightness: effectiveBrightness,
      accent: vm.selectedAccent,
      dynamicPalette: vm.dynamicPalette,
      useDynamicColor: vm.useDynamicColor && vm.isDynamicColorSupported,
      reduceMotion: motion.isReduced,
    );

    final isFirstStep = vm.currentStep == 0;
    final isAppearanceStep = vm.currentStep == 5;
    final isFinalStep = vm.currentStep == OnboardingViewModel.totalSteps - 1;
    final canSwipeForward = vm.canProceedFromCurrentStep && !vm.isBusy;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: AppTheme.systemOverlayStyle(effectiveBrightness),
      child: AnimatedTheme(
        data: previewTheme,
        duration: motion.duration(AppMotion.themeChange),
        curve: motion.curve(AppMotion.emphasized),
        child: PopScope(
          canPop: isFirstStep,
          onPopInvokedWithResult: (didPop, _) {
            if (!didPop && vm.currentStep > 0 && !vm.isBusy) {
              unawaited(_handleBack());
            }
          },
          child: Builder(
            builder: (themedContext) {
              final colorScheme = themedContext.colorScheme;
              final textTheme = themedContext.textTheme;
              final progress =
                  vm.currentStep / (OnboardingViewModel.totalSteps - 1);

              return Scaffold(
                resizeToAvoidBottomInset: true,
                body: SafeArea(
                  child: Column(
                    children: [
                      // Header indikator progres (tampil pada langkah 2..7)
                      if (!isFirstStep)
                        Padding(
                          padding: const EdgeInsets.fromLTRB(
                            AppSpacing.xs,
                            AppSpacing.xs,
                            AppSpacing.md,
                            AppSpacing.xs,
                          ),
                          child: Row(
                            children: [
                              IconButton(
                                onPressed: vm.isBusy ? null : _handleBack,
                                icon: const Icon(Icons.arrow_back_rounded),
                                tooltip: 'Kembali',
                              ),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'Langkah ${vm.currentStep} dari ${OnboardingViewModel.totalSteps - 1}',
                                      style: textTheme.labelMedium?.copyWith(
                                        color: colorScheme.onSurfaceVariant,
                                      ),
                                    ),
                                    const SizedBox(height: 6),
                                    ClipRRect(
                                      borderRadius: AppRadius.circularPill,
                                      child: TweenAnimationBuilder<double>(
                                        tween: Tween<double>(end: progress),
                                        duration: motion.duration(
                                          AppMotion.medium,
                                        ),
                                        curve: motion.curve(
                                          AppMotion.emphasized,
                                        ),
                                        builder: (_, value, _) =>
                                            LinearProgressIndicator(
                                              value: value,
                                              minHeight: 6,
                                            ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              if (isAppearanceStep) ...[
                                const SizedBox(width: AppSpacing.xs),
                                TextButton(
                                  onPressed: vm.isBusy
                                      ? null
                                      : () => _goToStep(vm.currentStep + 1),
                                  child: const Text('Lewati'),
                                ),
                              ],
                            ],
                          ),
                        ),

                      // Konten langkah berbasis PageView dengan swipe terkontrol
                      Expanded(
                        child: PageView(
                          controller: _pageController,
                          physics: vm.isBusy
                              ? const NeverScrollableScrollPhysics()
                              : _ForwardGatedPagePhysics(
                                  allowForward: canSwipeForward,
                                ),
                          onPageChanged: (index) {
                            _dismissKeyboard();
                            vm.setCurrentStep(index);
                          },
                          children: [
                            const OnboardingStepWelcome(),
                            OnboardingStepProfile(
                              onSubmittedLastField: _handleNext,
                            ),
                            const OnboardingStepTerm(),
                            const OnboardingStepScale(),
                            const OnboardingStepWeekdays(),
                            const OnboardingStepAppearance(),
                            const OnboardingStepFinish(),
                          ],
                        ),
                      ),

                      // Area tombol utama di zona jempol (bawah), aman dari keyboard
                      OnboardingBottomBar(
                        isFirstStep: isFirstStep,
                        isFinalStep: isFinalStep,
                        isBusy: vm.isBusy,
                        isLoadingDemo: vm.isLoadingDemo,
                        isSubmitting: vm.isSubmitting,
                        onStart: () => _goToStep(1),
                        onTryDemo: _handleTryDemo,
                        onBack: _handleBack,
                        onNext: _handleNext,
                        onFinishAddCourse: () =>
                            _handleFinish(openAddCourse: true),
                        onFinishLater: () =>
                            _handleFinish(openAddCourse: false),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}

/// Fisika scroll [PageView] yang selalu mengizinkan geser mundur, namun
/// memblokir geser maju ke langkah berikutnya bila langkah saat ini belum valid.
class _ForwardGatedPagePhysics extends PageScrollPhysics {
  const _ForwardGatedPagePhysics({required this.allowForward, super.parent});

  final bool allowForward;

  @override
  _ForwardGatedPagePhysics applyTo(ScrollPhysics? ancestor) {
    return _ForwardGatedPagePhysics(
      allowForward: allowForward,
      parent: buildParent(ancestor),
    );
  }

  @override
  double applyBoundaryConditions(ScrollMetrics position, double value) {
    if (!allowForward && value > position.pixels) {
      return value - position.pixels;
    }
    return super.applyBoundaryConditions(position, value);
  }
}
