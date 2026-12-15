import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../../app/theme/app_spacing.dart';
import '../../../../app/theme/app_theme_extensions.dart';
import '../../../../core/utils/clock.dart';
import '../../../../core/utils/date_picker_helper.dart';
import '../../../../core/widgets/app_bottom_sheet.dart';
import '../../../../core/widgets/app_snackbar.dart';
import '../../../../core/widgets/empty_state.dart';
import '../../../../core/widgets/motion/app_haptics.dart';
import '../../../courses/data/models/course_item.dart';
import '../../../courses/data/repositories/course_repository.dart';
import '../../data/models/assignment_item.dart';
import '../../data/models/assignment_subtask_item.dart';
import '../../data/models/task_filter_state.dart';
import '../../data/repositories/task_category_repository.dart';
import '../view_models/tasks_view_model.dart';
import '../widgets/task_category_picker_sheet.dart';
import '../widgets/task_form_fields.dart';
import '../widgets/task_reminders_recurrence_section.dart';
import '../widgets/task_subtasks_editor.dart';

/// Form halaman penuh Tugas 2.0: judul, mata kuliah (berwarna / Pribadi),
/// kategori (dengan tambah baru langsung), tenggat 24/12 jam (opsional),
/// prioritas, subtugas drag-reorder, multi-pengingat, pengulangan, catatan,
/// serta peringatan "perubahan belum disimpan" saat keluar.
class TaskFormView extends StatefulWidget {
  const TaskFormView({this.taskId, this.initialDraft, super.key});

  final String? taskId;
  final TaskFormDraft? initialDraft;

  bool get isEditMode => taskId != null;

  @override
  State<TaskFormView> createState() => _TaskFormViewState();
}

class _TaskFormViewState extends State<TaskFormView> {
  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  final _notesController = TextEditingController();

  late List<CourseItem> _courses;
  String? _selectedCourseId;
  int? _selectedCategoryId;
  DateTime? _selectedDueDate;
  late AssignmentPriority _selectedPriority;
  late List<AssignmentSubtaskItem> _subtasks;
  late List<int> _reminderOffsets;
  TaskRecurrenceRule? _recurrenceRule;

  AssignmentItem? _editingItem;
  bool _isDirty = false;
  bool _allowPop = false;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    _courses = context.read<CourseRepository>().getActiveCourses();
    final tasksVm = context.read<TasksViewModel>();
    _editingItem = widget.taskId != null
        ? tasksVm.findById(widget.taskId!)
        : null;

