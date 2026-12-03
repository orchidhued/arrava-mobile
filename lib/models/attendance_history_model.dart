int _asInt(dynamic value, [int fallback = 0]) =>
    int.tryParse(value?.toString() ?? '') ?? fallback;

/// Satu sesi presensi siswa pada riwayat.
class HistorySession {
  final String id;
  final String title;

  /// ditutup | kedaluwarsa | dibuka
  final String status;
  final int attendanceCount;
  final String className;
  final String? jenjang;

  const HistorySession({
    required this.id,
    required this.title,
    required this.status,
    required this.attendanceCount,
    required this.className,
    this.jenjang,
  });

  factory HistorySession.fromJson(Map<String, dynamic> json) {
    final kelas = json['kelas'] is Map
        ? Map<String, dynamic>.from(json['kelas'] as Map)
        : <String, dynamic>{};
    return HistorySession(
      id: (json['kode_sesi'] ?? json['id_sesi'])?.toString() ?? '',
      title: (json['judul_sesi'] ?? json['judul'])?.toString() ?? 'Sesi presensi',
      status: json['status']?.toString() ?? 'kedaluwarsa',
      attendanceCount: _asInt(json['presensi_count']),
      className: kelas['nama']?.toString() ?? 'Kelas',
      jenjang: kelas['jenjang']?.toString(),
    );
  }

  String get statusLabel => status == 'ditutup' ? 'Ditutup' : 'Kedaluwarsa';
}

/// Sesi-sesi pada satu tanggal.
class HistoryDay {
  final String date;
  final String label;
  final List<HistorySession> sessions;

  const HistoryDay({
    required this.date,
    required this.label,
    required this.sessions,
  });

  factory HistoryDay.fromJson(Map<String, dynamic> json) => HistoryDay(
    date: json['tanggal']?.toString() ?? '',
    label: json['label']?.toString() ?? json['tanggal']?.toString() ?? '',
    sessions: (json['sesi'] is List ? json['sesi'] as List : const [])
        .whereType<Map>()
        .map((e) => HistorySession.fromJson(Map<String, dynamic>.from(e)))
        .toList(),
  );
}

class AttendanceHistory {
  /// minggu | bulan
  final String range;

  /// 1..7 atau null (semua hari).
  final int? weekday;
  final List<HistoryDay> days;

  const AttendanceHistory({
    required this.range,
    required this.days,
    this.weekday,
  });

  factory AttendanceHistory.fromJson(Map<String, dynamic> json) {
    final weekday = json['hari'] == null ? null : _asInt(json['hari']);
    return AttendanceHistory(
      range: json['rentang']?.toString() == 'bulan' ? 'bulan' : 'minggu',
      weekday: (weekday != null && weekday >= 1 && weekday <= 7)
          ? weekday
          : null,
      days: (json['groups'] is List ? json['groups'] as List : const [])
          .whereType<Map>()
          .map((e) => HistoryDay.fromJson(Map<String, dynamic>.from(e)))
          .toList(),
    );
  }

  bool get isEmpty => days.every((d) => d.sessions.isEmpty);
}
