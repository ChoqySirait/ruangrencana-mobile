import 'package:material_ui/material_ui.dart';

import '../../../../app/theme/app_accent.dart';
import '../../../../core/errors/error_mapper.dart';
import '../../../../core/platform/dynamic_color_service.dart';
import '../../../../core/settings/app_settings.dart';
import '../../../../core/settings/settings_repository.dart';
import '../../../../core/utils/clock.dart';
import '../../../../core/utils/date_formatter.dart';
import '../../../academic/scales/data/models/grading_scale_presets.dart';
import '../../data/models/onboarding_draft.dart';
import '../../data/repositories/onboarding_repository.dart';

/// ViewModel penyimpan progres sementara seluruh 7 langkah onboarding.
///
/// Seluruh data hanya hidup di memori selama proses berlangsung dan baru ditulis
/// ke basis data dalam satu transaksi atomik saat pengguna menyelesaikan Langkah 7.
class OnboardingViewModel extends ChangeNotifier {
  OnboardingViewModel({
    required this.onboardingRepository,
    required this.settingsRepository,
    required this.dynamicColorService,
    this.clock = const SystemClock(),
  }) {
    final now = clock.now();
    final suggestedStartYear = now.month >= 8 ? now.year : now.year - 1;
    _academicYearOptions = [
      '${suggestedStartYear - 1}/$suggestedStartYear',
      '$suggestedStartYear/${suggestedStartYear + 1}',
      '${suggestedStartYear + 1}/${suggestedStartYear + 2}',
    ];
    _academicYear = _academicYearOptions[1];
    _period = OnboardingSemesterPeriod.suggestForDate(now);
    final suggestedDates = _period.suggestDates(suggestedStartYear);
    _startDate = suggestedDates.start;
    _endDate = suggestedDates.end;

    final currentSettings = settingsRepository.current;
    _themeMode = currentSettings.themeMode;
    _accentKey = currentSettings.accentKey;
    _useDynamicColor =
        currentSettings.useDynamicColor && dynamicColorService.isSupported;
  }

  static const int totalSteps = 7;

  final OnboardingRepository onboardingRepository;
  final SettingsRepository settingsRepository;
  final DynamicColorService dynamicColorService;
  final Clock clock;

  int _currentStep = 0;
  bool _isSubmitting = false;
  bool _isLoadingDemo = false;
  String? _errorMessage;

  // Langkah 2: Tentang kamu
  String _nickname = '';
  String _fullName = '';
  String _university = '';
  String _studyProgram = '';
  bool _showProfileValidation = false;

  // Langkah 3: Semester aktif
  late final List<String> _academicYearOptions;
  late String _academicYear;
  late OnboardingSemesterPeriod _period;
  int _semesterNumber = 1;
  DateTime? _startDate;
  DateTime? _endDate;
  bool _hasCustomDates = false;

  // Langkah 4: Skala nilai
  String _gradingScalePresetKey = GradingScalePresets.keyStandardPlusMinus;

  // Langkah 5: Hari kuliah
  final Set<int> _selectedWeekdays = Set<int>.from(
    AppSettings.defaultActiveWeekdays,
  );
  String? _weekdaysNotice;

  // Langkah 6: Tampilan
  late ThemeMode _themeMode;
  late String _accentKey;
  late bool _useDynamicColor;

  // Getters umum
  int get currentStep => _currentStep;
  bool get isSubmitting => _isSubmitting;
  bool get isLoadingDemo => _isLoadingDemo;
  bool get isBusy => _isSubmitting || _isLoadingDemo;
  String? get errorMessage => _errorMessage;

  // Getters Langkah 2
  String get nickname => _nickname;
  String get fullName => _fullName;
  String get university => _university;
  String get studyProgram => _studyProgram;
  bool get showProfileValidation => _showProfileValidation;
  String? get nicknameError {
    if (!_showProfileValidation) return null;
    if (_nickname.trim().isEmpty) {
      return 'Nama panggilan wajib diisi biar sapaan di Beranda lebih akrab.';
    }
    return null;
  }

  // Getters Langkah 3
  List<String> get academicYearOptions =>
      List.unmodifiable(_academicYearOptions);
  String get academicYear => _academicYear;
  OnboardingSemesterPeriod get period => _period;
  int get semesterNumber => _semesterNumber;
  DateTime? get startDate => _startDate;
  DateTime? get endDate => _endDate;
  String get formattedSemesterPreview =>
      'Semester $_semesterNumber (${_period.label}) • $_academicYear';
  String? get dateRangeError {
    if (_startDate != null &&
        _endDate != null &&
        _startDate!.isAfter(_endDate!)) {
      return 'Tanggal mulai harus sebelum atau sama dengan tanggal selesai.';
    }
    return null;
  }

