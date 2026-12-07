enum AttendanceRecapFilter { all, present, absent }

String formatAttendanceScore(num? value) {
  if (value == null) return '-';
  if (value == value.roundToDouble()) {
    return value.toInt().toString();
  }
  return value.toStringAsFixed(2).replaceFirst(RegExp(r'\.?0+$'), '');
}

double? _toNullableDouble(dynamic value) {
  if (value == null) return null;
  if (value is num) return value.toDouble();
  return double.tryParse(value.toString());
}

int? _toNullableInt(dynamic value) {
  if (value == null) return null;
  if (value is int) return value;
  if (value is num) return value.toInt();
  return int.tryParse(value.toString());
}

int _toInt(dynamic value) => _toNullableInt(value) ?? 0;

class AttendanceRecapSummary {
  final int hadir;
  final int terlambat;
  final int tidakHadir;
  final int total;

  const AttendanceRecapSummary({
    required this.hadir,
    required this.terlambat,
    required this.tidakHadir,
    required this.total,
  });

  int get presentCount => hadir + terlambat;

  factory AttendanceRecapSummary.fromJson(Map<String, dynamic> json) {
    return AttendanceRecapSummary(
      hadir: _toInt(json['hadir']),
      terlambat: _toInt(json['terlambat']),
      tidakHadir: _toInt(json['tidak_hadir']),
      total: _toInt(json['total']),
    );
  }
}

class AttendanceRecapQuizOption {
  final String kodeKuis;
  final String judulKuis;
  final String? kodeTipeKuis;

  const AttendanceRecapQuizOption({
    required this.kodeKuis,
    required this.judulKuis,
    this.kodeTipeKuis,
  });

  factory AttendanceRecapQuizOption.fromJson(Map<String, dynamic> json) {
    final kode = json['kode_kuis']?.toString() ?? '';
    final judul = json['judul_kuis']?.toString();
    return AttendanceRecapQuizOption(
      kodeKuis: kode,
      judulKuis: (judul != null && judul.isNotEmpty) ? judul : kode,
      kodeTipeKuis: json['kode_tipe_kuis']?.toString(),
    );
  }
}

class AttendanceRecapSession {
  static const int defaultQuizWeight = 30;

  final String kodeSesi;
  final String judulSesi;
  final String? kodeKuis;
  final String? judulKuis;
  final int? bobotKuis;

  const AttendanceRecapSession({
    required this.kodeSesi,
    required this.judulSesi,
    this.kodeKuis,
    this.judulKuis,
    this.bobotKuis,
  });

  bool get hasQuiz => kodeKuis != null && kodeKuis!.isNotEmpty;

  int get effectiveQuizWeight =>
      hasQuiz ? (bobotKuis ?? defaultQuizWeight).clamp(0, 100) : 0;

  int get effectiveManualWeight => 100 - effectiveQuizWeight;

  String get displayQuizTitle =>
      (judulKuis != null && judulKuis!.isNotEmpty) ? judulKuis! : (kodeKuis ?? '');

  factory AttendanceRecapSession.fromJson(Map<String, dynamic> json) {
    final rawKode = json['kode_kuis']?.toString().trim();
    return AttendanceRecapSession(
      kodeSesi: json['kode_sesi']?.toString() ?? '',
      judulSesi: json['judul_sesi']?.toString() ?? '',
      kodeKuis: (rawKode != null && rawKode.isNotEmpty) ? rawKode : null,
      judulKuis: json['judul_kuis']?.toString(),
      bobotKuis: _toNullableInt(json['bobot_kuis']),
    );
  }
}

class AttendanceRecapStudent {
  final String idSiswa;
  final String nama;
  final String? nisn;
  final String status;
  final String? waktuScan;
  final String? keterangan;
  final double? nilaiPresensi;
  final double? nilaiKuis;
  final double? nilaiHarianFinal;
  final String? catatanPenilaian;
  final bool statusBintang;

  const AttendanceRecapStudent({
    required this.idSiswa,
    required this.nama,
    this.nisn,
    required this.status,
    this.waktuScan,
    this.keterangan,
    this.nilaiPresensi,
    this.nilaiKuis,
    this.nilaiHarianFinal,
    this.catatanPenilaian,
    this.statusBintang = false,
  });

  bool get isPresent => status == 'hadir' || status == 'terlambat';
  bool get isAbsent => status == 'tidak_hadir';
  bool get hasAssessmentNote =>
      catatanPenilaian != null && catatanPenilaian!.trim().isNotEmpty;

  String get editableStatus =>
      const ['hadir', 'izin', 'sakit', 'alpha'].contains(status)
          ? status
          : 'hadir';

  String get initials {
    final parts = nama.trim().split(RegExp(r'\s+'));
    if (parts.length > 1 && parts[0].isNotEmpty && parts[1].isNotEmpty) {
      return '${parts[0][0]}${parts[1][0]}'.toUpperCase();
    }
    return nama.isEmpty ? 'S' : nama[0].toUpperCase();
  }

  String get statusLabel => switch (status) {
        'terlambat' => 'Terlambat${waktuScan == null ? '' : ' • $waktuScan'}',
        'hadir' => 'Hadir${waktuScan == null ? '' : ' • $waktuScan'}',
        'izin' => 'Izin',
        'sakit' => 'Sakit',
        'alpha' => 'Alpha',
        _ => 'Tidak hadir',
      };

