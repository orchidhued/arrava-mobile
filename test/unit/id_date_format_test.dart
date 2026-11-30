import 'package:arrava_mobile/shared/utils/id_date_format.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('id_date_format', () {
    test('dayNameId memetakan angka ISO ke nama hari', () {
      expect(dayNameId(1), 'Senin');
      expect(dayNameId(4), 'Kamis');
      expect(dayNameId(7), 'Minggu');
      expect(dayNameId(0), '');
      expect(dayNameId(8), '');
    });

    test('toApiDate dan toApiDateTime memakai format yang diminta server', () {
      final value = DateTime(2026, 11, 5, 8, 5);
      expect(toApiDate(value), '2026-11-05');
      expect(toApiDateTime(value), '2026-11-05 08:05');
    });

    test('format tampilan berbahasa Indonesia', () {
      final value = DateTime(2026, 11, 5, 8, 5);
      expect(formatTimeId(value), '08:05');
      expect(formatDateId(value), '5 Nov 2026');
      expect(formatDateTimeId(value), '5 Nov 2026, 08:05');
    });

    test('parseApiDateTime mengubah offset/UTC menjadi waktu dinding WIB', () {
      final withOffset = parseApiDateTime('2026-11-25T08:00:00+07:00')!;
      expect(
        [withOffset.year, withOffset.month, withOffset.day],
        [2026, 11, 25],
      );
      expect([withOffset.hour, withOffset.minute], [8, 0]);

      final utc = parseApiDateTime('2026-11-25T01:00:00Z')!;
      expect([utc.day, utc.hour], [25, 8]);

      // Melewati tengah malam: 20:00 UTC = 03:00 WIB hari berikutnya.
      final nextDay = parseApiDateTime('2026-11-25T20:00:00Z')!;
      expect([nextDay.day, nextDay.hour], [26, 3]);
    });

    test('parseApiDateTime menganggap teks tanpa offset sudah WIB', () {
      final value = parseApiDateTime('2026-11-25 08:30:00')!;
      expect([value.day, value.hour, value.minute], [25, 8, 30]);
    });

    test('parseApiDateTime aman untuk nilai kosong atau tidak valid', () {
      expect(parseApiDateTime(null), isNull);
      expect(parseApiDateTime('bukan tanggal'), isNull);
    });
  });
}
