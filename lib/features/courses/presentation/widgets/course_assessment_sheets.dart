import 'package:material_ui/material_ui.dart';

import '../../../../app/theme/app_spacing.dart';
import '../../../../app/theme/app_theme_extensions.dart';
import '../../../../core/utils/academic_calculator.dart';
import '../../../../core/widgets/app_bottom_sheet.dart';
import '../../../../core/widgets/app_snackbar.dart';
import '../../../../core/widgets/motion/app_haptics.dart';
import '../../data/models/course_item.dart';
import '../view_models/course_detail_view_model.dart';

/// Menampilkan bottom sheet tambah/edit komponen penilaian mata kuliah.
Future<void> showAssessmentComponentSheet(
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
                            AppHaptics.light();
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

/// Menampilkan konfirmasi penghapusan komponen penilaian lewat bottom sheet.
Future<void> showDeleteAssessmentComponentSheet(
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

/// Menampilkan bottom sheet pencatatan atau pengubahan skor suatu komponen.
Future<void> showAssessmentScoreSheet(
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
                            AppHaptics.light();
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
