// =============================================================================
// quiz_models.dart
// -----------------------------------------------------------------------------
// Model data untuk fitur Quiz (Sinkron dengan Database & Backend Laravel).
//
// Hierarki data:
//   QuizModel
//    ├── soal        : List<QuestionModel>
//    │      └── pilihan : List<OptionModel>
//    └── userResult  : QuizUserResult? (hasil pengerjaan siswa yang sedang login)
// =============================================================================

/// Mengubah nilai dinamis menjadi int?. Mengembalikan null jika gagal/kosong.
int? _toIntOrNull(dynamic value) {
  if (value == null) return null;
  if (value is int) return value;
  return int.tryParse(value.toString());
}

/// Mengubah nilai dinamis menjadi int, dengan nilai cadangan [fallback].
int _toInt(dynamic value, {int fallback = 0}) {
  return _toIntOrNull(value) ?? fallback;
}

/// Mengubah nilai dinamis menjadi bool.
bool _toBool(dynamic value) {
  if (value is bool) return value;
  if (value is num) return value == 1;
  if (value is String) {
    final v = value.toLowerCase();
    return v == '1' || v == 'true';
  }
  return false;
}

/// Mengubah nilai dinamis menjadi String?, null tetap null.
String? _toStringOrNull(dynamic value) => value?.toString();

/// Memetakan list JSON menjadi list objek dengan aman.
List<T> _parseList<T>(dynamic raw, T Function(Map<String, dynamic>) builder) {
  if (raw is! List) return [];
  return raw
      .whereType<Map>()
      .map((e) => builder(Map<String, dynamic>.from(e)))
      .toList();
}

// -----------------------------------------------------------------------------
// ENUM JENIS SOAL
// -----------------------------------------------------------------------------
enum JenisSoal {
  kuis,
  trueFalse,
  isianSingkat;

  String get apiValue {
    switch (this) {
      case JenisSoal.kuis:
        return 'kuis';
      case JenisSoal.trueFalse:
        return 'true_false';
      case JenisSoal.isianSingkat:
        return 'isian_singkat';
    }
  }

  static JenisSoal fromApi(String? value) {
    switch (value) {
      case 'true_false':
        return JenisSoal.trueFalse;
      case 'isian_singkat':
        return JenisSoal.isianSingkat;
      case 'kuis':
      default:
        return JenisSoal.kuis;
    }
  }
}

// =============================================================================
// OPTION MODEL - satu pilihan jawaban
// =============================================================================
class OptionModel {
  final int? idPilihan;
  final String label;
  final String teksPilihan;
  final bool isCorrect;

  const OptionModel({
    this.idPilihan,
    required this.label,
    required this.teksPilihan,
    required this.isCorrect,
  });

  factory OptionModel.fromJson(Map<String, dynamic> json) {
    return OptionModel(
      idPilihan: _toIntOrNull(json['id_pilihan']),
      label: (json['label_pilihan'] ?? json['label'])?.toString() ?? '',
      teksPilihan: json['teks_pilihan']?.toString() ?? '',
      isCorrect: _toBool(json['status_benar'] ?? json['is_correct']),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      if (idPilihan != null) 'id_pilihan': idPilihan,
      'label': label,
      'teks_pilihan': teksPilihan,
      'is_correct': isCorrect,
    };
  }

  OptionModel copyWith({
    int? idPilihan,
    String? label,
    String? teksPilihan,
    bool? isCorrect,
  }) {
    return OptionModel(
      idPilihan: idPilihan ?? this.idPilihan,
      label: label ?? this.label,
      teksPilihan: teksPilihan ?? this.teksPilihan,
      isCorrect: isCorrect ?? this.isCorrect,
    );
  }
}

