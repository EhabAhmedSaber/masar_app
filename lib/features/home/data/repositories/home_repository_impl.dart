import 'package:masar_app/core/errors/exceptions.dart';
import 'package:masar_app/core/errors/failures.dart';
import 'package:masar_app/features/courses/data/models/course_model.dart';
import 'package:masar_app/features/home/data/datasources/home_remote_data_source.dart';
import 'package:masar_app/features/home/data/models/home_data_model.dart';
import 'package:masar_app/features/home/domain/repositories/home_repository.dart';

class HomeRepositoryImpl implements HomeRepository {
  final HomeRemoteDataSource remoteDataSource;

  HomeRepositoryImpl({required this.remoteDataSource});

  @override
  Future<HomeDataModel> getHomeData() async {
    try {
      final homeData = await remoteDataSource.getHomeData();
      return homeData;
    } on ServerException catch (e) {
      throw ServerFailure(e.message, statusCode: e.statusCode);
    } on NetworkException catch (e) {
      throw NetworkFailure(e.message);
    } catch (e) {
      throw ServerFailure('تعذر تحميل بيانات الصفحة الرئيسية: $e');
    }
  }

  @override
  Future<List<CategoryModel>> getCategories() async {
    try {
      return await remoteDataSource.getCategories();
    } on ServerException catch (e) {
      throw ServerFailure(e.message, statusCode: e.statusCode);
    } on NetworkException catch (e) {
      throw NetworkFailure(e.message);
    } catch (e) {
      throw ServerFailure('تعذر تحميل الأقسام: $e');
    }
  }

  @override
  Future<List<CourseModel>> getCourses({
    String? query,
    int? categoryId,
    int? gradeLevelId,
  }) async {
    try {
      return await remoteDataSource.getCourses(
        query: query,
        categoryId: categoryId,
        gradeLevelId: gradeLevelId,
      );
    } on ServerException catch (e) {
      throw ServerFailure(e.message, statusCode: e.statusCode);
    } on NetworkException catch (e) {
      throw NetworkFailure(e.message);
    } catch (e) {
      throw ServerFailure('تعذر تحميل الكورسات: $e');
    }
  }
}
