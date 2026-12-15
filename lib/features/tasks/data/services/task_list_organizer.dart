import '../../../../core/settings/app_settings.dart';
import '../models/assignment_item.dart';
import '../models/task_category_item.dart';
import '../models/task_filter_state.dart';

/// Hasil komputasi daftar tugas terfilter, terurut, dan terkelompok.
class OrganizedTasksResult {
  const OrganizedTasksResult({
    required this.filtered,
    required this.groups,
    required this.filterCounts,
    required this.hiddenCompletedCount,
  });

  final List<AssignmentItem> filtered;
  final List<TaskGroup> groups;
  final Map<AssignmentFilter, int> filterCounts;
  final int hiddenCompletedCount;
}

/// Fungsi murni penyaringan, pencarian, pengurutan, dan pengelompokan daftar tugas.
///
/// Dipisahkan dari `TasksViewModel` agar mudah diuji secara terisolasi di Fase 11
/// sekaligus menjaga ViewModel tetap ringkas.
abstract final class TaskListOrganizer {
  /// Mengelompokkan satu tugas ke bucket waktu lokal.
  static TaskTimeBucket classifyTimeBucket(AssignmentItem item, DateTime now) {
    if (item.isCompleted) return TaskTimeBucket.completed;
    final due = item.dueDate;
    if (due == null) return TaskTimeBucket.noDueDate;
    if (item.isOverdueAt(now)) return TaskTimeBucket.overdue;

    final nowLocal = now.toLocal();
    final dueLocal = due.toLocal();
    final today = DateTime(nowLocal.year, nowLocal.month, nowLocal.day);
    final dueDay = DateTime(dueLocal.year, dueLocal.month, dueLocal.day);
    final diffDays = dueDay.difference(today).inDays;

    if (diffDays <= 0) return TaskTimeBucket.today;
    if (diffDays == 1) return TaskTimeBucket.tomorrow;
    if (diffDays <= 7) return TaskTimeBucket.thisWeek;
    return TaskTimeBucket.later;
  }

  /// Menjalankan seluruh pipeline: sembunyikan tugas selesai lama → cari & filter
  /// lanjutan → hitung jumlah per status → filter status → urutkan → kelompokkan.
  static OrganizedTasksResult organize({
    required List<AssignmentItem> source,
    required TaskFilterState filterState,
    required String searchQuery,
    required AssignmentSort sort,
    required TaskGroupingMode groupingMode,
    required List<TaskCategoryItem> categories,
    required DateTime now,
    int? hideCompletedAfterDays,
    bool showHiddenCompleted = false,
  }) {
    var hiddenCount = 0;
    final visibleSource = <AssignmentItem>[];
    for (final item in source) {
      if (item.isCompleted &&
          hideCompletedAfterDays != null &&
          !showHiddenCompleted) {
        final refTime = item.completedAt ?? item.updatedAt;
        if (refTime != null &&
            now.toUtc().difference(refTime.toUtc()).inDays >=
                hideCompletedAfterDays) {
          hiddenCount++;
          continue;
        }
      }
      visibleSource.add(item);
    }

    final preStatus = _applySearchAndAdvancedFilters(
      visibleSource,
      filterState: filterState,
      searchQuery: searchQuery,
    );

    var upcomingCount = 0;
    var overdueCount = 0;
    var completedCount = 0;
    for (final item in preStatus) {
      switch (item.statusAt(now)) {
        case AssignmentStatus.upcoming:
          upcomingCount++;
        case AssignmentStatus.overdue:
          overdueCount++;
        case AssignmentStatus.completed:
          completedCount++;
      }
    }
    final counts = Map<AssignmentFilter, int>.unmodifiable({
      AssignmentFilter.all: preStatus.length,
      AssignmentFilter.upcoming: upcomingCount,
      AssignmentFilter.overdue: overdueCount,
      AssignmentFilter.completed: completedCount,
    });

    final statusFiltered = switch (filterState.status) {
      AssignmentFilter.all => preStatus,
      AssignmentFilter.upcoming =>
        preStatus
            .where((item) => item.statusAt(now) == AssignmentStatus.upcoming)
            .toList(growable: false),
      AssignmentFilter.overdue =>
        preStatus
            .where((item) => item.statusAt(now) == AssignmentStatus.overdue)
            .toList(growable: false),
      AssignmentFilter.completed =>
        preStatus
            .where((item) => item.statusAt(now) == AssignmentStatus.completed)
            .toList(growable: false),
    };

    final sorted = List<AssignmentItem>.from(statusFiltered);
    _sortInPlace(sorted, sort);

    final groups = _buildGroups(
      sorted,
      groupingMode: groupingMode,
      categories: categories,
      now: now,
    );

    return OrganizedTasksResult(
      filtered: List.unmodifiable(sorted),
      groups: List.unmodifiable(groups),
      filterCounts: counts,
      hiddenCompletedCount: hiddenCount,
    );
  }

