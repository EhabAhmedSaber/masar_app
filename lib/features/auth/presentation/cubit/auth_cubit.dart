import 'package:flutter_bloc/flutter_bloc.dart';
import '../../domain/entities/user.dart';
import '../../domain/repositories/auth_repository.dart';
import 'auth_state.dart';

class AuthCubit extends Cubit<AuthState> {
  final AuthRepository authRepository;

  AuthCubit({required this.authRepository}) : super(const AuthInitial());

  Future<void> checkAuthStatus() async {
    emit(const AuthLoading());
    try {
      final isLoggedIn = await authRepository.isLoggedIn();
      if (isLoggedIn) {
        final user = await authRepository.getMe();
        emit(Authenticated(user));
      } else {
        emit(const Unauthenticated());
      }
    } catch (_) {
      // If /me fails due to expired token or network error
      final token = await authRepository.getToken();
      if (token != null && token.isNotEmpty) {
        // Try to proceed if token exists or drop back
        try {
          final user = await authRepository.getMe();
          emit(Authenticated(user));
        } catch (_) {
          emit(const Unauthenticated());
        }
      } else {
        emit(const Unauthenticated());
      }
    }
  }

  Future<void> login({
    required String phone,
    required String password,
  }) async {
    emit(const AuthLoading());
    try {
      final user = await authRepository.login(
        phone: phone,
        password: password,
      );
      emit(Authenticated(user));
    } catch (e) {
      emit(AuthError(e.toString()));
    }
  }

  Future<void> register({
    required String name,
    required String phone,
    required String email,
    required String password,
    required String passwordConfirmation,
    int? gradeLevelId,
    String? gradeLevelName,
  }) async {
    emit(const AuthLoading());
    try {
      final user = await authRepository.register(
        name: name,
        phone: phone,
        email: email,
        password: password,
        passwordConfirmation: passwordConfirmation,
        gradeLevelId: gradeLevelId,
        gradeLevelName: gradeLevelName,
      );
      emit(Authenticated(user));
    } catch (e) {
      emit(AuthError(e.toString()));
    }
  }

  Future<void> logout() async {
    emit(const AuthLoading());
    try {
      await authRepository.logout();
    } finally {
      emit(const Unauthenticated());
    }
  }

  void updateUser(User user) {
    emit(Authenticated(user));
  }
}
