import 'dart:async';
import 'dart:convert';

import 'package:material_ui/material_ui.dart';
import 'package:sqflite/sqflite.dart';

import '../../features/tasks/data/models/assignment_item.dart';
import '../database/app_database.dart';
import '../database/database_schema.dart';
import '../errors/error_mapper.dart';
import '../events/app_event_bus.dart';
import '../utils/clock.dart';
import 'app_settings.dart';

/// Kontrak akses pengaturan aplikasi bertipe di atas `app_preferences`.
abstract class SettingsRepository {
  AppSettings get current;
  Stream<AppSettings> watch();
  Future<AppSettings> load();
  Future<void> save(AppSettings settings);
  Future<AppSettings> update(AppSettings Function(AppSettings current) mutate);
  Future<void> dispose();
}

/// Kunci penyimpanan terstruktur pada tabel `app_preferences`.
abstract final class SettingsKeys {
  // Tampilan
  static const String themeMode = 'appearance.theme_mode';
  static const String accentKey = 'appearance.accent_key';
  static const String useDynamicColor = 'appearance.use_dynamic_color';
  static const String textScale = 'appearance.text_scale';
  static const String reduceMotion = 'appearance.reduce_motion';
  static const String startTab = 'appearance.start_tab';

  // Jadwal
  static const String activeWeekdays = 'schedule.active_weekdays';
  static const String weekStartsOn = 'schedule.week_starts_on';
  static const String use24HourFormat = 'schedule.use_24_hour_format';
  static const String scheduleDefaultView = 'schedule.default_view';

  // Tugas
  static const String urgentThresholdHours = 'tasks.urgent_threshold_hours';
  static const String defaultTaskSort = 'tasks.default_sort';
  static const String defaultTaskGrouping = 'tasks.default_grouping';
  static const String hideCompletedAfterDays =
      'tasks.hide_completed_after_days';
  static const String defaultReminderOffsets = 'tasks.default_reminder_offsets';

  // Notifikasi
  static const String notifyClass = 'notifications.class_enabled';
  static const String classReminderMinutes = 'notifications.class_minutes';
  static const String notifyDeadline = 'notifications.deadline_enabled';
  static const String notifyWeeklySummary = 'notifications.weekly_enabled';
  static const String weeklySummaryWeekday = 'notifications.weekly_weekday';
  static const String weeklySummaryTime = 'notifications.weekly_time';
  static const String quietHoursStart = 'notifications.quiet_hours_start';
  static const String quietHoursEnd = 'notifications.quiet_hours_end';
  static const String exactAlarms = 'notifications.exact_alarms';

  // Akademik
  static const String targetIpk = 'academic.target_ipk';
  static const String targetGraduationSks = 'academic.target_graduation_sks';

  // Beranda
  static const String dashboardLayout = 'dashboard.layout';
  static const String quickActions = 'dashboard.quick_actions';

  // Sistem
  static const String onboardingCompleted = 'system.onboarding_completed';
  static const String demoDataLoaded = 'system.demo_data_loaded';
  static const String lastBackupAt = 'system.last_backup_at';

  // Kunci lama v1 (dimigrasikan ke kunci baru di atas)
  static const String legacyNotifyClass = 'notify_class_reminder';
  static const String legacyNotifyDeadline = 'notify_deadline_reminder';
  static const String legacyNotifyWeekly = 'notify_weekly_summary';
  static const String legacyTargetSks = 'target_graduation_sks';
  static const String legacyInitialSeedCompleted = 'initial_seed_completed';
}

/// Implementasi SQLite untuk [SettingsRepository].
class SqliteSettingsRepository implements SettingsRepository {
  SqliteSettingsRepository({
    required this.appDatabase,
    this.eventBus,
    this.clock = const SystemClock(),
  });

  final AppDatabase appDatabase;
  final AppEventBus? eventBus;
  final Clock clock;

  final StreamController<AppSettings> _controller =
      StreamController<AppSettings>.broadcast();
  AppSettings _current = AppSettings.defaults;

  @override
  AppSettings get current => _current;

  @override
  Stream<AppSettings> watch() => _controller.stream;