// =============================================================================
// QUESTION MODEL - satu butir soal
// =============================================================================
class QuestionModel {
  final String? idSoal;
  final String? kodeSoal;
  final String pertanyaan;
  final String? idJenisSoal;
  final JenisSoal jenisSoal;
  final String? jawabanBenar;
  final int poin;
  final int durasiDetik;
  final String? fotoSoal;
  final List<OptionModel> pilihan;
  final bool isBank;
  final String? sumberLabel;
  final String? idMapel;
  final String? mapelNama;
  final String? idJenjang;
  final String? jenjangNama;
  final String tingkatSoal;
  final String? penulisNama;
  final String? fotoUrl;

  const QuestionModel({
    this.idSoal,
    this.kodeSoal,
    required this.pertanyaan,
    this.idJenisSoal,
    this.jenisSoal = JenisSoal.kuis,
    this.jawabanBenar,
    this.poin = 10,
    this.durasiDetik = 20,
    this.fotoSoal,
    this.pilihan = const [],
    this.isBank = false,
    this.sumberLabel,
    this.idMapel,
    this.mapelNama,
    this.idJenjang,
    this.jenjangNama,
    this.tingkatSoal = 'sedang',
    this.penulisNama,
    this.fotoUrl,
  });

  int get correctAnswerIndex {
    return pilihan.indexWhere((p) => p.isCorrect);
  }

  OptionModel? get correctOption {
    final idx = correctAnswerIndex;
    return idx >= 0 ? pilihan[idx] : null;
  }

  bool get hasPertanyaan => pertanyaan.trim().isNotEmpty;
  bool get hasFoto => (fotoSoal != null && fotoSoal!.trim().isNotEmpty) || (fotoUrl != null && fotoUrl!.trim().isNotEmpty);
  String get displayTitle =>
      hasPertanyaan ? pertanyaan : (hasFoto ? '🖼️ [Gambar Soal]' : 'Pertanyaan');

  factory QuestionModel.fromJson(Map<String, dynamic> json) {
    final jenisStr = json['jenis_soal']?.toString();
    final idJenis = _toStringOrNull(
      json['kode_jenis_soal'] ?? json['id_jenis_soal'],
    );

    JenisSoal jenis;
    if (jenisStr != null && jenisStr.isNotEmpty) {
      jenis = JenisSoal.fromApi(jenisStr);
    } else if (idJenis == 'SOAL-BS' || idJenis == '3') {
      jenis = JenisSoal.trueFalse;
    } else if (idJenis == 'SOAL-ESAI' || idJenis == '2') {
      jenis = JenisSoal.isianSingkat;
    } else {
      jenis = JenisSoal.kuis;
    }

    final bool isBank =
        _toBool(json['is_bank']) ||
        (json['kode_kuis'] == null &&
            json['id_quiz'] == null &&
            json['sumber_label'] != null);
    final String? fotoSoal = _toStringOrNull(json['foto_soal']);
    final String? fotoUrl = _toStringOrNull(json['foto_url']);

    return QuestionModel(
      idSoal: _toStringOrNull(json['kode_soal'] ?? json['id_soal']),
      kodeSoal: _toStringOrNull(json['kode_soal']),
      pertanyaan:
          (json['teks_pertanyaan'] ?? json['pertanyaan'])?.toString() ?? '',
      idJenisSoal: idJenis,
      jenisSoal: jenis,
      jawabanBenar: _toStringOrNull(json['jawaban_benar']),
      poin: _toInt(json['poin_soal'] ?? json['poin'], fallback: 10),
      durasiDetik: _toInt(json['durasi_detik'], fallback: 20),
      fotoSoal: fotoSoal,
      pilihan: _parseList(json['pilihan'], OptionModel.fromJson),
      isBank: isBank,
      sumberLabel: _toStringOrNull(json['sumber_label']),
      idMapel: _toStringOrNull(json['kode_mapel'] ?? json['id_mapel']),
      mapelNama: _toStringOrNull(json['mapel_nama'] ?? json['nama_mapel']),
      idJenjang: _toStringOrNull(json['kode_jenjang'] ?? json['id_jenjang']),
      jenjangNama: _toStringOrNull(
        json['jenjang_nama'] ?? json['nama_jenjang'],
      ),
      tingkatSoal: _toStringOrNull(json['tingkat_soal']) ?? 'sedang',
      penulisNama: _toStringOrNull(json['penulis_nama']),
      fotoUrl: fotoUrl,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      if (kodeSoal != null || idSoal != null) 'kode_soal': kodeSoal ?? idSoal,
      'teks_pertanyaan': pertanyaan,
      'pertanyaan': pertanyaan,
      'kode_jenis_soal': idJenisSoal ??
          (jenisSoal == JenisSoal.trueFalse
              ? 'SOAL-BS'
              : (jenisSoal == JenisSoal.isianSingkat ? 'SOAL-ESAI' : 'SOAL-PG')),
      'jenis_soal': jenisSoal.apiValue,
      'jawaban_benar': jawabanBenar ?? (correctOption?.label ?? 'A'),
      'poin_soal': poin,
      'poin': poin,
      'durasi_detik': durasiDetik,
      'pilihan': pilihan.map((e) => e.toJson()).toList(),
      'is_bank': isBank,
      if (sumberLabel != null) 'sumber_label': sumberLabel,
      if (idMapel != null) 'kode_mapel': idMapel,
      if (mapelNama != null) 'mapel_nama': mapelNama,
      if (idJenjang != null) 'kode_jenjang': idJenjang,
      if (jenjangNama != null) 'jenjang_nama': jenjangNama,
      'tingkat_soal': tingkatSoal,
      if (penulisNama != null) 'penulis_nama': penulisNama,
      if (fotoUrl != null) 'foto_url': fotoUrl,
    };
  }

