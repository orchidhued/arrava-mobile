import 'package:arrava_mobile/core/constants/api_constants.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('Endpoint presensi, absensi mentor, dan kelas', () {
    test('riwayat presensi', () {
      expect(ApiConstants.attendanceHistory, '/sesi-riwayat');
    });

    test('absensi mentor (admin)', () {
      expect(ApiConstants.mentorSessions, '/attendance/sessions');
      expect(
        ApiConstants.mentorSession('SES-0005'),
        '/attendance/sessions/SES-0005',
      );
      expect(
        ApiConstants.mentorSessionReport('SES-0005'),
        '/attendance/sessions/SES-0005/report',
      );
      expect(
        ApiConstants.mentorSessionClose('SES-0005'),
        '/attendance/sessions/SES-0005/close',
      );
    });

    test('absensi mentor (guru)', () {
      expect(ApiConstants.mentorCheckIn, '/attendance/check-in');
      expect(ApiConstants.mentorMyRecords, '/attendance/my-records');
    });

    test('kelas berjadwal (admin)', () {
      expect(ApiConstants.classes, '/kelas');
      expect(ApiConstants.classOptions, '/kelas/options');
      expect(ApiConstants.classById('KLS-03'), '/kelas/KLS-03');
      expect(ApiConstants.classTeachers('KLS-03'), '/kelas/KLS-03/guru');
      expect(
        ApiConstants.classTeacher('KLS-03', 'PGN-0009'),
        '/kelas/KLS-03/guru/PGN-0009',
      );
    });
  });
}
