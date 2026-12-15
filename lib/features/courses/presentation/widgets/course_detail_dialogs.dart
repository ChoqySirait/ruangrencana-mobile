import 'package:material_ui/material_ui.dart';
import 'package:ruangrencana/app/theme/app_colors.dart';
import 'package:ruangrencana/app/theme/app_spacing.dart';
import 'package:ruangrencana/app/theme/app_text_styles.dart';
import 'package:ruangrencana/core/utils/academic_calculator.dart';
import 'package:ruangrencana/core/utils/date_formatter.dart';
import 'package:ruangrencana/core/utils/entity_id.dart';
import 'package:ruangrencana/features/courses/data/models/course_item.dart';
import 'package:ruangrencana/features/courses/presentation/view_models/course_detail_view_model.dart';
import 'package:ruangrencana/features/schedule/data/models/schedule_item.dart';

/// Menampilkan dialog tambah/edit jadwal kuliah pada halaman Detail Mata Kuliah.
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
    await showDialog<void>(
      context: context,
      builder: (dialogCtx) => StatefulBuilder(
        builder: (ctx, setDialogState) {
          Future<void> recheckConflict() async {
            final found = await vm.checkScheduleConflict(
              weekday: selectedWeekday,
              startTime: startTime,
              endTime: endTime,
              excludeScheduleId: EntityId.parseInt(existingSchedule?.id),
            );
            setDialogState(() {
              conflicts = found;
            });
          }

          return AlertDialog(
            title: Text(
              existingSchedule == null
                  ? 'Tambah Jadwal Kuliah'
                  : 'Edit Jadwal Kuliah',
            ),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  DropdownButtonFormField<int>(
                    initialValue: selectedWeekday,
                    decoration: const InputDecoration(
                      labelText: 'Hari Perkuliahan',
                      border: OutlineInputBorder(),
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
                        setDialogState(() => selectedWeekday = val);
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
                              setDialogState(() {
                                startTime =
                                    '${picked.hour.toString().padLeft(2, '0')}:${picked.minute.toString().padLeft(2, '0')}';
                              });
                              await recheckConflict();
                            }
                          },
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Mulai',
                                style: AppTextStyles.labelSmall.copyWith(
                                  color: AppColors.textSecondary,
                                ),
                              ),
                              Text(startTime, style: AppTextStyles.titleMedium),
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
                              setDialogState(() {
                                endTime =
                                    '${picked.hour.toString().padLeft(2, '0')}:${picked.minute.toString().padLeft(2, '0')}';
                              });
                              await recheckConflict();
                            }
                          },
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Selesai',
                                style: AppTextStyles.labelSmall.copyWith(
                                  color: AppColors.textSecondary,
                                ),
                              ),
                              Text(endTime, style: AppTextStyles.titleMedium),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.md),
                  TextField(
                    controller: roomController,
                    decoration: const InputDecoration(
                      labelText: 'Ruang / Gedung',
                      hintText: 'Contoh: Ruang 402, Lab Komputer',
                      border: OutlineInputBorder(),
                    ),
                  ),
                  if (conflicts.isNotEmpty) ...[
                    const SizedBox(height: AppSpacing.md),
                    Container(
                      padding: const EdgeInsets.all(AppSpacing.sm),
                      decoration: BoxDecoration(
                        color: AppColors.warningSoft,
                        borderRadius: BorderRadius.circular(
                          AppSpacing.radiusMd,
                        ),
                        border: Border.all(
                          color: AppColors.warning.withValues(alpha: 0.5),
                        ),
                      ),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Icon(
                            Icons.warning_amber_rounded,
                            color: AppColors.warning,
                            size: 20,
                          ),
                          const SizedBox(width: AppSpacing.xs),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Peringatan Bentrok Jadwal!',
                                  style: AppTextStyles.labelMedium.copyWith(
                                    color: AppColors.textPrimary,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  'Bentrok dengan ${conflicts.first.courseName} (${conflicts.first.startTime} - ${conflicts.first.endTime}, ${conflicts.first.room}).',
                                  style: AppTextStyles.bodySmall,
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
                      style: AppTextStyles.bodySmall.copyWith(
                        color: AppColors.error,
                      ),
                    ),
                  ],
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: const Text('Batal'),
              ),
              FilledButton(
                onPressed: () async {
                  final classroom = roomController.text.trim();
                  if (classroom.isEmpty) {
                    setDialogState(() {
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
                    setDialogState(() {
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
                    final scheduleId = EntityId.parseInt(existingSchedule.id);
                    if (scheduleId == null) {
                      setDialogState(() {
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
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(
                              existingSchedule == null
                                  ? 'Jadwal kuliah berhasil ditambahkan.'
                                  : 'Jadwal kuliah berhasil diperbarui.',
                            ),
                          ),
                        );
                      }
                    } else {
                      setDialogState(() {
                        dialogError =
                            vm.errorMessage ?? 'Gagal menyimpan jadwal.';
                      });
                    }
                  }
                },
                child: const Text('Simpan'),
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
  final confirm = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: const Text('Hapus Jadwal Kuliah?'),
      content: Text(
        'Hapus jadwal ${DateFormatter.fullDayName(schedule.dayOfWeek)}, '
        '${schedule.timeRange} (${schedule.room})?',
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(ctx, false),
          child: const Text('Batal'),
        ),
        FilledButton(
          style: FilledButton.styleFrom(backgroundColor: AppColors.error),
          onPressed: () => Navigator.pop(ctx, true),
          child: const Text('Hapus'),
        ),
      ],
    ),
  );

  if (confirm == true && context.mounted) {
    final scheduleId = EntityId.parseInt(schedule.id);
    if (scheduleId == null) return;
    final success = await vm.deleteSchedule(scheduleId);
    if (context.mounted && success) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Jadwal kuliah berhasil dihapus.')),
      );
    }
  }
}

