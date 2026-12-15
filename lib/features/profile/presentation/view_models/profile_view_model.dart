import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../../../core/errors/error_mapper.dart';
import '../../../../core/events/app_event_bus.dart';
import '../../data/models/student_profile.dart';
import '../../data/repositories/profile_repository.dart';

/// ViewModel untuk halaman Profil, identitas mahasiswa, dan preferensi notifikasi.
class ProfileViewModel extends ChangeNotifier {
  ProfileViewModel({required this.repository, this.eventBus}) {
    _profile = repository.getProfile();
    _eventSub = eventBus?.stream.listen(_handleEvent);
  }

  final ProfileRepository repository;
  final AppEventBus? eventBus;

  StreamSubscription<AppEvent>? _eventSub;
  bool _disposed = false;

  late StudentProfile _profile;
  String? _errorMessage;

  StudentProfile get profile => _profile;
  String? get errorMessage => _errorMessage;

  void refresh() {
    if (_disposed) return;
    _profile = repository.getProfile();
    notifyListeners();
  }

  Future<bool> updateProfile({
    required String fullName,
    String? nickname,
    required String studentId,
    required String email,
    required String university,
    required String studyProgram,
  }) async {
    _errorMessage = null;
    try {
      final updated = _profile.copyWith(
        fullName: fullName.trim(),
        nickname: nickname != null ? nickname.trim() : _profile.nickname,
        studentId: studentId.trim(),
        email: email.trim(),
        university: university.trim(),
        studyProgram: studyProgram.trim(),
      );
      await repository.saveProfile(updated);
      _profile = repository.getProfile();
      _safeNotify();
      return true;
    } catch (e, st) {
      AppLogger.error('ProfileViewModel', 'Gagal menyimpan profil', e, st);
      _errorMessage = ErrorMapper.toUserMessage(
        e,
        fallback: 'Gagal menyimpan perubahan profil. Silakan coba lagi.',
      );
      _safeNotify();
      return false;
    }
  }

  Future<void> setClassReminder(bool enabled) async {
    await _saveNotificationToggle(
      _profile.copyWith(notifyClassReminder: enabled),
    );
  }

  Future<void> setDeadlineReminder(bool enabled) async {
    await _saveNotificationToggle(
      _profile.copyWith(notifyDeadlineReminder: enabled),
    );
  }

  Future<void> setWeeklySummary(bool enabled) async {
    await _saveNotificationToggle(
      _profile.copyWith(notifyWeeklySummary: enabled),
    );
  }

  Future<void> _saveNotificationToggle(StudentProfile next) async {
    _errorMessage = null;
    try {
      await repository.saveProfile(next);
      _profile = repository.getProfile();
    } catch (e, st) {
      AppLogger.error(
        'ProfileViewModel',
        'Gagal memperbarui preferensi notifikasi',
        e,
        st,
      );
      _errorMessage = ErrorMapper.toUserMessage(
        e,
        fallback: 'Gagal memperbarui preferensi notifikasi. Silakan coba lagi.',
      );
    } finally {
      _safeNotify();
    }
  }

  Future<void> _handleEvent(AppEvent event) async {
    try {
      switch (event) {
        case TermChanged():
        case SettingsChanged():
          await repository.load();
          refresh();
        case ProfileChanged():
        case DataReloaded():
          refresh();
        case TasksChanged():
        case CoursesChanged():
        case SchedulesChanged():
        case GradingScaleChanged():
        case DayChanged():
        case AppResumed():
          break;
      }
    } catch (e, st) {
      AppLogger.error('ProfileViewModel', 'Gagal menyegarkan profil', e, st);
    }
  }

  void _safeNotify() {
    if (!_disposed) {
      notifyListeners();
    }
  }

  @override
  void dispose() {
    _disposed = true;
    unawaited(_eventSub?.cancel());
    super.dispose();
  }
}
