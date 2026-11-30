import 'package:arrava_mobile/models/mentor_attendance_model.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('MentorSession', () {
    test('fromJson membaca daftar sesi tanpa token', () {
      final session = MentorSession.fromJson({
        'id': 7,
        'title': 'Absensi Senin',
        'starts_at': '2026-11-25T08:00:00+07:00',
        'expires_at': '2026-11-25T10:00:00+07:00',
        'late_after_minutes': 15,
        'status': 'active',
        'hadir_count': 3,
        'terlambat_count': 1,
      });

      expect(session.id, 7);
      expect(session.title, 'Absensi Senin');
      expect(session.startsAt.hour, 8);
      expect(session.expiresAt.hour, 10);
      expect(session.lateAfterMinutes, 15);
      expect(session.isActive, isTrue);
      expect(session.statusLabel, 'Aktif');
      expect(session.presentCount, 3);
      expect(session.lateCount, 1);
      expect(session.token, isNull);
      expect(session.checkInUrl, isNull);
    });

    test('fromJson membaca detail admin dengan token dan tautan', () {
      final session = MentorSession.fromJson({
        'id': 1,
        'title': 'X',
        'starts_at': '2026-11-25T08:00:00+07:00',
        'expires_at': '2026-11-25T09:00:00+07:00',
        'status': 'closed',
        'token': 'T' * 64,
        'check_in_url': 'https://arrava.my.id/attendance/check-in?token=abc',
      });

      expect(session.lateAfterMinutes, isNull);
      expect(session.isClosed, isTrue);
      expect(session.statusLabel, 'Ditutup');
      expect(session.token, hasLength(64));
      expect(session.checkInUrl, contains('token=abc'));
    });

    test('status expired diberi label Berakhir', () {
      final session = MentorSession.fromJson({
        'id': 2,
        'title': 'Y',
        'starts_at': '2026-11-25T08:00:00+07:00',
        'expires_at': '2026-11-25T09:00:00+07:00',
        'status': 'expired',
      });
      expect(session.isActive, isFalse);
      expect(session.statusLabel, 'Berakhir');
    });
  });

  group('MentorReport', () {
    test('fromJson membaca ringkasan, yang sudah dan belum check-in', () {
      final report = MentorReport.fromJson({
        'sesi': {
          'id': 3,
          'title': 'Rekap',
          'starts_at': '2026-11-25T08:00:00+07:00',
          'expires_at': '2026-11-25T09:00:00+07:00',
          'status': 'active',
        },
        'ringkasan': {'hadir': 1, 'terlambat': 1, 'belum': 2},
        'records': [
          {
            'user_id': 5,
            'nama': 'Guru A',
            'status': 'hadir',
            'checked_in_at': '2026-11-25T08:05:00+07:00',
          },
          {
            'user_id': 6,
            'nama': 'Guru B',
            'status': 'terlambat',
            'checked_in_at': '2026-11-25T08:40:00+07:00',
          },
        ],
        'belum': [
          {'user_id': 7, 'nama': 'Guru C'},
          {'user_id': 8, 'nama': 'Guru D'},
        ],
      });

      expect(report.presentCount, 1);
      expect(report.lateCount, 1);
      expect(report.notYetCount, 2);
      expect(report.records.map((r) => r.name), ['Guru A', 'Guru B']);
      expect(report.records.first.isLate, isFalse);
      expect(report.records.last.isLate, isTrue);
      expect(report.records.last.checkedInAt!.minute, 40);
      expect(report.absentees.map((a) => a.name), ['Guru C', 'Guru D']);
    });

    test('fromJson menolak respons tanpa data sesi', () {
      expect(() => MentorReport.fromJson({}), throwsFormatException);
    });
  });

  group('MentorCheckInResult & MyMentorRecord', () {
    test('status terlambat dikenali', () {
      final result = MentorCheckInResult.fromJson({
        'status': 'terlambat',
        'message': 'Check-in berhasil. Status: Terlambat pada pukul 08:40.',
        'checked_in_at': '2026-11-25T08:40:00+07:00',
      });
      expect(result.isLate, isTrue);
      expect(result.message, contains('Terlambat'));
      expect(result.checkedInAt!.hour, 8);
    });

    test('riwayat saya membaca judul, status, dan waktu', () {
      final record = MyMentorRecord.fromJson({
        'title': 'Absensi Senin',
        'status': 'hadir',
        'checked_in_at': '2026-11-25T08:05:00+07:00',
      });
      expect(record.title, 'Absensi Senin');
      expect(record.isLate, isFalse);
    });
  });

  group('extractMentorToken', () {
    final token = 'A' * 64;

    test('mengambil token dari tautan QR', () {
      expect(
        extractMentorToken(
          'https://arrava.my.id/attendance/check-in?token=$token',
        ),
        token,
      );
    });

    test('token murni dikembalikan apa adanya (dipangkas)', () {
      expect(extractMentorToken('  $token  '), token);
    });

    test(
      'tautan tanpa token dikembalikan sebagai teks agar ditolak server',
      () {
        const url = 'https://contoh.com/halaman';
        expect(extractMentorToken(url), url);
      },
    );
  });
}