  static List<AssignmentItem> _applySearchAndAdvancedFilters(
    List<AssignmentItem> source, {
    required TaskFilterState filterState,
    required String searchQuery,
  }) {
    final query = searchQuery.trim().toLowerCase();
    final courseFilter = filterState.courseId;
    final categoryFilter = filterState.categoryId;
    final priorityFilter = filterState.priority;

    if (query.isEmpty &&
        courseFilter == null &&
        categoryFilter == null &&
        priorityFilter == null) {
      return source;
    }

    return source
        .where((item) {
          if (courseFilter != null) {
            if (courseFilter == kPersonalCourseFilterValue) {
              if (!item.isPersonal) return false;
            } else if (item.courseId != courseFilter) {
              return false;
            }
          }
          if (categoryFilter != null && item.categoryId != categoryFilter) {
            return false;
          }
          if (priorityFilter != null && item.priority != priorityFilter) {
            return false;
          }
          if (query.isNotEmpty) {
            final titleMatch = item.title.toLowerCase().contains(query);
            final notesMatch = item.notes.toLowerCase().contains(query);
            final courseNameMatch = item.courseName.toLowerCase().contains(
              query,
            );
            final courseCodeMatch = item.courseCode.toLowerCase().contains(
              query,
            );
            final categoryMatch = (item.categoryName ?? '')
                .toLowerCase()
                .contains(query);
            final subtaskMatch = item.subtasks.any(
              (s) => s.title.toLowerCase().contains(query),
            );
            if (!titleMatch &&
                !notesMatch &&
                !courseNameMatch &&
                !courseCodeMatch &&
                !categoryMatch &&
                !subtaskMatch) {
              return false;
            }
          }
          return true;
        })
        .toList(growable: false);
  }

  static void _sortInPlace(List<AssignmentItem> list, AssignmentSort sort) {
    switch (sort) {
      case AssignmentSort.dueSoonest:
        list.sort(compareDueDatesNullableLast);
      case AssignmentSort.priorityHighest:
        list.sort((a, b) {
          final priorityDiff = b.priority.rank.compareTo(a.priority.rank);
          if (priorityDiff != 0) return priorityDiff;
          return compareDueDatesNullableLast(a, b);
        });
      case AssignmentSort.courseName:
        list.sort((a, b) {
          final nameDiff = a.displayContext.toLowerCase().compareTo(
            b.displayContext.toLowerCase(),
          );
          if (nameDiff != 0) return nameDiff;
          return compareDueDatesNullableLast(a, b);
        });
      case AssignmentSort.newest:
        list.sort((a, b) {
          final epoch = DateTime.fromMillisecondsSinceEpoch(0);
          final timeA = a.createdAt ?? a.dueDate ?? epoch;
          final timeB = b.createdAt ?? b.dueDate ?? epoch;
          return timeB.compareTo(timeA);
        });
    }
  }

