import 'package:arrava_mobile/core/constants/api_constants.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('Endpoint presensi, absensi mentor, dan kelas', () {
    test('riwayat presensi', () {
      expect(ApiConstants.attendanceHistory, '/sesi-riwayat');
    });

    test('absensi mentor (admin)', () {
      expect(ApiConstants.mentorSessions, '/attendance/sessions');
      expect(ApiConstants.mentorSession(5), '/attendance/sessions/5');
      expect(
        ApiConstants.mentorSessionReport(5),
        '/attendance/sessions/5/report',
      );
      expect(
        ApiConstants.mentorSessionClose(5),
        '/attendance/sessions/5/close',
      );
    });

    test('absensi mentor (guru)', () {
      expect(ApiConstants.mentorCheckIn, '/attendance/check-in');
      expect(ApiConstants.mentorMyRecords, '/attendance/my-records');
    });

    test('kelas berjadwal (admin)', () {
      expect(ApiConstants.classes, '/kelas');
      expect(ApiConstants.classOptions, '/kelas/options');
      expect(ApiConstants.classById(3), '/kelas/3');
      expect(ApiConstants.classTeachers(3), '/kelas/3/guru');
      expect(ApiConstants.classTeacher(3, 9), '/kelas/3/guru/9');
    });
  });
}
