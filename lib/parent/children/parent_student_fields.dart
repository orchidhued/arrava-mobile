extension ParentStudentFields on Map<String, dynamic> {
  String? get studentId => (this['id_pengguna'] ?? this['id_user'])?.toString();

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
