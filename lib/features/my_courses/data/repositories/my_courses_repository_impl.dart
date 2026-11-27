import 'package:masar_app/core/errors/exceptions.dart';
import 'package:masar_app/core/errors/failures.dart';
import 'package:masar_app/features/courses/data/models/course_model.dart';
import 'package:masar_app/features/my_courses/data/datasources/my_courses_remote_data_source.dart';
import 'package:masar_app/features/my_courses/domain/repositories/my_courses_repository.dart';

class MyCoursesRepositoryImpl implements MyCoursesRepository {
  final MyCoursesRemoteDataSource remoteDataSource;

  MyCoursesRepositoryImpl({required this.remoteDataSource});

  @override
  Future<List<CourseModel>> getMyCourses({required String status}) async {
    try {
      return await remoteDataSource.getMyCourses(status: status);
    } on ServerException catch (e) {
      throw ServerFailure(e.message, statusCode: e.statusCode);
    } on NetworkException catch (e) {
      throw NetworkFailure(e.message);
    } catch (e) {
      throw ServerFailure('تعذر تحميل كورساتي: $e');
    }
  }
}
