import '../../../../core/constants/api_endpoints.dart';
import '../../../../core/network/api_client.dart';
import '../models/quiz_model.dart';

abstract class QuizzesRemoteDataSource {
  Future<QuizModel> getLessonQuiz(int lessonId);
  Future<int> startLessonQuiz(int lessonId);
  Future<Map<String, dynamic>> startLessonQuizRaw(int lessonId);
  Future<Map<String, dynamic>> startExamRaw(int examId);
  Future<QuizResultModel> submitAttempt({
    required int attemptId,
    required List<Map<String, dynamic>> answers,
  });
  Future<QuizResultModel> getAttemptResult(int attemptId);
}

class QuizzesRemoteDataSourceImpl implements QuizzesRemoteDataSource {
  final ApiClient apiClient;

  QuizzesRemoteDataSourceImpl({required this.apiClient});

  @override
  Future<QuizModel> getLessonQuiz(int lessonId) async {
    final response = await apiClient.get(ApiEndpoints.lessonQuiz(lessonId));
    final Map<String, dynamic> data = response is Map
        ? Map<String, dynamic>.from(response)
        : <String, dynamic>{};
    return QuizModel.fromJson(data);
  }

  @override
  Future<Map<String, dynamic>> startLessonQuizRaw(int lessonId) async {
    final response = await apiClient.post(ApiEndpoints.startLessonQuiz(lessonId));
    return response is Map
        ? Map<String, dynamic>.from(response)
        : <String, dynamic>{};
  }

  @override
  Future<Map<String, dynamic>> startExamRaw(int examId) async {
    final response = await apiClient.post(ApiEndpoints.startExam(examId));
    return response is Map
        ? Map<String, dynamic>.from(response)
        : <String, dynamic>{};
  }

  @override
  Future<int> startLessonQuiz(int lessonId) async {
    final response = await apiClient.post(ApiEndpoints.startLessonQuiz(lessonId));
    if (response is Map) {
      final map = Map<String, dynamic>.from(response);
      final dynamic target = (map['data'] is Map)
          ? map['data']
          : (map['attempt'] is Map ? map['attempt'] : map);

      final dynamic rawId = target['attempt_id'] ??
          target['id'] ??
          map['attempt_id'] ??
          map['id'];

      return int.tryParse(rawId?.toString() ?? '0') ?? 0;
    } else if (response is num) {
      return response.toInt();
    }
    return 0;
  }

  @override
  Future<QuizResultModel> submitAttempt({
    required int attemptId,
    required List<Map<String, dynamic>> answers,
  }) async {
    final response = await apiClient.post(
      ApiEndpoints.submitAttempt(attemptId),
      data: {'answers': answers},
    );
    final Map<String, dynamic> data = response is Map
        ? Map<String, dynamic>.from(response)
        : <String, dynamic>{};
    return QuizResultModel.fromJson(data);
  }

  @override
  Future<QuizResultModel> getAttemptResult(int attemptId) async {
    final response = await apiClient.get(ApiEndpoints.getAttemptResult(attemptId));
    final Map<String, dynamic> data = response is Map
        ? Map<String, dynamic>.from(response)
        : <String, dynamic>{};
    return QuizResultModel.fromJson(data);
  }
}
