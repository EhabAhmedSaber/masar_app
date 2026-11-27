import '../../../../core/constants/api_endpoints.dart';
import '../../../../core/network/api_client.dart';
import 'package:masar_app/features/courses/data/models/course_model.dart';
import '../models/home_data_model.dart';

abstract class HomeRemoteDataSource {
  Future<HomeDataModel> getHomeData();
  Future<List<CategoryModel>> getCategories();
  Future<List<CourseModel>> getCourses({
    String? query,
    int? categoryId,
    int? gradeLevelId,
  });
}

class HomeRemoteDataSourceImpl implements HomeRemoteDataSource {
  final ApiClient apiClient;

  HomeRemoteDataSourceImpl({required this.apiClient});

  @override
  Future<HomeDataModel> getHomeData() async {
    final response = await apiClient.get(ApiEndpoints.home);
    return HomeDataModel.fromJson(response as Map<String, dynamic>);
  }

  @override
  Future<List<CategoryModel>> getCategories() async {
    final response = await apiClient.get(ApiEndpoints.categories);
    final list = response is List
        ? response
        : (response is Map && response['data'] is List ? response['data'] as List : []);
    return list
        .map((item) => CategoryModel.fromJson(item as Map<String, dynamic>))
        .toList();
  }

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
}