  @override
  Future<AppSettings> load() async {
    final db = await appDatabase.database;
    final rows = await db.query(DatabaseSchema.tableAppPreferences);
    final raw = <String, String>{
      for (final r in rows)
        r['preference_key'] as String: r['preference_value'] as String,
    };

    var needsPersistMigration = false;

    // Deteksi instalasi lama v1 (sudah punya data/seed lama) agar tidak dipaksa onboarding
    final hasLegacySeed =
        raw[SettingsKeys.legacyInitialSeedCompleted] == 'true';
    var onboardingCompleted = _parseBool(
      raw[SettingsKeys.onboardingCompleted],
      fallback: false,
    );
    var demoDataLoaded = _parseBool(
      raw[SettingsKeys.demoDataLoaded],
      fallback: false,
    );

    if (!raw.containsKey(SettingsKeys.onboardingCompleted)) {
      if (hasLegacySeed) {
        onboardingCompleted = true;
        demoDataLoaded = await _isLegacyDemoProfile(db);
        needsPersistMigration = true;
      } else {
        final hasExistingUserData = await _hasExistingUserData(db);
        if (hasExistingUserData) {
          onboardingCompleted = true;
          needsPersistMigration = true;
        }
      }
    }

    // Untuk user lama yang belum punya `schedule.active_weekdays`,
    // sertakan semua hari yang sudah punya jadwal agar kelas Sabtu/Minggu tidak tersembunyi.
    List<int> activeWeekdays;
    if (raw.containsKey(SettingsKeys.activeWeekdays)) {
      activeWeekdays = _parseIntList(
        raw[SettingsKeys.activeWeekdays],
        fallback: AppSettings.defaultActiveWeekdays,
        min: 1,
        max: 7,
      );
    } else {
      final scheduledDays = await _queryScheduledWeekdays(db);
      final merged = {
        ...AppSettings.defaultActiveWeekdays,
        ...scheduledDays,
      }.toList()..sort();
      activeWeekdays = List.unmodifiable(merged);
      if (scheduledDays.isNotEmpty) {
        needsPersistMigration = true;
      }
    }

    // Migrasi 3 kunci notifikasi & target SKS lama jika kunci baru belum ada
    final notifyClass = _parseBool(
      raw[SettingsKeys.notifyClass] ?? raw[SettingsKeys.legacyNotifyClass],
      fallback: true,
    );
    final notifyDeadline = _parseBool(
      raw[SettingsKeys.notifyDeadline] ??
          raw[SettingsKeys.legacyNotifyDeadline],
      fallback: true,
    );
    final notifyWeeklySummary = _parseBool(
      raw[SettingsKeys.notifyWeeklySummary] ??
          raw[SettingsKeys.legacyNotifyWeekly],
      fallback: false,
    );
    final targetGraduationSks = _parseInt(
      raw[SettingsKeys.targetGraduationSks] ??
          raw[SettingsKeys.legacyTargetSks],
      fallback: 144,
      min: 1,
      max: 400,
    );

    if ((!raw.containsKey(SettingsKeys.notifyClass) &&
            raw.containsKey(SettingsKeys.legacyNotifyClass)) ||
        (!raw.containsKey(SettingsKeys.notifyDeadline) &&
            raw.containsKey(SettingsKeys.legacyNotifyDeadline)) ||
        (!raw.containsKey(SettingsKeys.notifyWeeklySummary) &&
            raw.containsKey(SettingsKeys.legacyNotifyWeekly)) ||
        (!raw.containsKey(SettingsKeys.targetGraduationSks) &&
            raw.containsKey(SettingsKeys.legacyTargetSks))) {
      needsPersistMigration = true;
    }

    _current = AppSettings(
      themeMode: _parseThemeMode(raw[SettingsKeys.themeMode]),
      accentKey: _parseNonEmpty(raw[SettingsKeys.accentKey], fallback: 'navy'),
      useDynamicColor: _parseBool(
        raw[SettingsKeys.useDynamicColor],
        fallback: false,
      ),
      textScale: _parseDouble(
        raw[SettingsKeys.textScale],
        fallback: 1.0,
        min: 0.85,
        max: 2.0,
      ),
      reduceMotion: _parseBool(raw[SettingsKeys.reduceMotion], fallback: false),
      startTab: AppStartTab.fromStorage(raw[SettingsKeys.startTab]),
      activeWeekdays: activeWeekdays,
      weekStartsOn: raw[SettingsKeys.weekStartsOn] == '7' ? 7 : 1,
      use24HourFormat: _parseBool(
        raw[SettingsKeys.use24HourFormat],
        fallback: true,
      ),
      scheduleDefaultView: ScheduleDefaultView.fromStorage(
        raw[SettingsKeys.scheduleDefaultView],
      ),
      urgentThresholdHours: _parseInt(
        raw[SettingsKeys.urgentThresholdHours],
        fallback: 48,
        min: 1,
        max: 336,
      ),
      defaultTaskSort: _parseTaskSort(raw[SettingsKeys.defaultTaskSort]),
      defaultTaskGrouping: TaskGroupingMode.fromStorage(
        raw[SettingsKeys.defaultTaskGrouping],
      ),
      hideCompletedAfterDays: _parseNullableInt(
        raw[SettingsKeys.hideCompletedAfterDays],
        min: 1,
      ),
      defaultReminderOffsets: _parseIntList(
        raw[SettingsKeys.defaultReminderOffsets],
        fallback: AppSettings.defaultReminders,
        min: 0,
        max: 43200,
      ),
      notifyClass: notifyClass,
      classReminderMinutes: _parseInt(
        raw[SettingsKeys.classReminderMinutes],
        fallback: 15,
        min: 1,
        max: 240,
      ),
      notifyDeadline: notifyDeadline,
      notifyWeeklySummary: notifyWeeklySummary,
      weeklySummaryWeekday: _parseInt(
        raw[SettingsKeys.weeklySummaryWeekday],
        fallback: 7,
        min: 1,
        max: 7,
      ),
      weeklySummaryTime: _parseTimeString(
        raw[SettingsKeys.weeklySummaryTime],
        fallback: '19:00',
      ),
      quietHoursStart: _parseNullableTimeString(
        raw[SettingsKeys.quietHoursStart],
      ),
      quietHoursEnd: _parseNullableTimeString(raw[SettingsKeys.quietHoursEnd]),
      exactAlarms: _parseBool(raw[SettingsKeys.exactAlarms], fallback: false),
      targetIpk: _parseNullableDouble(
        raw[SettingsKeys.targetIpk],
        min: 0.0,
        max: 4.0,
      ),
      targetGraduationSks: targetGraduationSks,
      dashboardLayout: DashboardLayoutConfig.parseOrDefault(
        raw[SettingsKeys.dashboardLayout],
      ),
      quickActions: _parseQuickActions(raw[SettingsKeys.quickActions]),
      onboardingCompleted: onboardingCompleted,
      demoDataLoaded: demoDataLoaded,
      lastBackupAt: _parseNullableDateTime(raw[SettingsKeys.lastBackupAt]),
    );

    if (needsPersistMigration) {
      await _persistSettings(db, _current, removeLegacyKeys: true);
    }

    if (!_controller.isClosed) {
      _controller.add(_current);
    }
    return _current;
  }

