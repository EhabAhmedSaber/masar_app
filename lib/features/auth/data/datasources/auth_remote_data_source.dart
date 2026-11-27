import '../../../../core/constants/api_endpoints.dart';
import '../../../../core/network/api_client.dart';
import '../models/auth_response_model.dart';
import '../models/user_model.dart';

abstract class AuthRemoteDataSource {
  Future<AuthResponseModel> login({
    required String phone,
    required String password,
    String deviceName = 'flutter_app',
  });

  Future<AuthResponseModel> register({
    required String name,
    required String phone,
    required String email,
    required String password,
    required String passwordConfirmation,
    int? gradeLevelId,
    String deviceName = 'flutter_app',
  });

  Future<void> logout();

  Future<UserModel> getMe();
}

class AuthRemoteDataSourceImpl implements AuthRemoteDataSource {
  final ApiClient apiClient;

  AuthRemoteDataSourceImpl({required this.apiClient});

  @override
  Future<AuthResponseModel> login({
    required String phone,
    required String password,
    String deviceName = 'flutter_app',
  }) async {
    final response = await apiClient.post(
      ApiEndpoints.login,
      data: {
        'phone': phone,
        'password': password,
        'device_name': deviceName,
      },
    );
    return AuthResponseModel.fromJson(response as Map<String, dynamic>);
  }

  @override
  Future<AuthResponseModel> register({
    required String name,
    required String phone,
    required String email,
    required String password,
    required String passwordConfirmation,
    int? gradeLevelId,
    String deviceName = 'flutter_app',
  }) async {
    final Map<String, dynamic> data = {
      'name': name,
      'phone': phone,
      'password': password,
      'password_confirmation': passwordConfirmation,
      'device_name': deviceName,
    };
    if (email.trim().isNotEmpty) {
      data['email'] = email.trim();
    }
    if (gradeLevelId != null && gradeLevelId > 0) {
      data['grade_level_id'] = gradeLevelId;
    }

    final response = await apiClient.post(
      ApiEndpoints.register,
      data: data,
    );
    return AuthResponseModel.fromJson(response as Map<String, dynamic>);
  }

  @override
  Future<void> logout() async {
    await apiClient.post(ApiEndpoints.logout);
  }

  @override
  Future<UserModel> getMe() async {
    final response = await apiClient.get(ApiEndpoints.me);
    return UserModel.fromJson(response as Map<String, dynamic>);
  }
}
