import '../core/constants/api_constants.dart';
import '../core/network/api_client.dart';
import '../models/mentor_attendance_model.dart';
import '../shared/utils/id_date_format.dart';
import 'api_data.dart';

class MentorAttendanceService {
  const MentorAttendanceService._();

  static Future<List<MentorSession>> fetchSessions() async {
    final response = await ApiClient.get(ApiConstants.mentorSessions);
    return ApiData.list(
      response,
      'Format daftar sesi absensi mentor tidak valid.',
    ).map(MentorSession.fromJson).toList();
  }

  static Future<MentorSession> createSession({
    required String title,
    required DateTime startsAt,
    required DateTime expiresAt,
    int? lateAfterMinutes,
  }) async {
    final body = <String, dynamic>{
      'title': title.trim(),
      'starts_at': toApiDateTime(startsAt),
      'expires_at': toApiDateTime(expiresAt),
    };
    if (lateAfterMinutes != null) {
      body['late_after_minutes'] = lateAfterMinutes;
    }
    final response = await ApiClient.post(
      ApiConstants.mentorSessions,
      body: body,
    );
    return MentorSession.fromJson(
      ApiData.map(response, 'Format respons pembuatan sesi tidak valid.'),
    );
  }

  static Future<MentorSession> fetchSession(String id) async {
    final response = await ApiClient.get(ApiConstants.mentorSession(id));
    return MentorSession.fromJson(
      ApiData.map(response, 'Format detail sesi tidak valid.'),
    );
  }

  static Future<MentorReport> fetchReport(String id) async {
    final response = await ApiClient.get(ApiConstants.mentorSessionReport(id));
    return MentorReport.fromJson(
      ApiData.map(response, 'Format rekap absensi mentor tidak valid.'),
    );
  }

  static Future<MentorSession> closeSession(String id) async {
    final response = await ApiClient.patch(ApiConstants.mentorSessionClose(id));
    return MentorSession.fromJson(
      ApiData.map(response, 'Format respons penutupan sesi tidak valid.'),
    );
  }

  static Future<MentorCheckInResult> checkIn(String raw) async {
    final response = await ApiClient.post(
      ApiConstants.mentorCheckIn,
      body: {'token': extractMentorToken(raw)},
    );
    if (response is Map) {
      final result = response['data'] is Map
          ? Map<String, dynamic>.from(response['data'] as Map)
          : Map<String, dynamic>.from(response);
      if (result['message'] == null && response['message'] != null) {
        result['message'] = response['message'];
      }
      return MentorCheckInResult.fromJson(result);
    }
    throw Exception('Format hasil check-in dari server tidak valid.');
  }

  static Future<List<MyMentorRecord>> fetchMyRecords() async {
    final response = await ApiClient.get(ApiConstants.mentorMyRecords);
    return ApiData.list(
      response,
      'Format riwayat check-in tidak valid.',
    ).map(MyMentorRecord.fromJson).toList();
  }
}