  QuestionModel copyWith({
    String? idSoal,
    String? kodeSoal,
    String? pertanyaan,
    String? idJenisSoal,
    JenisSoal? jenisSoal,
    String? jawabanBenar,
    int? poin,
    int? durasiDetik,
    String? fotoSoal,
    List<OptionModel>? pilihan,
    bool? isBank,
    String? sumberLabel,
    String? idMapel,
    String? mapelNama,
    String? idJenjang,
    String? jenjangNama,
    String? tingkatSoal,
    String? penulisNama,
    String? fotoUrl,
  }) {
    return QuestionModel(
      idSoal: idSoal ?? this.idSoal,
      kodeSoal: kodeSoal ?? this.kodeSoal,
      pertanyaan: pertanyaan ?? this.pertanyaan,
      idJenisSoal: idJenisSoal ?? this.idJenisSoal,
      jenisSoal: jenisSoal ?? this.jenisSoal,
      jawabanBenar: jawabanBenar ?? this.jawabanBenar,
      poin: poin ?? this.poin,
      durasiDetik: durasiDetik ?? this.durasiDetik,
      fotoSoal: fotoSoal ?? this.fotoSoal,
      pilihan: pilihan ?? this.pilihan,
      isBank: isBank ?? this.isBank,
      sumberLabel: sumberLabel ?? this.sumberLabel,
      idMapel: idMapel ?? this.idMapel,
      mapelNama: mapelNama ?? this.mapelNama,
      idJenjang: idJenjang ?? this.idJenjang,
      jenjangNama: jenjangNama ?? this.jenjangNama,
      tingkatSoal: tingkatSoal ?? this.tingkatSoal,
      penulisNama: penulisNama ?? this.penulisNama,
      fotoUrl: fotoUrl ?? this.fotoUrl,
    );
  }
}

// =============================================================================
// QUIZ USER RESULT - riwayat hasil kuis siswa
// =============================================================================
class QuizUserResult {
  final int idHasil;
  final int totalPoin;
  final int poinDidapat;
  final bool isLulus;
  final String? waktuDapat;

  const QuizUserResult({
    required this.idHasil,
    required this.totalPoin,
    required this.poinDidapat,
    required this.isLulus,
    this.waktuDapat,
  });

