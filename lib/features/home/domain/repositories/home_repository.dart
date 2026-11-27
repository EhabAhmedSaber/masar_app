import 'package:masar_app/features/courses/data/models/course_model.dart';
import 'package:masar_app/features/home/data/models/home_data_model.dart';

abstract class HomeRepository {
  Future<HomeDataModel> getHomeData();
  Future<List<CategoryModel>> getCategories();
  Future<List<CourseModel>> getCourses({
    String? query,
    int? categoryId,
    int? gradeLevelId,
  });
}
