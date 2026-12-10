import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:ruangrencana/app/app.dart';
import 'package:ruangrencana/core/database/app_database.dart';
import 'package:ruangrencana/core/database/database_seeder.dart';
import 'package:ruangrencana/features/academic/grades/data/repositories/academic_repository.dart';
import 'package:ruangrencana/features/courses/data/repositories/course_repository.dart';
import 'package:ruangrencana/features/dashboard/data/repositories/dashboard_repository.dart';
import 'package:ruangrencana/features/profile/data/repositories/profile_repository.dart';
import 'package:ruangrencana/features/schedule/data/repositories/schedule_repository.dart';
import 'package:ruangrencana/features/tasks/data/repositories/task_repository.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  setUpAll(() {
    sqfliteFfiInit();
  });

  group('DashboardView Responsif', () {
    late Directory tempDir;
    late AppDatabase appDb;
    late CourseRepository courseRepo;
    late ScheduleRepository schedRepo;
    late TaskRepository taskRepo;
    late ProfileRepository profileRepo;
    late AcademicRepository academicRepo;
    late DashboardRepository dashboardRepo;

    setUp(() async {
      tempDir = await Directory.systemTemp.createTemp('dashboard_resp_test_');
      final dbPath = '${tempDir.path}${Platform.pathSeparator}test.db';
      appDb = AppDatabase(databaseFactory: databaseFactoryFfi);
      final db = await appDb.open(customPath: dbPath);
      await DatabaseSeeder.seedIfNeeded(db);

      courseRepo = SqliteCourseRepository(appDatabase: appDb);
      schedRepo = SqliteScheduleRepository(appDatabase: appDb);
      taskRepo = SqliteTaskRepository(appDatabase: appDb);
      profileRepo = SqliteProfileRepository(appDatabase: appDb);
      academicRepo = SqliteAcademicRepository(
        appDatabase: appDb,
        courseRepository: courseRepo,
      );

      await courseRepo.load();
      await schedRepo.load();
      await taskRepo.load();
      await profileRepo.load();
      await academicRepo.load();

      dashboardRepo = DefaultDashboardRepository(
        profileRepository: profileRepo,
        scheduleRepository: schedRepo,
        taskRepository: taskRepo,
        academicRepository: academicRepo,
      );
    });

    tearDown(() async {
      await appDb.close();
      if (await tempDir.exists()) {
        await tempDir.delete(recursive: true);
      }
    });

    const sizes = [Size(320, 640), Size(393, 852), Size(852, 393)];
    const scales = [1.0, 1.3, 2.0];

    for (final size in sizes) {
      for (final scale in scales) {
        testWidgets(
          'Beranda bebas overflow pada ${size.width.toInt()}x${size.height.toInt()} skala teks $scale',
          (tester) async {
            tester.view.physicalSize = size;
            tester.view.devicePixelRatio = 1.0;
            tester.platformDispatcher.textScaleFactorTestValue = scale;
            addTearDown(tester.view.resetPhysicalSize);
            addTearDown(tester.view.resetDevicePixelRatio);
            addTearDown(
              tester.platformDispatcher.clearTextScaleFactorTestValue,
            );

            await tester.pumpWidget(
              RuangRencanaApp(
                initialLocation: '/beranda',
                appDatabase: appDb,
                courseRepository: courseRepo,
                scheduleRepository: schedRepo,
                taskRepository: taskRepo,
                profileRepository: profileRepo,
                academicRepository: academicRepo,
                dashboardRepository: dashboardRepo,
              ),
            );
            await tester.pumpAndSettle();

            // Pastikan tidak ada RenderFlex overflow atau exception lain.
            expect(tester.takeException(), isNull);

            // Teks penting harus ada.
            expect(find.text('IPS Sementara'), findsOneWidget);
            expect(find.text('IPK Kumulatif'), findsOneWidget);
            expect(find.text('SKS Aktif'), findsOneWidget);
            expect(find.byTooltip('Buka Profil'), findsOneWidget);

            // Pada 393x852 skala 1.0, kartu ringkasan tetap sejajar 1 baris.
            if (size == const Size(393, 852) && scale == 1.0) {
              final ipsTop = tester.getTopLeft(find.text('IPS Sementara')).dy;
              final ipkTop = tester.getTopLeft(find.text('IPK Kumulatif')).dy;
              final sksTop = tester.getTopLeft(find.text('SKS Aktif')).dy;
              expect(ipsTop, ipkTop);
              expect(ipkTop, sksTop);
            }

            // Pada ruang sempit (320x640) atau skala besar (2.0), kartu turun ke baris baru.
            if (size == const Size(320, 640) || scale == 2.0) {
              final ipsTop = tester.getTopLeft(find.text('IPS Sementara')).dy;
              final sksFinder = find.text('SKS Aktif');
              await tester.scrollUntilVisible(
                sksFinder,
                100,
                scrollable: find.byType(Scrollable).first,
              );
              final sksTop = tester.getTopLeft(sksFinder).dy;
              expect(sksTop, greaterThan(ipsTop));
            }

            // Tombol aksi cepat harus bisa dijangkau setelah scroll.
            for (final label in [
              'Tambah Tugas',
              'Simulasi Nilai',
              'Lihat Jadwal',
            ]) {
              final finder = find.text(label);
              await tester.scrollUntilVisible(
                finder,
                150,
                scrollable: find.byType(Scrollable).first,
              );
              expect(finder, findsOneWidget);
              await tester.pumpAndSettle();
              expect(tester.takeException(), isNull);
            }
          },
        );
      }
    }
  });
}
