import '../../../../core/database/app_database.dart';
import '../../../../core/database/database_schema.dart';
import '../../../../core/errors/app_failure.dart';
import '../../../../core/events/app_event_bus.dart';
import '../../../../core/utils/clock.dart';
import '../models/academic_event_item.dart';

/// Kontrak akses dan manipulasi agenda akademik (`academic_events`).
abstract class AcademicEventRepository {
  List<AcademicEventItem> getAllEvents();
  List<AcademicEventItem> getEventsForDate(DateTime date);
  bool isHolidayOn(DateTime date);
  Future<void> load();

  Future<int> createEvent({
    int? academicTermId,
    required String title,
    required AcademicEventType eventType,
    required DateTime startDate,
    required DateTime endDate,
    String notes = '',
  });

  Future<void> updateEvent({
    required int id,
    int? academicTermId,
    required String title,
    required AcademicEventType eventType,
    required DateTime startDate,
    required DateTime endDate,
    String notes = '',
  });

  Future<void> deleteEvent(int id);
}

/// Implementasi SQLite untuk agenda akademik.
class SqliteAcademicEventRepository implements AcademicEventRepository {
  SqliteAcademicEventRepository({
    required this.appDatabase,
    this.eventBus,
    this.clock = const SystemClock(),
  });

  final AppDatabase appDatabase;
  final AppEventBus? eventBus;
  final Clock clock;
  final List<AcademicEventItem> _cached = [];

  @override
  List<AcademicEventItem> getAllEvents() => List.unmodifiable(_cached);

  @override
  List<AcademicEventItem> getEventsForDate(DateTime date) {
    return _cached.where((e) => e.coversDate(date)).toList(growable: false);
  }

  @override
  bool isHolidayOn(DateTime date) {
    return _cached.any(
      (e) => e.eventType == AcademicEventType.holiday && e.coversDate(date),
    );
  }

  @override
  Future<void> load() async {
    final db = await appDatabase.database;
    final rows = await db.query(
      DatabaseSchema.tableAcademicEvents,
      orderBy: 'start_date ASC, end_date ASC, id ASC',
    );
    _cached
      ..clear()
      ..addAll(
        rows.map(
          (r) => AcademicEventItem(
            id: r['id'] as int,
            academicTermId: r['academic_term_id'] as int?,
            title: r['title'] as String,
            eventType: AcademicEventType.fromDb(r['event_type'] as String?),
            startDate: DateTime.parse(r['start_date'] as String),
            endDate: DateTime.parse(r['end_date'] as String),
            notes: (r['notes'] as String?) ?? '',
            createdAt: DateTime.parse(r['created_at'] as String).toLocal(),
            updatedAt: DateTime.parse(r['updated_at'] as String).toLocal(),
          ),
        ),
      );
  }

  @override
  Future<int> createEvent({
    int? academicTermId,
    required String title,
    required AcademicEventType eventType,
    required DateTime startDate,
    required DateTime endDate,
    String notes = '',
  }) async {
    _validateEventInput(title: title, startDate: startDate, endDate: endDate);

    final db = await appDatabase.database;
    final now = clock.now().toUtc().toIso8601String();
    final id = await db.insert(DatabaseSchema.tableAcademicEvents, {
      'academic_term_id': academicTermId,
      'title': title.trim(),
      'event_type': eventType.dbValue,
      'start_date': _formatDateOnly(startDate),
      'end_date': _formatDateOnly(endDate),
      'notes': notes.trim(),
      'created_at': now,
      'updated_at': now,
    });
    await load();
    eventBus?.emit(const SchedulesChanged());
    return id;
  }

  @override
  Future<void> updateEvent({
    required int id,
    int? academicTermId,
    required String title,
    required AcademicEventType eventType,
    required DateTime startDate,
    required DateTime endDate,
    String notes = '',
  }) async {
    _validateEventInput(title: title, startDate: startDate, endDate: endDate);

    final db = await appDatabase.database;
    final now = clock.now().toUtc().toIso8601String();
    final affected = await db.update(
      DatabaseSchema.tableAcademicEvents,
      {
        'academic_term_id': academicTermId,
        'title': title.trim(),
        'event_type': eventType.dbValue,
        'start_date': _formatDateOnly(startDate),
        'end_date': _formatDateOnly(endDate),
        'notes': notes.trim(),
        'updated_at': now,
      },
      where: 'id = ?',
      whereArgs: [id],
    );
    if (affected == 0) {
      throw const AppFailure(
        'Agenda akademik tidak ditemukan.',
        code: 'ACADEMIC_EVENT_NOT_FOUND',
      );
    }
    await load();
    eventBus?.emit(const SchedulesChanged());
  }

