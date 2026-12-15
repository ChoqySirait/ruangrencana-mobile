import 'dart:convert';

import 'package:material_ui/material_ui.dart';

import '../../features/tasks/data/models/assignment_item.dart';
import '../errors/error_mapper.dart';

const Object _sentinel = Object();

/// Tab awal ketika aplikasi dibuka.
enum AppStartTab {
  beranda('beranda', '/beranda', 'Beranda'),
  jadwal('jadwal', '/jadwal', 'Jadwal'),
  tugas('tugas', '/tugas', 'Tugas'),
  akademik('akademik', '/akademik', 'Akademik');

  const AppStartTab(this.storageKey, this.routePath, this.label);

  final String storageKey;
  final String routePath;
  final String label;

  static AppStartTab fromStorage(String? value) {
    return switch (value) {
      'jadwal' => AppStartTab.jadwal,
      'tugas' => AppStartTab.tugas,
      'akademik' => AppStartTab.akademik,
      _ => AppStartTab.beranda,
    };
  }
}

/// Tampilan bawaan halaman Jadwal.
enum ScheduleDefaultView {
  day('day', 'Harian'),
  week('week', 'Mingguan');

  const ScheduleDefaultView(this.storageKey, this.label);

  final String storageKey;
  final String label;

  static ScheduleDefaultView fromStorage(String? value) {
    return value == 'week' ? ScheduleDefaultView.week : ScheduleDefaultView.day;
  }
}

/// Mode pengelompokan default pada daftar Tugas 2.0.
enum TaskGroupingMode {
  byDueBucket('by_due_bucket', 'Berdasarkan Waktu'),
  byCourse('by_course', 'Per Mata Kuliah'),
  byCategory('by_category', 'Per Kategori'),
  byPriority('by_priority', 'Per Prioritas');

  const TaskGroupingMode(this.storageKey, this.label);

  final String storageKey;
  final String label;

  static TaskGroupingMode fromStorage(String? value) {
    return switch (value) {
      'by_course' => TaskGroupingMode.byCourse,
      'by_category' => TaskGroupingMode.byCategory,
      'by_priority' => TaskGroupingMode.byPriority,
      _ => TaskGroupingMode.byDueBucket,
    };
  }
}

/// Konfigurasi visibilitas dan urutan satu bagian pada Beranda.
class DashboardSectionPreference {
  const DashboardSectionPreference({
    required this.sectionId,
    required this.visible,
  });

  final String sectionId;
  final bool visible;

  Map<String, Object?> toJson() => {'sectionId': sectionId, 'visible': visible};

  DashboardSectionPreference copyWith({String? sectionId, bool? visible}) {
    return DashboardSectionPreference(
      sectionId: sectionId ?? this.sectionId,
      visible: visible ?? this.visible,
    );
  }
}

/// Susunan bagian Beranda berversi skema JSON agar tahan perubahan versi.
class DashboardLayoutConfig {
  const DashboardLayoutConfig({
    this.schemaVersion = currentSchemaVersion,
    required this.sections,
  });

  static const int currentSchemaVersion = 1;

  static const List<DashboardSectionPreference> defaultSections = [
    DashboardSectionPreference(sectionId: 'ringkasanAkademik', visible: true),
    DashboardSectionPreference(sectionId: 'kelasHariIni', visible: true),
    DashboardSectionPreference(sectionId: 'tugasMendesak', visible: true),
    DashboardSectionPreference(sectionId: 'aksiCepat', visible: true),
    DashboardSectionPreference(sectionId: 'tugasMendatang', visible: true),
    DashboardSectionPreference(sectionId: 'progresMingguIni', visible: true),
    DashboardSectionPreference(sectionId: 'targetAkademik', visible: false),
    DashboardSectionPreference(sectionId: 'agendaAkademik', visible: false),
  ];

  static const DashboardLayoutConfig defaults = DashboardLayoutConfig(
    sections: defaultSections,
  );

  final int schemaVersion;
  final List<DashboardSectionPreference> sections;

  String toJsonString() {
    return jsonEncode({
      'schemaVersion': schemaVersion,
      'sections': sections.map((s) => s.toJson()).toList(growable: false),
    });
  }

