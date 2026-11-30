import '../shared/utils/id_date_format.dart';

int _asInt(dynamic value, [int fallback = 0]) =>
    int.tryParse(value?.toString() ?? '') ?? fallback;

bool _asBool(dynamic value) =>
    value == true ||
    value == 1 ||
    value?.toString() == '1' ||
    value?.toString().toLowerCase() == 'true';

class ClassTeacher {
  final int id;
  final String name;

  const ClassTeacher({required this.id, required this.name});

  factory ClassTeacher.fromJson(Map<String, dynamic> json) => ClassTeacher(
    id: _asInt(json['id_user'] ?? json['id_guru'] ?? json['id']),
    name: json['nama']?.toString() ?? '-',
  );
}

class JenjangOption {
  final int id;
  final String name;

  const JenjangOption({required this.id, required this.name});

  factory JenjangOption.fromJson(Map<String, dynamic> json) => JenjangOption(
    id: _asInt(json['id_jenjang'] ?? json['id']),
    name: json['nama']?.toString() ?? '-',
  );
}

class ClassLevelOption {
  final int id;
  final String name;
  final int jenjangId;

  const ClassLevelOption({
    required this.id,
    required this.name,
    required this.jenjangId,
  });

  factory ClassLevelOption.fromJson(Map<String, dynamic> json) =>
      ClassLevelOption(
        id: _asInt(json['id_tingkat_kelas'] ?? json['id']),
        name: json['nama']?.toString() ?? json['tingkat']?.toString() ?? '-',
        jenjangId: _asInt(
          json['id_jenjang'] ??
              (json['jenjang'] is Map
                  ? (json['jenjang'] as Map)['id_jenjang']
                  : null),
        ),
      );
}

class ClassDayOption {
  final int value;
  final String name;

  const ClassDayOption({required this.value, required this.name});

  factory ClassDayOption.fromJson(dynamic json) {
    if (json is Map) {
      final map = Map<String, dynamic>.from(json);
      final rawValue =
          map['id_hari'] ?? map['hari'] ?? map['value'] ?? map['id'];
      final value = _dayValue(rawValue);
      final name =
          map['nama']?.toString() ??
          (int.tryParse(rawValue?.toString() ?? '') == null
              ? rawValue?.toString()
              : null) ??
          dayNameId(value);
      return ClassDayOption(value: value, name: name);
    }
    final value = _dayValue(json);
    return ClassDayOption(value: value, name: dayNameId(value));
  }

  static int _dayValue(dynamic value) {
    final numeric = int.tryParse(value?.toString() ?? '');
    if (numeric != null) return numeric;
    const names = {
      'senin': 1,
      'selasa': 2,
      'rabu': 3,
      'kamis': 4,
      'jumat': 5,
      'jum\'at': 5,
      'sabtu': 6,
      'minggu': 7,
    };
    return names[value?.toString().toLowerCase()] ?? 0;
  }
}

/// Peserta kelas mengikuti tingkat kelas yang dipilih, bukan seluruh jenjang.
class ClassItem {
  final int id;
  final String name;
  final int? jenjangId;
  final String? jenjang;
  final int? levelId;
  final String? levelName;
  final String? academicYear;
  final String? description;
  final bool active;
  final List<int> days;
  final DateTime? validFrom;
  final DateTime? validUntil;
  final String? lateTime;
  final String? attendanceClosingTime;
  final String scheduleSummary;
  final bool activeToday;
  final int? participants;
  final List<ClassTeacher> teachers;

  const ClassItem({
    required this.id,
    required this.name,
    required this.active,
    required this.days,
    required this.scheduleSummary,
    required this.activeToday,
    required this.teachers,
    this.jenjangId,
    this.jenjang,
    this.levelId,
    this.levelName,
    this.academicYear,
    this.description,
    this.validFrom,
    this.validUntil,
    this.lateTime,
    this.attendanceClosingTime,
    this.participants,
  });

