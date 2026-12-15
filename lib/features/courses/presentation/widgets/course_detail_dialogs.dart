import 'package:material_ui/material_ui.dart';
import 'package:ruangrencana/app/theme/app_radius.dart';
import 'package:ruangrencana/app/theme/app_spacing.dart';
import 'package:ruangrencana/app/theme/app_text_styles.dart';
import 'package:ruangrencana/app/theme/app_theme_extensions.dart';
import 'package:ruangrencana/core/utils/academic_calculator.dart';
import 'package:ruangrencana/core/utils/date_formatter.dart';
import 'package:ruangrencana/core/utils/entity_id.dart';
import 'package:ruangrencana/core/widgets/app_bottom_sheet.dart';
import 'package:ruangrencana/core/widgets/app_snackbar.dart';
import 'package:ruangrencana/features/courses/data/models/course_item.dart';
import 'package:ruangrencana/features/courses/presentation/view_models/course_detail_view_model.dart';
import 'package:ruangrencana/features/schedule/data/models/schedule_item.dart';

/// Menampilkan bottom sheet tambah/edit jadwal kuliah pada halaman Detail Mata Kuliah.
Future<void> showCourseScheduleDialog(
  BuildContext context,
  CourseDetailViewModel vm, {
  ScheduleItem? existingSchedule,
}) async {
  var selectedWeekday = existingSchedule?.dayOfWeek ?? 1;
  var startTime = existingSchedule?.startTime ?? '08:00';
  var endTime = existingSchedule?.endTime ?? '09:40';
  final roomController = TextEditingController(
    text: existingSchedule?.room ?? 'Ruang Kelas',
  );
  String? dialogError;
  var conflicts = await vm.checkScheduleConflict(
    weekday: selectedWeekday,
    startTime: startTime,
    endTime: endTime,
    excludeScheduleId: EntityId.parseInt(existingSchedule?.id),
  );

  if (!context.mounted) {
    roomController.dispose();
    return;
  }

  try {
    await showAppBottomSheet<void>(
      context: context,
      title: existingSchedule == null
          ? 'Tambah Jadwal Kuliah'
          : 'Edit Jadwal Kuliah',
      builder: (sheetCtx) => StatefulBuilder(
        builder: (ctx, setSheetState) {
          final semantic = ctx.semanticColors;
          final textTheme = ctx.textTheme;

          Future<void> recheckConflict() async {
            final found = await vm.checkScheduleConflict(
              weekday: selectedWeekday,
              startTime: startTime,
              endTime: endTime,
              excludeScheduleId: EntityId.parseInt(existingSchedule?.id),
            );
            setSheetState(() => conflicts = found);
          }

          return Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              DropdownButtonFormField<int>(
                initialValue: selectedWeekday,
                decoration: const InputDecoration(
                  labelText: 'Hari Perkuliahan',
                ),
                items: const [1, 2, 3, 4, 5, 6, 7]
                    .map(
                      (w) => DropdownMenuItem(
                        value: w,
                        child: Text(DateFormatter.fullDayName(w)),
                      ),
                    )
                    .toList(),
                onChanged: (val) {
                  if (val != null) {
                    setSheetState(() => selectedWeekday = val);
                    recheckConflict();
                  }
                },
              ),
              const SizedBox(height: AppSpacing.md),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () async {
                        final parts = startTime.split(':');
                        final initialTime = TimeOfDay(
                          hour: int.tryParse(parts[0]) ?? 8,
                          minute: int.tryParse(parts[1]) ?? 0,
                        );
                        final picked = await showTimePicker(
                          context: ctx,
                          initialTime: initialTime,
                        );
                        if (picked != null) {
                          setSheetState(() {
                            startTime =
                                '${picked.hour.toString().padLeft(2, '0')}:${picked.minute.toString().padLeft(2, '0')}';
                          });
                          await recheckConflict();
                        }
                      },
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Mulai', style: textTheme.labelSmall),
                          Text(
                            startTime,
                            style: AppTypography.tabular(textTheme.titleMedium),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () async {
                        final parts = endTime.split(':');
                        final initialTime = TimeOfDay(
                          hour: int.tryParse(parts[0]) ?? 9,
                          minute: int.tryParse(parts[1]) ?? 40,
                        );
                        final picked = await showTimePicker(
                          context: ctx,
                          initialTime: initialTime,
                        );
                        if (picked != null) {
                          setSheetState(() {
                            endTime =
                                '${picked.hour.toString().padLeft(2, '0')}:${picked.minute.toString().padLeft(2, '0')}';
                          });
                          await recheckConflict();
                        }
                      },
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Selesai', style: textTheme.labelSmall),
                          Text(
                            endTime,
                            style: AppTypography.tabular(textTheme.titleMedium),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.md),
              TextField(
                controller: roomController,
                textInputAction: TextInputAction.done,
                decoration: const InputDecoration(
                  labelText: 'Ruang / Gedung',
                  hintText: 'Contoh: Ruang 402, Lab Komputer',
                ),
              ),
              if (conflicts.isNotEmpty) ...[
                const SizedBox(height: AppSpacing.md),
                Container(
                  padding: const EdgeInsets.all(AppSpacing.sm),
                  decoration: BoxDecoration(
                    color: semantic.warningContainer,
                    borderRadius: AppRadius.circularSm,
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(
                        Icons.warning_amber_rounded,
                        color: semantic.onWarningContainer,
                        size: 20,
                      ),
                      const SizedBox(width: AppSpacing.xs),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Peringatan Bentrok Jadwal!',
                              style: textTheme.labelMedium?.copyWith(
                                color: semantic.onWarningContainer,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              'Bentrok dengan ${conflicts.first.courseName} (${conflicts.first.startTime} - ${conflicts.first.endTime}, ${conflicts.first.room}).',
                              style: textTheme.bodySmall?.copyWith(
                                color: semantic.onWarningContainer,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ],
              if (dialogError != null) ...[
                const SizedBox(height: AppSpacing.sm),
                Text(
                  dialogError!,
                  style: textTheme.bodySmall?.copyWith(color: semantic.danger),
                ),
              ],
              const SizedBox(height: AppSpacing.lg),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () => Navigator.pop(ctx),
                      child: const Text('Batal'),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: FilledButton(
                      onPressed: () async {
                        final classroom = roomController.text.trim();
                        if (classroom.isEmpty) {
                          setSheetState(() {
                            dialogError = 'Ruang kelas tidak boleh kosong.';
                          });
                          return;
                        }

                        final startParts = startTime.split(':');
                        final endParts = endTime.split(':');
                        final startMin =
                            (int.tryParse(startParts[0]) ?? 0) * 60 +
                            (int.tryParse(startParts[1]) ?? 0);
                        final endMin =
                            (int.tryParse(endParts[0]) ?? 0) * 60 +
                            (int.tryParse(endParts[1]) ?? 0);

                        if (startMin >= endMin) {
                          setSheetState(() {
                            dialogError = 'Jam selesai harus lebih lambat dari jam mulai perkuliahan.';
                          });
                          return;
                        }

                        final bool success;
                        if (existingSchedule == null) {
                          success = await vm.addSchedule(
                            weekday: selectedWeekday,
                            startTime: startTime,
                            endTime: endTime,
                            classroom: classroom,
                          );
                        } else {
                          final scheduleId = EntityId.parseInt(
                            existingSchedule.id,
                          );
                          if (scheduleId == null) {
                            setSheetState(() {
                              dialogError = 'ID jadwal tidak valid.';
                            });
                            return;
                          }
                          success = await vm.updateSchedule(
                            scheduleId: scheduleId,
                            weekday: selectedWeekday,
                            startTime: startTime,
                            endTime: endTime,
                            classroom: classroom,
                          );
                        }

                        if (ctx.mounted) {
                          if (success) {
                            Navigator.pop(ctx);
                            if (context.mounted) {
                              AppSnackbar.show(
                                context,
                                existingSchedule == null
                                    ? 'Jadwal kuliah berhasil ditambahkan.'
                                    : 'Jadwal kuliah berhasil diperbarui.',
                              );
                            }
                          } else {
                            setSheetState(() {
                              dialogError =
                                  vm.errorMessage ?? 'Gagal menyimpan jadwal.';
                            });
                          }
                        }
                      },
                      child: const Text('Simpan'),
                    ),
                  ),
                ],
              ),
            ],
          );
        },
      ),
    );
  } finally {
    roomController.dispose();
  }
}

