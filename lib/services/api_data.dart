/// Pembantu kecil untuk membuka bungkus respons API `{ "success": true, "data": ... }`.
class ApiData {
  const ApiData._();

  static Map<String, dynamic> map(dynamic response, String fallbackMessage) {
    if (response is Map && response['data'] is Map) {
      return Map<String, dynamic>.from(response['data'] as Map);
    }
    throw Exception(_message(response, fallbackMessage));
  }

  static List<Map<String, dynamic>> list(
    dynamic response,
    String fallbackMessage,
  ) {
    if (response is Map && response['data'] is List) {
      return (response['data'] as List)
          .whereType<Map>()
          .map((e) => Map<String, dynamic>.from(e))
          .toList();
    }
    throw Exception(_message(response, fallbackMessage));
  }

  static String _message(dynamic response, String fallback) {
    if (response is Map && response['message'] != null) {
      return response['message'].toString();
    }
    return fallback;
  }
}
