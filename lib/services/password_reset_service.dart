import '../core/constants/api_constants.dart';
import '../core/network/api_client.dart';

class PasswordResetService {
  static Future<Map<String, dynamic>> send(String email) =>
      _post('', {'email': email});

  static Future<Map<String, dynamic>> resend(String requestId) =>
      _post('/otp/kirim-ulang', {'request_id': requestId});

  static Future<String> verify(String requestId, String code) async {
    final response = await _post('/otp', {
      'request_id': requestId,
      'code': code,
    });
    final token = response['reset_token'];
    if (token is String && token.isNotEmpty) return token;
    throw const FormatException();
  }

  static Future<void> update(
    String requestId,
    String token,
    String password,
    String confirmation,
  ) async {
    await _post('/baru', {
      'request_id': requestId,
      'reset_token': token,
      'password': password,
      'password_confirmation': confirmation,
    });
  }

  static Future<Map<String, dynamic>> _post(
    String path,
    Map<String, String> body,
  ) async {
    final response = await ApiClient.post(
      '${ApiConstants.passwordReset}$path',
      body: body,
      authenticated: false,
    );
    if (response is Map<String, dynamic> && response['success'] == true) {
      return response;
    }
    throw const FormatException();
  }
}