  static List<TaskGroup> _buildGroups(
    List<AssignmentItem> items, {
    required TaskGroupingMode groupingMode,
    required List<TaskCategoryItem> categories,
    required DateTime now,
  }) {
    if (items.isEmpty) return const [];

    switch (groupingMode) {
      case TaskGroupingMode.byDueBucket:
        final buckets = <TaskTimeBucket, List<AssignmentItem>>{
          for (final bucket in TaskTimeBucket.values) bucket: [],
        };
        for (final item in items) {
          buckets[classifyTimeBucket(item, now)]!.add(item);
        }
        return [
          for (final bucket in TaskTimeBucket.values)
            if (buckets[bucket]!.isNotEmpty)
              _buildTimeBucketGroup(bucket, buckets[bucket]!),
        ];

      case TaskGroupingMode.byCourse:
        return _buildCourseGroups(items);

      case TaskGroupingMode.byCategory:
        return _buildCategoryGroups(items, categories);

      case TaskGroupingMode.byPriority:
        return _buildPriorityGroups(items);
    }
  }

  static TaskGroup _buildTimeBucketGroup(
    TaskTimeBucket bucket,
    List<AssignmentItem> bucketItems,
  ) {
    if (bucket == TaskTimeBucket.completed) {
      bucketItems.sort(_compareCompletedNewestFirst);
    }
    final accent = switch (bucket) {
      TaskTimeBucket.overdue => TaskGroupAccent.danger,
      TaskTimeBucket.today => TaskGroupAccent.warning,
      TaskTimeBucket.tomorrow => TaskGroupAccent.primary,
      TaskTimeBucket.thisWeek => TaskGroupAccent.primary,
      TaskTimeBucket.later => TaskGroupAccent.neutral,
      TaskTimeBucket.noDueDate => TaskGroupAccent.neutral,
      TaskTimeBucket.completed => TaskGroupAccent.success,
    };
    return TaskGroup(
      id: bucket.groupId,
      title: bucket.label,
      items: List.unmodifiable(bucketItems),
      accent: accent,
      isCompletedGroup: bucket == TaskTimeBucket.completed,
    );
  }

  static List<TaskGroup> _buildCourseGroups(List<AssignmentItem> items) {
    final activeByCourse = <String, List<AssignmentItem>>{};
    final personalItems = <AssignmentItem>[];
    final completedItems = <AssignmentItem>[];

    for (final item in items) {
      if (item.isCompleted) {
        completedItems.add(item);
      } else if (item.isPersonal) {
        personalItems.add(item);
      } else {
        activeByCourse.putIfAbsent(item.courseId!, () => []).add(item);
      }
    }

    final courseEntries = activeByCourse.entries.toList()
      ..sort(
        (a, b) => a.value.first.courseName.toLowerCase().compareTo(
          b.value.first.courseName.toLowerCase(),
        ),
      );

    final groups = <TaskGroup>[
      for (final entry in courseEntries)
        TaskGroup(
          id: 'course:${entry.key}',
          title: entry.value.first.courseCode.isNotEmpty
              ? '${entry.value.first.courseCode} — ${entry.value.first.courseName}'
              : entry.value.first.courseName,
          items: List.unmodifiable(entry.value),
          accent: TaskGroupAccent.course,
          courseCode: entry.value.first.courseCode,
          colorValue: entry.value.first.courseColorValue,
        ),
      if (personalItems.isNotEmpty)
        TaskGroup(
          id: 'course:personal',
          title: 'Pribadi',
          items: List.unmodifiable(personalItems),
          accent: TaskGroupAccent.neutral,
          iconKey: 'person',
        ),
    ];

    if (completedItems.isNotEmpty) {
      groups.add(_buildCompletedGroup(completedItems));
    }
    return groups;
  }

