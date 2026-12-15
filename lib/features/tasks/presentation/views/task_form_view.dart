import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_spacing.dart';
import '../../../../app/theme/app_text_styles.dart';
import '../../../../core/utils/clock.dart';
import '../../../../core/utils/date_formatter.dart';
import '../../../../core/utils/date_picker_helper.dart';
import '../../../courses/data/models/course_item.dart';
import '../../../courses/data/repositories/course_repository.dart';
import '../../data/models/assignment_item.dart';
import '../view_models/tasks_view_model.dart';

/// Layar untuk menambahkan tugas baru atau mengubah data tugas yang ada.
class TaskFormView extends StatefulWidget {
  const TaskFormView({this.taskId, super.key});

  /// Jika `null`, form beroperasi dalam mode Tambah Tugas.
  /// Jika terisi, form beroperasi dalam mode Ubah Tugas.
  final String? taskId;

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
  DateTime? _selectedDueDate;
  late AssignmentPriority _selectedPriority;
  AssignmentItem? _editingItem;

  @override
  void initState() {
    super.initState();
    _courses = context.read<CourseRepository>().getActiveCourses();
    final tasksVm = context.read<TasksViewModel>();
    _editingItem = widget.taskId != null
        ? tasksVm.findById(widget.taskId!)
        : null;

    if (_editingItem != null) {
      _titleController.text = _editingItem!.title;
      _notesController.text = _editingItem!.notes;
      final existingCourseId = _editingItem!.courseId;
      _selectedCourseId =
          existingCourseId != null &&
              _courses.any((c) => c.id == existingCourseId)
          ? existingCourseId
          : null;
      _selectedDueDate = _editingItem!.dueDate;
      _selectedPriority = _editingItem!.priority;
    } else {
      _selectedCourseId = _courses.isNotEmpty ? _courses.first.id : null;
      final now = context.read<Clock>().now();
      _selectedDueDate = DateTime(now.year, now.month, now.day + 2, 23, 59);
      _selectedPriority = AssignmentPriority.medium;
    }
  }

