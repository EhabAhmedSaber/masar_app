import '../../../../core/constants/api_endpoints.dart';
import '../../../../core/network/api_client.dart';
import '../models/margin_model.dart';

abstract class MarginRemoteDataSource {
  Future<MarginDataModel> getMargin();
}

class MarginRemoteDataSourceImpl implements MarginRemoteDataSource {
  final ApiClient apiClient;

  MarginRemoteDataSourceImpl({required this.apiClient});

  @override
  Future<MarginDataModel> getMargin() async {
    final response = await apiClient.get(ApiEndpoints.margin);
    final Map<String, dynamic> data = response is Map
        ? Map<String, dynamic>.from(response)
        : <String, dynamic>{};
    return MarginDataModel.fromJson(data);
  }
}