  /// Mem-parsing JSON berversi; jika rusak kembali ke default + log.
  /// Bagian baru yang belum dikenal di susunan user lama otomatis ditambahkan sebagai tersembunyi.
  static DashboardLayoutConfig parseOrDefault(String? raw) {
    if (raw == null || raw.trim().isEmpty) return defaults;
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! Map<String, dynamic>) {
        AppLogger.warn('AppSettings', 'dashboardLayout bukan objek JSON.');
        return defaults;
      }
      final rawSections = decoded['sections'];
      if (rawSections is! List) {
        AppLogger.warn('AppSettings', 'dashboardLayout.sections bukan List.');
        return defaults;
      }

      final knownIds = defaultSections.map((s) => s.sectionId).toSet();
      final parsed = <DashboardSectionPreference>[];
      final seen = <String>{};

      for (final entry in rawSections) {
        if (entry is! Map<String, dynamic>) continue;
        final id = entry['sectionId'] as String?;
        final visible = entry['visible'] as bool?;
        if (id == null || visible == null) continue;
        if (!knownIds.contains(id) || seen.contains(id)) continue;
        seen.add(id);
        parsed.add(DashboardSectionPreference(sectionId: id, visible: visible));
      }

      if (parsed.isEmpty) return defaults;

      // Bagian baru yang belum ada pada konfigurasi lama ditambahkan sebagai tersembunyi
      for (final def in defaultSections) {
        if (!seen.contains(def.sectionId)) {
          parsed.add(
            DashboardSectionPreference(
              sectionId: def.sectionId,
              visible: false,
            ),
          );
        }
      }

      return DashboardLayoutConfig(
        schemaVersion: currentSchemaVersion,
        sections: List.unmodifiable(parsed),
      );
    } catch (e) {
      AppLogger.warn('AppSettings', 'Gagal parse dashboardLayout JSON', e);
      return defaults;
    }
  }
}

/// Model pengaturan aplikasi bertipe dan immutable untuk seluruh fase v2.
class AppSettings {
  const AppSettings({
    // Tampilan
    this.themeMode = ThemeMode.system,
    this.accentKey = 'navy',
    this.useDynamicColor = false,
    this.textScale = 1.0,
    this.reduceMotion = false,
    this.startTab = AppStartTab.beranda,
    // Jadwal
    this.activeWeekdays = defaultActiveWeekdays,
    this.weekStartsOn = 1,
    this.use24HourFormat = true,
    this.scheduleDefaultView = ScheduleDefaultView.day,
    // Tugas
    this.urgentThresholdHours = 48,
    this.defaultTaskSort = AssignmentSort.dueSoonest,
    this.defaultTaskGrouping = TaskGroupingMode.byDueBucket,
    this.hideCompletedAfterDays,
    this.defaultReminderOffsets = defaultReminders,
    // Notifikasi
    this.notifyClass = true,
    this.classReminderMinutes = 15,
    this.notifyDeadline = true,
    this.notifyWeeklySummary = false,
    this.weeklySummaryWeekday = 7,
    this.weeklySummaryTime = '19:00',
    this.quietHoursStart,
    this.quietHoursEnd,
    this.exactAlarms = false,
    // Akademik
    this.targetIpk,
    this.targetGraduationSks = 144,
    // Beranda
    this.dashboardLayout = DashboardLayoutConfig.defaults,
    this.quickActions = defaultQuickActions,
    // Sistem
    this.onboardingCompleted = false,
    this.demoDataLoaded = false,
    this.lastBackupAt,
  });

  static const List<int> defaultActiveWeekdays = [1, 2, 3, 4, 5];
  static const List<int> defaultReminders = [1440, 60];
  static const List<String> defaultQuickActions = [
    'add_task',
    'add_course',
    'grade_simulation',
    'calendar',
  ];
  static const List<double> allowedTextScales = [0.9, 1.0, 1.15, 1.3];

  static const AppSettings defaults = AppSettings();

  // Tampilan
  final ThemeMode themeMode;
  final String accentKey;
  final bool useDynamicColor;
  final double textScale;
  final bool reduceMotion;
  final AppStartTab startTab;

  // Jadwal
  final List<int> activeWeekdays;
  final int weekStartsOn;
  final bool use24HourFormat;
  final ScheduleDefaultView scheduleDefaultView;

  // Tugas
  final int urgentThresholdHours;
  final AssignmentSort defaultTaskSort;
  final TaskGroupingMode defaultTaskGrouping;
  final int? hideCompletedAfterDays;
  final List<int> defaultReminderOffsets;

  // Notifikasi
  final bool notifyClass;
  final int classReminderMinutes;
  final bool notifyDeadline;
  final bool notifyWeeklySummary;
  final int weeklySummaryWeekday;
  final String weeklySummaryTime;
  final String? quietHoursStart;
  final String? quietHoursEnd;
  final bool exactAlarms;