  // Getters Langkah 4
  String get gradingScalePresetKey => _gradingScalePresetKey;
  GradingScalePreset get selectedScalePreset =>
      GradingScalePresets.byKey(_gradingScalePresetKey);

  // Getters Langkah 5
  List<int> get sortedActiveWeekdays => _selectedWeekdays.toList()..sort();
  String? get weekdaysNotice => _weekdaysNotice;
  bool isWeekdaySelected(int weekday) => _selectedWeekdays.contains(weekday);

  String get weekdaysSummaryLabel {
    final days = sortedActiveWeekdays;
    if (days.length == 7) return 'Setiap hari (Sen – Min)';
    if (days.length == 5 && days.first == 1 && days.last == 5) {
      return '5 hari (Sen – Jum)';
    }
    if (days.length == 6 && days.first == 1 && days.last == 6) {
      return '6 hari (Sen – Sab)';
    }
    final labels = days.map(DateFormatter.shortDayName).join(', ');
    return '${days.length} hari ($labels)';
  }

  // Getters Langkah 6
  ThemeMode get themeMode => _themeMode;
  String get accentKey => _accentKey;
  AppAccent get selectedAccent => AppAccent.fromKey(_accentKey);
  bool get useDynamicColor => _useDynamicColor;
  bool get isDynamicColorSupported => dynamicColorService.isSupported;
  DynamicColorPalette? get dynamicPalette => dynamicColorService.palette;

  String get themeModeLabel => switch (_themeMode) {
    ThemeMode.light => 'Terang',
    ThemeMode.dark => 'Gelap',
    ThemeMode.system => 'Ikuti sistem',
  };

  String get appearanceSummaryLabel {
    final colorLabel = (_useDynamicColor && isDynamicColorSupported)
        ? 'Material You'
        : selectedAccent.label;
    return '$themeModeLabel • $colorLabel';
  }

  // Validasi langkah
  bool isStepValid(int step) {
    return switch (step) {
      0 => true,
      1 => _nickname.trim().isNotEmpty,
      2 =>
        _academicYear.trim().isNotEmpty &&
            _semesterNumber >= 1 &&
            _semesterNumber <= 14 &&
            dateRangeError == null,
      3 => true,
      4 => _selectedWeekdays.isNotEmpty,
      5 => true,
      6 => isStepValid(1) && isStepValid(2) && isStepValid(4),
      _ => false,
    };
  }

  bool get canProceedFromCurrentStep => isStepValid(_currentStep);

  // Navigasi langkah
  void setCurrentStep(int step) {
    if (step < 0 || step >= totalSteps || step == _currentStep) return;
    _currentStep = step;
    _errorMessage = null;
    notifyListeners();
  }

  /// Memvalidasi langkah aktif sebelum maju; menampilkan pesan inline bila belum valid.
  bool validateCurrentStep() {
    if (_currentStep == 1) {
      _showProfileValidation = true;
      notifyListeners();
    }
    return canProceedFromCurrentStep;
  }

  // Mutasi Langkah 2
  void setNickname(String value) {
    _nickname = value;
    if (_showProfileValidation && value.trim().isNotEmpty) {
      _showProfileValidation = false;
    }
    notifyListeners();
  }

  void setFullName(String value) {
    _fullName = value;
    notifyListeners();
  }

  void setUniversity(String value) {
    _university = value;
    notifyListeners();
  }

  void setStudyProgram(String value) {
    _studyProgram = value;
    notifyListeners();
  }

  // Mutasi Langkah 3
  void setAcademicYear(String year) {
    if (_academicYear == year) return;
    _academicYear = year;
    if (!_hasCustomDates) {
      _applySuggestedDates();
    }
    notifyListeners();
  }

  void setPeriod(OnboardingSemesterPeriod period) {
    if (_period == period) return;
    _period = period;
    if (!_hasCustomDates) {
      _applySuggestedDates();
    }
    notifyListeners();
  }

  void setSemesterNumber(int number) {
    final clamped = number.clamp(1, 14);
    if (_semesterNumber == clamped) return;
    _semesterNumber = clamped;
    notifyListeners();
  }

