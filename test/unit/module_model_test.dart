import 'package:flutter_test/flutter_test.dart';
import 'package:arrava_mobile/admin/modules/models/module_model.dart';
import 'package:arrava_mobile/shared/utils/id_date_format.dart';

void main() {
  group('ModuleModel Unit Tests', () {
    test('ModuleModel.fromJson should parse valid JSON correctly', () {
      final json = {
        'kode_modul': 'MDL-0010',
        'judul_modul': 'Belajar Matematika',
        'berkas_materi': 'materi.pdf',
        'tipe_berkas': 'pdf',
        'kode_tipe_modul': 'MDL-PDF',
        'kode_jenjang': 'JNJ-SD',
        'status_modul': 'Tersedia',
      };

      final model = ModuleModel.fromJson(json);

      expect(model.idModul, 'MDL-0010');
      expect(model.judulModul, 'Belajar Matematika');
      expect(model.fileMateri, 'materi.pdf');
      expect(model.tipeFile, 'pdf');
      expect(model.idTipeModul, 'MDL-PDF');
      expect(model.idJenjang, 'JNJ-SD');
      expect(model.progressModul, 'Tersedia');
    });

    test(
      'ModuleModel.fromJson should parse enriched video and progress fields',
      () {
        final json = {
          'kode_modul': 'MDL-0012',
          'judul_modul': 'Video Gravitasi Fisika',
          'berkas_materi': 'https://youtube.com/watch?v=abcdefghijk',
          'file_url': 'https://youtube.com/watch?v=abcdefghijk',
          'tipe_berkas': 'video',
          'kode_tipe_modul': 'MDL-VIDEO',
          'nama_tipe': 'Video',
          'kode_jenjang': 'JNJ-SMA',
          'nama_jenjang': 'SMA',
          'kode_kuis': 'KUIS-0007',
          'quiz': {
            'kode_kuis': 'KUIS-0007',
            'judul_kuis': 'Kuis Fisika Gravitasi',
          },
          'status_modul': 'Tersedia',
          'foto_url': 'http://127.0.0.1:8000/storage/covers/sample.jpg',
          'poin_modul': 60,
          'is_video': true,
          'is_pdf': false,
          'youtube_id': 'abcdefghijk',
          'progres': {
            'materi_selesai': true,
            'kuis_selesai': false,
            'kuis_lulus': false,
            'status_tuntas': false,
            'poin_didapat': 0,
          },
        };

        final model = ModuleModel.fromJson(json);

        expect(model.idModul, 'MDL-0012');
        expect(model.judulModul, 'Video Gravitasi Fisika');
        expect(model.isVideo, isTrue);
        expect(model.isPdf, isFalse);
        expect(model.youtubeId, 'abcdefghijk');
        expect(model.quizJudul, 'Kuis Fisika Gravitasi');
        expect(model.isMateriSelesai, isTrue);
        expect(model.isTuntas, isFalse);
        expect(model.poinModul, 60);
      },
    );

    test('ModuleModel.fromJson should parse module creation date in WIB', () {
      final model = ModuleModel.fromJson({
        'kode_modul': 'MDL-0120',
        'judul_modul': 'Modul tanggal',
        'created_at': '2026-12-03T16:30:00.000Z',
      });

      expect(
        [
          model.createdAt?.year,
          model.createdAt?.month,
          model.createdAt?.day,
          model.createdAt?.hour,
          model.createdAt?.minute,
        ],
        [2026, 12, 3, 23, 30],
      );
      expect(formatDateId(model.createdAt!), '3 Des 2026');
    });

    test(
      'ModuleModel.fromJson should handle null and default values safely',
      () {
        final json = <String, dynamic>{};

        final model = ModuleModel.fromJson(json);

        expect(model.idModul, '');
        expect(model.judulModul, '');
        expect(model.fileMateri, isNull);
        expect(model.createdAt, isNull);
        expect(model.idJenjang, isNull);
        expect(model.isMateriSelesai, isFalse);
        expect(model.isTuntas, isFalse);
        expect(model.isVideo, isFalse);
      },
    );

    test('ModuleModel.toJson should serialize fields accurately', () {
      final model = ModuleModel(
        idModul: 'MDL-0005',
        judulModul: 'Fisika Dasar',
        fileMateri: 'fisika.pdf',
        tipeFile: 'pdf',
        idTipeModul: 'MDL-VIDEO',
        idJenjang: 'JNJ-SMA',
        progressModul: 'Draf',
      );

      final json = model.toJson();

      expect(json['kode_modul'], 'MDL-0005');
      expect(json['judul_modul'], 'Fisika Dasar');
      expect(json['berkas_materi'], 'fisika.pdf');
      expect(json['status_modul'], 'Draf');
    });
  });
}
