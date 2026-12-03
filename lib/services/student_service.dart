import '../core/constants/api_constants.dart';
import '../core/network/api_client.dart';
import 'api_data.dart';

class StudentAcademicOption {
  final String code;
  final String name;

  const StudentAcademicOption({required this.code, required this.name});

  factory StudentAcademicOption.fromJenjangJson(Map<String, dynamic> json) =>
      StudentAcademicOption(
        code: json['kode_jenjang']?.toString() ?? '',
        name: json['nama']?.toString() ?? '',
      );

  factory StudentAcademicOption.fromLevelJson(Map<String, dynamic> json) =>
      StudentAcademicOption(
        code: json['kode_tingkat_kelas']?.toString() ?? '',
        name: json['nama_tingkat_kelas']?.toString() ?? '',
      );
}

class StudentAcademicOptions {
  final List<StudentAcademicOption> jenjang;
  final List<StudentAcademicOption> levels;
  final Map<String, String> levelJenjangCodes;

  const StudentAcademicOptions({
    required this.jenjang,
    required this.levels,
    required this.levelJenjangCodes,
  });

  factory StudentAcademicOptions.fromJson(Map<String, dynamic> json) {
    final jenjang = _mapList(
      json['jenjang'],
      StudentAcademicOption.fromJenjangJson,
    );
    final rawLevels = _mapList(
      json['tingkat_kelas'],
      StudentAcademicOption.fromLevelJson,
    );
    final levelRows = json['tingkat_kelas'] is List
        ? (json['tingkat_kelas'] as List).whereType<Map>()
        : const <Map>[];

    return StudentAcademicOptions(
      jenjang: jenjang,
      levels: rawLevels,
      levelJenjangCodes: {
        for (final row in levelRows)
          row['kode_tingkat_kelas']?.toString() ?? '':
              row['kode_jenjang']?.toString() ?? '',
      },
    );
  }

  static List<StudentAcademicOption> _mapList(
    dynamic value,
    StudentAcademicOption Function(Map<String, dynamic>) convert,
  ) => (value is List ? value : const [])
      .whereType<Map>()
      .map((entry) => convert(Map<String, dynamic>.from(entry)))
      .toList();
}

class StudentService {
  const StudentService._();

  static Future<StudentAcademicOptions> fetchAcademicOptions() async {
    final response = await ApiClient.get(ApiConstants.classOptions);
    return StudentAcademicOptions.fromJson(
      ApiData.map(response, 'Pilihan jenjang dan kelas tidak valid.'),
    );
  }

  static Future<Map<String, dynamic>> fetchStudentDetails(
    String studentId,
  ) async {
    final response = await ApiClient.get(ApiConstants.studentById(studentId));
    return ApiData.map(response, 'Data detail siswa tidak valid.');
  }

  static Future<String> updateAcademicPlacement({
    required String studentId,
    required String jenjangCode,
    required String levelCode,
  }) async {
    final response = await ApiClient.patch(
      ApiConstants.studentJenjang(studentId),
      body: {'kode_jenjang': jenjangCode, 'kode_tingkat_kelas': levelCode},
    );
    if (response is Map && response['success'] == true) {
      return response['message']?.toString() ??
          'Jenjang dan kelas siswa berhasil diperbarui.';
    }
    throw Exception(
      (response is Map ? response['message'] : null) ??
          'Gagal memperbarui jenjang dan kelas siswa.',
    );
  }

  static Future<String> updateStatus({
    required String studentId,
    required String status,
  }) async {
    final response = await ApiClient.patch(
      ApiConstants.studentStatus(studentId),
      body: {'status': status},
    );
    if (response is Map && response['success'] == true) {
      return response['message']?.toString() ??
          'Status siswa berhasil diperbarui.';
    }
    throw Exception(
      (response is Map ? response['message'] : null) ??
          'Gagal memperbarui status siswa.',
    );
  }
}
