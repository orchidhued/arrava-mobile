import '../core/constants/api_constants.dart';
import '../core/network/api_client.dart';
import '../models/attendance_history_model.dart';

class AttendanceService {
  static Future<AttendanceHistory> fetchHistory({
    required String range,
    int? weekday,
  }) async {
    final queryParameters = <String, String>{'rentang': range};
    if (weekday != null) {
      queryParameters['hari'] = weekday.toString();
    }
    final endpoint = Uri(
      path: ApiConstants.attendanceHistory,
      queryParameters: queryParameters,
    ).toString();
    final response = await ApiClient.get(endpoint);
    if (response is Map && response['data'] is Map) {
      return AttendanceHistory.fromJson(
        Map<String, dynamic>.from(response['data'] as Map),
      );
    }

    throw Exception(
      response is Map && response['message'] != null
          ? response['message'].toString()
          : 'Format riwayat sesi presensi dari server tidak valid.',
    );
  }

  static Future<List<Map<String, dynamic>>> fetchActiveSessions() async {
    final response = await ApiClient.get(ApiConstants.activeAttendanceSessions);
    if (response is Map &&
        response['success'] == true &&
        response['data'] is List) {
      return List<Map<String, dynamic>>.from(response['data']);
    }

    throw Exception(
      response is Map && response['message'] != null
          ? response['message'].toString()
          : 'Format daftar sesi presensi dari server tidak valid.',
    );
  }

  static Future<Map<String, dynamic>> scanStudent({
    required String sessionId,
    required String token,
  }) async {
    final response = await ApiClient.post(
      ApiConstants.attendanceScan(sessionId),
      body: {'token': token},
    );
    if (response is Map<String, dynamic>) {
      return response;
    }
    if (response is Map) {
      return Map<String, dynamic>.from(response);
    }

    throw Exception('Format hasil scan dari server tidak valid.');
  }

  static Future<Map<String, dynamic>> fetchSessionRecap(String sessionId) async {
    final response = await ApiClient.get(
      ApiConstants.attendanceRecap(sessionId),
    );
    if (response is Map &&
        response['success'] == true &&
        response['data'] is Map) {
      return Map<String, dynamic>.from(response['data'] as Map);
    }

    throw Exception(
      response is Map && response['message'] != null
          ? response['message'].toString()
          : 'Format rekap presensi dari server tidak valid.',
    );
  }

  static Future<void> updateStudentStatus({
    required String sessionId,
    required String studentId,
    required String status,
    String? keterangan,
  }) async {
    final response = await ApiClient.patch(
      ApiConstants.attendanceUpdateStudentStatus(sessionId, studentId),
      body: {
        'status_kehadiran': status,
        if (keterangan != null && keterangan.trim().isNotEmpty)
          'keterangan': keterangan.trim(),
      },
    );
    if (response is Map && response['success'] == true) {
      return;
    }

    throw Exception(
      response is Map && response['message'] != null
          ? response['message'].toString()
          : 'Gagal memperbarui status presensi siswa.',
    );
  }
}
