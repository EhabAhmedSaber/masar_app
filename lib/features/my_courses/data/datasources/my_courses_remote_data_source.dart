import '../../../../core/constants/api_endpoints.dart';
import '../../../../core/network/api_client.dart';
import 'package:masar_app/features/courses/data/models/course_model.dart';

abstract class MyCoursesRemoteDataSource {
  Future<List<CourseModel>> getMyCourses({required String status});
}

class MyCoursesRemoteDataSourceImpl implements MyCoursesRemoteDataSource {
  final ApiClient apiClient;

  MyCoursesRemoteDataSourceImpl({required this.apiClient});

  @override
  Future<List<CourseModel>> getMyCourses({required String status}) async {
    final response = await apiClient.get(
      ApiEndpoints.myCourses,
      queryParameters: {'status': status},
    );

    final list = response is List
        ? response
        : (response is Map && response['data'] is List ? response['data'] as List : []);
    return list
        .map((item) => CourseModel.fromJson(item as Map<String, dynamic>))
        .toList();
  }
}
