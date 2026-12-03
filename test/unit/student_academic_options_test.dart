import 'package:arrava_mobile/services/student_service.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('parses Laravel jenjang and tingkat kelas option codes', () {
    final options = StudentAcademicOptions.fromJson({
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
    });

    expect(options.jenjang.map((option) => option.code), ['JNJ-SD', 'JNJ-SMP']);
    expect(options.levels.map((option) => option.name), ['Kelas 3', 'Kelas 8']);
    expect(options.levelJenjangCodes['KLS-03'], 'JNJ-SD');
    expect(options.levelJenjangCodes['KLS-08'], 'JNJ-SMP');
  });
}