  bool matchesFilter(AttendanceRecapFilter filter) {
    return switch (filter) {
      AttendanceRecapFilter.all => true,
      AttendanceRecapFilter.present => isPresent,
      AttendanceRecapFilter.absent => isAbsent,
    };
  }

  factory AttendanceRecapStudent.fromJson(Map<String, dynamic> json) {
    final rawName = json['nama']?.toString();
    return AttendanceRecapStudent(
      idSiswa: json['id_siswa']?.toString() ?? '',
      nama: (rawName != null && rawName.isNotEmpty) ? rawName : 'Siswa',
      nisn: json['nisn']?.toString(),
      status: json['status']?.toString() ?? 'tidak_hadir',
      waktuScan: json['waktu_scan']?.toString(),
      keterangan: json['keterangan']?.toString(),
      nilaiPresensi: _toNullableDouble(json['nilai_presensi']),
      nilaiKuis: _toNullableDouble(json['nilai_kuis']),
      nilaiHarianFinal: _toNullableDouble(json['nilai_harian_final']),
      catatanPenilaian: json['catatan_penilaian']?.toString(),
      statusBintang: json['status_bintang'] == true,
    );
  }
}

class AttendanceRecap {
  final AttendanceRecapSession session;
  final AttendanceRecapSummary summary;
  final List<AttendanceRecapQuizOption> quizOptions;
  final List<AttendanceRecapStudent> students;

  const AttendanceRecap({
    required this.session,
    required this.summary,
    required this.quizOptions,
    required this.students,
  });

  List<AttendanceRecapStudent> filteredStudents(AttendanceRecapFilter filter) =>
      students.where((student) => student.matchesFilter(filter)).toList();

  factory AttendanceRecap.fromJson(Map<String, dynamic> json) {
    final sessionMap = json['sesi'] is Map
        ? Map<String, dynamic>.from(json['sesi'] as Map)
        : <String, dynamic>{};
    final summaryMap = json['ringkasan'] is Map
        ? Map<String, dynamic>.from(json['ringkasan'] as Map)
        : <String, dynamic>{};
    final rawQuizOptions = json['quiz_opsi'] is List
        ? json['quiz_opsi'] as List
        : const <dynamic>[];
    final rawStudents =
        json['siswa'] is List ? json['siswa'] as List : const <dynamic>[];

    return AttendanceRecap(
      session: AttendanceRecapSession.fromJson(sessionMap),
      summary: AttendanceRecapSummary.fromJson(summaryMap),
      quizOptions: rawQuizOptions
          .whereType<Map>()
          .map(
            (item) => AttendanceRecapQuizOption.fromJson(
              Map<String, dynamic>.from(item),
            ),
          )
          .where((option) => option.kodeKuis.isNotEmpty)
          .toList(),
      students: rawStudents
          .whereType<Map>()
          .map(
            (item) => AttendanceRecapStudent.fromJson(
              Map<String, dynamic>.from(item),
            ),
          )
          .toList(),
    );
  }
}

class StudentAttendanceInput {
  final String status;
  final String? keterangan;
  final double? nilai;
  final String? catatanPenilaian;
  final bool isStar;

  const StudentAttendanceInput({
    required this.status,
    this.keterangan,
    this.nilai,
    this.catatanPenilaian,
    required this.isStar,
  });

  static ({StudentAttendanceInput? input, String? error}) validate({
    required String status,
    required String keteranganRaw,
    required String scoreRaw,
    required String assessmentNoteRaw,
    required bool isStar,
  }) {
    final trimmedScore = scoreRaw.trim();
    double? parsedScore;
    if (status == 'hadir' && trimmedScore.isNotEmpty) {
      parsedScore = double.tryParse(trimmedScore.replaceAll(',', '.'));
      if (parsedScore == null || parsedScore < 0 || parsedScore > 100) {
        return (
          input: null,
          error: 'Nilai harian harus angka antara 0 sampai 100.',
        );
      }
    }

    final trimmedKeterangan = keteranganRaw.trim();
    final trimmedAssessmentNote = assessmentNoteRaw.trim();

    return (
      input: StudentAttendanceInput(
        status: status,
        keterangan: trimmedKeterangan.isEmpty ? null : trimmedKeterangan,
        nilai: status == 'hadir' ? parsedScore : null,
        catatanPenilaian: status == 'hadir' && trimmedAssessmentNote.isNotEmpty
            ? trimmedAssessmentNote
            : null,
        isStar: status == 'hadir' ? isStar : false,
      ),
      error: null,
    );
  }
}

class DailyQuizConfigInput {
  final String? kodeKuis;
  final int? bobotKuis;

  const DailyQuizConfigInput({this.kodeKuis, this.bobotKuis});

  static ({DailyQuizConfigInput? input, String? error}) validate({
    required String? kodeKuis,
    required String weightRaw,
  }) {
    final trimmedKode = kodeKuis?.trim();
    if (trimmedKode == null || trimmedKode.isEmpty) {
      return (
        input: const DailyQuizConfigInput(kodeKuis: null, bobotKuis: null),
        error: null,
      );
    }

    final parsedWeight = int.tryParse(weightRaw.trim());
    if (parsedWeight == null || parsedWeight < 0 || parsedWeight > 100) {
      return (
        input: null,
        error: 'Bobot quiz harus angka antara 0 sampai 100.',
      );
    }

    return (
      input: DailyQuizConfigInput(
        kodeKuis: trimmedKode,
        bobotKuis: parsedWeight,
      ),
      error: null,
    );
  }
}
