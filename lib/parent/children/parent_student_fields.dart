extension ParentStudentFields on Map<String, dynamic> {
  String? get studentId {
    for (final field in ['id_pengguna', 'id_user']) {
      final id = this[field]?.toString().trim();
      if (id != null && id.isNotEmpty) return id;
    }
    return null;
  }

  String? get studentName {
    for (final field in ['nama_pengguna', 'nama']) {
      final name = this[field]?.toString().trim();
      if (name != null && name.isNotEmpty) return name;
    }
    return null;
  }

  String get studentDisplayName => studentName ?? 'Nama belum tersedia';

  String? get educationLevelCode =>
      (this['kode_jenjang'] ?? this['id_jenjang'])?.toString();
}