  static List<TaskGroup> _buildCategoryGroups(
    List<AssignmentItem> items,
    List<TaskCategoryItem> categories,
  ) {
    final activeByCategory = <int, List<AssignmentItem>>{};
    final uncategorized = <AssignmentItem>[];
    final completedItems = <AssignmentItem>[];

    for (final item in items) {
      if (item.isCompleted) {
        completedItems.add(item);
      } else if (item.categoryId == null) {
        uncategorized.add(item);
      } else {
        activeByCategory.putIfAbsent(item.categoryId!, () => []).add(item);
      }
    }

    final catOrder = <int, int>{for (final c in categories) c.id: c.sortOrder};
    final categoryEntries = activeByCategory.entries.toList()
      ..sort((a, b) {
        final orderA = catOrder[a.key] ?? 9999;
        final orderB = catOrder[b.key] ?? 9999;
        if (orderA != orderB) return orderA.compareTo(orderB);
        return (a.value.first.categoryName ?? '').toLowerCase().compareTo(
          (b.value.first.categoryName ?? '').toLowerCase(),
        );
      });

    final groups = <TaskGroup>[
      for (final entry in categoryEntries)
        TaskGroup(
          id: 'category:${entry.key}',
          title: entry.value.first.categoryName ?? 'Kategori',
          items: List.unmodifiable(entry.value),
          accent: TaskGroupAccent.category,
          colorValue: entry.value.first.categoryColorValue,
          iconKey: entry.value.first.categoryIconKey,
        ),
      if (uncategorized.isNotEmpty)
        TaskGroup(
          id: 'category:none',
          title: 'Tanpa Kategori',
          items: List.unmodifiable(uncategorized),
          accent: TaskGroupAccent.neutral,
        ),
    ];

    if (completedItems.isNotEmpty) {
      groups.add(_buildCompletedGroup(completedItems));
    }
    return groups;
  }

  static List<TaskGroup> _buildPriorityGroups(List<AssignmentItem> items) {
    final byPriority = <AssignmentPriority, List<AssignmentItem>>{
      AssignmentPriority.high: [],
      AssignmentPriority.medium: [],
      AssignmentPriority.low: [],
    };
    final completedItems = <AssignmentItem>[];

    for (final item in items) {
      if (item.isCompleted) {
        completedItems.add(item);
      } else {
        byPriority[item.priority]!.add(item);
      }
    }

    final groups = <TaskGroup>[
      if (byPriority[AssignmentPriority.high]!.isNotEmpty)
        TaskGroup(
          id: 'priority:high',
          title: 'Prioritas Tinggi',
          items: List.unmodifiable(byPriority[AssignmentPriority.high]!),
          accent: TaskGroupAccent.danger,
        ),
      if (byPriority[AssignmentPriority.medium]!.isNotEmpty)
        TaskGroup(
          id: 'priority:medium',
          title: 'Prioritas Sedang',
          items: List.unmodifiable(byPriority[AssignmentPriority.medium]!),
          accent: TaskGroupAccent.warning,
        ),
      if (byPriority[AssignmentPriority.low]!.isNotEmpty)
        TaskGroup(
          id: 'priority:low',
          title: 'Prioritas Rendah',
          items: List.unmodifiable(byPriority[AssignmentPriority.low]!),
          accent: TaskGroupAccent.neutral,
        ),
    ];

    if (completedItems.isNotEmpty) {
      groups.add(_buildCompletedGroup(completedItems));
    }
    return groups;
  }

  static TaskGroup _buildCompletedGroup(List<AssignmentItem> completedItems) {
    completedItems.sort(_compareCompletedNewestFirst);
    return TaskGroup(
      id: TaskTimeBucket.completed.groupId,
      title: TaskTimeBucket.completed.label,
      items: List.unmodifiable(completedItems),
      accent: TaskGroupAccent.success,
      isCompletedGroup: true,
    );
  }

  static int compareDueDatesNullableLast(AssignmentItem a, AssignmentItem b) {
    final da = a.dueDate;
    final db = b.dueDate;
    if (da == null && db == null) return a.id.compareTo(b.id);
    if (da == null) return 1;
    if (db == null) return -1;
    return da.compareTo(db);
  }

  static int _compareCompletedNewestFirst(AssignmentItem a, AssignmentItem b) {
    final epoch = DateTime.fromMillisecondsSinceEpoch(0);
    final ta = a.completedAt ?? a.updatedAt ?? epoch;
    final tb = b.completedAt ?? b.updatedAt ?? epoch;
    return tb.compareTo(ta);
  }
}
