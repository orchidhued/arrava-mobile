import '../models/quiz_model.dart';
import '../services/quiz_service.dart';

class QuizRepository {
  final QuizService _service;

  QuizRepository({QuizService? service}) : _service = service ?? QuizService();

  Future<List<QuizModel>> getQuizzes({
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

    final response = await _service.fetchQuizzes(queryParams: queryParams);
    final data = response['data'] as List?;
    if (data == null) return [];
    return data.map((e) => QuizModel.fromJson(e)).toList();
  }

  Future<List<MapelModel>> getMapels({String? jenjang}) async {
    final queryParams = <String, String>{};
    if (jenjang != null && jenjang.isNotEmpty) queryParams['jenjang'] = jenjang;
    return await _service.fetchMapelModels(queryParams: queryParams);
  }

  Future<List<TingkatKelasModel>> getTingkatKelas({String? jenjang}) async {
    return await _service.fetchTingkatKelasModels(jenjang: jenjang);
  }

  Future<QuizModel> getQuizById(String id) async {
    final response = await _service.fetchQuizById(id);
    return QuizModel.fromJson(response['data']);
  }

  Future<QuizModel> createQuiz(Map<String, dynamic> data) async {
    final response = await _service.createQuiz(data);
    return QuizModel.fromJson(response['data']);
  }

  Future<QuizModel> updateQuiz(String id, Map<String, dynamic> data) async {
    final response = await _service.updateQuiz(id, data);
    return QuizModel.fromJson(response['data']);
  }

  Future<void> deleteQuiz(String id) async {
    await _service.deleteQuiz(id);
  }

  Future<bool> verifyToken(String id, String token) async {
    final response = await _service.verifyToken(id, token);
    return response['data']?['valid'] == true;
  }

  Future<QuizSubmissionResult> submitQuiz(
    String id,
    Map<String, dynamic> answers,
  ) async {
    final response = await _service.submitQuiz(id, answers);
    return QuizSubmissionResult.fromJson(response['data']);
  }
}