  @override
  Future<void> save(AppSettings settings) async {
    final db = await appDatabase.database;
    await _persistSettings(db, settings);
    _current = settings;
    if (!_controller.isClosed) {
      _controller.add(_current);
    }
    eventBus?.emit(const SettingsChanged());
  }

  @override
  Future<AppSettings> update(
    AppSettings Function(AppSettings current) mutate,
  ) async {
    final next = mutate(_current);
    await save(next);
    return next;
  }

  @override
  Future<void> dispose() async {
    if (!_controller.isClosed) {
      await _controller.close();
    }
  }

  Future<void> _persistSettings(
    Database db,
    AppSettings s, {
    bool removeLegacyKeys = false,
  }) async {
    await db.transaction((txn) async {
      await writeEntriesInTransaction(
        txn,
        s,
        removeLegacyKeys: removeLegacyKeys,
      );
    });
  }

  /// Menulis seluruh entri [AppSettings] ke tabel `app_preferences` di dalam
  /// transaksi SQLite yang sedang berjalan (dipakai untuk commit atomik onboarding
  /// dan reset data contoh tanpa membuka transaksi bersarang).
  Future<void> writeEntriesInTransaction(
    DatabaseExecutor txn,
    AppSettings s, {
    bool removeLegacyKeys = false,
  }) async {
    final now = clock.now().toUtc().toIso8601String();
    final entries = <String, String?>{
      SettingsKeys.themeMode: s.themeMode.name,
      SettingsKeys.accentKey: s.accentKey,
      SettingsKeys.useDynamicColor: s.useDynamicColor.toString(),
      SettingsKeys.textScale: s.textScale.toString(),
      SettingsKeys.reduceMotion: s.reduceMotion.toString(),
      SettingsKeys.startTab: s.startTab.storageKey,
      SettingsKeys.activeWeekdays: jsonEncode({
        'schemaVersion': 1,
        'values': s.activeWeekdays,
      }),
      SettingsKeys.weekStartsOn: s.weekStartsOn.toString(),
      SettingsKeys.use24HourFormat: s.use24HourFormat.toString(),
      SettingsKeys.scheduleDefaultView: s.scheduleDefaultView.storageKey,
      SettingsKeys.urgentThresholdHours: s.urgentThresholdHours.toString(),
      SettingsKeys.defaultTaskSort: s.defaultTaskSort.name,
      SettingsKeys.defaultTaskGrouping: s.defaultTaskGrouping.storageKey,
      SettingsKeys.hideCompletedAfterDays: s.hideCompletedAfterDays?.toString(),
      SettingsKeys.defaultReminderOffsets: jsonEncode({
        'schemaVersion': 1,
        'values': s.defaultReminderOffsets,
      }),
      SettingsKeys.notifyClass: s.notifyClass.toString(),
      SettingsKeys.classReminderMinutes: s.classReminderMinutes.toString(),
      SettingsKeys.notifyDeadline: s.notifyDeadline.toString(),
      SettingsKeys.notifyWeeklySummary: s.notifyWeeklySummary.toString(),
      SettingsKeys.weeklySummaryWeekday: s.weeklySummaryWeekday.toString(),
      SettingsKeys.weeklySummaryTime: s.weeklySummaryTime,
      SettingsKeys.quietHoursStart: s.quietHoursStart,
      SettingsKeys.quietHoursEnd: s.quietHoursEnd,
      SettingsKeys.exactAlarms: s.exactAlarms.toString(),
      SettingsKeys.targetIpk: s.targetIpk?.toString(),
      SettingsKeys.targetGraduationSks: s.targetGraduationSks.toString(),
      SettingsKeys.dashboardLayout: s.dashboardLayout.toJsonString(),
      SettingsKeys.quickActions: jsonEncode({
        'schemaVersion': 1,
        'actions': s.quickActions,
      }),
      SettingsKeys.onboardingCompleted: s.onboardingCompleted.toString(),
      SettingsKeys.demoDataLoaded: s.demoDataLoaded.toString(),
      SettingsKeys.lastBackupAt: s.lastBackupAt?.toUtc().toIso8601String(),
    };

    for (final entry in entries.entries) {
      if (entry.value == null) {
        await txn.delete(
          DatabaseSchema.tableAppPreferences,
          where: 'preference_key = ?',
          whereArgs: [entry.key],
        );
      } else {
        await txn.insert(DatabaseSchema.tableAppPreferences, {
          'preference_key': entry.key,
          'preference_value': entry.value,
          'updated_at': now,
        }, conflictAlgorithm: ConflictAlgorithm.replace);
      }
    }

    if (removeLegacyKeys) {
      await txn.delete(
        DatabaseSchema.tableAppPreferences,
        where: 'preference_key IN (?, ?, ?, ?, ?)',
        whereArgs: [
          SettingsKeys.legacyNotifyClass,
          SettingsKeys.legacyNotifyDeadline,
          SettingsKeys.legacyNotifyWeekly,
          SettingsKeys.legacyTargetSks,
          SettingsKeys.legacyInitialSeedCompleted,
        ],
      );
    }
  }

