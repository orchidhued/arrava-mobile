class ApiConstants {
  // Jika di Web / Chrome, atau di Android via USB adb reverse (adb reverse tcp:8000 tcp:8000): gunakan 127.0.0.1
  // Jika di Android via Wi-Fi langsung: gunakan IP Wi-Fi PC (192.168.18.4)
  static String get baseUrl {
    return 'https://arrava.my.id/api';
    // return 'http://127.0.0.1:8000/api';
  }

  static const String login = '/login';
  static const String loginOtp = '/login/otp';
  static const String loginOtpResend = '/login/otp/kirim-ulang';
  static const String passwordReset = '/lupa-password';
  static const String logout = '/logout';
  static const String me = '/me';
  static const String modules = '/modules';
  static const String quizzes = '/quizzes';
  static const String mapel = '/mapel';
  static const String tingkatKelas = '/tingkat-kelas';
  static String tingkatKelasByJenjang(String jenjangKode) =>
      '/tingkat-kelas/$jenjangKode';
  static const String studentDashboard = '/student/dashboard';
  static const String studentProfile = '/student/profile';
  static const String studentHeroTheme = '/student/hero-theme';
  static const String parentDashboard = '/parent/dashboard';
  static const String parentProfile = '/parent/profile';
  static const String parentPassword = '/parent/password';
  static const String leaderboard = '/leaderboard';
  static const String adminDashboard = '/admin/dashboard';
  static const String teachers = '/teachers';
  static const String students = '/students';
  static String studentById(String id) => '/students/$id';
  static String studentJenjang(String id) => '/students/$id/jenjang';
  static String studentStatus(String id) => '/students/$id/status';
  static const String activeAttendanceSessions = '/sesi-aktif';
  static const String notifikasiCheck = '/notifikasi/check';
  static const String notifikasiMarkRead = '/notifikasi/mark-read';
  static const String dungeon = '/dungeon';
  static const String dungeonRiwayat = '/dungeon/riwayat';
  static const String bankSoalData = '/soal/bank-data';
  static const String copyToBank = '/soal/copy-to-bank';
  static const String assignToQuiz = '/soal/assign-to-quiz';
  static String deleteSoal(String kodeSoal) => '/soal/$kodeSoal';
  static String attendanceRecap(String sessionId) => '/sesi/$sessionId/rekap';
  static String attendanceUpdateStudentStatus(
    String sessionId,
    String studentId,
  ) => '/sesi/$sessionId/siswa/$studentId/status';
  static String attendanceUpdateStudentAssessment(
    String sessionId,
    String studentId,
  ) => '/sesi/$sessionId/siswa/$studentId/penilaian';
  static String attendanceSessionDailyQuiz(String sessionId) =>
      '/sesi/$sessionId/quiz-harian';

  static String attendanceScan(String sessionId) => '/$sessionId/scan';

  static const String attendanceHistory = '/sesi-riwayat';
  static const String mentorSessions = '/attendance/sessions';
  static String mentorSession(String id) => '/attendance/sessions/$id';
  static String mentorSessionReport(String id) =>
      '/attendance/sessions/$id/report';
  static String mentorSessionClose(String id) =>
      '/attendance/sessions/$id/close';
  static const String mentorCheckIn = '/attendance/check-in';
  static const String mentorMyRecords = '/attendance/my-records';

  static const String classes = '/kelas';
  static const String classOptions = '/kelas/options';
  static String classById(String id) => '/kelas/$id';
  static String classTeachers(String id) => '/kelas/$id/guru';
  static String classTeacher(String id, String teacherId) =>
      '/kelas/$id/guru/$teacherId';

  /// Memformat URL gambar atau media agar dapat diakses dari Web maupun HP fisik Android.
  static String? resolveMediaUrl(String? url) {
    if (url == null ||
        url.trim().isEmpty ||
        url.trim().toLowerCase() == 'null' ||
        url.trim().toLowerCase() == 'undefined') {
      return null;
    }
    final trimmed = url.trim();

    try {
      final baseUri = Uri.parse(baseUrl);

      if (trimmed.startsWith('http://') || trimmed.startsWith('https://')) {
        final parsed = Uri.parse(trimmed);
        final isLocalHost =
            parsed.host == 'localhost' ||
            parsed.host == '127.0.0.1' ||
            parsed.host.endsWith('.test') ||
            parsed.host.startsWith('192.168.') ||
            parsed.host.startsWith('10.0.');

        if (isLocalHost) {
          String path = parsed.path;
          if (path.startsWith('/storage/')) {
            path = '/api$path';
          }
          return baseUri
              .replace(
                path: path,
                query: parsed.hasQuery ? parsed.query : null,
                fragment: parsed.hasFragment ? parsed.fragment : null,
              )
              .toString();
        }
        return trimmed;
      }

      final cleanPath = trimmed.startsWith('/')
          ? trimmed.substring(1)
          : trimmed;
      final storagePath = cleanPath.startsWith('api/storage/')
          ? cleanPath
          : cleanPath.startsWith('storage/')
          ? 'api/$cleanPath'
          : 'api/storage/$cleanPath';
      final origin = baseUri.replace(path: '', query: null, fragment: null);
      return origin.resolve('/$storagePath').toString();
    } catch (_) {
      return trimmed;
    }
  }
}
