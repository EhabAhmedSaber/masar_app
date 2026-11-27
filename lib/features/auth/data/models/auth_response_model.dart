import 'user_model.dart';

class AuthResponseModel {
  final String token;
  final UserModel? user;

  const AuthResponseModel({
    required this.token,
    this.user,
  });

  factory AuthResponseModel.fromJson(Map<String, dynamic> json) {
    String token = '';
    if (json.containsKey('token') && json['token'] != null) {
      token = json['token'].toString();
    } else if (json.containsKey('data') && json['data'] is Map) {
      token = json['data']['token']?.toString() ?? '';
    }

    UserModel? user;
    if (json.containsKey('user') && json['user'] is Map<String, dynamic>) {
      user = UserModel.fromJson(json['user'] as Map<String, dynamic>);
    } else if (json.containsKey('data') &&
        json['data'] is Map<String, dynamic> &&
        (json['data'] as Map<String, dynamic>).containsKey('user')) {
      user = UserModel.fromJson(json['data']['user'] as Map<String, dynamic>);
    } else if (json.containsKey('data') && json['data'] is Map<String, dynamic>) {
      // If data is the user object itself
      user = UserModel.fromJson(json['data'] as Map<String, dynamic>);
    }

    return AuthResponseModel(
      token: token,
      user: user,
    );
  }
}