  factory QuizUserResult.fromJson(Map<String, dynamic> json) {
    return QuizUserResult(
      idHasil: _toInt(json['id_hasil']),
      totalPoin: _toInt(json['total_poin']),
      poinDidapat: _toInt(json['poin_didapat']),
      isLulus: _toBool(json['status_lulus'] ?? json['is_lulus']),
      waktuDapat: _toStringOrNull(json['waktu_pengerjaan'] ?? json['waktu_dapat']),
    );
  }
}

// =============================================================================
// QUIZ SUBMISSION RESULT - respons selesai submit kuis dari API
// =============================================================================
class QuizSubmissionResult {
  final int idHasil;
  final String idQuiz;
  final String judul;
  final int poinDidapat;
  final int totalPoin;
  final double persentase;
  final int benar;
  final int salah;
  final int totalSoal;
  final bool isLulus;
  final int poinDiberikan;
  final List<Map<String, dynamic>> evaluasi;

  const QuizSubmissionResult({
    required this.idHasil,
    required this.idQuiz,
    required this.judul,
    required this.poinDidapat,
    required this.totalPoin,
    required this.persentase,
    required this.benar,
    required this.salah,
    required this.totalSoal,
    required this.isLulus,
    required this.poinDiberikan,
    this.evaluasi = const [],
  });

  factory QuizSubmissionResult.fromJson(Map<String, dynamic> json) {
    return QuizSubmissionResult(
      idHasil: _toInt(json['id_hasil']),
      idQuiz: (json['kode_kuis'] ?? json['id_quiz'])?.toString() ?? '',
      judul: (json['judul_kuis'] ?? json['judul'])?.toString() ?? '',
      poinDidapat: _toInt(json['poin_didapat']),
      totalPoin: _toInt(json['total_poin']),
      persentase: (json['persentase'] is num) ? (json['persentase'] as num).toDouble() : 0.0,
      benar: _toInt(json['benar']),
      salah: _toInt(json['salah']),
      totalSoal: _toInt(json['total_soal']),
      isLulus: _toBool(json['status_lulus'] ?? json['is_lulus']),
      poinDiberikan: _toInt(json['poin_diberikan']),
      evaluasi: (json['evaluasi'] is List) ? List<Map<String, dynamic>>.from(json['evaluasi']) : const [],
    );
  }
}

// =============================================================================
// TINGKAT KELAS MODEL - tingkatan kelas per jenjang
// =============================================================================
class TingkatKelasModel {
  final String idTingkat;
  final String idJenjang;
  final String nama;
  final int urutan;
  final String? namaJenjang;

  const TingkatKelasModel({
    required this.idTingkat,
    required this.idJenjang,
    required this.nama,
    required this.urutan,
    this.namaJenjang,
  });

  factory TingkatKelasModel.fromJson(Map<String, dynamic> json) {
    return TingkatKelasModel(
      idTingkat:
          (json['kode_tingkat_kelas'] ?? json['id_tingkat'])?.toString() ?? '',
      idJenjang: (json['kode_jenjang'] ?? json['id_jenjang'])?.toString() ?? '',
      nama:
          (json['nama_tingkat_kelas'] ?? json['nama'])?.toString() ?? '',
      urutan: _toInt(json['urutan_tingkat'] ?? json['urutan']),
      namaJenjang: _toStringOrNull(json['nama_jenjang']),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'kode_tingkat_kelas': idTingkat,
      'kode_jenjang': idJenjang,
      'nama_tingkat_kelas': nama,
      'urutan_tingkat': urutan,
      if (namaJenjang != null) 'nama_jenjang': namaJenjang,
    };
  }
}

// =============================================================================
// MAPEL MODEL - mata pelajaran
// =============================================================================
class MapelModel {
  final String idMapel;
  final String namaMapel;
  final String? idJenjang;
  final String? namaJenjang;
  final String? deskripsi;
  final String? icon;

  const MapelModel({
    required this.idMapel,
    required this.namaMapel,
    this.idJenjang,
    this.namaJenjang,
    this.deskripsi,
    this.icon,
  });

