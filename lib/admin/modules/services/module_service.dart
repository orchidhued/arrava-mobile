import 'dart:typed_data';

import '../../../../core/network/api_client.dart';
import '../../../../core/constants/api_constants.dart';

class ModuleService {
  Future<dynamic> fetchModules({
    String? search,
    String? status,
    String? jenjang,
    String? mapel,
  }) async {
    final queryParams = <String, String>{};
    if (search != null && search.isNotEmpty) queryParams['search'] = search;
    if (status != null && status.isNotEmpty) queryParams['status'] = status;
    if (jenjang != null && jenjang.isNotEmpty) queryParams['jenjang'] = jenjang;
    if (mapel != null && mapel.isNotEmpty) queryParams['mapel'] = mapel;

    String endpoint = ApiConstants.modules;
    if (queryParams.isNotEmpty) {
      final queryString = Uri(queryParameters: queryParams).query;
      endpoint = '$endpoint?$queryString';
    }

    return await ApiClient.get(endpoint);
  }

  Future<dynamic> fetchModuleById(String id) async {
    return await ApiClient.get('${ApiConstants.modules}/$id');
  }

  Future<dynamic> completeModule(String id) async {
    return await ApiClient.post('${ApiConstants.modules}/$id/complete');
  }

  Future<dynamic> submitModuleQuiz(String id, Map<String, int> answers) async {
    return await ApiClient.post(
      '${ApiConstants.modules}/$id/quiz-submit',
      body: {'jawaban': answers},
    );
  }

  Future<dynamic> createModule(Map<String, dynamic> data) async {
    return await ApiClient.post(ApiConstants.modules, body: data);
  }

  Future<dynamic> updateModule(String id, Map<String, dynamic> data) async {
    return await ApiClient.put('${ApiConstants.modules}/$id', body: data);
  }

  Future<dynamic> updateModuleWithPdf(
    String id,
    Map<String, dynamic> data, {
    required Uint8List pdfBytes,
    required String filename,
  }) async {
    final fields = <String, String>{'_method': 'PUT'};
    for (final entry in data.entries) {
      if (entry.key == 'berkas_materi') continue;
      final value = entry.value;
      fields[entry.key] = value?.toString() ?? '';
    }

    return await ApiClient.postMultipart(
      '${ApiConstants.modules}/$id',
      fields: fields,
      fileBytes: pdfBytes,
      fileFilename: filename,
      fileFieldName: 'berkas_materi',
    );
  }

  Future<dynamic> deleteModule(String id) async {
    return await ApiClient.delete('${ApiConstants.modules}/$id');
  }
}