  @override
  Future<void> deleteEvent(int id) async {
    final db = await appDatabase.database;
    await db.delete(
      DatabaseSchema.tableAcademicEvents,
      where: 'id = ?',
      whereArgs: [id],
    );
    await load();
    eventBus?.emit(const SchedulesChanged());
  }

  static void _validateEventInput({
    required String title,
    required DateTime startDate,
    required DateTime endDate,
  }) {
    if (title.trim().isEmpty) {
      throw const AppFailure(
        'Judul agenda akademik tidak boleh kosong.',
        code: 'INVALID_EVENT_TITLE',
      );
    }
    final start = DateTime(startDate.year, startDate.month, startDate.day);
    final end = DateTime(endDate.year, endDate.month, endDate.day);
    if (start.isAfter(end)) {
      throw const AppFailure(
        'Tanggal mulai agenda tidak boleh setelah tanggal selesai.',
        code: 'INVALID_DATE_RANGE',
      );
    }
  }

  static String _formatDateOnly(DateTime date) {
    final y = date.year.toString().padLeft(4, '0');
    final m = date.month.toString().padLeft(2, '0');
    final d = date.day.toString().padLeft(2, '0');
    return '$y-$m-$d';
  }
}

/// Implementasi in-memory untuk pengujian terisolasi.
class InMemoryAcademicEventRepository implements AcademicEventRepository {
  InMemoryAcademicEventRepository({this.clock = const SystemClock()});

  final Clock clock;
  final List<AcademicEventItem> _events = [];

  @override
  List<AcademicEventItem> getAllEvents() => List.unmodifiable(_events);

  @override
  List<AcademicEventItem> getEventsForDate(DateTime date) =>
      _events.where((e) => e.coversDate(date)).toList(growable: false);

  @override
  bool isHolidayOn(DateTime date) => _events.any(
    (e) => e.eventType == AcademicEventType.holiday && e.coversDate(date),
  );

  @override
  Future<void> load() async {}

  @override
  Future<int> createEvent({
    int? academicTermId,
    required String title,
    required AcademicEventType eventType,
    required DateTime startDate,
    required DateTime endDate,
    String notes = '',
  }) async {
    SqliteAcademicEventRepository._validateEventInput(
      title: title,
      startDate: startDate,
      endDate: endDate,
    );
    final now = clock.now();
    final id = _events.isEmpty
        ? 1
        : _events.map((e) => e.id).reduce((a, b) => a > b ? a : b) + 1;
    _events.add(
      AcademicEventItem(
        id: id,
        academicTermId: academicTermId,
        title: title.trim(),
        eventType: eventType,
        startDate: startDate,
        endDate: endDate,
        notes: notes.trim(),
        createdAt: now,
        updatedAt: now,
      ),
    );
    return id;
  }

  @override
  Future<void> updateEvent({
    required int id,
    int? academicTermId,
    required String title,
    required AcademicEventType eventType,
    required DateTime startDate,
    required DateTime endDate,
    String notes = '',
  }) async {
    SqliteAcademicEventRepository._validateEventInput(
      title: title,
      startDate: startDate,
      endDate: endDate,
    );
    final index = _events.indexWhere((e) => e.id == id);
    if (index == -1) {
      throw const AppFailure(
        'Agenda akademik tidak ditemukan.',
        code: 'ACADEMIC_EVENT_NOT_FOUND',
      );
    }
    _events[index] = _events[index].copyWith(
      academicTermId: academicTermId,
      title: title.trim(),
      eventType: eventType,
      startDate: startDate,
      endDate: endDate,
      notes: notes.trim(),
      updatedAt: clock.now(),
    );
  }

  @override
  Future<void> deleteEvent(int id) async {
    _events.removeWhere((e) => e.id == id);
  }
}