  void setStartDate(DateTime? date) {
    _startDate = date;
    _hasCustomDates = true;
    notifyListeners();
  }

  void setEndDate(DateTime? date) {
    _endDate = date;
    _hasCustomDates = true;
    notifyListeners();
  }

  void clearTermDates() {
    _startDate = null;
    _endDate = null;
    _hasCustomDates = true;
    notifyListeners();
  }

  void resetTermDatesToSuggestion() {
    _hasCustomDates = false;
    _applySuggestedDates();
    notifyListeners();
  }

  void _applySuggestedDates() {
    final startYear = int.tryParse(_academicYear.split('/').first);
    if (startYear == null) return;
    final suggested = _period.suggestDates(startYear);
    _startDate = suggested.start;
    _endDate = suggested.end;
  }

  // Mutasi Langkah 4
  void setGradingScalePreset(String presetKey) {
    if (_gradingScalePresetKey == presetKey) return;
    _gradingScalePresetKey = presetKey;
    notifyListeners();
  }

  // Mutasi Langkah 5
  void toggleWeekday(int weekday) {
    if (weekday < 1 || weekday > 7) return;
    if (_selectedWeekdays.contains(weekday)) {
      if (_selectedWeekdays.length == 1) {
        _weekdaysNotice = 'Minimal satu hari kuliah harus tetap aktif.';
        notifyListeners();
        return;
      }
      _selectedWeekdays.remove(weekday);
    } else {
      _selectedWeekdays.add(weekday);
    }
    _weekdaysNotice = null;
    notifyListeners();
  }

  // Mutasi Langkah 6
  void setThemeMode(ThemeMode mode) {
    if (_themeMode == mode) return;
    _themeMode = mode;
    notifyListeners();
  }

  void setAccent(AppAccent accent) {
    if (_accentKey == accent.key) return;
    _accentKey = accent.key;
    notifyListeners();
  }

  void setUseDynamicColor(bool enabled) {
    if (_useDynamicColor == enabled) return;
    _useDynamicColor = enabled;
    notifyListeners();
  }

  OnboardingSubmission buildSubmission() {
    return OnboardingSubmission(
      nickname: _nickname.trim(),
      fullName: _fullName.trim(),
      university: _university.trim(),
      studyProgram: _studyProgram.trim(),
      academicYear: _academicYear.trim(),
      period: _period,
      semesterNumber: _semesterNumber,
      startDate: _startDate,
      endDate: _endDate,
      gradingScalePresetKey: _gradingScalePresetKey,
      activeWeekdays: sortedActiveWeekdays,
      themeMode: _themeMode,
      accentKey: _accentKey,
      useDynamicColor: _useDynamicColor && isDynamicColorSupported,
    );
  }

  /// Menyimpan seluruh data onboarding dalam satu transaksi atomik.
  Future<bool> submitOnboarding() async {
    if (isBusy) return false;
    if (!isStepValid(6)) {
      _showProfileValidation = true;
      _errorMessage =
          'Lengkapi data wajib terlebih dahulu sebelum melanjutkan.';
      notifyListeners();
      return false;
    }

    _isSubmitting = true;
    _errorMessage = null;
    notifyListeners();

    try {
      await onboardingRepository.completeOnboarding(buildSubmission());
      return true;
    } catch (e, st) {
      AppLogger.error(
        'OnboardingViewModel',
        'Gagal menyimpan data onboarding',
        e,
        st,
      );
      _errorMessage = ErrorMapper.toUserMessage(
        e,
        fallback: 'Gagal menyiapkan data lokalmu. Silakan coba lagi.',
      );
      return false;
    } finally {
      _isSubmitting = false;
      notifyListeners();
    }
  }

  /// Mengisi database dengan data contoh fiktif untuk mode jelajah.
  Future<bool> startWithDemoData() async {
    if (isBusy) return false;

    _isLoadingDemo = true;
    _errorMessage = null;
    notifyListeners();

    try {
      await onboardingRepository.loadDemoData();
      return true;
    } catch (e, st) {
      AppLogger.error('OnboardingViewModel', 'Gagal memuat data contoh', e, st);
      _errorMessage = ErrorMapper.toUserMessage(
        e,
        fallback: 'Gagal memuat data contoh. Silakan coba lagi.',
      );
      return false;
    } finally {
      _isLoadingDemo = false;
      notifyListeners();
    }
  }
}
