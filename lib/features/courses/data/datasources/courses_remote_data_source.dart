import '../../../../core/constants/api_endpoints.dart';
import '../../../../core/network/api_client.dart';
import '../models/course_model.dart';

abstract class CoursesRemoteDataSource {
  Future<List<CourseModel>> getCourses({
    String? query,
    int? categoryId,
    int? gradeLevelId,
  });

  Future<CourseModel> getCourseDetails(int courseId);

  Future<CourseCurriculumModel> getCourseCurriculum(int courseId);

  Future<Map<String, dynamic>> purchaseCourse(int courseId);
}

class CoursesRemoteDataSourceImpl implements CoursesRemoteDataSource {
  final ApiClient apiClient;

  CoursesRemoteDataSourceImpl({required this.apiClient});

  @override
  Future<List<CourseModel>> getCourses({
    String? query,
    int? categoryId,
    int? gradeLevelId,
  }) async {
    final Map<String, dynamic> params = {};
    if (query != null && query.isNotEmpty) params['q'] = query;
    if (categoryId != null) params['category_id'] = categoryId;
    if (gradeLevelId != null) params['grade_level_id'] = gradeLevelId;

    final response = await apiClient.get(
      ApiEndpoints.courses,
      queryParameters: params.isNotEmpty ? params : null,
    );

    final list = response is List
        ? response
        : (response is Map && response['data'] is List ? response['data'] as List : []);
    return list
        .map((item) => CourseModel.fromJson(item as Map<String, dynamic>))
        .toList();
  }

  @override
  Future<CourseModel> getCourseDetails(int courseId) async {
    final response = await apiClient.get(ApiEndpoints.courseDetails(courseId));
    if (response is Map<String, dynamic>) {
      return CourseModel.fromJson(response);
    }
    return const CourseModel(id: 0, title: '');
  }

  @override
  Future<CourseCurriculumModel> getCourseCurriculum(int courseId) async {
    final response = await apiClient.get(ApiEndpoints.courseCurriculum(courseId));
    return CourseCurriculumModel.fromJson(response);
  }

  @override
  Future<Map<String, dynamic>> purchaseCourse(int courseId) async {
    final response = await apiClient.post(ApiEndpoints.purchaseCourse(courseId));
    if (response is Map) {
      return Map<String, dynamic>.from(response);
    }
    return {};
  }
}
