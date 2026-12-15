import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../../app/theme/app_radius.dart';
import '../../../../app/theme/app_spacing.dart';
import '../../../../app/theme/app_text_styles.dart';
import '../../../../app/theme/app_theme_extensions.dart';
import '../../../../core/utils/clock.dart';
import '../../../../core/utils/date_formatter.dart';
import '../../../../core/utils/date_picker_helper.dart';
import '../../../../core/widgets/app_bottom_sheet.dart';
import '../../../../core/widgets/app_card.dart';
import '../../../../core/widgets/app_snackbar.dart';
import '../../../../core/widgets/empty_state.dart';
import '../../../../core/widgets/motion/app_haptics.dart';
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
        AppSnackbar.show(
          context,
          tasksVm.errorMessage ?? 'Gagal menyimpan tugas.',
          isError: true,
        );
        return;
      }
      AppSnackbar.show(
        context,
        widget.isEditMode
            ? 'Perubahan tugas berhasil disimpan.'
            : 'Tugas baru berhasil disimpan.',
      );
      context.pop();
    }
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
      await context.read<TasksViewModel>().deleteAssignment(target.id);
      if (mounted) {
        AppSnackbar.show(context, 'Tugas "${target.title}" berhasil dihapus.');
        context.pop();
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final isNotFound = widget.isEditMode && _editingItem == null;
    final colorScheme = context.colorScheme;
    final semantic = context.semanticColors;
    final textTheme = context.textTheme;

    return Scaffold(
      appBar: AppBar(
        title: Text(widget.isEditMode ? 'Ubah Tugas' : 'Tambah Tugas'),
        actions: [
          if (widget.isEditMode && _editingItem != null)
            IconButton(
              icon: Icon(Icons.delete_outline_rounded, color: semantic.danger),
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
                  description: 'Data tugas tidak tersedia atau telah dihapus.',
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
                  if (_courses.isEmpty)
                    Container(
                      margin: const EdgeInsets.only(bottom: AppSpacing.md),
                      padding: const EdgeInsets.all(AppSpacing.sm),
                      decoration: BoxDecoration(
                        color: semantic.warningContainer,
                        borderRadius: AppRadius.circularSm,
                      ),
                      child: Row(
                        children: [
                          Icon(
                            Icons.info_outline_rounded,
                            color: semantic.onWarningContainer,
                          ),
                          const SizedBox(width: AppSpacing.xs),
                          Expanded(
                            child: Text(
                              'Belum ada mata kuliah aktif di semester ini. Tugas tetap bisa disimpan sebagai tugas pribadi.',
                              style: textTheme.bodySmall?.copyWith(
                                color: semantic.onWarningContainer,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),

                  Text('Judul Tugas', style: textTheme.labelLarge),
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

                  Text('Mata Kuliah (Opsional)', style: textTheme.labelLarge),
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

                  Text('Tenggat Waktu', style: textTheme.labelLarge),
                  const SizedBox(height: AppSpacing.xs),
                  Builder(
                    builder: (context) {
                      final dateCard = AppCard(
                        padding: EdgeInsets.zero,
                        child: ListTile(
                          dense: true,
                          leading: Icon(
                            Icons.calendar_today_outlined,
                            size: 20,
                            color: colorScheme.primary,
                          ),
                          title: Text('Tanggal', style: textTheme.bodySmall),
                          subtitle: Text(
                            _selectedDueDate != null
                                ? DateFormatter.shortDate(_selectedDueDate!)
                                : 'Tanpa tenggat',
                            style: AppTypography.tabular(
                              textTheme.labelMedium?.copyWith(
                                color: colorScheme.onSurface,
                              ),
                            ),
                          ),
                          onTap: _pickDueDate,
                        ),
                      );
                      final timeCard = AppCard(
                        padding: EdgeInsets.zero,
                        child: ListTile(
                          dense: true,
                          leading: Icon(
                            Icons.access_time_rounded,
                            size: 20,
                            color: colorScheme.primary,
                          ),
                          title: Text('Jam', style: textTheme.bodySmall),
                          subtitle: Text(
                            _selectedDueDate != null
                                ? DateFormatter.timeOnly(_selectedDueDate!)
                                : '-',
                            style: AppTypography.tabular(
                              textTheme.labelMedium?.copyWith(
                                color: colorScheme.onSurface,
                              ),
                            ),
                          ),
                          onTap: _pickDueTime,
                        ),
                      );
                      if (MediaQuery.textScalerOf(context).scale(1.0) >= 1.5) {
                        return Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            dateCard,
                            const SizedBox(height: AppSpacing.xs),
                            timeCard,
                          ],
                        );
                      }
                      return Row(
                        children: [
                          Expanded(child: dateCard),
                          const SizedBox(width: AppSpacing.xs),
                          Expanded(child: timeCard),
                        ],
                      );
                    },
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
                      setState(() => _selectedPriority = selected.first);
                    },
                  ),
                  const SizedBox(height: AppSpacing.md),

                  Text(
                    'Catatan / Instruksi (Opsional)',
                    style: textTheme.labelLarge,
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  TextFormField(
                    controller: _notesController,
                    maxLines: 3,
                    textInputAction: TextInputAction.done,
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
                  const SizedBox(height: AppSpacing.lg),
                ],
              ),
            ),
    );
  }
}
