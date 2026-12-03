import '../core/network/api_client.dart';
import '../core/constants/api_constants.dart';
import '../core/storage/secure_storage.dart';

class AuthService {
  static Future<Map<String, dynamic>> login({
    required String email,
    required String password,
  }) async {
    final response = await ApiClient.post(
      ApiConstants.login,
      body: {'email': email, 'password': password},
      authenticated: false,
    );

    if (response is Map<String, dynamic> && response['otp_required'] == true) {
      return response;
    }
    return completeLogin(response);
  }

  static Future<Map<String, dynamic>> completeLogin(dynamic data) async {
    if (data is! Map<String, dynamic>) {
      throw Exception('Respons login tidak valid.');
    }

    if (data['success'] == true) {
      if (data['otp_required'] == true) {
        final loginId = data['login_id'];
        if (loginId is! String || loginId.isEmpty) {
          throw Exception('Respons OTP login tidak lengkap.');
        }
        return data;
      }

      return _completeLoginSession(data);
    }

    throw Exception(data['message'] ?? 'Login gagal.');
  }

  static Future<Map<String, dynamic>> verifyLoginOtp({
    required String loginId,
    required String code,
  }) async {
    final response = await ApiClient.post(
      ApiConstants.loginOtp,
      body: {'login_id': loginId, 'code': code},
      authenticated: false,
    );

    if (response is Map<String, dynamic> && response['success'] == true) {
      return _completeLoginSession(response);
    }

    throw Exception(
      (response is Map ? response['message'] : null) ?? 'Verifikasi OTP gagal.',
    );
  }

  static Future<Map<String, dynamic>> resendLoginOtp({
    required String loginId,
  }) async {
    final response = await ApiClient.post(
      ApiConstants.loginOtpResend,
      body: {'login_id': loginId},
      authenticated: false,
    );

    if (response is Map<String, dynamic> && response['success'] == true) {
      return response;
    }

    throw Exception(
      (response is Map ? response['message'] : null) ??
          'Gagal mengirim ulang kode OTP.',
    );
  }

  static Future<Map<String, dynamic>> _completeLoginSession(
    Map<String, dynamic> data,
  ) async {
    final token = data['token'];
    final user = data['user'];
    if (token is! String || token.isEmpty || user is! Map) {
      throw Exception('Respons login tidak lengkap.');
    }
    await _saveUser(user);
    await SecureStorage.setToken(token);

    return data;
  }

  static Future<void> _saveUser(Map user) async {
    await SecureStorage.write(
      'user_id',
      (user['id_pengguna'] ?? user['id_user'])?.toString() ?? '',
    );
    await SecureStorage.write(
      'user_name',
      (user['nama_pengguna'] ?? user['nama'])?.toString() ?? '',
    );
    await SecureStorage.write('user_email', user['email']?.toString() ?? '');
    await SecureStorage.write(
      'user_role',
      (user['kode_tipe_pengguna'] ?? user['id_tipeuser'])?.toString() ?? '',
    );
    await SecureStorage.write(
      'user_jenjang',
      (user['kode_jenjang'] ?? user['id_jenjang'])?.toString() ?? '',
    );
  }

  static int roleFor(Map user) =>
      int.tryParse('${user['id_tipeuser']}') ??
      switch (user['kode_tipe_pengguna']) {
        'PERAN-ADMIN' => 1,
        'PERAN-GURU' => 2,
        'PERAN-SISWA' => 3,
        'PERAN-ORTU' => 4,
        _ => 0,
      };

  static Future<String?> restoreRole() async {
    if (!await isLoggedIn()) return null;
    try {
      final response = await ApiClient.get(ApiConstants.me);
      if (response is Map &&
          response['success'] == true &&
          response['user'] is Map) {
        await _saveUser(response['user'] as Map);
      }
    } on ApiResponseException catch (error) {
      if (error.invalidSession) return null;
      if (error.statusCode == 403) rethrow;
    } catch (_) {
      // Use the cached profile when the server is temporarily unreachable.
    }
    return getRole();
  }

  static Future<String?> getToken() async {
    return SecureStorage.getToken();
  }

  static Future<String?> getRole() async {
    return SecureStorage.read('user_role');
  }

  static Future<String?> getJenjang() async {
    return SecureStorage.read('user_jenjang');
  }

  static Future<bool> isLoggedIn() async {
    final token = await getToken();
    return token != null && token.isNotEmpty;
  }

  static Future<Map<String, String?>> getSavedUser() async {
    return {
      'id': await SecureStorage.read('user_id'),
      'name': await SecureStorage.read('user_name'),
      'email': await SecureStorage.read('user_email'),
      'role': await SecureStorage.read('user_role'),
      'jenjang': await SecureStorage.read('user_jenjang'),
    };
  }

  static Future<void> logout() async {
    final rememberMe = await SecureStorage.read('remember_me');
    final savedEmail = await SecureStorage.read('saved_email');
    final savedPassword = await SecureStorage.read('saved_password');

    try {
      await ApiClient.post(ApiConstants.logout);
    } catch (_) {
      // Tetap hapus session lokal jika gagal menghubungi server
    }
    await SecureStorage.deleteAll();

    if (rememberMe == 'true') {
      await SecureStorage.write('remember_me', 'true');
      if (savedEmail != null && savedEmail.isNotEmpty) {
        await SecureStorage.write('saved_email', savedEmail);
      }
      if (savedPassword != null && savedPassword.isNotEmpty) {
        await SecureStorage.write('saved_password', savedPassword);
      }
    }
  }
}
