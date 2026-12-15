import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../../app/theme/app_course_colors.dart';
import '../../../../app/theme/app_radius.dart';
import '../../../../app/theme/app_spacing.dart';
import '../../../../app/theme/app_text_styles.dart';
import '../../../../app/theme/app_theme_extensions.dart';
import '../../../../core/widgets/app_card.dart';
import '../../../../core/widgets/app_snackbar.dart';
import '../../../../core/widgets/motion/app_haptics.dart';
import '../../../academic/grades/data/repositories/academic_repository.dart';
import '../../../schedule/data/repositories/schedule_repository.dart';
import '../../../settings/presentation/view_models/settings_view_model.dart';
import '../../data/repositories/course_repository.dart';
import '../view_models/course_form_view_model.dart';
import '../widgets/course_form_sections.dart';
import '../widgets/course_schedule_sheet.dart';

/// Formulir halaman penuh Tambah dan Edit Mata Kuliah:
/// kode, nama, SKS (stepper), dosen, warna & ikon identitas, serta editor
/// jadwal mingguan dengan deteksi bentrok langsung.
class CourseFormView extends StatelessWidget {
  const CourseFormView({this.courseId, super.key});

  final String? courseId;

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (context) => CourseFormViewModel(
        courseRepository: context.read<CourseRepository>(),
        academicRepository: context.read<AcademicRepository>(),
        scheduleRepository: context.read<ScheduleRepository>(),
        courseId: courseId,
      ),
      child: const _CourseFormBody(),
    );
  }
}

class _CourseFormBody extends StatefulWidget {
  const _CourseFormBody();

  @override
  State<_CourseFormBody> createState() => _CourseFormBodyState();
}

class _CourseFormBodyState extends State<_CourseFormBody> {
  final _formKey = GlobalKey<FormState>();

  late final TextEditingController _codeController;
  late final TextEditingController _nameController;
  late final TextEditingController _lecturerController;

  bool _isInit = false;

