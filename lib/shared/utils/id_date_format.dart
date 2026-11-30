/// Format tanggal/waktu berbahasa Indonesia untuk fitur presensi.
///
/// Server memakai zona WIB (UTC+7) dan mengirim waktu dalam ISO 8601 beserta offset.
/// Semua tampilan dan input di sini diperlakukan sebagai waktu dinding WIB, sehingga hasilnya
/// sama di perangkat dengan zona waktu berapa pun.
const Duration wibOffset = Duration(hours: 7);

const List<String> _monthShort = [
  'Jan',
  'Feb',
  'Mar',
  'Apr',
  'Mei',
  'Jun',
  'Jul',
  'Agu',
  'Sep',
  'Okt',
  'Nov',
  'Des',
];

const List<String> _dayNames = [
  'Senin',
  'Selasa',
  'Rabu',
  'Kamis',
  'Jumat',
  'Sabtu',
  'Minggu',
];

String _two(int n) => n.toString().padLeft(2, '0');

/// Nama hari dari angka ISO (1 = Senin ... 7 = Minggu). Di luar rentang -> string kosong.
String dayNameId(int isoWeekday) {
  if (isoWeekday < 1 || isoWeekday > 7) return '';
  return _dayNames[isoWeekday - 1];
}

/// Mengubah sebuah instan waktu menjadi waktu dinding WIB (field-nya yang dipakai untuk tampil).
DateTime toWib(DateTime value) => value.toUtc().add(wibOffset);

/// Waktu dinding WIB saat ini.
DateTime nowWib() => toWib(DateTime.now());

/// Membaca nilai ISO 8601 dari API menjadi waktu dinding WIB. Null jika tidak valid.
DateTime? parseApiDateTime(dynamic value) {
  if (value == null) return null;
  final parsed = DateTime.tryParse(value.toString());
  if (parsed == null) return null;
  // Teks tanpa offset dianggap sudah WIB; teks dengan offset dikonversi.
  final hasOffset = RegExp(r'(Z|[+-]\d{2}:?\d{2})$')
      .hasMatch(value.toString().trim());
  return hasOffset ? toWib(parsed) : parsed;
}

String formatTimeId(DateTime value) =>
    '${_two(value.hour)}:${_two(value.minute)}';

String formatDateId(DateTime value) =>
    '${value.day} ${_monthShort[value.month - 1]} ${value.year}';

String formatDateTimeId(DateTime value) =>
    '${formatDateId(value)}, ${formatTimeId(value)}';

/// Format tanggal untuk API: YYYY-MM-DD.
String toApiDate(DateTime value) =>
    '${value.year.toString().padLeft(4, '0')}-${_two(value.month)}-${_two(value.day)}';

/// Format tanggal-waktu lokal WIB untuk API: YYYY-MM-DD HH:mm.
String toApiDateTime(DateTime value) =>
    '${toApiDate(value)} ${formatTimeId(value)}';
