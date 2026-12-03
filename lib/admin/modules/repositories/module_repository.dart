import 'dart:typed_data';

import '../models/module_model.dart';
import '../services/module_service.dart';

class ModuleRepository {
  final ModuleService _service;

  ModuleRepository({ModuleService? service}) : _service = service ?? ModuleService();

  Future<List<ModuleModel>> getModules({
    String? search,
    String? status,
    String? jenjang,
    String? mapel,
  }) async {
    final response = await _service.fetchModules(
      search: search,
      status: status,
      jenjang: jenjang,
      mapel: mapel,
    );
    final data = response['data'] as List?;
    if (data == null) return [];
    return data.map((e) => ModuleModel.fromJson(e)).toList();
  }

  Future<ModuleModel> getModuleById(String id) async {
    final response = await _service.fetchModuleById(id);
    return ModuleModel.fromJson(response['data']);
  }

  Future<Map<String, dynamic>> completeModule(String id) async {
    final response = await _service.completeModule(id);
    return response as Map<String, dynamic>;
  }

  Future<ModuleQuizSubmitResult> submitModuleQuiz(
    String id,
    Map<String, int> answers,
  ) async {
    final response = await _service.submitModuleQuiz(id, answers);
    return ModuleQuizSubmitResult.fromJson(response as Map<String, dynamic>);
  }

  Future<ModuleModel> createModule(Map<String, dynamic> data) async {
    final response = await _service.createModule(data);
    return ModuleModel.fromJson(response['data']);
  }

  Future<ModuleModel> updateModule(String id, Map<String, dynamic> data) async {
    final response = await _service.updateModule(id, data);
    return ModuleModel.fromJson(response['data']);
  }

  Future<ModuleModel> updateModuleWithPdf(
    String id,
    Map<String, dynamic> data, {
    required Uint8List pdfBytes,
    required String filename,
  }) async {
    final response = await _service.updateModuleWithPdf(
      id,
      data,
      pdfBytes: pdfBytes,
      filename: filename,
    );
    return ModuleModel.fromJson(response['data']);
  }

  Future<void> deleteModule(String id) async {
    await _service.deleteModule(id);
  }
}
