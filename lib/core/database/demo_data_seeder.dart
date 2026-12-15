import 'package:sqflite/sqflite.dart';

import '../settings/settings_repository.dart';
import '../utils/clock.dart';
import 'base_data_seeder.dart';
import 'database_schema.dart';

/// Seeder data contoh fiktif untuk mode "Coba dengan data contoh" (dipakai di F03).
///
/// Tidak pernah dipanggil otomatis saat instalasi baru; hanya dipanggil secara
/// eksplisit oleh pengguna. Seluruh identitas (nama, NIM, email, mata kuliah)
/// bersifat fiktif dan aman untuk repositori publik.
abstract final class DemoDataSeeder {
  /// Mengisi database dengan data akademik contoh fiktif dalam satu transaksi atomik.
  static Future<void> seed(
    Database db, {
    Clock clock = const SystemClock(),
  }) async {
    final nowDate = clock.now();
    final nowIso = nowDate.toUtc().toIso8601String();

    await db.transaction((txn) async {
      final scaleId = await BaseDataSeeder.ensureDefaultGradingScale(
        txn,
        now: nowDate,
      );
      await BaseDataSeeder.ensureDefaultTaskCategories(txn, now: nowDate);

      final catRows = await txn.query(DatabaseSchema.tableTaskCategories);
      final categoryIdByName = <String, int>{
        for (final row in catRows)
          (row['name'] as String).toLowerCase(): row['id'] as int,
      };

      // 1. Profil contoh fiktif
      await txn.insert(DatabaseSchema.tableStudentProfiles, {
        'full_name': 'Mahasiswa Demo',
        'nickname': 'Mahasiswa',
        'student_number': 'DEMO-001',
        'email': 'mahasiswa.demo@kampus.example.ac.id',
        'avatar_color': null,
        'study_program': 'S1 Sistem Informasi',
        'institution_name': 'Universitas Contoh',
        'created_at': nowIso,
        'updated_at': nowIso,
      });

      // 2. Periode semester (3 semester selesai + 1 semester aktif)
      final term1Id = await txn.insert(DatabaseSchema.tableAcademicTerms, {
        'academic_year': '2024/2025',
        'semester_name': 'Semester 1 (Ganjil)',
        'semester_number': 1,
        'start_date': '2024-09-01',
        'end_date': '2025-01-31',
        'grading_scale_id': scaleId,
        'is_active': 0,
        'created_at': nowIso,
        'updated_at': nowIso,
      });
      final term2Id = await txn.insert(DatabaseSchema.tableAcademicTerms, {
        'academic_year': '2024/2025',
        'semester_name': 'Semester 2 (Genap)',
        'semester_number': 2,
        'start_date': '2025-02-01',
        'end_date': '2025-06-30',
        'grading_scale_id': scaleId,
        'is_active': 0,
        'created_at': nowIso,
        'updated_at': nowIso,
      });
      final term3Id = await txn.insert(DatabaseSchema.tableAcademicTerms, {
        'academic_year': '2025/2026',
        'semester_name': 'Semester 3 (Ganjil)',
        'semester_number': 3,
        'start_date': '2025-09-01',
        'end_date': '2026-01-31',
        'grading_scale_id': scaleId,
        'is_active': 0,
        'created_at': nowIso,
        'updated_at': nowIso,
      });
      final activeTermId = await txn.insert(DatabaseSchema.tableAcademicTerms, {
        'academic_year': '2025/2026',
        'semester_name': 'Semester 4 (Genap)',
        'semester_number': 4,
        'start_date': '2026-02-01',
        'end_date': '2026-06-30',
        'grading_scale_id': scaleId,
        'is_active': 1,
        'created_at': nowIso,
        'updated_at': nowIso,
      });

      Future<void> seedHistoricalTerm(
        int termId,
        List<Map<String, Object>> courses,
      ) async {
        for (final c in courses) {
          final courseId = await txn.insert(DatabaseSchema.tableCourses, {
            'academic_term_id': termId,
            'course_code': c['code'],
            'course_name': c['name'],
            'credits': c['sks'],
            'lecturer_name': c['lecturer'],
            'created_at': nowIso,
            'updated_at': nowIso,
          });
          final compId = await txn.insert(
            DatabaseSchema.tableAssessmentComponents,
            {
              'course_id': courseId,
              'component_name': 'Nilai Akhir',
              'weight_percentage': 100.0,
              'is_required': 1,
              'sort_order': 0,
              'created_at': nowIso,
              'updated_at': nowIso,
            },
          );
          await txn.insert(DatabaseSchema.tableAssessmentScores, {
            'assessment_component_id': compId,
            'score': c['score'],
            'graded_at': nowIso,
            'notes': 'Nilai akhir semester selesai',
          });
        }
      }

      await seedHistoricalTerm(term1Id, const [
        {
          'code': 'SI1101',
          'name': 'Dasar Sistem Informasi',
          'sks': 3,
          'lecturer': 'Dr. Hendra Wijaya, M.Kom.',
          'score': 88.0,
        },
        {
          'code': 'SI1102',
          'name': 'Algoritma & Pemrograman',
          'sks': 4,
          'lecturer': 'Siti Rahmawati, M.T.',
          'score': 82.0,
        },
        {
          'code': 'MA1101',
          'name': 'Matematika Diskrit',
          'sks': 3,
          'lecturer': 'Dr. Agus Pratama, M.Sc.',
          'score': 86.0,
        },
        {
          'code': 'SI1103',
          'name': 'Pengantar Bisnis & Manajemen',
          'sks': 3,
          'lecturer': 'Rina Marlina, S.E., M.M.',
          'score': 78.0,
        },
        {
          'code': 'KU1101',
          'name': 'Bahasa Indonesia',
          'sks': 2,
          'lecturer': 'Dewi Lestari, M.Pd.',
          'score': 85.0,
        },
        {
          'code': 'KU1102',
          'name': 'Bahasa Inggris',
          'sks': 2,
          'lecturer': 'Robertus Budi, M.Hum.',
          'score': 82.0,
        },
        {
          'code': 'KU1103',
          'name': 'Pendidikan Agama',
          'sks': 2,
          'lecturer': 'H. Ahmad Fauzi, M.Ag.',
          'score': 80.0,
        },
      ]);

      await seedHistoricalTerm(term2Id, const [
        {
          'code': 'SI1201',
          'name': 'Struktur Data & Algoritma',
          'sks': 4,
          'lecturer': 'Dr. Hendra Wijaya, M.Kom.',
          'score': 86.0,
        },
        {
          'code': 'SI1202',
          'name': 'Basis Data Dasar',
          'sks': 4,
          'lecturer': 'Siti Rahmawati, M.T.',
          'score': 83.0,
        },
        {
          'code': 'SI1203',
          'name': 'Sistem Informasi Manajemen',
          'sks': 3,
          'lecturer': 'Rina Marlina, S.E., M.M.',
          'score': 88.0,
        },
        {
          'code': 'MA1201',
          'name': 'Aljabar Linear',
          'sks': 3,
          'lecturer': 'Dr. Agus Pratama, M.Sc.',
          'score': 77.0,
        },
        {
          'code': 'MA1202',
          'name': 'Statistika Terapan',
          'sks': 3,
          'lecturer': 'Dr. Joko Susilo, M.Stat.',
          'score': 81.0,
        },
        {
          'code': 'KU1201',
          'name': 'Pendidikan Kewarganegaraan',
          'sks': 2,
          'lecturer': 'Dewi Lestari, M.Pd.',
          'score': 85.0,
        },
        {
          'code': 'KU1202',
          'name': 'Komunikasi Interpersonal',
          'sks': 2,
          'lecturer': 'Robertus Budi, M.Hum.',
          'score': 82.0,
        },
      ]);

      await seedHistoricalTerm(term3Id, const [
        {
          'code': 'SI2301',
          'name': 'Pemrograman Berorientasi Objek',
          'sks': 4,
          'lecturer': 'Dr. Hendra Wijaya, M.Kom.',
          'score': 87.0,
        },
        {
          'code': 'SI2302',
          'name': 'Analisis & Perancangan SI',
          'sks': 4,
          'lecturer': 'Rina Marlina, S.E., M.M.',
          'score': 86.0,
        },
        {
          'code': 'SI2303',
          'name': 'Basis Data Lanjutan',
          'sks': 3,
          'lecturer': 'Siti Rahmawati, M.T.',
          'score': 82.0,
        },
        {
          'code': 'SI2304',
          'name': 'Jaringan Komputer',
          'sks': 3,
          'lecturer': 'Ir. Bambang Tri, M.T.',
          'score': 78.0,
        },
        {
          'code': 'SI2305',
          'name': 'Arsitektur Perusahaan',
          'sks': 2,
          'lecturer': 'Dr. Agus Pratama, M.Sc.',
          'score': 85.0,
        },
        {
          'code': 'KU2301',
          'name': 'Etika Profesi Sistem Informasi',
          'sks': 2,
          'lecturer': 'Dewi Lestari, M.Pd.',
          'score': 84.0,
        },
        {
          'code': 'KU2302',
          'name': 'Technopreneurship',
          'sks': 2,
          'lecturer': 'H. Ahmad Fauzi, M.Ag.',
          'score': 82.0,
        },
      ]);

      // 3. Mata kuliah semester aktif
      const activeCourses = [
        {
          'code': 'IF2401',
          'name': 'Pemrograman Mobile',
          'sks': 3,
          'lecturer': 'Dr. Hendra Wijaya, M.Kom.',
          'weekday': 1,
          'start': '08:00',
          'end': '10:30',
          'room': 'Lab Komputasi 2',
          'session_type': 'lab',
          'components': [
            {'name': 'Tugas & Praktikum', 'weight': 30.0, 'score': 88.0},
            {'name': 'Kuis', 'weight': 10.0, 'score': 84.0},
            {'name': 'UTS', 'weight': 25.0, 'score': 86.0},
            {'name': 'Proyek UAS', 'weight': 35.0, 'score': null},
          ],
        },
        {
          'code': 'IF2402',
          'name': 'Basis Data Lanjut',
          'sks': 3,
          'lecturer': 'Siti Rahmawati, M.T.',
          'weekday': 1,
          'start': '13:00',
          'end': '15:30',
          'room': 'Ruang R-304',
          'session_type': 'lecture',
          'components': [
            {'name': 'Tugas Terstruktur', 'weight': 25.0, 'score': 82.0},
            {'name': 'Praktikum SQL', 'weight': 20.0, 'score': 90.0},
            {'name': 'UTS', 'weight': 25.0, 'score': 79.0},
            {'name': 'UAS', 'weight': 30.0, 'score': null},
          ],
        },
        {
          'code': 'IF2403',
          'name': 'Rekayasa Perangkat Lunak',
          'sks': 3,
          'lecturer': 'Budi Santoso, M.Sc.',
          'weekday': 2,
          'start': '09:30',
          'end': '12:00',
          'room': 'Ruang R-201',
          'session_type': 'lecture',
          'components': [
            {'name': 'Studi Kasus', 'weight': 20.0, 'score': 91.0},
            {'name': 'Presentasi Desain', 'weight': 20.0, 'score': 87.0},
            {'name': 'UTS', 'weight': 25.0, 'score': 85.0},
            {'name': 'UAS & Dokumen SRS', 'weight': 35.0, 'score': null},
          ],
        },
        {
          'code': 'IF2404',
          'name': 'Jaringan Komputer',
          'sks': 3,
          'lecturer': 'Arif Nugroho, M.Eng.',
          'weekday': 3,
          'start': '08:00',
          'end': '10:30',
          'room': 'Lab Jaringan',
          'session_type': 'lab',
          'components': [
            {'name': 'Praktikum Topologi', 'weight': 30.0, 'score': 80.0},
            {'name': 'UTS', 'weight': 30.0, 'score': 76.0},
            {'name': 'UAS', 'weight': 40.0, 'score': null},
          ],
        },
        {
          'code': 'IF2405',
          'name': 'Interaksi Manusia dan Komputer',
          'sks': 3,
          'lecturer': 'Dina Kusuma, M.Ds.',
          'weekday': 4,
          'start': '10:00',
          'end': '12:30',
          'room': 'Ruang Studio UX',
          'session_type': 'lecture',
          'components': [
            {'name': 'Evaluasi Heuristik', 'weight': 25.0, 'score': 92.0},
            {'name': 'Prototipe Figma', 'weight': 35.0, 'score': 89.0},
            {'name': 'UTS', 'weight': 20.0, 'score': 86.0},
            {'name': 'Uji Kebergunaan Akhir', 'weight': 20.0, 'score': 90.0},
          ],
        },
        {
          'code': 'IF2406',
          'name': 'Statistika dan Probabilitas',
          'sks': 3,
          'lecturer': 'Prof. Bambang Suryadi',
          'weekday': 4,
          'start': '14:00',
          'end': '16:30',
          'room': 'Ruang R-105',
          'session_type': 'lecture',
          'components': [
            {'name': 'Latihan Mingguan', 'weight': 20.0, 'score': 78.0},
            {'name': 'UTS', 'weight': 35.0, 'score': 74.0},
            {'name': 'UAS', 'weight': 45.0, 'score': null},
          ],
        },
        {
          'code': 'KU2407',
          'name': 'Kewirausahaan Digital',
          'sks': 2,
          'lecturer': 'Rina Lestari, M.B.A.',
          'weekday': 5,
          'start': '09:00',
          'end': '10:40',
          'room': 'Ruang Seminar B',
          'session_type': 'tutorial',
          'components': [
            {'name': 'Pitch Deck', 'weight': 40.0, 'score': 88.0},
            {'name': 'Validasi Pasar', 'weight': 30.0, 'score': 85.0},
            {'name': 'Demo Produk Akhir', 'weight': 30.0, 'score': null},
          ],
        },
      ];

      final courseIdMap = <String, int>{};
      for (final c in activeCourses) {
        final courseId = await txn.insert(DatabaseSchema.tableCourses, {
          'academic_term_id': activeTermId,
          'course_code': c['code'],
          'course_name': c['name'],
          'credits': c['sks'],
          'lecturer_name': c['lecturer'],
          'created_at': nowIso,
          'updated_at': nowIso,
        });
        courseIdMap[c['code']! as String] = courseId;

        await txn.insert(DatabaseSchema.tableClassSchedules, {
          'course_id': courseId,
          'weekday': c['weekday'],
          'start_time': c['start'],
          'end_time': c['end'],
          'classroom': c['room'],
          'session_type': c['session_type'],
          'created_at': nowIso,
          'updated_at': nowIso,
        });

        final comps = c['components']! as List<Map<String, Object?>>;
        var sortOrder = 1;
        for (final comp in comps) {
          final compId = await txn.insert(
            DatabaseSchema.tableAssessmentComponents,
            {
              'course_id': courseId,
              'component_name': comp['name'],
              'weight_percentage': comp['weight'],
              'is_required': 1,
              'sort_order': sortOrder++,
              'created_at': nowIso,
              'updated_at': nowIso,
            },
          );
          if (comp['score'] != null) {
            await txn.insert(DatabaseSchema.tableAssessmentScores, {
              'assessment_component_id': compId,
              'score': (comp['score']! as num).toDouble(),
              'graded_at': nowIso,
              'notes': 'Penilaian awal semester',
            });
          }
        }
      }

      // 4. Tugas contoh (relatif terhadap hari ini, tersimpan dalam ISO-8601 UTC)
      final baseDate = DateTime(
        nowDate.year,
        nowDate.month,
        nowDate.day,
        23,
        59,
      );
      final tugasCatId = categoryIdByName['tugas'];
      final praktikumCatId = categoryIdByName['praktikum'];
      final proyekCatId = categoryIdByName['proyek'];

      final assignmentsData = <Map<String, Object?>>[
        {
          'courseCode': 'IF2401',
          'categoryId': proyekCatId,
          'title': 'Implementasi Navigasi & State Provider',
          'description':
              'Pastikan struktur MVVM bersih dan lolos flutter analyze.',
          'due': baseDate.add(const Duration(days: 1)),
          'priority': 'high',
          'status': 'open',
          'completed_at': null,
        },
        {
          'courseCode': 'IF2402',
          'categoryId': praktikumCatId,
          'title': 'Optimasi Query Indeks & Normalisasi BCNF',
          'description':
              'Lampirkan hasil EXPLAIN QUERY PLAN sebelum dan sesudah indeks.',
          'due': baseDate.subtract(const Duration(days: 1)),
          'priority': 'high',
          'status': 'open',
          'completed_at': null,
        },
        {
          'courseCode': 'IF2403',
          'categoryId': tugasCatId,
          'title': 'Review Dokumen SRS & Use Case Diagram',
          'description':
              'Fokus pada spesifikasi kebutuhan fungsional dan non-fungsional.',
          'due': baseDate.add(const Duration(days: 3)),
          'priority': 'medium',
          'status': 'open',
          'completed_at': null,
        },
        {
          'courseCode': 'IF2404',
          'categoryId': praktikumCatId,
          'title': 'Simulasi Subnetting & Routing Statis',
          'description': 'Kumpulkan berkas topologi dan tabel routing.',
          'due': baseDate.add(const Duration(days: 5)),
          'priority': 'medium',
          'status': 'open',
          'completed_at': null,
        },
        {
          'courseCode': 'IF2405',
          'categoryId': tugasCatId,
          'title': 'Laporan Evaluasi Heuristik Antarmuka',
          'description': 'Sudah dikumpulkan melalui portal akademik.',
          'due': baseDate.subtract(const Duration(days: 3)),
          'priority': 'low',
          'status': 'completed',
          'completed_at': baseDate
              .subtract(const Duration(days: 3))
              .toUtc()
              .toIso8601String(),
        },
        {
          'courseCode': 'IF2406',
          'categoryId': tugasCatId,
          'title': 'Analisis Distribusi Normal & Uji Hipotesis',
          'description':
              'Kerjakan soal nomor 1 sampai 5 dengan langkah perhitungan.',
          'due': baseDate.add(const Duration(days: 7)),
          'priority': 'low',
          'status': 'open',
          'completed_at': null,
        },
      ];

      for (final a in assignmentsData) {
        final code = a['courseCode'] as String?;
        final courseId = code != null ? courseIdMap[code] : null;
        await txn.insert(DatabaseSchema.tableAssignments, {
          'course_id': courseId,
          'category_id': a['categoryId'],
          'title': a['title'],
          'description': a['description'],
          'due_at': (a['due']! as DateTime).toUtc().toIso8601String(),
          'priority': a['priority'],
          'status': a['status'],
          'completed_at': a['completed_at'],
          'created_at': nowIso,
          'updated_at': nowIso,
        });
      }

      // 5. Tandai status data contoh & onboarding selesai
      for (final entry in {
        SettingsKeys.demoDataLoaded: 'true',
        SettingsKeys.onboardingCompleted: 'true',
      }.entries) {
        await txn.insert(DatabaseSchema.tableAppPreferences, {
          'preference_key': entry.key,
          'preference_value': entry.value,
          'updated_at': nowIso,
        }, conflictAlgorithm: ConflictAlgorithm.replace);
      }
    });
  }
}