  factory ClassItem.fromJson(Map<String, dynamic> json) {
    final level = json['tingkat_kelas'] is Map
        ? Map<String, dynamic>.from(json['tingkat_kelas'] as Map)
        : <String, dynamic>{};
    final jenjang = json['jenjang'] is Map
        ? Map<String, dynamic>.from(json['jenjang'] as Map)
        : <String, dynamic>{};
    final days = json['hari'] is List
        ? (json['hari'] as List)
              .map(
                (value) => ClassDayOption._dayValue(
                  value is Map ? value['id_hari'] ?? value['hari'] : value,
                ),
              )
              .where((day) => day >= 1 && day <= 7)
              .toList()
        : <int>[];
    final teachers = json['guru'] is List
        ? (json['guru'] as List)
              .whereType<Map>()
              .map(
                (entry) =>
                    ClassTeacher.fromJson(Map<String, dynamic>.from(entry)),
              )
              .toList()
        : <ClassTeacher>[];

    return ClassItem(
      id: _asInt(json['id_kelas']),
      name: json['nama']?.toString() ?? 'Kelas',
      jenjangId: _optionalInt(json['id_jenjang'] ?? jenjang['id_jenjang']),
      jenjang:
          json['nama_jenjang']?.toString() ??
          (json['jenjang'] is String
              ? json['jenjang'].toString()
              : jenjang['nama']?.toString()),
      levelId: _optionalInt(
        json['id_tingkat_kelas'] ?? level['id_tingkat_kelas'] ?? level['id'],
      ),
      levelName:
          json['nama_tingkat_kelas']?.toString() ??
          level['nama']?.toString() ??
          (json['tingkat_kelas'] is String
              ? json['tingkat_kelas'].toString()
              : null),
      academicYear: json['tahun_ajaran']?.toString(),
      description: json['deskripsi']?.toString(),
      active: _asBool(json['aktif']),
      days: days,
      validFrom: _dateOnly(json['berlaku_dari']),
      validUntil: _dateOnly(json['berlaku_sampai']),
      lateTime: json['jam_batas']?.toString(),
      attendanceClosingTime: json['jam_tutup_presensi']?.toString(),
      scheduleSummary: json['jadwal']?.toString() ?? 'Setiap hari',
      activeToday: _asBool(json['aktif_hari_ini']),
      participants: json['peserta'] == null ? null : _asInt(json['peserta']),
      teachers: teachers,
    );
  }

  String get statusLabel {
    if (!active) return 'Nonaktif';
    return activeToday ? 'Aktif hari ini' : 'Di luar jadwal';
  }

  static int? _optionalInt(dynamic value) =>
      value == null ? null : _asInt(value);

  static DateTime? _dateOnly(dynamic value) {
    if (value == null) return null;
    final date = value.toString().split(RegExp(r'[ T]')).first.split('-');
    if (date.length != 3) return null;
    final year = int.tryParse(date[0]);
    final month = int.tryParse(date[1]);
    final day = int.tryParse(date[2]);
    if (year == null || month == null || day == null) return null;
    return DateTime(year, month, day);
  }
}

class ClassOptions {
  final List<JenjangOption> jenjang;
  final List<ClassLevelOption> levels;
  final List<ClassTeacher> teachers;
  final List<ClassDayOption> days;

  const ClassOptions({
    required this.jenjang,
    required this.levels,
    required this.teachers,
    required this.days,
  });

  factory ClassOptions.fromJson(Map<String, dynamic> json) => ClassOptions(
    jenjang: _mapList(json['jenjang'], JenjangOption.fromJson),
    levels: _mapList(json['tingkat_kelas'], ClassLevelOption.fromJson),
    teachers: _mapList(json['guru'], ClassTeacher.fromJson),
    days: (json['hari'] is List ? json['hari'] as List : const [])
        .map(ClassDayOption.fromJson)
        .where((day) => day.value >= 1 && day.value <= 7)
        .toList(),
  );

  static List<T> _mapList<T>(
    dynamic value,
    T Function(Map<String, dynamic>) convert,
  ) => (value is List ? value : const [])
      .whereType<Map>()
      .map((entry) => convert(Map<String, dynamic>.from(entry)))
      .toList();
}

class ClassPayload {
  final String name;
  final int jenjangId;
  final int levelId;
  final int? teacherId;
  final String? academicYear;
  final String? description;
  final List<int> days;
  final DateTime? validFrom;
  final DateTime? validUntil;
  final String? lateTime;
  final String? attendanceClosingTime;
  final bool? active;

  const ClassPayload({
    required this.name,
    required this.jenjangId,
    required this.levelId,
    this.teacherId,
    this.academicYear,
    this.description,
    this.days = const [],
    this.validFrom,
    this.validUntil,
    this.lateTime,
    this.attendanceClosingTime,
    this.active,
  });

  Map<String, dynamic> toJson() {
    final sortedDays = [...days]..sort();
    return {
      'nama': name.trim(),
      'id_jenjang': jenjangId,
      'id_tingkat_kelas': levelId,
      if (teacherId != null) 'id_guru': teacherId,
      'tahun_ajaran': _nullableText(academicYear),
      'deskripsi': _nullableText(description),
      'hari': sortedDays,
      'berlaku_dari': validFrom == null ? null : toApiDate(validFrom!),
      'berlaku_sampai': validUntil == null ? null : toApiDate(validUntil!),
      'jam_batas': _nullableText(lateTime),
      'jam_tutup_presensi': _nullableText(attendanceClosingTime),
      if (active != null) 'aktif': active,
    };
  }

  static String? _nullableText(String? value) =>
      value == null || value.trim().isEmpty ? null : value.trim();
}