  /// Memeriksa apakah profil pada instalasi v1 yang di-upgrade masih berupa
  /// profil demo bawaan sehingga pengguna v1 yang sudah mengubah profilnya
  /// tidak terkena banner data contoh palsu.
  Future<bool> _isLegacyDemoProfile(Database db) async {
    final rows = await db.query(
      DatabaseSchema.tableStudentProfiles,
      columns: ['full_name', 'student_number'],
      orderBy: 'id ASC',
      limit: 1,
    );
    if (rows.isEmpty) return false;
    final fullName = (rows.first['full_name'] as String? ?? '').trim();
    final studentNumber = (rows.first['student_number'] as String? ?? '')
        .trim();
    return fullName.toLowerCase() == 'mahasiswa demo' ||
        studentNumber.toUpperCase() == 'DEMO-001';
  }

  Future<bool> _hasExistingUserData(Database db) async {
    final profileCount =
        Sqflite.firstIntValue(
          await db.rawQuery(
            'SELECT COUNT(*) FROM ${DatabaseSchema.tableStudentProfiles}',
          ),
        ) ??
        0;
    if (profileCount > 0) return true;

    final termCount =
        Sqflite.firstIntValue(
          await db.rawQuery(
            'SELECT COUNT(*) FROM ${DatabaseSchema.tableAcademicTerms}',
          ),
        ) ??
        0;
    return termCount > 0;
  }

