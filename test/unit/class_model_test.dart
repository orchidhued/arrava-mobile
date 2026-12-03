import 'package:arrava_mobile/models/class_model.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('ClassItem response parsing', () {
    test('reads level, description, closing time, and teacher details', () {
      final item = ClassItem.fromJson({
        'kode_kelas': 'KEL-0004',
        'nama_kelas': 'Kelas X - Matematika',
        'kode_jenjang': 'JNJ-SMP',
        'jenjang': 'SMP',
        'kode_tingkat_kelas': 'KLS-08',
        'tingkat_kelas': 'Kelas 8',
        'tahun_ajaran': '2026/2027',
        'deskripsi_kelas': 'Persiapan ujian',
        'status_aktif': 1,
        'hari_jadwal': [1, 3],
        'berlaku_dari': '2026-11-01',
        'berlaku_sampai': '2026-12-31',
        'jam_batas': '08:15:00',
        'jam_tutup_presensi': '09:30:00',
        'jadwal': 'Senin, Rabu',
        'aktif_hari_ini': true,
        'peserta': 12,
        'guru': [
          {'id_pengguna': 'PGN-0009', 'nama_pengguna': 'Guru Satu'},
        ],
      });

      expect(item.id, 'KEL-0004');
      expect(item.name, 'Kelas X - Matematika');
      expect(item.jenjangId, 'JNJ-SMP');
      expect(item.jenjang, 'SMP');
      expect(item.levelId, 'KLS-08');
      expect(item.levelName, 'Kelas 8');
      expect(item.description, 'Persiapan ujian');
      expect(item.attendanceClosingTime, '09:30:00');
      expect(item.days, [1, 3]);
      expect(item.teachers.single.id, 'PGN-0009');
      expect(item.teachers.single.name, 'Guru Satu');
      expect(item.statusLabel, 'Aktif hari ini');
    });

    test('supports optional fields intentionally cleared by an edit', () {
      final item = ClassItem.fromJson({
        'kode_kelas': 'KEL-0004',
        'nama_kelas': 'Kelas A',
        'kode_jenjang': 'JNJ-SMP',
        'kode_tingkat_kelas': 'KLS-08',
        'status_aktif': false,
        'hari_jadwal': [],
        'guru': [],
        'tahun_ajaran': null,
        'deskripsi_kelas': null,
        'berlaku_dari': null,
        'berlaku_sampai': null,
        'jam_batas': null,
        'jam_tutup_presensi': null,
      });

      expect(item.active, isFalse);
      expect(item.description, isNull);
      expect(item.attendanceClosingTime, isNull);
      expect(item.validFrom, isNull);
      expect(item.validUntil, isNull);
    });
  });

  group('ClassOptions response parsing', () {
    test('reads jenjang, available levels, teachers, and days', () {
      final options = ClassOptions.fromJson({
        'jenjang': [
          {'kode_jenjang': 'JNJ-SD', 'nama': 'SD'},
          {'kode_jenjang': 'JNJ-SMP', 'nama': 'SMP'},
        ],
        'tingkat_kelas': [
          {
            'kode_tingkat_kelas': 'KLS-03',
            'kode_jenjang': 'JNJ-SD',
            'nama_tingkat_kelas': 'Kelas 3',
          },
          {
            'kode_tingkat_kelas': 'KLS-08',
            'kode_jenjang': 'JNJ-SMP',
            'nama_tingkat_kelas': 'Kelas 8',
          },
        ],
        'guru': [
          {'id_pengguna': 'PGN-0005', 'nama_pengguna': 'Guru A'},
        ],
        'hari': [
          {'angka': 1, 'nama': 'Senin'},
          {'angka': 5, 'nama': 'Jumat'},
        ],
      });

      expect(options.jenjang.map((item) => item.name), ['SD', 'SMP']);
      expect(
        options.levels.map((item) => item.jenjangId),
        ['JNJ-SD', 'JNJ-SMP'],
      );
      expect(options.teachers.single.id, 'PGN-0005');
      expect(options.teachers.single.name, 'Guru A');
      expect(options.days.map((item) => item.value), [1, 5]);
    });
  });

  group('ClassPayload request body', () {
    test('includes required create fields and serializes WIB date/time', () {
      final json = ClassPayload(
        name: '  Kelas A  ',
        jenjangId: 'JNJ-SD',
        levelId: 'KLS-03',
        teacherId: 'PGN-0005',
        academicYear: ' 2026/2027 ',
        description: '  Jadwal matematika  ',
        days: const [3, 1],
        validFrom: DateTime(2026, 11, 1),
        lateTime: '08:15',
        attendanceClosingTime: '09:30',
      ).toJson();

      expect(json['nama_kelas'], 'Kelas A');
      expect(json['kode_jenjang'], 'JNJ-SD');
      expect(json['kode_tingkat_kelas'], 'KLS-03');
      expect(json['id_guru'], 'PGN-0005');
      expect(json['tahun_ajaran'], '2026/2027');
      expect(json['deskripsi_kelas'], 'Jadwal matematika');
      expect(json['hari_jadwal'], [1, 3]);
      expect(json['berlaku_dari'], '2026-11-01');
      expect(json['berlaku_sampai'], isNull);
      expect(json['jam_batas'], '08:15');
      expect(json['jam_tutup_presensi'], '09:30');
      expect(json.containsKey('status_aktif'), isFalse);
    });

    test('edit sends existing or explicitly cleared optional values', () {
      final json = ClassPayload(
        name: 'Kelas B',
        jenjangId: 'JNJ-SMP',
        levelId: 'KLS-08',
        academicYear: '',
        description: null,
        active: false,
      ).toJson();

      expect(json['nama_kelas'], 'Kelas B');
      expect(json['kode_jenjang'], 'JNJ-SMP');
      expect(json['kode_tingkat_kelas'], 'KLS-08');
      expect(json.containsKey('id_guru'), isFalse);
      expect(json['tahun_ajaran'], isNull);
      expect(json['deskripsi_kelas'], isNull);
      expect(json.containsKey('hari_jadwal'), isTrue);
      expect(json['berlaku_dari'], isNull);
      expect(json['berlaku_sampai'], isNull);
      expect(json['jam_batas'], isNull);
      expect(json['jam_tutup_presensi'], isNull);
      expect(json['status_aktif'], isFalse);
    });
  });
}
