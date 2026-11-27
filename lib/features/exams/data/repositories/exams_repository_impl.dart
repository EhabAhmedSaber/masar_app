import 'package:masar_app/core/errors/exceptions.dart';
import 'package:masar_app/core/errors/failures.dart';
import 'package:masar_app/features/exams/data/datasources/exams_remote_data_source.dart';
import 'package:masar_app/features/exams/data/models/exam_model.dart';
import 'package:masar_app/features/exams/domain/repositories/exams_repository.dart';

class ExamsRepositoryImpl implements ExamsRepository {
  final ExamsRemoteDataSource remoteDataSource;

  ExamsRepositoryImpl({required this.remoteDataSource});

  @override
  Future<List<ExamModel>> getExams({String? status}) async {
    try {
      return await remoteDataSource.getExams(status: status);
    } on ServerException catch (e) {
      throw ServerFailure(e.message, statusCode: e.statusCode);
    } on NetworkException catch (e) {
      throw NetworkFailure(e.message);
    } catch (e) {
      throw ServerFailure('تعذر تحميل الامتحانات: $e');
    }
  }

  @override
  Future<int> startExam(int examId) async {
    try {
      return await remoteDataSource.startExam(examId);
    } on ServerException catch (e) {
      throw ServerFailure(e.message, statusCode: e.statusCode);
    } on NetworkException catch (e) {
      throw NetworkFailure(e.message);
    } catch (e) {
      throw ServerFailure('تعذر بدء الامتحان: $e');
    }
  }
}