  factory MapelModel.fromJson(Map<String, dynamic> json) {
    return MapelModel(
      idMapel: (json['kode_mapel'] ?? json['id_mapel'])?.toString() ?? '',
      namaMapel: json['nama_mapel']?.toString() ?? '',
      idJenjang: _toStringOrNull(json['kode_jenjang'] ?? json['id_jenjang']),
      namaJenjang: _toStringOrNull(json['nama_jenjang']),
      deskripsi: _toStringOrNull(json['deskripsi_mapel'] ?? json['deskripsi']),
      icon: _toStringOrNull(json['ikon_mapel'] ?? json['icon']),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'kode_mapel': idMapel,
      'nama_mapel': namaMapel,
      if (idJenjang != null) 'kode_jenjang': idJenjang,
      if (namaJenjang != null) 'nama_jenjang': namaJenjang,
      if (deskripsi != null) 'deskripsi_mapel': deskripsi,
      if (icon != null) 'ikon_mapel': icon,
    };
  }
}

// =============================================================================
// QUIZ MODEL - satu kuis utuh
// =============================================================================
class QuizModel {
  final String idQuiz;
  final String? kodeQuiz;
  final String judul;
  final String? deskripsi;

  // --- Kategori / relasi ---
  final String? idJenjang;
  final String? namaJenjang;
  final String? idTingkatKelas;
  final String? namaTingkatKelas;
  final String? idMapel;
  final String? namaMapel;
  final String? idPembuat;
  final String? namaPembuat;
  final String? idTingkatQuiz;
  final String? namaTingkat;
  final String? idTipeQuiz;
  final String? namaTipe;

  // --- Pengaturan pengerjaan ---
  final String modePengerjaan;
  final int? durasiTotalMenit;
  final String? waktuKadaluarsa;
  final bool isExpired;
  final String? token;
  final bool requiresToken;

  // --- Status ---
  final String progressQuiz;
  final bool isDraft;

  // --- Tampilan ---
  final String? fotoQuiz;
  final String? coverUrl;
  final String opsiPreview;

  // --- Statistik ---
  final int questionsCount;
  final int participantsCount;
  final int totalPoints;

  /// Riwayat hasil kuis siswa yang sedang login (null jika belum dikerjakan / admin).
  final QuizUserResult? userResult;

  /// True jika kuis bertipe Wayground (timer tiap butir soal).
  bool get isWayground => modePengerjaan.toLowerCase() == 'wayground';

  /// True jika siswa sudah mengerjakan kuis ini.
  bool get hasTaken => userResult != null;

  /// True jika siswa sudah lulus pada kuis ini.
  bool get isPassed => userResult?.isLulus ?? false;

  /// Mencari foto soal pertama yang tersedia di dalam butir kuis
  String? get firstSoalFoto {
    for (final item in soal) {
      if (item.fotoSoal != null && item.fotoSoal!.trim().isNotEmpty) {
        return item.fotoSoal!.trim();
      }
    }
    return null;
  }

  /// Cover efektif yang memprioritaskan cover kuis atau foto soal
  String? get effectiveCoverUrl {
    if (coverUrl != null && coverUrl!.isNotEmpty && !coverUrl!.contains('latarQuizDefault.webp')) {
      return coverUrl;
    }
    if (fotoQuiz != null && fotoQuiz!.isNotEmpty && !fotoQuiz!.startsWith('soal/foto/')) {
      return fotoQuiz;
    }
    final soalFoto = firstSoalFoto;
    if (soalFoto != null) {
      return soalFoto;
    }
    return coverUrl;
  }

  /// Daftar butir soal di dalam kuis.
  final List<QuestionModel> soal;

