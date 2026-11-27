import '../entities/user.dart';

abstract class AuthRepository {
  Future<User> login({
    required String phone,
    required String password,
  });

  Future<User> register({
    required String name,
    required String phone,
    required String email,
    required String password,
    required String passwordConfirmation,
    int? gradeLevelId,
    String? gradeLevelName,
  });

  Future<void> logout();

  Future<User> getMe();

  Future<bool> isLoggedIn();

  Future<String?> getToken();
}
