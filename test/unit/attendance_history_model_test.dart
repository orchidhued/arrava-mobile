import 'package:arrava_mobile/models/attendance_history_model.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('AttendanceHistory', () {
    test('fromJson mengelompokkan sesi per tanggal', () {
      final history = AttendanceHistory.fromJson({
        'rentang': 'bulan',
        'hari': 2,
        'groups': [
          {
            'tanggal': '2026-10-27',
            'label': 'Selasa, 27 Oktober 2026',
            'sesi': [
              {
                'kode_sesi': 'SES-0011',
                'judul_sesi': 'Presensi Selasa',
                'status': 'kedaluwarsa',
                'presensi_count': 8,
                'kelas': {'nama': 'Kelas A', 'jenjang': 'SD'},
              },
              {
                'kode_sesi': 'SES-0012',
                'judul_sesi': 'Presensi Tambahan',
                'status': 'ditutup',
                'presensi_count': 0,
                'kelas': {'nama': 'Kelas B', 'jenjang': null},
              },
            ],
          },
        ],
      });

      expect(history.range, 'bulan');
      expect(history.weekday, 2);
      expect(history.isEmpty, isFalse);
      expect(history.days.single.label, 'Selasa, 27 Oktober 2026');

      final first = history.days.single.sessions.first;
      expect(first.id, 'SES-0011');
      expect(first.className, 'Kelas A');
      expect(first.jenjang, 'SD');
      expect(first.attendanceCount, 8);
      expect(first.statusLabel, 'Kedaluwarsa');

      final second = history.days.single.sessions.last;
      expect(second.statusLabel, 'Ditutup');
      expect(second.jenjang, isNull);
    });

    test('nilai default aman: rentang minggu, semua hari, kosong', () {
      final history = AttendanceHistory.fromJson({'groups': []});
      expect(history.range, 'minggu');
      expect(history.weekday, isNull);
      expect(history.isEmpty, isTrue);
    });

    test('hari di luar 1..7 diabaikan', () {
      expect(AttendanceHistory.fromJson({'hari': 9}).weekday, isNull);
      expect(AttendanceHistory.fromJson({'hari': 0}).weekday, isNull);
    });
  });
}