  @override
  void initState() {
    super.initState();
    _codeController = TextEditingController();
    _nameController = TextEditingController();
    _lecturerController = TextEditingController();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_isInit) {
      _isInit = true;
      final vm = context.read<CourseFormViewModel>();
      if (vm.isEditing) {
        _codeController.text = vm.code;
        _nameController.text = vm.name;
        _lecturerController.text = vm.lecturer;
      }
    }
  }

  @override
  void dispose() {
    _codeController.dispose();
    _nameController.dispose();
    _lecturerController.dispose();
    super.dispose();
  }

  Future<void> _openScheduleSheet(
    CourseFormViewModel vm, {
    int? editIndex,
  }) async {
    final use24Hour = context
        .read<SettingsViewModel>()
        .settings
        .use24HourFormat;
    final existing = editIndex != null ? vm.scheduleDrafts[editIndex] : null;

    final result = await showCourseScheduleEditorSheet(
      context: context,
      initialDraft: existing,
      use24HourFormat: use24Hour,
      onCheckConflicts:
          ({
            required int weekday,
            required String startTime,
            required String endTime,
          }) => vm.findConflictsForSlot(
            weekday: weekday,
            startTime: startTime,
            endTime: endTime,
            ignoreDraftIndex: editIndex,
            use24HourFormat: use24Hour,
          ),
    );

    if (result == null || !mounted) return;
    if (editIndex != null) {
      vm.updateScheduleDraft(editIndex, result);
    } else {
      vm.addScheduleDraft(result);
    }
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;

    final vm = context.read<CourseFormViewModel>();
    vm.setCode(_codeController.text.trim());
    vm.setName(_nameController.text.trim());
    vm.setLecturer(_lecturerController.text.trim());

    final success = await vm.save();
    if (mounted && success) {
      AppHaptics.light();
      final message = vm.isEditing
          ? 'Mata kuliah berhasil diperbarui.'
          : 'Mata kuliah baru berhasil ditambahkan.';
      AppSnackbar.show(context, message);
      context.pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<CourseFormViewModel>();
    final use24Hour = context.select<SettingsViewModel, bool>(
      (s) => s.settings.use24HourFormat,
    );
    final semesters = vm.availableSemesters;
    final colorScheme = context.colorScheme;
    final semantic = context.semanticColors;
    final textTheme = context.textTheme;

    final previewCode = vm.code.trim().isEmpty ? 'MK001' : vm.code.trim();
    final previewName = vm.name.trim().isEmpty
        ? 'Nama Mata Kuliah'
        : vm.name.trim();
    final previewToken = CourseColor.resolve(
      context,
      colorValue: vm.colorValue,
      code: previewCode,
    );

    return Scaffold(
      appBar: AppBar(
        title: Text(vm.isEditing ? 'Edit Mata Kuliah' : 'Tambah Mata Kuliah'),
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.pageHorizontal,
            AppSpacing.sm,
            AppSpacing.pageHorizontal,
            AppSpacing.xxl,
          ),
          children: [
            if (vm.errorMessage != null)
              Container(
                padding: const EdgeInsets.all(AppSpacing.md),
                margin: const EdgeInsets.only(bottom: AppSpacing.md),
                decoration: BoxDecoration(
                  color: semantic.dangerContainer,
                  borderRadius: AppRadius.circularSm,
                ),
                child: Row(
                  children: [
                    Icon(
                      Icons.error_outline_rounded,
                      color: semantic.onDangerContainer,
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    Expanded(
                      child: Text(
                        vm.errorMessage!,
                        style: textTheme.bodySmall?.copyWith(
                          color: semantic.onDangerContainer,
                        ),
                      ),
                    ),
                  ],
                ),
              ),

            CourseFormPreviewCard(
              code: previewCode,
              name: previewName,
              credits: vm.credits,
              iconKey: vm.iconKey,
              token: previewToken,
            ),
            const SizedBox(height: AppSpacing.md),

            DropdownButtonFormField<int>(
              initialValue: vm.termId,
              isExpanded: true,
              decoration: const InputDecoration(
                labelText: 'Semester Akademik',
                prefixIcon: Icon(Icons.calendar_today_outlined),
              ),
              items: semesters
                  .map(
                    (term) => DropdownMenuItem<int>(
                      value: term.id,
                      child: Text(
                        '${term.fullLabel}${term.isActive ? ' (Aktif)' : ''}',
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  )
                  .toList(),
              onChanged: vm.setTermId,
              validator: (v) =>
                  v == null ? 'Silakan pilih semester akademik' : null,
            ),
            const SizedBox(height: AppSpacing.md),

            TextFormField(
              controller: _codeController,
              textCapitalization: TextCapitalization.characters,
              textInputAction: TextInputAction.next,
              onChanged: vm.setCode,
              decoration: const InputDecoration(
                labelText: 'Kode Mata Kuliah',
                hintText: 'Contoh: IF2401',
                prefixIcon: Icon(Icons.tag_rounded),
              ),
              validator: (v) => (v == null || v.trim().isEmpty)
                  ? 'Kode mata kuliah tidak boleh kosong'
                  : null,
            ),
            const SizedBox(height: AppSpacing.md),

            TextFormField(
              controller: _nameController,
              textCapitalization: TextCapitalization.words,
              textInputAction: TextInputAction.next,
              onChanged: vm.setName,
              decoration: const InputDecoration(
                labelText: 'Nama Mata Kuliah',
                hintText: 'Contoh: Pemrograman Mobile',
                prefixIcon: Icon(Icons.school_outlined),
              ),
              validator: (v) => (v == null || v.trim().isEmpty)
                  ? 'Nama mata kuliah tidak boleh kosong'
                  : null,
            ),
            const SizedBox(height: AppSpacing.md),

            // SKS Stepper
            AppCard(
              variant: AppCardVariant.outlined,
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.md,
                vertical: AppSpacing.xs,
              ),
              child: Row(
                children: [
                  Icon(
                    Icons.hourglass_bottom_rounded,
                    color: colorScheme.onSurfaceVariant,
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Jumlah SKS', style: textTheme.titleSmall),
                        Text(
                          'Bobot kredit semester',
                          style: textTheme.bodySmall?.copyWith(
                            color: colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton.filledTonal(
                    tooltip: 'Kurangi SKS',
                    onPressed: vm.credits > CourseFormViewModel.minCredits
                        ? () {
                            AppHaptics.selection();
                            vm.decrementCredits();
                          }
                        : null,
                    icon: const Icon(Icons.remove_rounded),
                  ),
                  SizedBox(
                    width: 44,
                    child: Text(
                      '${vm.credits}',
                      textAlign: TextAlign.center,
                      style: AppTypography.tabular(textTheme.titleLarge),
                    ),
                  ),
                  IconButton.filledTonal(
                    tooltip: 'Tambah SKS',
                    onPressed: vm.credits < CourseFormViewModel.maxCredits
                        ? () {
                            AppHaptics.selection();
                            vm.incrementCredits();
                          }
                        : null,
                    icon: const Icon(Icons.add_rounded),
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.md),

            TextFormField(
              controller: _lecturerController,
              textCapitalization: TextCapitalization.words,
              textInputAction: TextInputAction.done,
              onChanged: vm.setLecturer,
              decoration: const InputDecoration(
                labelText: 'Dosen Pengampu (Opsional)',
                hintText: 'Contoh: Dr. Budi Santoso, M.Kom.',
                prefixIcon: Icon(Icons.person_outline_rounded),
              ),
            ),
            const SizedBox(height: AppSpacing.lg),

            CourseFormAppearanceAndScheduleSection(
              vm: vm,
              previewToken: previewToken,
              use24HourFormat: use24Hour,
              onAddSchedule: () => _openScheduleSheet(vm),
              onEditSchedule: (idx) => _openScheduleSheet(vm, editIndex: idx),
            ),
            const SizedBox(height: AppSpacing.lg),

            FilledButton(
              onPressed: vm.isLoading ? null : _submit,
              child: vm.isLoading
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : Text(
                      vm.isEditing ? 'Simpan Perubahan' : 'Tambah Mata Kuliah',
                    ),
            ),
          ],
        ),
      ),
    );
  }
}
