import '../../../../core/errors/exceptions.dart';
import '../../../../core/errors/failures.dart';
import '../../domain/repositories/margin_repository.dart';
import '../datasources/margin_remote_data_source.dart';
import '../models/margin_model.dart';

class MarginRepositoryImpl implements MarginRepository {
  final MarginRemoteDataSource remoteDataSource;

  MarginRepositoryImpl({required this.remoteDataSource});

  @override
  Future<MarginDataModel> getMargin() async {
    try {
      return await remoteDataSource.getMargin();
    } on ServerException catch (e) {
      throw ServerFailure(e.message, statusCode: e.statusCode);
    } on NetworkException catch (e) {
      throw NetworkFailure(e.message);
    } catch (_) {
      // Safe fallback: empty margin rather than crashing
      return const MarginDataModel(count: 0, items: []);
    }
  }
}
