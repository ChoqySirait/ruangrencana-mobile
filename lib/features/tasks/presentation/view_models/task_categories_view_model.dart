import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../../../core/errors/error_mapper.dart';
import '../../../../core/events/app_event_bus.dart';
import '../../data/models/task_category_item.dart';
import '../../data/repositories/task_category_repository.dart';

/// ViewModel untuk halaman Pengaturan → Tugas → Kelola Kategori.
class TaskCategoriesViewModel extends ChangeNotifier {
  TaskCategoriesViewModel({required this.repository, this.eventBus}) {
    _categories = repository.getAllCategories();
    _eventSub = eventBus?.stream.listen(_handleEvent);
  }

  final TaskCategoryRepository repository;
  final AppEventBus? eventBus;

  StreamSubscription<AppEvent>? _eventSub;
  List<TaskCategoryItem> _categories = const [];
  String? _errorMessage;
  bool _disposed = false;

  List<TaskCategoryItem> get categories => _categories;
  String? get errorMessage => _errorMessage;

  Future<void> refresh() async {
    try {
      await repository.load();
      _categories = repository.getAllCategories();
      _errorMessage = null;
    } catch (e, st) {
      AppLogger.error(
        'TaskCategoriesViewModel',
        'Gagal memuat daftar kategori',
        e,
        st,
      );
      _errorMessage = ErrorMapper.toUserMessage(
        e,
        fallback: 'Gagal memuat kategori tugas. Silakan coba lagi.',
      );
    }
    _safeNotify();
  }

  Future<bool> createCategory({
    required String name,
    int? colorValue,
    String? iconKey,
  }) async {
    _errorMessage = null;
    try {
      await repository.createCategory(
        name: name,
        colorValue: colorValue,
        iconKey: iconKey,
      );
      _categories = repository.getAllCategories();
      _safeNotify();
      return true;
    } catch (e, st) {
      AppLogger.error(
        'TaskCategoriesViewModel',
        'Gagal menambah kategori',
        e,
        st,
      );
      _errorMessage = ErrorMapper.toUserMessage(
        e,
        fallback: 'Gagal menambah kategori baru. Silakan coba lagi.',
      );
      _safeNotify();
      return false;
    }
  }

  Future<bool> updateCategory({
    required int id,
    required String name,
    int? colorValue,
    String? iconKey,
  }) async {
    _errorMessage = null;
    try {
      await repository.updateCategory(
        id: id,
        name: name,
        colorValue: colorValue,
        iconKey: iconKey,
      );
      _categories = repository.getAllCategories();
      _safeNotify();
      return true;
    } catch (e, st) {
      AppLogger.error(
        'TaskCategoriesViewModel',
        'Gagal memperbarui kategori',
        e,
        st,
      );
      _errorMessage = ErrorMapper.toUserMessage(
        e,
        fallback: 'Gagal memperbarui kategori. Silakan coba lagi.',
      );
      _safeNotify();
      return false;
    }
  }

  Future<bool> reorderCategories(int oldIndex, int newIndex) async {
    final previous = List<TaskCategoryItem>.from(_categories);
    final reordered = List<TaskCategoryItem>.from(_categories);
    final moved = reordered.removeAt(oldIndex);
    reordered.insert(newIndex, moved);

    // Optimistic reorder
    _categories = List.unmodifiable(reordered);
    _errorMessage = null;
    _safeNotify();

    try {
      await repository.reorderCategories(
        reordered.map((c) => c.id).toList(growable: false),
      );
      _categories = repository.getAllCategories();
      _safeNotify();
      return true;
    } catch (e, st) {
      _categories = previous;
      AppLogger.error(
        'TaskCategoriesViewModel',
        'Gagal mengurutkan kategori',
        e,
        st,
      );
      _errorMessage = ErrorMapper.toUserMessage(
        e,
        fallback: 'Gagal menyimpan urutan kategori. Perubahan dikembalikan.',
      );
      _safeNotify();
      return false;
    }
  }

  Future<int> countAffectedAssignments(int categoryId) {
    return repository.countAssignmentsInCategory(categoryId);
  }

  Future<bool> deleteCategory(int id) async {
    _errorMessage = null;
    try {
      await repository.deleteCategory(id);
      _categories = repository.getAllCategories();
      _safeNotify();
      return true;
    } catch (e, st) {
      AppLogger.error(
        'TaskCategoriesViewModel',
        'Gagal menghapus kategori',
        e,
        st,
      );
      _errorMessage = ErrorMapper.toUserMessage(
        e,
        fallback: 'Gagal menghapus kategori. Silakan coba lagi.',
      );
      _safeNotify();
      return false;
    }
  }

  void _handleEvent(AppEvent event) {
    if (_disposed) return;
    if (event is TasksChanged || event is DataReloaded) {
      _categories = repository.getAllCategories();
      _safeNotify();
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
