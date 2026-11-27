import 'package:masar_app/core/errors/exceptions.dart';
import 'package:masar_app/core/errors/failures.dart';
import 'package:masar_app/features/courses/data/models/course_model.dart';
import 'package:masar_app/features/lessons/data/datasources/lessons_remote_data_source.dart';
import 'package:masar_app/features/lessons/domain/repositories/lessons_repository.dart';

class LessonsRepositoryImpl implements LessonsRepository {
  final LessonsRemoteDataSource remoteDataSource;

  LessonsRepositoryImpl({required this.remoteDataSource});

  @override
  Future<LessonModel> getLessonDetails(int lessonId) async {
    try {
      return await remoteDataSource.getLessonDetails(lessonId);
    } on ServerException catch (e) {
      throw ServerFailure(e.message, statusCode: e.statusCode);
    } on NetworkException catch (e) {
      throw NetworkFailure(e.message);
    } catch (e) {
      throw ServerFailure('تعذر تحميل تفاصيل الدرس: $e');
    }
  }

  @override
  Future<void> openLesson(int lessonId) async {
    try {
      await remoteDataSource.openLesson(lessonId);
    } catch (_) {}
  }

  @override
  Future<void> saveProgress(int lessonId, int watchPercent) async {
    try {
      await remoteDataSource.saveProgress(lessonId, watchPercent);
    } catch (_) {}
  }

  @override
  Future<void> saveNote(int lessonId, String noteBody) async {
    try {
      await remoteDataSource.saveNote(lessonId, noteBody);
    } on ServerException catch (e) {
      throw ServerFailure(e.message, statusCode: e.statusCode);
    } on NetworkException catch (e) {
      throw NetworkFailure(e.message);
    } catch (e) {
      throw ServerFailure('تعذر حفظ الملاحظة: $e');
    }
  }
}