/// Menampilkan dialog tambah/edit komponen penilaian mata kuliah.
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
    await showDialog<void>(
      context: context,
      builder: (dialogCtx) => StatefulBuilder(
        builder: (ctx, setDialogState) {
          return AlertDialog(
            title: Text(
              existingComponent == null
                  ? 'Tambah Komponen Penilaian'
                  : 'Edit Komponen Penilaian',
            ),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  TextField(
                    controller: nameController,
                    decoration: const InputDecoration(
                      labelText: 'Nama Komponen',
                      hintText: 'Contoh: UTS, UAS, Tugas, Praktikum',
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  TextField(
                    controller: weightController,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    decoration: const InputDecoration(
                      labelText: 'Bobot Persentase (%)',
                      hintText: 'Contoh: 30',
                      border: OutlineInputBorder(),
                      suffixText: '%',
                    ),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  SwitchListTile(
                    title: const Text('Komponen Wajib'),
                    subtitle: const Text(
                      'Wajib dinilai agar nilai akhir dapat dihitung',
                    ),
                    value: isMandatory,
                    onChanged: (val) {
                      setDialogState(() => isMandatory = val);
                    },
                  ),
                  if (existingComponent == null) ...[
                    const SizedBox(height: AppSpacing.sm),
                    TextField(
                      controller: initialScoreController,
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                      decoration: const InputDecoration(
                        labelText: 'Nilai Awal (Opsional)',
                        hintText: '0.0 - 100.0',
                        border: OutlineInputBorder(),
                      ),
                    ),
                  ],
                  if (dialogError != null) ...[
                    const SizedBox(height: AppSpacing.sm),
                    Text(
                      dialogError!,
                      style: AppTextStyles.bodySmall.copyWith(
                        color: AppColors.error,
                      ),
                    ),
                  ],
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: const Text('Batal'),
              ),
              FilledButton(
                onPressed: () async {
                  final name = nameController.text.trim();
                  if (name.isEmpty) {
                    setDialogState(() {
                      dialogError = 'Nama komponen tidak boleh kosong.';
                    });
                    return;
                  }

                  final weight = double.tryParse(
                    weightController.text.replaceAll(',', '.'),
                  );
                  if (weight == null || weight <= 0.0 || weight > 100.0) {
                    setDialogState(() {
                      dialogError = 'Bobot harus berupa angka lebih besar dari 0% dan maksimal 100%.';
                    });
                    return;
                  }

                  double? initialScore;
                  if (initialScoreController.text.trim().isNotEmpty) {
                    final sc = double.tryParse(
                      initialScoreController.text.trim().replaceAll(',', '.'),
                    );
                    if (sc == null || !AcademicCalculator.isValidScore(sc)) {
                      setDialogState(() {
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
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(
                              existingComponent == null
                                  ? 'Komponen penilaian berhasil ditambahkan.'
                                  : 'Komponen penilaian berhasil diperbarui.',
                            ),
                          ),
                        );
                      }
                    } else {
                      setDialogState(() {
                        dialogError =
                            vm.errorMessage ??
                            'Gagal menyimpan komponen penilaian.';
                      });
                    }
                  }
                },
                child: const Text('Simpan'),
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
  final confirm = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: const Text('Hapus Komponen Penilaian?'),
      content: Text(
        'Hapus komponen "${component.name}" (${component.weightPercent.toStringAsFixed(0)}%)? '
        'Nilai yang tercatat pada komponen ini juga akan terhapus.',
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(ctx, false),
          child: const Text('Batal'),
        ),
        FilledButton(
          style: FilledButton.styleFrom(backgroundColor: AppColors.error),
          onPressed: () => Navigator.pop(ctx, true),
          child: const Text('Hapus'),
        ),
      ],
    ),
  );

  if (confirm == true && context.mounted) {
    final success = await vm.deleteAssessmentComponent(component.id);
    if (context.mounted && success) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Komponen penilaian berhasil dihapus.')),
      );
    }
  }
}