/// Menampilkan konfirmasi penghapusan jadwal kuliah.
Future<void> showDeleteCourseScheduleDialog(
  BuildContext context,
  CourseDetailViewModel vm,
  ScheduleItem schedule,
) async {
  final confirm = await showConfirmSheet(
    context: context,
    title: 'Hapus Jadwal Kuliah?',
    message:
        'Hapus jadwal ${DateFormatter.fullDayName(schedule.dayOfWeek)}, '
        '${schedule.timeRange} (${schedule.room})?',
    confirmLabel: 'Hapus Jadwal',
  );

  if (confirm && context.mounted) {
    final scheduleId = EntityId.parseInt(schedule.id);
    if (scheduleId == null) return;
    final success = await vm.deleteSchedule(scheduleId);
    if (context.mounted && success) {
      AppSnackbar.show(context, 'Jadwal kuliah berhasil dihapus.');
    }
  }
}

/// Menampilkan bottom sheet tambah/edit komponen penilaian mata kuliah.
Future<void> showAssessmentComponentDialog(
  BuildContext context,
  CourseDetailViewModel vm, {
  CourseAssessmentComponent? existingComponent,
}) async {
  final nameController = TextEditingController(
    text: existingComponent?.name ?? '',
  );
  final weightController = TextEditingController(
    text: existingComponent != null
        ? existingComponent.weightPercent.toStringAsFixed(0)
        : '',
  );
  final initialScoreController = TextEditingController();
  var isMandatory = existingComponent?.isMandatory ?? true;
  String? dialogError;

  try {
    await showAppBottomSheet<void>(
      context: context,
      title: existingComponent == null
          ? 'Tambah Komponen Penilaian'
          : 'Edit Komponen Penilaian',
      builder: (sheetCtx) => StatefulBuilder(
        builder: (ctx, setSheetState) {
          final semantic = ctx.semanticColors;
          final textTheme = ctx.textTheme;

          return Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              TextField(
                controller: nameController,
                textInputAction: TextInputAction.next,
                decoration: const InputDecoration(
                  labelText: 'Nama Komponen',
                  hintText: 'Contoh: UTS, UAS, Tugas, Praktikum',
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              TextField(
                controller: weightController,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                textInputAction: existingComponent == null
                    ? TextInputAction.next
                    : TextInputAction.done,
                decoration: const InputDecoration(
                  labelText: 'Bobot Persentase (%)',
                  hintText: 'Contoh: 30',
                  suffixText: '%',
                ),
              ),
              const SizedBox(height: AppSpacing.xs),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: Text('Komponen Wajib', style: textTheme.titleSmall),
                subtitle: Text(
                  'Wajib dinilai agar nilai akhir dapat dihitung',
                  style: textTheme.bodySmall,
                ),
                value: isMandatory,
                onChanged: (val) => setSheetState(() => isMandatory = val),
              ),
              if (existingComponent == null) ...[
                const SizedBox(height: AppSpacing.xs),
                TextField(
                  controller: initialScoreController,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  textInputAction: TextInputAction.done,
                  decoration: const InputDecoration(
                    labelText: 'Nilai Awal (Opsional)',
                    hintText: '0.0 - 100.0',
                  ),
                ),
              ],
              if (dialogError != null) ...[
                const SizedBox(height: AppSpacing.sm),
                Text(
                  dialogError!,
                  style: textTheme.bodySmall?.copyWith(color: semantic.danger),
                ),
              ],
              const SizedBox(height: AppSpacing.lg),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () => Navigator.pop(ctx),
                      child: const Text('Batal'),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: FilledButton(
                      onPressed: () async {
                        final name = nameController.text.trim();
                        if (name.isEmpty) {
                          setSheetState(() {
                            dialogError = 'Nama komponen tidak boleh kosong.';
                          });
                          return;
                        }

                        final weight = double.tryParse(
                          weightController.text.replaceAll(',', '.'),
                        );
                        if (weight == null || weight <= 0.0 || weight > 100.0) {
                          setSheetState(() {
                            dialogError = 'Bobot harus berupa angka lebih besar dari 0% dan maksimal 100%.';
                          });
                          return;
                        }

                        double? initialScore;
                        if (initialScoreController.text.trim().isNotEmpty) {
                          final sc = double.tryParse(
                            initialScoreController.text.trim().replaceAll(
                              ',',
                              '.',
                            ),
                          );
                          if (sc == null ||
                              !AcademicCalculator.isValidScore(sc)) {
                            setSheetState(() {
                              dialogError = 'Nilai awal harus berada di antara 0.0 sampai 100.0.';
                            });
                            return;
                          }
                          initialScore = sc;
                        }

                        final bool success;
                        if (existingComponent == null) {
                          success = await vm.addAssessmentComponent(
                            name: name,
                            weightPercent: weight,
                            isRequired: isMandatory,
                            initialScore: initialScore,
                          );
                        } else {
                          success = await vm.updateAssessmentComponent(
                            componentId: existingComponent.id,
                            name: name,
                            weightPercent: weight,
                            isRequired: isMandatory,
                            sortOrder: existingComponent.sortOrder,
                          );
                        }

                        if (ctx.mounted) {
                          if (success) {
                            Navigator.pop(ctx);
                            if (context.mounted) {
                              AppSnackbar.show(
                                context,
                                existingComponent == null
                                    ? 'Komponen penilaian berhasil ditambahkan.'
                                    : 'Komponen penilaian berhasil diperbarui.',
                              );
                            }
                          } else {
                            setSheetState(() {
                              dialogError =
                                  vm.errorMessage ??
                                  'Gagal menyimpan komponen penilaian.';
                            });
                          }
                        }
                      },
                      child: const Text('Simpan'),
                    ),
                  ),
                ],
              ),
            ],
          );
        },
      ),
    );
  } finally {
    nameController.dispose();
    weightController.dispose();
    initialScoreController.dispose();
  }
}