  const QuizModel({
    required this.idQuiz,
    this.kodeQuiz,
    required this.judul,
    this.deskripsi,
    this.idJenjang,
    this.namaJenjang,
    this.idTingkatKelas,
    this.namaTingkatKelas,
    this.idMapel,
    this.namaMapel,
    this.idPembuat,
    this.namaPembuat,
    this.idTingkatQuiz,
    this.namaTingkat,
    this.idTipeQuiz,
    this.namaTipe,
    this.modePengerjaan = 'wayground',
    this.durasiTotalMenit,
    this.waktuKadaluarsa,
    this.isExpired = false,
    this.token,
    this.requiresToken = false,
    this.progressQuiz = 'Draft',
    this.isDraft = true,
    this.fotoQuiz,
    this.coverUrl,
    this.opsiPreview = 'lengkap',
    this.questionsCount = 0,
    this.participantsCount = 0,
    this.totalPoints = 0,
    this.userResult,
    this.soal = const [],
  });

  factory QuizModel.fromJson(Map<String, dynamic> json) {
    final soalList = _parseList(json['soal'], QuestionModel.fromJson);

    return QuizModel(
      idQuiz: (json['kode_kuis'] ?? json['id_quiz'])?.toString() ?? '',
      kodeQuiz: _toStringOrNull(json['kode_kuis'] ?? json['kode_quiz']),
      judul: (json['judul_kuis'] ?? json['judul'])?.toString() ?? '',
      deskripsi: _toStringOrNull(json['deskripsi_kuis'] ?? json['deskripsi']),
      idJenjang: _toStringOrNull(json['kode_jenjang'] ?? json['id_jenjang']),
      namaJenjang: _toStringOrNull(json['nama_jenjang']),
      idTingkatKelas: _toStringOrNull(
        json['kode_tingkat_kelas'] ?? json['id_tingkat_kelas'],
      ),
      namaTingkatKelas: _toStringOrNull(json['nama_tingkat_kelas']),
      idMapel: _toStringOrNull(json['kode_mapel'] ?? json['id_mapel']),
      namaMapel: _toStringOrNull(json['nama_mapel']),
      idPembuat: _toStringOrNull(json['id_pembuat']),
      namaPembuat: _toStringOrNull(json['nama_pembuat']),
      idTingkatQuiz: _toStringOrNull(
        json['kode_tingkat_kuis'] ?? json['id_tingkatquiz'],
      ),
      namaTingkat: _toStringOrNull(json['nama_tingkat']),
      idTipeQuiz: _toStringOrNull(
        json['kode_tipe_kuis'] ?? json['id_tipequiz'],
      ),
      namaTipe: _toStringOrNull(json['nama_tipe']),
      modePengerjaan: json['mode_pengerjaan']?.toString() ?? 'wayground',
      durasiTotalMenit: _toIntOrNull(json['durasi_total_menit']),
      waktuKadaluarsa: _toStringOrNull(json['waktu_kadaluarsa']),
      isExpired: _toBool(json['is_expired']),
      token: _toStringOrNull(json['token_kuis'] ?? json['token']),
      requiresToken: _toBool(json['requires_token']),
      progressQuiz:
          (json['status_kuis'] ?? json['proggressQuiz'])?.toString() ?? 'Draf',
      isDraft: json.containsKey('is_draft') ? _toBool(json['is_draft']) : true,
      fotoQuiz: _toStringOrNull(json['foto_kuis'] ?? json['foto_quiz']),
      coverUrl: _toStringOrNull(json['cover_url']),
      opsiPreview:
          (json['opsi_pratinjau'] ?? json['opsi_preview'])?.toString() ??
          'lengkap',
      questionsCount: _toInt(
        json['questions_count'],
        fallback: soalList.length,
      ),
      participantsCount: _toInt(json['participants_count']),
      totalPoints: _toInt(
        json['total_points'],
        fallback: soalList.fold<int>(0, (sum, item) => sum + item.poin),
      ),
      userResult: json['user_result'] is Map<String, dynamic>
          ? QuizUserResult.fromJson(json['user_result'])
          : null,
      soal: soalList,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      if (idQuiz.isNotEmpty) 'kode_kuis': idQuiz,
      'judul_kuis': judul,
      'deskripsi_kuis': deskripsi,
      'kode_jenjang': idJenjang,
      if (idTingkatKelas != null) 'kode_tingkat_kelas': idTingkatKelas,
      if (namaTingkatKelas != null) 'nama_tingkat_kelas': namaTingkatKelas,
      if (idMapel != null) 'kode_mapel': idMapel,
      if (namaMapel != null) 'nama_mapel': namaMapel,
      'kode_tingkat_kuis': idTingkatQuiz,
      'kode_tipe_kuis': idTipeQuiz,
      'mode_pengerjaan': modePengerjaan,
      'durasi_total_menit': durasiTotalMenit,
      'waktu_kadaluarsa': waktuKadaluarsa,
      'token_kuis': token,
      'opsi_pratinjau': opsiPreview,
      'status_kuis': progressQuiz,
      'action_type': isDraft ? 'draft' : 'publish',
      'soal': soal.map((e) => e.toJson()).toList(),
    };
  }