    if (_editingItem != null) {
      final item = _editingItem!;
      _titleController.text = item.title;
      _notesController.text = item.notes;
      _selectedCourseId =
          item.courseId != null && _courses.any((c) => c.id == item.courseId)
          ? item.courseId
          : null;
      _selectedCategoryId = item.categoryId;
      _selectedDueDate = item.dueDate;
      _selectedPriority = item.priority;
      _subtasks = List<AssignmentSubtaskItem>.from(item.subtasks);
      _reminderOffsets = List<int>.from(item.reminderOffsets);
      _recurrenceRule = item.recurrenceRule;
    } else if (widget.initialDraft != null) {
      final draft = widget.initialDraft!;
      final now = context.read<Clock>().now();
      _titleController.text = draft.title;
      _notesController.text = draft.notes;
      _selectedCourseId =
          draft.courseId != null && _courses.any((c) => c.id == draft.courseId)
          ? draft.courseId
          : null;
      _selectedCategoryId = draft.categoryId;
      _selectedDueDate = draft.hasExplicitDueDate
          ? draft.dueDate
          : (draft.dueDate ??
                DateTime(now.year, now.month, now.day + 2, 23, 59));
      _selectedPriority = draft.priority;
      _subtasks = List<AssignmentSubtaskItem>.from(draft.subtasks);
      _reminderOffsets = List<int>.from(
        draft.reminderOffsets ??
            (_selectedDueDate != null
                ? tasksVm.defaultReminderOffsets
                : const []),
      );
      _recurrenceRule = draft.recurrenceRule;
      _isDirty = draft.title.trim().isNotEmpty || draft.notes.trim().isNotEmpty;
    } else {
      final now = context.read<Clock>().now();
      _selectedDueDate = DateTime(now.year, now.month, now.day + 2, 23, 59);
      _selectedPriority = AssignmentPriority.medium;
      _subtasks = [];
      _reminderOffsets = List<int>.from(tasksVm.defaultReminderOffsets);
    }
  }

  @override
  void dispose() {
    _titleController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  void _markDirty() {
    if (!_isDirty) setState(() => _isDirty = true);
  }

  Future<void> _handleBackAttempt() async {
    if (!_isDirty || _allowPop) {
      if (mounted) context.pop();
      return;
    }
    final discard = await showConfirmSheet(
      context: context,
      title: 'Perubahan Belum Disimpan',
      message: 'Isian tugas yang belum disimpan akan hilang jika Anda keluar sekarang.',
      confirmLabel: 'Buang Perubahan',
      cancelLabel: 'Lanjutkan Mengisi',
    );
    if (discard && mounted) {
      setState(() => _allowPop = true);
      context.pop();
    }
  }

  Future<void> _pickDueDate() async {
    final clock = context.read<Clock>();
    final now = clock.now();
    final base =
        _selectedDueDate ?? DateTime(now.year, now.month, now.day, 23, 59);
    final range = buildSafeDatePickerRange(initialDate: base, clock: clock);
    final picked = await showDatePicker(
      context: context,
      initialDate: range.initialDate,
      firstDate: range.firstDate,
      lastDate: range.lastDate,
    );
    if (picked == null || !mounted) return;
    final tasksVm = context.read<TasksViewModel>();
    final wasNull = _selectedDueDate == null;
    setState(() {
      _isDirty = true;
      _selectedDueDate = DateTime(
        picked.year,
        picked.month,
        picked.day,
        base.hour,
        base.minute,
      );
      if (wasNull && _reminderOffsets.isEmpty && !widget.isEditMode) {
        _reminderOffsets = List<int>.from(tasksVm.defaultReminderOffsets);
      }
    });
  }

  Future<void> _pickDueTime() async {
    final now = context.read<Clock>().now();
    final base =
        _selectedDueDate ?? DateTime(now.year, now.month, now.day, 23, 59);
    final pickedTime = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(hour: base.hour, minute: base.minute),
    );
    if (pickedTime == null || !mounted) return;
    setState(() {
      _isDirty = true;
      _selectedDueDate = DateTime(
        base.year,
        base.month,
        base.day,
        pickedTime.hour,
        pickedTime.minute,
      );
    });
  }

  void _clearDueDate() {
    AppHaptics.selection();
    setState(() {
      _isDirty = true;
      _selectedDueDate = null;
      _reminderOffsets = [];
      _recurrenceRule = null;
    });
  }

  Future<void> _pickCategory() async {
    AppHaptics.selection();
    final result = await showTaskCategoryPickerSheet(
      context: context,
      selectedCategoryId: _selectedCategoryId,
    );
    if (result == null || !mounted) return;
    setState(() {
      _isDirty = true;
      _selectedCategoryId = result.cleared ? null : result.categoryId;
    });
  }

  Future<void> _submit() async {
    if (_isSaving || !_formKey.currentState!.validate()) return;
    setState(() => _isSaving = true);

    CourseItem? selectedCourse;
    for (final course in _courses) {
      if (course.id == _selectedCourseId) {
        selectedCourse = course;
        break;
      }
    }

    final catRepo = context.read<TaskCategoryRepository>();
    final selectedCategory = _selectedCategoryId != null
        ? catRepo.getCategoryById(_selectedCategoryId!)
        : null;
    final tasksVm = context.read<TasksViewModel>();
    final effectiveReminders = _selectedDueDate == null
        ? const <int>[]
        : _reminderOffsets;
    final effectiveRecurrence = _selectedDueDate == null
        ? null
        : _recurrenceRule;

    final bool saved;
    if (_editingItem != null) {
      saved = await tasksVm.saveEditedAssignment(
        _editingItem!.copyWith(
          title: _titleController.text.trim(),
          courseId: selectedCourse?.id,
          courseName: selectedCourse?.name ?? '',
          courseCode: selectedCourse?.code ?? '',
          courseColorValue: selectedCourse?.colorValue,
          categoryId: selectedCategory?.id,
          categoryName: selectedCategory?.name,
          categoryColorValue: selectedCategory?.colorValue,
          categoryIconKey: selectedCategory?.iconKey,
          dueDate: _selectedDueDate,
          priority: _selectedPriority,
          notes: _notesController.text.trim(),
          subtasks: _subtasks,
          reminderOffsets: effectiveReminders,
          recurrenceRule: effectiveRecurrence,
        ),
      );
    } else {
      final created = await tasksVm.saveNewAssignment(
        title: _titleController.text.trim(),
        courseId: selectedCourse?.id,
        courseName: selectedCourse?.name ?? '',
        courseCode: selectedCourse?.code ?? '',
        courseColorValue: selectedCourse?.colorValue,
        categoryId: selectedCategory?.id,
        dueDate: _selectedDueDate,
        priority: _selectedPriority,
        notes: _notesController.text.trim(),
        subtasks: _subtasks,
        reminderOffsets: effectiveReminders,
        recurrenceRule: effectiveRecurrence,
      );
      saved = created != null;
    }

    if (!mounted) return;
    setState(() => _isSaving = false);

    if (!saved) {
      AppSnackbar.show(
        context,
        tasksVm.errorMessage ?? 'Gagal menyimpan tugas.',
        isError: true,
      );
      return;
    }

    AppHaptics.light();
    AppSnackbar.show(
      context,
      widget.isEditMode
          ? 'Perubahan tugas berhasil disimpan.'
          : 'Tugas baru berhasil disimpan.',
    );
    setState(() => _allowPop = true);
    context.pop();
  }

  Future<void> _confirmDelete() async {
    final target = _editingItem;
    if (target == null) return;
    final confirmed = await showConfirmSheet(
      context: context,
      title: 'Hapus Tugas',
      message: 'Apakah Anda yakin ingin menghapus "${target.title}"?',
      confirmLabel: 'Hapus Tugas',
    );
    if (confirmed && mounted) {
      final deleted = await context.read<TasksViewModel>().deleteAssignment(
        target.id,
      );
      if (mounted && deleted != null) {
        AppSnackbar.show(context, 'Tugas "${target.title}" berhasil dihapus.');
        setState(() => _allowPop = true);
        context.pop();
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final isNotFound = widget.isEditMode && _editingItem == null;
    final tasksVm = context.watch<TasksViewModel>();
    final semantic = context.semanticColors;
    final textTheme = context.textTheme;
    final selectedCategory = _selectedCategoryId != null
        ? context.read<TaskCategoryRepository>().getCategoryById(
            _selectedCategoryId!,
          )
        : null;

    return PopScope(
      canPop: _allowPop || !_isDirty,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _handleBackAttempt();
      },
      child: Scaffold(
        appBar: AppBar(
          title: Text(widget.isEditMode ? 'Ubah Tugas' : 'Tambah Tugas'),
          actions: [
            if (widget.isEditMode && _editingItem != null)
              IconButton(
                icon: Icon(
                  Icons.delete_outline_rounded,
                  color: semantic.danger,
                ),
                tooltip: 'Hapus Tugas',
                onPressed: _confirmDelete,
              ),
          ],
        ),
        body: isNotFound
            ? Center(
                child: Padding(
                  padding: const EdgeInsets.all(AppSpacing.md),
                  child: EmptyState(
                    icon: Icons.search_off_rounded,
                    title: 'Tugas Tidak Ditemukan',
                    description:
                        'Data tugas tidak tersedia atau telah dihapus.',
                    actionLabel: 'Kembali',
                    onAction: () => context.pop(),
                  ),
                ),
              )
            : Form(
                key: _formKey,
                child: ListView(
                  padding: const EdgeInsets.all(AppSpacing.pageHorizontal),
                  children: [
                    Text('Judul Tugas', style: textTheme.labelLarge),
                    const SizedBox(height: AppSpacing.xs),
                    TextFormField(
                      controller: _titleController,
                      textCapitalization: TextCapitalization.sentences,
                      textInputAction: TextInputAction.next,
                      onChanged: (_) => _markDirty(),
                      decoration: const InputDecoration(
                        hintText: 'Contoh: Laporan Praktikum Basis Data',
                      ),
                      validator: (value) =>
                          (value == null || value.trim().isEmpty)
                          ? 'Judul tugas wajib diisi.'
                          : null,
                    ),
                    const SizedBox(height: AppSpacing.md),
                    Text('Mata Kuliah (Opsional)', style: textTheme.labelLarge),
                    const SizedBox(height: AppSpacing.xs),
                    TaskCourseDropdownField(
                      courses: _courses,
                      selectedCourseId: _selectedCourseId,
                      onChanged: (value) => setState(() {
                        _isDirty = true;
                        _selectedCourseId = value;
                      }),
                    ),
                    const SizedBox(height: AppSpacing.md),
                    Text('Kategori (Opsional)', style: textTheme.labelLarge),
                    const SizedBox(height: AppSpacing.xs),
                    TaskCategorySelectorTile(
                      category: selectedCategory,
                      onTap: _pickCategory,
                    ),
                    const SizedBox(height: AppSpacing.md),
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            'Tenggat Waktu',
                            style: textTheme.labelLarge,
                          ),
                        ),
                        if (_selectedDueDate != null)
                          TextButton(
                            onPressed: _clearDueDate,
                            child: const Text('Hapus tenggat'),
                          ),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.xxs),
                    TaskDueDateTimeRow(
                      dueDate: _selectedDueDate,
                      use24Hour: tasksVm.use24HourFormat,
                      onPickDate: _pickDueDate,
                      onPickTime: _pickDueTime,
                    ),
                    const SizedBox(height: AppSpacing.md),
                    Text('Prioritas', style: textTheme.labelLarge),
                    const SizedBox(height: AppSpacing.xs),
                    SegmentedButton<AssignmentPriority>(
                      showSelectedIcon: false,
                      segments: AssignmentPriority.values
                          .map(
                            (p) => ButtonSegment<AssignmentPriority>(
                              value: p,
                              label: Text(
                                p.label,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          )
                          .toList(),
                      selected: {_selectedPriority},
                      onSelectionChanged: (selected) {
                        AppHaptics.selection();
                        setState(() {
                          _isDirty = true;
                          _selectedPriority = selected.first;
                        });
                      },
                    ),
                    const SizedBox(height: AppSpacing.md),
                    TaskSubtasksEditor(
                      subtasks: _subtasks,
                      onChanged: (next) => setState(() {
                        _isDirty = true;
                        _subtasks = next;
                      }),
                    ),
                    const SizedBox(height: AppSpacing.md),
                    TaskRemindersRecurrenceSection(
                      dueDate: _selectedDueDate,
                      reminderOffsets: _reminderOffsets,
                      recurrenceRule: _recurrenceRule,
                      onRemindersChanged: (next) => setState(() {
                        _isDirty = true;
                        _reminderOffsets = next;
                      }),
                      onRecurrenceChanged: (next) => setState(() {
                        _isDirty = true;
                        _recurrenceRule = next;
                      }),
                    ),
                    const SizedBox(height: AppSpacing.md),
                    Text(
                      'Catatan / Instruksi (Opsional)',
                      style: textTheme.labelLarge,
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    TextFormField(
                      controller: _notesController,
                      maxLines: 4,
                      minLines: 3,
                      textCapitalization: TextCapitalization.sentences,
                      textInputAction: TextInputAction.newline,
                      onChanged: (_) => _markDirty(),
                      decoration: const InputDecoration(
                        hintText: 'Tambahkan instruksi pengumpulan, tautan referensi, atau poin penting...',
                      ),
                    ),
                    const SizedBox(height: AppSpacing.lg),
                    FilledButton(
                      onPressed: _isSaving ? null : _submit,
                      child: Text(
                        _isSaving
                            ? 'Menyimpan…'
                            : (widget.isEditMode
                                  ? 'Simpan Perubahan'
                                  : 'Simpan Tugas'),
                      ),
                    ),
                    const SizedBox(height: AppSpacing.xl),
                  ],
                ),
              ),
      ),
    );
  }
}