  @override
  void dispose() {
    _titleController.dispose();
    _notesController.dispose();
    super.dispose();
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
    if (picked == null) return;
    setState(() {
      _selectedDueDate = DateTime(
        picked.year,
        picked.month,
        picked.day,
        base.hour,
        base.minute,
      );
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
    if (pickedTime == null) return;
    setState(() {
      _selectedDueDate = DateTime(
        base.year,
        base.month,
        base.day,
        pickedTime.hour,
        pickedTime.minute,
      );
    });
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;

    CourseItem? selectedCourse;
    if (_selectedCourseId != null) {
      for (final course in _courses) {
        if (course.id == _selectedCourseId) {
          selectedCourse = course;
          break;
        }
      }
    }
    final tasksVm = context.read<TasksViewModel>();

    final bool saved;
    if (_editingItem != null) {
      saved = await tasksVm.saveEditedAssignment(
        _editingItem!.copyWith(
          title: _titleController.text.trim(),
          courseId: selectedCourse?.id,
          courseName: selectedCourse?.name ?? '',
          courseCode: selectedCourse?.code ?? '',
          dueDate: _selectedDueDate,
          priority: _selectedPriority,
          notes: _notesController.text.trim(),
        ),
      );
    } else {
      final created = await tasksVm.saveNewAssignment(
        title: _titleController.text.trim(),
        courseId: selectedCourse?.id,
        courseName: selectedCourse?.name ?? '',
        courseCode: selectedCourse?.code ?? '',
        dueDate: _selectedDueDate,
        priority: _selectedPriority,
        notes: _notesController.text.trim(),
      );
      saved = created != null;
    }

    if (mounted) {
      if (!saved) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(tasksVm.errorMessage ?? 'Gagal menyimpan tugas.'),
            backgroundColor: AppColors.error,
          ),
        );
        return;
      }
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            widget.isEditMode
                ? 'Perubahan tugas berhasil disimpan ke database.'
                : 'Tugas baru berhasil disimpan ke database.',
          ),
        ),
      );
      context.pop();
    }
  }

  Future<void> _confirmDelete() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Hapus Tugas'),
        content: Text(
          'Apakah Anda yakin ingin menghapus "${_editingItem?.title}"?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Batal'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: AppColors.error),
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );

    if (confirmed == true && mounted) {
      await context.read<TasksViewModel>().deleteAssignment(_editingItem!.id);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Tugas berhasil dihapus dari database.'),
          ),
        );
        context.pop();
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final isNotFound = widget.isEditMode && _editingItem == null;

    return Scaffold(
      appBar: AppBar(
        title: Text(widget.isEditMode ? 'Ubah Tugas' : 'Tambah Tugas'),
        actions: [
          if (widget.isEditMode && _editingItem != null)
            IconButton(
              icon: const Icon(
                Icons.delete_outline_rounded,
                color: AppColors.error,
              ),
              tooltip: 'Hapus Tugas',
              onPressed: _confirmDelete,
            ),
        ],
      ),
      body: isNotFound
          ? const Center(
              child: Padding(
                padding: EdgeInsets.all(AppSpacing.lg),
                child: Text(
                  'Data tugas tidak ditemukan.',
                  style: AppTextStyles.bodyMedium,
                ),
              ),
            )
          : Form(
              key: _formKey,
              child: ListView(
                padding: const EdgeInsets.all(AppSpacing.pageHorizontal),
                children: [
                  if (_courses.isEmpty)
                    Container(
                      margin: const EdgeInsets.only(bottom: AppSpacing.md),
                      padding: const EdgeInsets.all(AppSpacing.sm),
                      decoration: BoxDecoration(
                        color: AppColors.error.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(
                          AppSpacing.radiusMd,
                        ),
                        border: Border.all(
                          color: AppColors.error.withValues(alpha: 0.3),
                        ),
                      ),
                      child: const Row(
                        children: [
                          Icon(
                            Icons.warning_amber_rounded,
                            color: AppColors.error,
                          ),
                          SizedBox(width: AppSpacing.xs),
                          Expanded(
                            child: Text(
                              'Belum ada mata kuliah aktif di semester ini. Buat mata kuliah terlebih dahulu.',
                              style: AppTextStyles.bodySmall,
                            ),
                          ),
                        ],
                      ),
                    ),

                  const Text('Judul Tugas', style: AppTextStyles.labelLarge),
                  const SizedBox(height: AppSpacing.xs),
                  TextFormField(
                    controller: _titleController,
                    textInputAction: TextInputAction.next,
                    decoration: const InputDecoration(
                      hintText: 'Contoh: Laporan Praktikum Basis Data',
                    ),
                    validator: (value) {
                      if (value == null || value.trim().isEmpty) {
                        return 'Judul tugas wajib diisi.';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: AppSpacing.md),

                  const Text(
                    'Mata Kuliah (Opsional)',
                    style: AppTextStyles.labelLarge,
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  DropdownButtonFormField<String?>(
                    initialValue: _selectedCourseId,
                    isExpanded: true,
                    decoration: const InputDecoration(
                      hintText: 'Pilih mata kuliah atau tugas pribadi',
                    ),
                    items: [
                      const DropdownMenuItem<String?>(
                        value: null,
                        child: Text('Pribadi / Tanpa Mata Kuliah'),
                      ),
                      ..._courses.map(
                        (course) => DropdownMenuItem<String?>(
                          value: course.id,
                          child: Text(
                            '${course.code} — ${course.name}',
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ),
                    ],
                    onChanged: (value) {
                      setState(() => _selectedCourseId = value);
                    },
                  ),
                  const SizedBox(height: AppSpacing.md),

                  const Text('Tenggat Waktu', style: AppTextStyles.labelLarge),
                  const SizedBox(height: AppSpacing.xs),
                  Row(
                    children: [
                      Expanded(
                        child: Card(
                          child: ListTile(
                            dense: true,
                            leading: const Icon(
                              Icons.calendar_today_outlined,
                              size: 20,
                              color: AppColors.primaryNavy,
                            ),
                            title: const Text(
                              'Tanggal',
                              style: AppTextStyles.bodySmall,
                            ),
                            subtitle: Text(
                              _selectedDueDate != null
                                  ? DateFormatter.shortDate(_selectedDueDate!)
                                  : 'Tanpa tenggat',
                              style: AppTextStyles.labelMedium,
                            ),
                            onTap: _pickDueDate,
                          ),
                        ),
                      ),
                      const SizedBox(width: AppSpacing.xs),
                      Expanded(
                        child: Card(
                          child: ListTile(
                            dense: true,
                            leading: const Icon(
                              Icons.access_time_rounded,
                              size: 20,
                              color: AppColors.primaryNavy,
                            ),
                            title: const Text(
                              'Jam',
                              style: AppTextStyles.bodySmall,
                            ),
                            subtitle: Text(
                              _selectedDueDate != null
                                  ? DateFormatter.timeOnly(_selectedDueDate!)
                                  : '-',
                              style: AppTextStyles.labelMedium,
                            ),
                            onTap: _pickDueTime,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.md),

                  const Text('Prioritas', style: AppTextStyles.labelLarge),
                  const SizedBox(height: AppSpacing.xs),
                  SegmentedButton<AssignmentPriority>(
                    segments: AssignmentPriority.values
                        .map(
                          (p) => ButtonSegment<AssignmentPriority>(
                            value: p,
                            label: Text(p.label),
                          ),
                        )
                        .toList(),
                    selected: {_selectedPriority},
                    onSelectionChanged: (selected) {
                      setState(() => _selectedPriority = selected.first);
                    },
                  ),
                  const SizedBox(height: AppSpacing.md),

                  const Text(
                    'Catatan / Instruksi (Opsional)',
                    style: AppTextStyles.labelLarge,
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  TextFormField(
                    controller: _notesController,
                    maxLines: 3,
                    decoration: const InputDecoration(
                      hintText: 'Tambahkan instruksi pengumpulan, format berkas, atau poin penting...',
                    ),
                  ),
                  const SizedBox(height: AppSpacing.lg),

                  FilledButton(
                    onPressed: _submit,
                    child: Text(
                      widget.isEditMode ? 'Simpan Perubahan' : 'Simpan Tugas',
                    ),
                  ),
                ],
              ),
            ),
    );
  }
}