/// Menampilkan dialog pencatatan atau pengubahan skor suatu komponen penilaian.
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
    await showDialog<void>(
      context: context,
      builder: (dialogCtx) => StatefulBuilder(
        builder: (ctx, setDialogState) {
          return AlertDialog(
            title: Text('Nilai: ${component.name}'),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Bobot: ${component.weightPercent.toStringAsFixed(0)}% • '
                    '${component.isMandatory ? 'Wajib' : 'Opsional'}',
                    style: AppTextStyles.bodySmall.copyWith(
                      color: AppColors.textSecondary,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  TextField(
                    controller: scoreController,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    autofocus: true,
                    decoration: const InputDecoration(
                      labelText: 'Skor / Nilai (0 - 100)',
                      hintText: 'Contoh: 85.5',
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  TextField(
                    controller: notesController,
                    decoration: const InputDecoration(
                      labelText: 'Catatan Penilaian (Opsional)',
                      hintText: 'Contoh: Remedial, Tugas kelompok',
                      border: OutlineInputBorder(),
                    ),
                  ),
                  if (dialogError != null) ...[
                    const SizedBox(height: AppSpacing.sm),
                    Text(
                      dialogError!,
                      style: AppTextStyles.bodySmall.copyWith(
                        color: AppColors.error,
                      ),
                    ),
                  ],
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: const Text('Batal'),
              ),
              FilledButton(
                onPressed: () async {
                  final text = scoreController.text.trim().replaceAll(',', '.');
                  if (text.isEmpty) {
                    setDialogState(() {
                      dialogError = 'Silakan masukkan skor angka.';
                    });
                    return;
                  }

                  final score = double.tryParse(text);
                  if (score == null ||
                      !AcademicCalculator.isValidScore(score)) {
                    setDialogState(() {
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
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(
                              'Nilai ${component.name} berhasil disimpan (${score.toStringAsFixed(1)}).',
                            ),
                          ),
                        );
                      }
                    } else {
                      setDialogState(() {
                        dialogError =
                            vm.errorMessage ?? 'Gagal menyimpan nilai.';
                      });
                    }
                  }
                },
                child: const Text('Simpan Nilai'),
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
