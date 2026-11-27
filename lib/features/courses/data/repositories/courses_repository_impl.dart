import 'package:masar_app/core/errors/exceptions.dart';
import 'package:masar_app/core/errors/failures.dart';
import 'package:masar_app/features/courses/data/datasources/courses_remote_data_source.dart';
import 'package:masar_app/features/courses/data/models/course_model.dart';
import 'package:masar_app/features/courses/domain/repositories/courses_repository.dart';

class CoursesRepositoryImpl implements CoursesRepository {
  final CoursesRemoteDataSource remoteDataSource;

  CoursesRepositoryImpl({required this.remoteDataSource});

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

  @override
  Future<CourseModel> getCourseDetails(int courseId) async {
    try {
      return await remoteDataSource.getCourseDetails(courseId);
    } on ServerException catch (e) {
      throw ServerFailure(e.message, statusCode: e.statusCode);
    } on NetworkException catch (e) {
      throw NetworkFailure(e.message);
    } catch (e) {
      throw ServerFailure('تعذر تحميل تفاصيل الكورس: $e');
    }
  }

  @override
  Future<CourseCurriculumModel> getCourseCurriculum(int courseId) async {
    try {
      return await remoteDataSource.getCourseCurriculum(courseId);
    } on ServerException catch (e) {
      throw ServerFailure(e.message, statusCode: e.statusCode);
    } on NetworkException catch (e) {
      throw NetworkFailure(e.message);
    } catch (e) {
      throw ServerFailure('تعذر تحميل منهج الكورس: $e');
    }
  }

  @override
  Future<Map<String, dynamic>> purchaseCourse(int courseId) async {
    try {
      return await remoteDataSource.purchaseCourse(courseId);
    } on ServerException catch (e) {
      throw ServerFailure(e.message, statusCode: e.statusCode);
    } on NetworkException catch (e) {
      throw NetworkFailure(e.message);
    } catch (e) {
      throw ServerFailure('فشل الاشتراك في الكورس: $e');
    }
  }
}
