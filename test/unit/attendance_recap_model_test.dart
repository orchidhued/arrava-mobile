import 'package:flutter_test/flutter_test.dart';
import 'package:arrava_mobile/models/attendance_recap_model.dart';

void main() {
  group('AttendanceRecap model', () {
    test('fromJson mem-parsing sesi, ringkasan, opsi quiz, dan siswa', () {
      final recap = AttendanceRecap.fromJson({
        'sesi': {
          'kode_sesi': 'SESI-01',
          'judul_sesi': 'Matematika Pagi',
          'kode_kuis': 'KUIS-01',
          'judul_kuis': 'Quiz Pecahan',
          'bobot_kuis': 30,
        },
        'ringkasan': {
          'hadir': 1,
          'terlambat': 1,
          'tidak_hadir': 1,
          'total': 3,
        },
        'quiz_opsi': [
          {
            'kode_kuis': 'KUIS-01',
            'judul_kuis': 'Quiz Pecahan',
            'kode_tipe_kuis': 'KUIS-HARIAN',
          },
        ],
        'siswa': [
          {
            'id_siswa': 'PGN-1',
            'nama': 'Alya Putri',
            'nisn': '12345',
            'status': 'hadir',
            'waktu_scan': '08:00',
            'nilai_presensi': 85,
            'nilai_kuis': 80,
            'nilai_harian_final': 83.5,
            'catatan_penilaian': 'Aktif',
            'status_bintang': true,
          },
          {
            'id_siswa': 'PGN-2',
            'nama': 'Budi',
            'status': 'tidak_hadir',
          },
        ],
      });

      expect(recap.session.hasQuiz, isTrue);
      expect(recap.session.effectiveQuizWeight, 30);
      expect(recap.session.effectiveManualWeight, 70);
      expect(recap.summary.presentCount, 2);
      expect(recap.summary.total, 3);
      expect(recap.quizOptions.length, 1);
      expect(recap.students.length, 2);
      expect(recap.students.first.nilaiHarianFinal, 83.5);
      expect(recap.filteredStudents(AttendanceRecapFilter.present).length, 1);
      expect(recap.filteredStudents(AttendanceRecapFilter.absent).length, 1);
    });

    test('StudentAttendanceInput.validate memvalidasi skor dan status non-hadir', () {
      final valid = StudentAttendanceInput.validate(
        status: 'hadir',
        keteranganRaw: ' Tepat waktu ',
        scoreRaw: '85,5',
        assessmentNoteRaw: ' Bagus ',
        isStar: true,
      );
      expect(valid.error, isNull);
      expect(valid.input?.nilai, 85.5);
      expect(valid.input?.isStar, isTrue);
      expect(valid.input?.catatanPenilaian, 'Bagus');

      final invalid = StudentAttendanceInput.validate(
        status: 'hadir',
        keteranganRaw: '',
        scoreRaw: '120',
        assessmentNoteRaw: '',
        isStar: false,
      );
      expect(invalid.input, isNull);
      expect(invalid.error, isNotNull);

      final nonPresent = StudentAttendanceInput.validate(
        status: 'izin',
        keteranganRaw: 'Sakit flu',
        scoreRaw: '90',
        assessmentNoteRaw: 'Ignored',
        isStar: true,
      );
      expect(nonPresent.error, isNull);
      expect(nonPresent.input?.nilai, isNull);
      expect(nonPresent.input?.catatanPenilaian, isNull);
      expect(nonPresent.input?.isStar, isFalse);
    });

    test('DailyQuizConfigInput.validate memvalidasi bobot quiz', () {
      final cleared = DailyQuizConfigInput.validate(
        kodeKuis: null,
        weightRaw: 'abc',
      );
      expect(cleared.error, isNull);
      expect(cleared.input?.kodeKuis, isNull);
      expect(cleared.input?.bobotKuis, isNull);

      final valid = DailyQuizConfigInput.validate(
        kodeKuis: 'KUIS-01',
        weightRaw: '30',
      );
      expect(valid.error, isNull);
      expect(valid.input?.kodeKuis, 'KUIS-01');
      expect(valid.input?.bobotKuis, 30);

      final invalid = DailyQuizConfigInput.validate(
        kodeKuis: 'KUIS-01',
        weightRaw: '150',
      );
      expect(invalid.input, isNull);
      expect(invalid.error, isNotNull);
    });
  });
}
