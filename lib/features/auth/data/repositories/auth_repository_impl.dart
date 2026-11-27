import '../../../../core/errors/exceptions.dart';
import '../../../../core/errors/failures.dart';
import '../../../../core/storage/token_storage.dart';
import '../../domain/entities/user.dart';
import '../../domain/repositories/auth_repository.dart';
import '../datasources/auth_remote_data_source.dart';

class AuthRepositoryImpl implements AuthRepository {
  final AuthRemoteDataSource remoteDataSource;
  final TokenStorage tokenStorage;

  AuthRepositoryImpl({
    required this.remoteDataSource,
    required this.tokenStorage,
  });

  @override
  Future<User> login({
    required String phone,
    required String password,
  }) async {
    try {
      final response = await remoteDataSource.login(
        phone: phone,
        password: password,
      );
      if (response.token.isNotEmpty) {
        await tokenStorage.saveToken(response.token);
      }
      if (response.user != null) {
        if (response.user!.gradeLevelId != null) {
          await tokenStorage.saveGradeLevelId(response.user!.gradeLevelId!);
        }
        await tokenStorage.saveUser(response.user!);
        return response.user!;
      }
      // If user object was not in the login body, fetch via /me
      final user = await remoteDataSource.getMe();
      if (user.gradeLevelId != null) {
        await tokenStorage.saveGradeLevelId(user.gradeLevelId!);
      }
      await tokenStorage.saveUser(user);
      return user;
    } on ServerException catch (e) {
      throw ServerFailure(e.message, statusCode: e.statusCode);
    } on NetworkException catch (e) {
      throw NetworkFailure(e.message);
    } catch (e) {
      throw ServerFailure('حدث خطأ أثناء تسجيل الدخول: $e');
    }
  }

  @override
  Future<User> register({
    required String name,
    required String phone,
    required String email,
    required String password,
    required String passwordConfirmation,
    int? gradeLevelId,
    String? gradeLevelName,
  }) async {
    try {
      final response = await remoteDataSource.register(
        name: name,
        phone: phone,
        email: email,
        password: password,
        passwordConfirmation: passwordConfirmation,
        gradeLevelId: gradeLevelId,
      );
      if (response.token.isNotEmpty) {
        await tokenStorage.saveToken(response.token);
      }
      if (gradeLevelId != null && gradeLevelId > 0) {
        await tokenStorage.saveGradeLevelId(gradeLevelId);
      }
      if (gradeLevelName != null && gradeLevelName.isNotEmpty) {
        await tokenStorage.saveGradeLevelName(gradeLevelName);
      }
      if (response.user != null) {
        await tokenStorage.saveUser(response.user!);
        return response.user!;
      }
      final user = await remoteDataSource.getMe();
      await tokenStorage.saveUser(user);
      return user;
    } on ServerException catch (e) {
      throw ServerFailure(e.message, statusCode: e.statusCode);
    } on NetworkException catch (e) {
      throw NetworkFailure(e.message);
    } catch (e) {
      throw ServerFailure('حدث خطأ أثناء إنشاء الحساب: $e');
    }
  }

  @override
  Future<void> logout() async {
    try {
      await remoteDataSource.logout();
    } catch (_) {
      // Ignore network errors on logout to allow local cleanup
    } finally {
      await tokenStorage.clearAll();
    }
  }

  @override
  Future<User> getMe() async {
    try {
      final user = await remoteDataSource.getMe();
      if (user.gradeLevelId != null) {
        await tokenStorage.saveGradeLevelId(user.gradeLevelId!);
      }
      await tokenStorage.saveUser(user);
      return user;
    } on ServerException catch (e) {
      throw ServerFailure(e.message, statusCode: e.statusCode);
    } on NetworkException catch (e) {
      throw NetworkFailure(e.message);
    } catch (e) {
      throw ServerFailure('تعذر تحميل بيانات المستخدم: $e');
    }
  }

  @override
  Future<bool> isLoggedIn() async {
    return await tokenStorage.hasToken();
  }

  @override
  Future<String?> getToken() async {
    return await tokenStorage.getToken();
  }
}
