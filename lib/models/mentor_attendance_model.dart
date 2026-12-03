import '../shared/utils/id_date_format.dart';

int _asInt(dynamic value, [int fallback = 0]) =>
    int.tryParse(value?.toString() ?? '') ?? fallback;

/// Sesi absensi mentor/guru (dibuat admin).
class MentorSession {
  final String id;
  final String title;
  final DateTime startsAt;
  final DateTime expiresAt;
  final int? lateAfterMinutes;

  /// active | closed | expired
  final String status;
  final int presentCount;
  final int lateCount;

  /// Hanya terisi pada detail/hasil pembuatan sesi untuk admin.
  final String? token;
  final String? checkInUrl;

  const MentorSession({
    required this.id,
    required this.title,
    required this.startsAt,
    required this.expiresAt,
    required this.status,
    this.lateAfterMinutes,
    this.presentCount = 0,
    this.lateCount = 0,
    this.token,
    this.checkInUrl,
  });

  factory MentorSession.fromJson(Map<String, dynamic> json) {
    final startsAt = parseApiDateTime(json['starts_at']);
    final expiresAt = parseApiDateTime(json['expires_at']);
    if (startsAt == null || expiresAt == null) {
      throw const FormatException(
        'Waktu mulai atau berakhir sesi absensi tidak valid.',
      );
    }
    return MentorSession(
      id: (json['kode_sesi'] ?? json['id'])?.toString() ?? '',
      title: json['title']?.toString() ?? 'Sesi absensi',
      startsAt: startsAt,
      expiresAt: expiresAt,
      lateAfterMinutes: json['late_after_minutes'] == null
          ? null
          : _asInt(json['late_after_minutes']),
      status: json['status']?.toString() ?? 'active',
      presentCount: _asInt(json['hadir_count']),
      lateCount: _asInt(json['terlambat_count']),
      token: json['token']?.toString(),
      checkInUrl: json['check_in_url']?.toString(),
    );
  }

  bool get isActive => status == 'active';
  bool get isClosed => status == 'closed';

  String get statusLabel {
    switch (status) {
      case 'closed':
        return 'Ditutup';
      case 'expired':
        return 'Berakhir';
      default:
        return 'Aktif';
    }
  }
}

/// Satu mentor yang sudah check-in.
class MentorRecord {
  final String userId;
  final String name;

  /// hadir | terlambat
  final String status;
  final DateTime? checkedInAt;

  const MentorRecord({
    required this.userId,
    required this.name,
    required this.status,
    this.checkedInAt,
  });

  factory MentorRecord.fromJson(Map<String, dynamic> json) => MentorRecord(
    userId: (json['id_pengguna'] ?? json['user_id'])?.toString() ?? '',
    name: (json['nama_pengguna'] ?? json['nama'])?.toString() ?? '-',
    status: (json['status_kehadiran'] ?? json['status'])?.toString() ?? 'hadir',
    checkedInAt: parseApiDateTime(json['checked_in_at']),
  );

  bool get isLate => status == 'terlambat';
}

/// Mentor yang belum check-in.
class MentorAbsentee {
  final String userId;
  final String name;

  const MentorAbsentee({required this.userId, required this.name});

  factory MentorAbsentee.fromJson(Map<String, dynamic> json) => MentorAbsentee(
    userId: (json['id_pengguna'] ?? json['user_id'])?.toString() ?? '',
    name: (json['nama_pengguna'] ?? json['nama'])?.toString() ?? '-',
  );
}

class MentorReport {
  final MentorSession session;
  final int presentCount;
  final int lateCount;
  final int notYetCount;
  final List<MentorRecord> records;
  final List<MentorAbsentee> absentees;

  const MentorReport({
    required this.session,
    required this.presentCount,
    required this.lateCount,
    required this.notYetCount,
    required this.records,
    required this.absentees,
  });

  factory MentorReport.fromJson(Map<String, dynamic> json) {
    if (json['sesi'] is! Map) {
      throw const FormatException('Data sesi pada rekap tidak valid.');
    }
    final summary = json['ringkasan'] is Map
        ? Map<String, dynamic>.from(json['ringkasan'] as Map)
        : <String, dynamic>{};
    final records = json['records'] is List
        ? json['records'] as List
        : const [];
    final absent = json['belum'] is List ? json['belum'] as List : const [];

    return MentorReport(
      session: MentorSession.fromJson(
        Map<String, dynamic>.from(json['sesi'] as Map),
      ),
      presentCount: _asInt(summary['hadir']),
      lateCount: _asInt(summary['terlambat']),
      notYetCount: _asInt(summary['belum']),
      records: records
          .whereType<Map>()
          .map((e) => MentorRecord.fromJson(Map<String, dynamic>.from(e)))
          .toList(),
      absentees: absent
          .whereType<Map>()
          .map((e) => MentorAbsentee.fromJson(Map<String, dynamic>.from(e)))
          .toList(),
    );
  }
}

/// Hasil check-in / check-out mentor yang berhasil.
class MentorCheckInResult {
  /// hadir | terlambat
  final String status;

  /// check_in | check_out
  final String action;
  final String? statusPresensi;
  final String message;
  final DateTime? checkedInAt;
  final DateTime? checkedOutAt;
  final bool earlyDeparture;

  const MentorCheckInResult({
    required this.status,
    this.action = 'check_in',
    this.statusPresensi,
    required this.message,
    this.checkedInAt,
    this.checkedOutAt,
    this.earlyDeparture = false,
  });

  factory MentorCheckInResult.fromJson(Map<String, dynamic> json) =>
      MentorCheckInResult(
        status:
            (json['status_kehadiran'] ?? json['status'])?.toString() ?? 'hadir',
        action: json['action']?.toString() ?? 'check_in',
        statusPresensi: json['status_presensi']?.toString(),
        message: json['message']?.toString() ?? 'Check-in berhasil.',
        checkedInAt: parseApiDateTime(json['checked_in_at']),
        checkedOutAt: parseApiDateTime(json['checked_out_at']),
        earlyDeparture: json['early_departure'] == true,
      );

  bool get isLate => status == 'terlambat';
  bool get isCheckOut => action == 'check_out';
}

/// Satu baris riwayat check-in milik mentor yang sedang login.
class MyMentorRecord {
  final String title;
  final String status;
  final String? statusPresensi;
  final DateTime? checkedInAt;
  final DateTime? checkedOutAt;

  const MyMentorRecord({
    required this.title,
    required this.status,
    this.statusPresensi,
    this.checkedInAt,
    this.checkedOutAt,
  });

  factory MyMentorRecord.fromJson(Map<String, dynamic> json) => MyMentorRecord(
    title: json['title']?.toString() ?? '-',
    status: (json['status_kehadiran'] ?? json['status'])?.toString() ?? 'hadir',
    statusPresensi: json['status_presensi']?.toString(),
    checkedInAt: parseApiDateTime(json['checked_in_at']),
    checkedOutAt: parseApiDateTime(json['checked_out_at']),
  );

  bool get isLate => status == 'terlambat';
}

/// Mengambil token dari isi QR: tautan `...?token=XXXX` atau token murni.
String extractMentorToken(String raw) {
  final text = raw.trim();
  final uri = Uri.tryParse(text);
  if (uri != null && uri.hasScheme) {
    final token = uri.queryParameters['token'];
    if (token != null && token.trim().isNotEmpty) return token.trim();
  }
  return text;
}
