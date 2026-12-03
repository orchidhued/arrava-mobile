import '../core/constants/api_constants.dart';
import '../core/network/api_client.dart';
import '../models/class_model.dart';
import 'api_data.dart';

/// Kelas berjadwal (khusus admin).
class ClassService {
  const ClassService._();

  static Future<List<ClassItem>> fetchClasses() async {
    final response = await ApiClient.get(ApiConstants.classes);
    return ApiData.list(
      response,
      'Format daftar kelas dari server tidak valid.',
    ).map(ClassItem.fromJson).toList();
  }

  static Future<ClassOptions> fetchOptions() async {
    final response = await ApiClient.get(ApiConstants.classOptions);
    return ClassOptions.fromJson(
      ApiData.map(response, 'Format pilihan formulir kelas tidak valid.'),
    );
  }

  /// Mengembalikan kelas hasil simpan beserta pesan dari server.
  static Future<({ClassItem item, String message})> create(
    ClassPayload payload,
  ) async {
    if (payload.teacherId == null) {
      throw ArgumentError('Pilih guru pertama sebelum membuat kelas.');
    }
    final response = await ApiClient.post(
      ApiConstants.classes,
      body: payload.toJson(),
    );
    return _result(response, 'Kelas berhasil dibuat.');
  }

  static Future<({ClassItem item, String message})> update(
    String id,
    ClassPayload payload,
  ) async {
    final response = await ApiClient.put(
      ApiConstants.classById(id),
      body: payload.toJson(),
    );
    return _result(response, 'Data kelas diperbarui.');
  }

  static Future<ClassItem> addTeacher(String classId, String teacherId) async {
    final response = await ApiClient.post(
      ApiConstants.classTeachers(classId),
      body: {'id_guru': teacherId},
    );
    return ClassItem.fromJson(
      ApiData.map(response, 'Format respons penugasan guru tidak valid.'),
    );
  }

  static Future<ClassItem> removeTeacher(
    String classId,
    String teacherId,
  ) async {
    final response = await ApiClient.delete(
      ApiConstants.classTeacher(classId, teacherId),
    );
    return ClassItem.fromJson(
      ApiData.map(response, 'Format respons pencabutan guru tidak valid.'),
    );
  }

  static ({ClassItem item, String message}) _result(
    dynamic response,
    String fallbackMessage,
  ) {
    final item = ClassItem.fromJson(
      ApiData.map(response, 'Format respons kelas dari server tidak valid.'),
    );
    final message = response is Map && response['message'] != null
        ? response['message'].toString()
        : fallbackMessage;
    return (item: item, message: message);
  }
}
