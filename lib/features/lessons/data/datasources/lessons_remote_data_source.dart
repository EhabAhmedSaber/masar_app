import '../../../../core/constants/api_endpoints.dart';
import '../../../../core/network/api_client.dart';
import 'package:masar_app/features/courses/data/models/course_model.dart';

abstract class LessonsRemoteDataSource {
  Future<LessonModel> getLessonDetails(int lessonId);
  Future<void> openLesson(int lessonId);
  Future<void> saveProgress(int lessonId, int watchPercent);
  Future<void> saveNote(int lessonId, String noteBody);
}

class LessonsRemoteDataSourceImpl implements LessonsRemoteDataSource {
  final ApiClient apiClient;

  LessonsRemoteDataSourceImpl({required this.apiClient});

  @override
  Future<LessonModel> getLessonDetails(int lessonId) async {
    final response = await apiClient.get(ApiEndpoints.lessonDetails(lessonId));
    final Map<String, dynamic> data =
        response is Map<String, dynamic> && response.containsKey('data')
            ? response['data'] as Map<String, dynamic>
            : response as Map<String, dynamic>;
    return LessonModel.fromJson(data);
  }

  @override
  Future<void> openLesson(int lessonId) async {
    await apiClient.post(ApiEndpoints.openLesson(lessonId));
  }

  @override
  Future<void> saveProgress(int lessonId, int watchPercent) async {
    await apiClient.post(
      ApiEndpoints.lessonProgress(lessonId),
      data: {'watch_percent': watchPercent},
    );
  }

  @override
  Future<void> saveNote(int lessonId, String noteBody) async {
    await apiClient.put(
      ApiEndpoints.lessonNote(lessonId),
      data: {'body': noteBody},
    );
  }
}
