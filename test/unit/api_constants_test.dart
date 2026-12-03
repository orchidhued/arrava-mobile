import 'package:flutter_test/flutter_test.dart';
import 'package:arrava_mobile/core/constants/api_constants.dart';

void main() {
  group('ApiConstants Tests', () {
    test('Endpoint paths should be formatted correctly with leading slash', () {
      expect(ApiConstants.login, '/login');
      expect(ApiConstants.logout, '/logout');
      expect(ApiConstants.me, '/me');
      expect(ApiConstants.modules, '/modules');
      expect(ApiConstants.quizzes, '/quizzes');
      expect(ApiConstants.studentDashboard, '/student/dashboard');
      expect(ApiConstants.parentDashboard, '/parent/dashboard');
      expect(ApiConstants.leaderboard, '/leaderboard');
      expect(ApiConstants.adminDashboard, '/admin/dashboard');
      expect(ApiConstants.teachers, '/teachers');
      expect(ApiConstants.students, '/students');
    });

    test('Student endpoints preserve Laravel string IDs', () {
      expect(ApiConstants.studentById('PGN-001'), '/students/PGN-001');
      expect(
        ApiConstants.studentJenjang('PGN-001'),
        '/students/PGN-001/jenjang',
      );
      expect(ApiConstants.studentStatus('PGN-001'), '/students/PGN-001/status');
    });

    test('BaseUrl should return valid URL containing /api', () {
      final url = Uri.parse(ApiConstants.baseUrl);
      expect(url.hasScheme, isTrue);
      expect(url.host, isNotEmpty);
      expect(url.path.endsWith('/api'), isTrue);
    });

    test('Media paths resolve to the API storage route', () {
      final expected = Uri.parse(ApiConstants.baseUrl)
          .replace(path: '/api/storage/profil-siswa/photo.jpg')
          .toString();
      expect(ApiConstants.resolveMediaUrl('profil-siswa/photo.jpg'), expected);
      expect(
        ApiConstants.resolveMediaUrl('/storage/profil-siswa/photo.jpg'),
        expected,
      );
      expect(
        ApiConstants.resolveMediaUrl('/api/storage/profil-siswa/photo.jpg'),
        expected,
      );
      expect(
        ApiConstants.resolveMediaUrl('api/storage/profil-siswa/photo.jpg'),
        expected,
      );
    });

    test('Media URLs on the local backend are normalized to the API host', () {
      final expected = Uri.parse(ApiConstants.baseUrl)
          .replace(path: '/api/storage/profil-siswa/photo.jpg')
          .toString();
      expect(
        ApiConstants.resolveMediaUrl(
          'http://localhost:8000/api/storage/profil-siswa/photo.jpg',
        ),
        expected,
      );
      expect(
        ApiConstants.resolveMediaUrl(
          'http://localhost:8000/storage/profil-siswa/photo.jpg',
        ),
        expected,
      );
    });
  });
}