/// Menampilkan konfirmasi penghapusan komponen penilaian.
Future<void> showDeleteAssessmentComponentDialog(
  BuildContext context,
  CourseDetailViewModel vm,
  CourseAssessmentComponent component,
) async {
  final confirm = await showConfirmSheet(
    context: context,
    title: 'Hapus Komponen Penilaian?',
    message:
        'Hapus komponen "${component.name}" (${component.weightPercent.toStringAsFixed(0)}%)? '
        'Nilai yang tercatat pada komponen ini juga akan terhapus.',
    confirmLabel: 'Hapus Komponen',
  );

  if (confirm && context.mounted) {
    final success = await vm.deleteAssessmentComponent(component.id);
    if (context.mounted && success) {
      AppSnackbar.show(context, 'Komponen penilaian berhasil dihapus.');
    }
  }
}

/// Menampilkan bottom sheet pencatatan atau pengubahan skor suatu komponen penilaian.
Future<void> showAssessmentScoreDialog(
  BuildContext context,
  CourseDetailViewModel vm,
  CourseAssessmentComponent component,
) async {
  final scoreController = TextEditingController(
    text: component.score != null ? component.score!.toStringAsFixed(1) : '',
  );
  final notesController = TextEditingController(text: component.notes);
  String? dialogError;

  try {
    await showAppBottomSheet<void>(
      context: context,
      title: 'Nilai: ${component.name}',
      subtitle:
          'Bobot ${component.weightPercent.toStringAsFixed(0)}% • '
          '${component.isMandatory ? 'Wajib' : 'Opsional'}',
      builder: (sheetCtx) => StatefulBuilder(
        builder: (ctx, setSheetState) {
          final semantic = ctx.semanticColors;
          final textTheme = ctx.textTheme;

          return Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              TextField(
                controller: scoreController,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                textInputAction: TextInputAction.next,
                autofocus: true,
                decoration: const InputDecoration(
                  labelText: 'Skor / Nilai (0 - 100)',
                  hintText: 'Contoh: 85.5',
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              TextField(
                controller: notesController,
                textInputAction: TextInputAction.done,
                decoration: const InputDecoration(
                  labelText: 'Catatan Penilaian (Opsional)',
                  hintText: 'Contoh: Remedial, Tugas kelompok',
                ),
              ),
              if (dialogError != null) ...[
                const SizedBox(height: AppSpacing.sm),
                Text(
                  dialogError!,
                  style: textTheme.bodySmall?.copyWith(color: semantic.danger),
                ),
              ],
              const SizedBox(height: AppSpacing.lg),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () => Navigator.pop(ctx),
                      child: const Text('Batal'),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: FilledButton(
                      onPressed: () async {
                        final text = scoreController.text.trim().replaceAll(
                          ',',
                          '.',
                        );
                        if (text.isEmpty) {
                          setSheetState(() {
                            dialogError = 'Silakan masukkan skor angka.';
                          });
                          return;
                        }

                        final score = double.tryParse(text);
                        if (score == null ||
                            !AcademicCalculator.isValidScore(score)) {
                          setSheetState(() {
                            dialogError = 'Nilai harus berupa angka valid dalam rentang 0.0 sampai 100.0.';
                          });
                          return;
                        }

                        final success = await vm.recordScore(
                          componentId: component.id,
                          score: score,
                          notes: notesController.text.trim(),
                        );

                        if (ctx.mounted) {
                          if (success) {
                            Navigator.pop(ctx);
                            if (context.mounted) {
                              AppSnackbar.show(
                                context,
                                'Nilai ${component.name} berhasil disimpan (${score.toStringAsFixed(1)}).',
                              );
                            }
                          } else {
                            setSheetState(() {
                              dialogError =
                                  vm.errorMessage ?? 'Gagal menyimpan nilai.';
                            });
                          }
                        }
                      },
                      child: const Text('Simpan Nilai'),
                    ),
                  ),
                ],
              ),
            ],
          );
        },
      ),
    );
  } finally {
    scoreController.dispose();
    notesController.dispose();
  }
}
