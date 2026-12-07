import '../core/constants/api_constants.dart';
import '../core/network/api_client.dart';
import '../models/attendance_history_model.dart';
import '../models/attendance_recap_model.dart';

abstract class AttendanceRecapGateway {
  Future<AttendanceRecap> fetchSessionRecap(String sessionId);

  Future<void> saveStudentAttendance({
    required String sessionId,
    required String studentId,
    required StudentAttendanceInput input,
  });

  Future<void> saveDailyQuizConfig({
    required String sessionId,
    required DailyQuizConfigInput input,
  });
}

class HttpAttendanceRecapAdapter implements AttendanceRecapGateway {
  const HttpAttendanceRecapAdapter();

  @override
  Future<AttendanceRecap> fetchSessionRecap(String sessionId) =>
      AttendanceService.fetchSessionRecap(sessionId);

  @override
  Future<void> saveStudentAttendance({
    required String sessionId,
    required String studentId,
    required StudentAttendanceInput input,
  }) =>
      AttendanceService.saveStudentAttendance(
        sessionId: sessionId,
        studentId: studentId,
        input: input,
      );

  @override
  Future<void> saveDailyQuizConfig({
    required String sessionId,
    required DailyQuizConfigInput input,
  }) =>
      AttendanceService.updateSessionDailyQuiz(
        sessionId: sessionId,
        kodeKuis: input.kodeKuis,
        bobotKuis: input.bobotKuis,
      );
}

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

  static Future<AttendanceRecap> fetchSessionRecap(String sessionId) async {
    final response = await ApiClient.get(
      ApiConstants.attendanceRecap(sessionId),
    );
    if (response is Map &&
        response['success'] == true &&
        response['data'] is Map) {
      return AttendanceRecap.fromJson(
        Map<String, dynamic>.from(response['data'] as Map),
      );
    }

    throw Exception(
      response is Map && response['message'] != null
          ? response['message'].toString()
          : 'Format rekap presensi dari server tidak valid.',
    );
  }

  static Future<void> saveStudentAttendance({
    required String sessionId,
    required String studentId,
    required StudentAttendanceInput input,
  }) {
    final isPresent = input.status == 'hadir';
    return updateStudentStatus(
      sessionId: sessionId,
      studentId: studentId,
      status: input.status,
      keterangan: input.keterangan,
      nilai: isPresent ? input.nilai : null,
      catatanPenilaian: isPresent ? input.catatanPenilaian : null,
      isStar: isPresent ? input.isStar : null,
    );
  }

  static Future<void> updateStudentStatus({
    required String sessionId,
    required String studentId,
    required String status,
    String? keterangan,
    double? nilai,
    String? catatanPenilaian,
    bool? isStar,
  }) async {
    final trimmedNote = catatanPenilaian?.trim();
    final response = await ApiClient.patch(
      ApiConstants.attendanceUpdateStudentStatus(sessionId, studentId),
      body: {
        'status_kehadiran': status,
        if (keterangan != null && keterangan.trim().isNotEmpty)
          'keterangan': keterangan.trim(),
        if (isStar != null) ...{
          'nilai_presensi': nilai,
          'catatan_penilaian': trimmedNote?.isNotEmpty == true
              ? trimmedNote
              : null,
          'status_bintang': isStar,
        },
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

  static Future<void> updateStudentAssessment({
    required String sessionId,
    required String studentId,
    double? nilai,
    String? catatanPenilaian,
    required bool isStar,
  }) async {
    final trimmedNote = catatanPenilaian?.trim();
    final response = await ApiClient.patch(
      ApiConstants.attendanceUpdateStudentAssessment(sessionId, studentId),
      body: {
        'nilai_presensi': nilai,
        'catatan_penilaian': trimmedNote?.isNotEmpty == true
            ? trimmedNote
            : null,
        'status_bintang': isStar,
      },
    );
    if (response is Map && response['success'] == true) {
      return;
    }

    throw Exception(
      response is Map && response['message'] != null
          ? response['message'].toString()
          : 'Gagal menyimpan penilaian harian siswa.',
    );
  }

  static Future<void> updateSessionDailyQuiz({
    required String sessionId,
    String? kodeKuis,
    int? bobotKuis,
  }) async {
    final trimmedKode = kodeKuis?.trim();
    final hasQuiz = trimmedKode != null && trimmedKode.isNotEmpty;
    final response = await ApiClient.patch(
      ApiConstants.attendanceSessionDailyQuiz(sessionId),
      body: {
        'kode_kuis': hasQuiz ? trimmedKode : null,
        'bobot_kuis': hasQuiz ? (bobotKuis ?? 30) : null,
      },
    );
    if (response is Map && response['success'] == true) {
      return;
    }

    throw Exception(
      response is Map && response['message'] != null
          ? response['message'].toString()
          : 'Gagal menyimpan konfigurasi quiz harian.',
    );
  }
}