  QuizModel copyWith({
    String? idQuiz,
    String? kodeQuiz,
    String? judul,
    String? deskripsi,
    String? idJenjang,
    String? namaJenjang,
    String? idTingkatKelas,
    String? namaTingkatKelas,
    String? idMapel,
    String? namaMapel,
    String? idPembuat,
    String? namaPembuat,
    String? idTingkatQuiz,
    String? namaTingkat,
    String? idTipeQuiz,
    String? namaTipe,
    String? modePengerjaan,
    int? durasiTotalMenit,
    String? waktuKadaluarsa,
    bool? isExpired,
    String? token,
    bool? requiresToken,
    String? progressQuiz,
    bool? isDraft,
    String? fotoQuiz,
    String? coverUrl,
    String? opsiPreview,
    int? questionsCount,
    int? participantsCount,
    int? totalPoints,
    QuizUserResult? userResult,
    List<QuestionModel>? soal,
  }) {
    return QuizModel(
      idQuiz: idQuiz ?? this.idQuiz,
      kodeQuiz: kodeQuiz ?? this.kodeQuiz,
      judul: judul ?? this.judul,
      deskripsi: deskripsi ?? this.deskripsi,
      idJenjang: idJenjang ?? this.idJenjang,
      namaJenjang: namaJenjang ?? this.namaJenjang,
      idTingkatKelas: idTingkatKelas ?? this.idTingkatKelas,
      namaTingkatKelas: namaTingkatKelas ?? this.namaTingkatKelas,
      idMapel: idMapel ?? this.idMapel,
      namaMapel: namaMapel ?? this.namaMapel,
      idPembuat: idPembuat ?? this.idPembuat,
      namaPembuat: namaPembuat ?? this.namaPembuat,
      idTingkatQuiz: idTingkatQuiz ?? this.idTingkatQuiz,
      namaTingkat: namaTingkat ?? this.namaTingkat,
      idTipeQuiz: idTipeQuiz ?? this.idTipeQuiz,
      namaTipe: namaTipe ?? this.namaTipe,
      modePengerjaan: modePengerjaan ?? this.modePengerjaan,
      durasiTotalMenit: durasiTotalMenit ?? this.durasiTotalMenit,
      waktuKadaluarsa: waktuKadaluarsa ?? this.waktuKadaluarsa,
      isExpired: isExpired ?? this.isExpired,
      token: token ?? this.token,
      requiresToken: requiresToken ?? this.requiresToken,
      progressQuiz: progressQuiz ?? this.progressQuiz,
      isDraft: isDraft ?? this.isDraft,
      fotoQuiz: fotoQuiz ?? this.fotoQuiz,
      coverUrl: coverUrl ?? this.coverUrl,
      opsiPreview: opsiPreview ?? this.opsiPreview,
      questionsCount: questionsCount ?? this.questionsCount,
      participantsCount: participantsCount ?? this.participantsCount,
      totalPoints: totalPoints ?? this.totalPoints,
      userResult: userResult ?? this.userResult,
      soal: soal ?? this.soal,
    );
  }
}
