import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:arrava_mobile/admin/attendance/attendance_recap_page.dart';
import 'package:arrava_mobile/models/attendance_recap_model.dart';
import 'package:arrava_mobile/services/attendance_service.dart';

class _FakeAttendanceRecapGateway implements AttendanceRecapGateway {
  AttendanceRecap recap;
  bool throwOnFetch = false;
  int saveStudentCalls = 0;
  StudentAttendanceInput? lastStudentInput;
  int saveQuizCalls = 0;
  DailyQuizConfigInput? lastQuizInput;

  _FakeAttendanceRecapGateway(this.recap);

  @override
  Future<AttendanceRecap> fetchSessionRecap(String sessionId) async {
    if (throwOnFetch) {
      throw Exception('Gagal memuat rekap');
    }
    return recap;
  }

  @override
  Future<void> saveStudentAttendance({
    required String sessionId,
    required String studentId,
    required StudentAttendanceInput input,
  }) async {
    saveStudentCalls++;
    lastStudentInput = input;
  }

  @override
  Future<void> saveDailyQuizConfig({
    required String sessionId,
    required DailyQuizConfigInput input,
  }) async {
    saveQuizCalls++;
    lastQuizInput = input;
  }
}

void main() {
  testWidgets('AttendanceRecapPage merender rekap dan menyimpan penilaian siswa dalam satu panggilan',
      (tester) async {
    final gateway = _FakeAttendanceRecapGateway(
      AttendanceRecap.fromJson({
        'sesi': {
          'kode_sesi': 'SESI-1',
          'judul_sesi': 'Fisika Dasar',
          'kode_kuis': 'KUIS-1',
          'judul_kuis': 'Quiz Gerak',
          'bobot_kuis': 30,
        },
        'ringkasan': {
          'hadir': 1,
          'terlambat': 0,
          'tidak_hadir': 1,
          'total': 2,
        },
        'quiz_opsi': [
          {'kode_kuis': 'KUIS-1', 'judul_kuis': 'Quiz Gerak'},
        ],
        'siswa': [
          {
            'id_siswa': 'S-1',
            'nama': 'Alya Putri',
            'nisn': '1001',
            'status': 'hadir',
            'waktu_scan': '08:05',
            'nilai_presensi': 85,
            'nilai_kuis': 80,
            'nilai_harian_final': 83.5,
            'status_bintang': true,
          },
          {
            'id_siswa': 'S-2',
            'nama': 'Bima Pratama',
            'status': 'tidak_hadir',
          },
        ],
      }),
    );

    await tester.pumpWidget(
      MaterialApp(
        home: AttendanceRecapPage(
          sessionId: 'SESI-1',
          sessionTitle: 'Fisika Dasar',
          className: 'Kelas 7A',
          jenjang: 'SMP',
          gateway: gateway,
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Quiz Gerak • Bobot 30% Quiz / 70% Manual'), findsOneWidget);
    expect(find.text('Manual: 85'), findsOneWidget);
    expect(find.text('Quiz: 80'), findsOneWidget);
    expect(find.text('Akhir: 83.5'), findsOneWidget);
    expect(find.text('Alya Putri'), findsOneWidget);
    expect(find.text('Bima Pratama'), findsOneWidget);

    await tester.tap(find.text('Alya Putri'));
    await tester.pumpAndSettle();

    expect(find.text('Status & Penilaian Harian'), findsOneWidget);
    await tester.tap(find.text('Simpan'));
    await tester.pumpAndSettle();

    expect(gateway.saveStudentCalls, 1);
    expect(gateway.lastStudentInput?.status, 'hadir');
    expect(gateway.lastStudentInput?.nilai, 85);
    expect(gateway.lastStudentInput?.isStar, isTrue);

    await tester.tap(find.text('Ubah'));
    await tester.pumpAndSettle();

    expect(find.text('Quiz Harian Sesi'), findsOneWidget);
    await tester.tap(find.text('Simpan Konfigurasi'));
    await tester.pumpAndSettle();

    expect(gateway.saveQuizCalls, 1);
    expect(gateway.lastQuizInput?.kodeKuis, 'KUIS-1');
    expect(gateway.lastQuizInput?.bobotKuis, 30);

    await tester.tap(find.text('Hadir (1)'));
    await tester.pumpAndSettle();
    expect(find.text('Alya Putri'), findsOneWidget);
    expect(find.text('Bima Pratama'), findsNothing);

    await tester.tap(find.text('Tidak hadir (1)'));
    await tester.pumpAndSettle();
    expect(find.text('Alya Putri'), findsNothing);
    expect(find.text('Bima Pratama'), findsOneWidget);
  });

  testWidgets('AttendanceRecapPage menampilkan error dan mendukung coba lagi',
      (tester) async {
    final gateway = _FakeAttendanceRecapGateway(
      AttendanceRecap.fromJson({
        'sesi': {'kode_sesi': 'SESI-1', 'judul_sesi': 'Fisika Dasar'},
        'ringkasan': {'hadir': 0, 'terlambat': 0, 'tidak_hadir': 0, 'total': 0},
        'quiz_opsi': [],
        'siswa': [],
      }),
    )..throwOnFetch = true;

    await tester.pumpWidget(
      MaterialApp(
        home: AttendanceRecapPage(
          sessionId: 'SESI-1',
          sessionTitle: 'Fisika Dasar',
          className: 'Kelas 7A',
          jenjang: 'SMP',
          gateway: gateway,
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Gagal memuat rekap'), findsOneWidget);
    expect(find.text('Coba lagi'), findsOneWidget);

    gateway.throwOnFetch = false;
    await tester.tap(find.text('Coba lagi'));
    await tester.pumpAndSettle();

    expect(find.text('Gagal memuat rekap'), findsNothing);
    expect(find.text('Tidak ada siswa pada kategori ini.'), findsOneWidget);
  });
}
