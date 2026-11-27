import '../../domain/entities/user.dart';

class UserModel extends User {
  const UserModel({
    required super.id,
    required super.name,
    required super.phone,
    super.email,
    super.gradeLevelId,
    super.gradeLevelName,
    super.walletBalance,
  });

  factory UserModel.fromJson(Map<String, dynamic> json) {
    Map<String, dynamic> data = json;
    if (data.containsKey('data') && data['data'] is Map<String, dynamic>) {
      data = data['data'] as Map<String, dynamic>;
    }
    if (data.containsKey('user') && data['user'] is Map<String, dynamic>) {
      data = data['user'] as Map<String, dynamic>;
    } else if (data.containsKey('student') && data['student'] is Map<String, dynamic>) {
      data = data['student'] as Map<String, dynamic>;
    }

    double balance = 0.0;
    if (data.containsKey('wallet_balance')) {
      balance = (data['wallet_balance'] as num?)?.toDouble() ?? 0.0;
    } else if (data.containsKey('wallet') && data['wallet'] is Map) {
      balance = (data['wallet']['balance'] as num?)?.toDouble() ?? 0.0;
    } else if (data.containsKey('balance')) {
      balance = (data['balance'] as num?)?.toDouble() ?? 0.0;
    }

    String? gradeName;
    if (data.containsKey('grade_level') && data['grade_level'] is Map) {
      gradeName = data['grade_level']['name']?.toString();
    } else if (data.containsKey('grade_level_name')) {
      gradeName = data['grade_level_name']?.toString();
    } else if (data.containsKey('grade')) {
      if (data['grade'] is Map) {
        gradeName = data['grade']['name']?.toString();
      } else {
        gradeName = data['grade']?.toString();
      }
    }

    int? gradeId;
    if (data['grade_level_id'] != null) {
      gradeId = int.tryParse(data['grade_level_id'].toString());
    } else if (data['grade_level'] is Map && data['grade_level']['id'] != null) {
      gradeId = int.tryParse(data['grade_level']['id'].toString());
    } else if (data['grade_id'] != null) {
      gradeId = int.tryParse(data['grade_id'].toString());
    }

    if (gradeId == 1 && (gradeName == null || gradeName.isEmpty)) {
      gradeName = 'الصف الثالث الثانوي';
    }

    return UserModel(
      id: int.tryParse(data['id']?.toString() ?? '0') ?? 0,
      name: data['name']?.toString() ??
          data['full_name']?.toString() ??
          data['username']?.toString() ??
          '',
      phone: data['phone']?.toString() ??
          data['mobile']?.toString() ??
          data['phone_number']?.toString() ??
          '',
      email: data['email']?.toString(),
      gradeLevelId: gradeId,
      gradeLevelName: gradeName,
      walletBalance: balance,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'phone': phone,
      'email': email,
      'grade_level_id': gradeLevelId,
      'grade_level_name': gradeLevelName,
      'wallet_balance': walletBalance,
    };
  }
}