  Future<Set<int>> _queryScheduledWeekdays(Database db) async {
    final rows = await db.rawQuery(
      'SELECT DISTINCT weekday FROM ${DatabaseSchema.tableClassSchedules}',
    );
    return rows
        .map((r) => r['weekday'] as int?)
        .whereType<int>()
        .where((d) => d >= 1 && d <= 7)
        .toSet();
  }

  static ThemeMode _parseThemeMode(String? raw) {
    return switch (raw) {
      'light' => ThemeMode.light,
      'dark' => ThemeMode.dark,
      _ => ThemeMode.system,
    };
  }

  static AssignmentSort _parseTaskSort(String? raw) {
    return switch (raw) {
      'priorityHighest' => AssignmentSort.priorityHighest,
      'courseName' => AssignmentSort.courseName,
      'newest' => AssignmentSort.newest,
      _ => AssignmentSort.dueSoonest,
    };
  }

  static String _parseNonEmpty(String? raw, {required String fallback}) {
    if (raw == null || raw.trim().isEmpty) return fallback;
    return raw.trim();
  }

  static bool _parseBool(String? raw, {required bool fallback}) {
    if (raw == null) return fallback;
    if (raw == 'true') return true;
    if (raw == 'false') return false;
    AppLogger.warn('SettingsRepository', 'Nilai bool tidak valid: $raw');
    return fallback;
  }

  static int _parseInt(
    String? raw, {
    required int fallback,
    required int min,
    required int max,
  }) {
    if (raw == null) return fallback;
    final parsed = int.tryParse(raw.trim());
    if (parsed == null || parsed < min || parsed > max) {
      AppLogger.warn('SettingsRepository', 'Nilai int tidak valid: $raw');
      return fallback;
    }
    return parsed;
  }

  static int? _parseNullableInt(String? raw, {required int min}) {
    if (raw == null || raw.trim().isEmpty) return null;
    final parsed = int.tryParse(raw.trim());
    if (parsed == null || parsed < min) {
      AppLogger.warn('SettingsRepository', 'Nilai int opsional rusak: $raw');
      return null;
    }
    return parsed;
  }

  static double _parseDouble(
    String? raw, {
    required double fallback,
    required double min,
    required double max,
  }) {
    if (raw == null) return fallback;
    final parsed = double.tryParse(raw.trim());
    if (parsed == null || parsed < min || parsed > max) {
      AppLogger.warn('SettingsRepository', 'Nilai double tidak valid: $raw');
      return fallback;
    }
    return parsed;
  }

  static double? _parseNullableDouble(
    String? raw, {
    required double min,
    required double max,
  }) {
    if (raw == null || raw.trim().isEmpty) return null;
    final parsed = double.tryParse(raw.trim());
    if (parsed == null || parsed < min || parsed > max) {
      AppLogger.warn('SettingsRepository', 'Nilai double opsional rusak: $raw');
      return null;
    }
    return parsed;
  }