  // Akademik
  final double? targetIpk;
  final int targetGraduationSks;

  // Beranda
  final DashboardLayoutConfig dashboardLayout;
  final List<String> quickActions;

  // Sistem
  final bool onboardingCompleted;
  final bool demoDataLoaded;
  final DateTime? lastBackupAt;

  AppSettings copyWith({
    ThemeMode? themeMode,
    String? accentKey,
    bool? useDynamicColor,
    double? textScale,
    bool? reduceMotion,
    AppStartTab? startTab,
    List<int>? activeWeekdays,
    int? weekStartsOn,
    bool? use24HourFormat,
    ScheduleDefaultView? scheduleDefaultView,
    int? urgentThresholdHours,
    AssignmentSort? defaultTaskSort,
    TaskGroupingMode? defaultTaskGrouping,
    Object? hideCompletedAfterDays = _sentinel,
    List<int>? defaultReminderOffsets,
    bool? notifyClass,
    int? classReminderMinutes,
    bool? notifyDeadline,
    bool? notifyWeeklySummary,
    int? weeklySummaryWeekday,
    String? weeklySummaryTime,
    Object? quietHoursStart = _sentinel,
    Object? quietHoursEnd = _sentinel,
    bool? exactAlarms,
    Object? targetIpk = _sentinel,
    int? targetGraduationSks,
    DashboardLayoutConfig? dashboardLayout,
    List<String>? quickActions,
    bool? onboardingCompleted,
    bool? demoDataLoaded,
    Object? lastBackupAt = _sentinel,
  }) {
    return AppSettings(
      themeMode: themeMode ?? this.themeMode,
      accentKey: accentKey ?? this.accentKey,
      useDynamicColor: useDynamicColor ?? this.useDynamicColor,
      textScale: textScale ?? this.textScale,
      reduceMotion: reduceMotion ?? this.reduceMotion,
      startTab: startTab ?? this.startTab,
      activeWeekdays: activeWeekdays ?? this.activeWeekdays,
      weekStartsOn: weekStartsOn ?? this.weekStartsOn,
      use24HourFormat: use24HourFormat ?? this.use24HourFormat,
      scheduleDefaultView: scheduleDefaultView ?? this.scheduleDefaultView,
      urgentThresholdHours: urgentThresholdHours ?? this.urgentThresholdHours,
      defaultTaskSort: defaultTaskSort ?? this.defaultTaskSort,
      defaultTaskGrouping: defaultTaskGrouping ?? this.defaultTaskGrouping,
      hideCompletedAfterDays: identical(hideCompletedAfterDays, _sentinel)
          ? this.hideCompletedAfterDays
          : hideCompletedAfterDays as int?,
      defaultReminderOffsets:
          defaultReminderOffsets ?? this.defaultReminderOffsets,
      notifyClass: notifyClass ?? this.notifyClass,
      classReminderMinutes: classReminderMinutes ?? this.classReminderMinutes,
      notifyDeadline: notifyDeadline ?? this.notifyDeadline,
      notifyWeeklySummary: notifyWeeklySummary ?? this.notifyWeeklySummary,
      weeklySummaryWeekday: weeklySummaryWeekday ?? this.weeklySummaryWeekday,
      weeklySummaryTime: weeklySummaryTime ?? this.weeklySummaryTime,
      quietHoursStart: identical(quietHoursStart, _sentinel)
          ? this.quietHoursStart
          : quietHoursStart as String?,
      quietHoursEnd: identical(quietHoursEnd, _sentinel)
          ? this.quietHoursEnd
          : quietHoursEnd as String?,
      exactAlarms: exactAlarms ?? this.exactAlarms,
      targetIpk: identical(targetIpk, _sentinel)
          ? this.targetIpk
          : targetIpk as double?,
      targetGraduationSks: targetGraduationSks ?? this.targetGraduationSks,
      dashboardLayout: dashboardLayout ?? this.dashboardLayout,
      quickActions: quickActions ?? this.quickActions,
      onboardingCompleted: onboardingCompleted ?? this.onboardingCompleted,
      demoDataLoaded: demoDataLoaded ?? this.demoDataLoaded,
      lastBackupAt: identical(lastBackupAt, _sentinel)
          ? this.lastBackupAt
          : lastBackupAt as DateTime?,
    );
  }
}
