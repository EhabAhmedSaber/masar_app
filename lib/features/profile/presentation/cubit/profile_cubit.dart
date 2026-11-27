import '../../../../core/constants/api_endpoints.dart';
import '../../../../core/network/api_client.dart';
import '../../../../core/storage/token_storage.dart';
import '../../../auth/data/models/user_model.dart';
import '../../../auth/domain/entities/user.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

abstract class ProfileState {
  const ProfileState();
}

class ProfileLoading extends ProfileState {
  const ProfileLoading();
}

class ProfileLoaded extends ProfileState {
  final User user;
  final bool isUpdating;
  final String? successMessage;
  final String? errorMessage;

  const ProfileLoaded({
    required this.user,
    this.isUpdating = false,
    this.successMessage,
    this.errorMessage,
  });

  ProfileLoaded copyWith({
    User? user,
    bool? isUpdating,
    String? successMessage,
    String? errorMessage,
  }) {
    return ProfileLoaded(
      user: user ?? this.user,
      isUpdating: isUpdating ?? this.isUpdating,
      successMessage: successMessage,
      errorMessage: errorMessage,
    );
  }
}

class ProfileError extends ProfileState {
  final String message;
  const ProfileError(this.message);
}

class ProfileCubit extends Cubit<ProfileState> {
  final ApiClient apiClient;
  final TokenStorage tokenStorage;

  ProfileCubit({
    required this.apiClient,
    required this.tokenStorage,
  }) : super(const ProfileLoading());

  Future<void> fetchProfile() async {
    // Show cached user immediately if available
    final cached = await tokenStorage.getUser();
    if (cached != null) {
      emit(ProfileLoaded(user: cached));
    } else {
      emit(const ProfileLoading());
    }

    try {
      final response = await apiClient.get(ApiEndpoints.me);
      final rawMap = response is Map ? Map<String, dynamic>.from(response) : <String, dynamic>{};
      final user = UserModel.fromJson(rawMap);

      // Merge with cached if server returned blank fields
      final finalUser = UserModel(
        id: user.id != 0 ? user.id : (cached?.id ?? 0),
        name: user.name.isNotEmpty ? user.name : (cached?.name ?? ''),
        phone: user.phone.isNotEmpty ? user.phone : (cached?.phone ?? ''),
        email: user.email?.isNotEmpty == true ? user.email : cached?.email,
        gradeLevelId: user.gradeLevelId ?? cached?.gradeLevelId,
        gradeLevelName: user.gradeLevelName ?? cached?.gradeLevelName,
        walletBalance: user.walletBalance != 0.0 ? user.walletBalance : (cached?.walletBalance ?? 0.0),
      );

      await tokenStorage.saveUser(finalUser);
      emit(ProfileLoaded(user: finalUser));
    } catch (e) {
      if (cached == null) {
        emit(ProfileError('تعذر تحميل بيانات الحساب: $e'));
      }
    }
  }

  Future<void> updateProfile({
    required String name,
    required String email,
    required String phone,
    required int gradeLevelId,
    String? gradeLevelName,
  }) async {
    if (state is ProfileLoaded) {
      final current = state as ProfileLoaded;
      emit(current.copyWith(isUpdating: true, errorMessage: null));
      try {
        final Map<String, dynamic> data = {
          'name': name,
          'phone': phone,
        };
        if (email.isNotEmpty) {
          data['email'] = email;
        }
        // Only send grade_level_id: 1 if it's الصف الثالث الثانوي which exists on backend
        if (gradeLevelId == 1) {
          data['grade_level_id'] = 1;
        }

        final response = await apiClient.put(
          ApiEndpoints.me,
          data: data,
        );
        final rawMap = response is Map ? Map<String, dynamic>.from(response) : <String, dynamic>{};
        final baseUser = UserModel.fromJson(rawMap);

        final updatedUser = UserModel(
          id: baseUser.id != 0 ? baseUser.id : current.user.id,
          name: baseUser.name.isNotEmpty ? baseUser.name : name,
          phone: baseUser.phone.isNotEmpty ? baseUser.phone : phone,
          email: baseUser.email?.isNotEmpty == true ? baseUser.email : (email.isNotEmpty ? email : null),
          gradeLevelId: gradeLevelId == 1 ? 1 : null,
          gradeLevelName: gradeLevelName ?? (gradeLevelId == 1 ? 'الصف الثالث الثانوي' : baseUser.gradeLevelName),
          walletBalance: baseUser.walletBalance > 0 ? baseUser.walletBalance : current.user.walletBalance,
        );

        await tokenStorage.saveUser(updatedUser);
        emit(ProfileLoaded(
          user: updatedUser,
          successMessage: 'تم تحديث البيانات بنجاح',
        ));
      } catch (e) {
        emit(current.copyWith(
          isUpdating: false,
          errorMessage: e.toString(),
        ));
      }
    }
  }

  Future<void> changePassword({
    required String currentPassword,
    required String newPassword,
    required String confirmPassword,
  }) async {
    if (state is ProfileLoaded) {
      final current = state as ProfileLoaded;
      emit(current.copyWith(isUpdating: true, errorMessage: null));
      try {
        await apiClient.put(
          ApiEndpoints.changePassword,
          data: {
            'current_password': currentPassword,
            'password': newPassword,
            'password_confirmation': confirmPassword,
          },
        );
        emit(current.copyWith(
          isUpdating: false,
          successMessage: 'تم تغيير كلمة المرور بنجاح',
        ));
      } catch (e) {
        emit(current.copyWith(
          isUpdating: false,
          errorMessage: e.toString(),
        ));
      }
    }
  }
}
