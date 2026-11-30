import 'package:arrava_mobile/models/class_model.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('ClassItem response parsing', () {
    test('reads level, description, closing time, and teacher details', () {
      final item = ClassItem.fromJson({
        'id_kelas': 4,
        'nama': 'Kelas X - Matematika',
        'id_jenjang': 2,
        'jenjang': {'id_jenjang': 2, 'nama': 'SMP'},
        'id_tingkat_kelas': 8,
        'tingkat_kelas': {'id_tingkat_kelas': 8, 'nama': 'Kelas 8'},
        'tahun_ajaran': '2026/2027',
        'deskripsi': 'Persiapan ujian',
        'aktif': 1,
        'hari': [1, 3],
        'berlaku_dari': '2026-11-01',
        'berlaku_sampai': '2026-12-31',
        'jam_batas': '08:15:00',
        'jam_tutup_presensi': '09:30:00',
        'jadwal': 'Senin, Rabu',
        'aktif_hari_ini': true,
        'peserta': 12,
        'guru': [
          {'id_user': 9, 'nama': 'Guru Satu'},
        ],
      });

      expect(item.id, 4);
      expect(item.name, 'Kelas X - Matematika');
      expect(item.jenjangId, 2);
      expect(item.jenjang, 'SMP');
      expect(item.levelId, 8);
      expect(item.levelName, 'Kelas 8');
      expect(item.description, 'Persiapan ujian');
      expect(item.attendanceClosingTime, '09:30:00');
      expect(item.days, [1, 3]);
      expect(item.teachers.single.name, 'Guru Satu');
      expect(item.statusLabel, 'Aktif hari ini');
    });

    test('supports optional fields intentionally cleared by an edit', () {
      final item = ClassItem.fromJson({
        'id_kelas': 4,
        'nama': 'Kelas A',
        'id_jenjang': 2,
        'id_tingkat_kelas': 8,
        'aktif': false,
        'hari': [],
        'guru': [],
        'tahun_ajaran': null,
        'deskripsi': null,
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
          {'id_jenjang': 1, 'nama': 'SD'},
          {'id_jenjang': 2, 'nama': 'SMP'},
        ],
        'tingkat_kelas': [
          {'id_tingkat_kelas': 3, 'id_jenjang': 1, 'nama': 'Kelas 3'},
          {'id_tingkat_kelas': 8, 'id_jenjang': 2, 'nama': 'Kelas 8'},
        ],
        'guru': [
          {'id_user': 5, 'nama': 'Guru A'},
        ],
        'hari': [
          {'id_hari': 1, 'nama': 'Senin'},
          {'id_hari': 5, 'nama': 'Jumat'},
        ],
      });

      expect(options.jenjang.map((item) => item.name), ['SD', 'SMP']);
      expect(options.levels.map((item) => item.jenjangId), [1, 2]);
      expect(options.teachers.single.id, 5);
      expect(options.days.map((item) => item.value), [1, 5]);
    });
  });

  group('ClassPayload request body', () {
    test('includes required create fields and serializes WIB date/time', () {
      final json = ClassPayload(
        name: '  Kelas A  ',
        jenjangId: 1,
        levelId: 3,
        teacherId: 5,
        academicYear: ' 2026/2027 ',
        description: '  Jadwal matematika  ',
        days: const [3, 1],
        validFrom: DateTime(2026, 11, 1),
        lateTime: '08:15',
        attendanceClosingTime: '09:30',
      ).toJson();

      expect(json['nama'], 'Kelas A');
      expect(json['id_jenjang'], 1);
      expect(json['id_tingkat_kelas'], 3);
      expect(json['id_guru'], 5);
      expect(json['tahun_ajaran'], '2026/2027');
      expect(json['deskripsi'], 'Jadwal matematika');
      expect(json['hari'], [1, 3]);
      expect(json['berlaku_dari'], '2026-11-01');
      expect(json['berlaku_sampai'], isNull);
      expect(json['jam_batas'], '08:15');
      expect(json['jam_tutup_presensi'], '09:30');
      expect(json.containsKey('aktif'), isFalse);
    });

    test('edit sends existing or explicitly cleared optional values', () {
      final json = ClassPayload(
        name: 'Kelas B',
        jenjangId: 2,
        levelId: 8,
        academicYear: '',
        description: null,
        active: false,
      ).toJson();

      expect(json['nama'], 'Kelas B');
      expect(json['id_jenjang'], 2);
      expect(json['id_tingkat_kelas'], 8);
      expect(json.containsKey('id_guru'), isFalse);
      expect(json['tahun_ajaran'], isNull);
      expect(json['deskripsi'], isNull);
      expect(json.containsKey('hari'), isTrue);
      expect(json['berlaku_dari'], isNull);
      expect(json['berlaku_sampai'], isNull);
      expect(json['jam_batas'], isNull);
      expect(json['jam_tutup_presensi'], isNull);
      expect(json['aktif'], isFalse);
    });
  });
}