  static String _parseTimeString(String? raw, {required String fallback}) {
    final parsed = _parseNullableTimeString(raw);
    return parsed ?? fallback;
  }

  static String? _parseNullableTimeString(String? raw) {
    if (raw == null || raw.trim().isEmpty) return null;
    final trimmed = raw.trim();
    final match = RegExp(r'^([01]\d|2[0-3]):([0-5]\d)$').hasMatch(trimmed);
    if (!match) {
      AppLogger.warn('SettingsRepository', 'Format jam tidak valid: $raw');
      return null;
    }
    return trimmed;
  }

  static DateTime? _parseNullableDateTime(String? raw) {
    if (raw == null || raw.trim().isEmpty) return null;
    final parsed = DateTime.tryParse(raw.trim());
    if (parsed == null) {
      AppLogger.warn('SettingsRepository', 'Format waktu tidak valid: $raw');
    }
    return parsed?.toLocal();
  }

  static List<int> _parseIntList(
    String? raw, {
    required List<int> fallback,
    required int min,
    required int max,
  }) {
    if (raw == null || raw.trim().isEmpty) return fallback;
    try {
      final decoded = jsonDecode(raw);
      final List<dynamic>? list;
      if (decoded is Map<String, dynamic>) {
        list = decoded['values'] as List<dynamic>?;
      } else if (decoded is List<dynamic>) {
        list = decoded;
      } else {
        list = null;
      }
      if (list == null) return fallback;
      final parsed =
          list
              .whereType<num>()
              .map((n) => n.toInt())
              .where((v) => v >= min && v <= max)
              .toSet()
              .toList()
            ..sort();
      return parsed.isEmpty ? fallback : List.unmodifiable(parsed);
    } catch (e) {
      AppLogger.warn(
        'SettingsRepository',
        'Gagal parse daftar integer JSON',
        e,
      );
      return fallback;
    }
  }

  static List<String> _parseQuickActions(String? raw) {
    if (raw == null || raw.trim().isEmpty) {
      return AppSettings.defaultQuickActions;
    }
    try {
      final decoded = jsonDecode(raw);
      final List<dynamic>? list;
      if (decoded is Map<String, dynamic>) {
        list = decoded['actions'] as List<dynamic>?;
      } else if (decoded is List<dynamic>) {
        list = decoded;
      } else {
        list = null;
      }
      if (list == null) return AppSettings.defaultQuickActions;
      final parsed = list
          .whereType<String>()
          .map((s) => s.trim())
          .where((s) => s.isNotEmpty)
          .toList(growable: false);
      return parsed.isEmpty
          ? AppSettings.defaultQuickActions
          : List.unmodifiable(parsed);
    } catch (e) {
      AppLogger.warn('SettingsRepository', 'Gagal parse quickActions JSON', e);
      return AppSettings.defaultQuickActions;
    }
  }
}

/// Implementasi in-memory [SettingsRepository] untuk pengujian terisolasi.
class InMemorySettingsRepository implements SettingsRepository {
  InMemorySettingsRepository({
    AppSettings initial = AppSettings.defaults,
    this.eventBus,
  }) : _current = initial;

  final AppEventBus? eventBus;
  final StreamController<AppSettings> _controller =
      StreamController<AppSettings>.broadcast();
  AppSettings _current;

  @override
  AppSettings get current => _current;

  @override
  Stream<AppSettings> watch() => _controller.stream;

  @override
  Future<AppSettings> load() async => _current;

  @override
  Future<void> save(AppSettings settings) async {
    _current = settings;
    if (!_controller.isClosed) {
      _controller.add(_current);
    }
    eventBus?.emit(const SettingsChanged());
  }

  @override
  Future<AppSettings> update(
    AppSettings Function(AppSettings current) mutate,
  ) async {
    final next = mutate(_current);
    await save(next);
    return next;
  }

  @override
  Future<void> dispose() async {
    if (!_controller.isClosed) {
      await _controller.close();
    }
  }
}
