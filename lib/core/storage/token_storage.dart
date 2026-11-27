import 'dart:convert';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../features/auth/domain/entities/user.dart';
import '../../features/auth/data/models/user_model.dart';

abstract class TokenStorage {
  Future<String?> getToken();
  Future<void> saveToken(String token);
  Future<void> deleteToken();
  Future<bool> hasToken();
  Future<void> saveGradeLevelId(int gradeLevelId);
  Future<int?> getGradeLevelId();
  Future<void> saveGradeLevelName(String gradeLevelName);
  Future<String?> getGradeLevelName();
  Future<void> saveUser(User user);
  Future<User?> getUser();
  Future<void> clearAll();
}

class TokenStorageImpl implements TokenStorage {
  final FlutterSecureStorage _secureStorage;
  final SharedPreferences _prefs;

  static const String _keyToken = 'masar_auth_token';
  static const String _keyGradeLevelId = 'masar_grade_level_id';
  static const String _keyGradeLevelName = 'masar_grade_level_name';
  static const String _keyUser = 'masar_cached_user';

  TokenStorageImpl({
    FlutterSecureStorage? secureStorage,
    required SharedPreferences prefs,
  })  : _secureStorage = secureStorage ?? const FlutterSecureStorage(),
        _prefs = prefs;

  @override
  Future<String?> getToken() async {
    try {
      final token = await _secureStorage.read(key: _keyToken);
      if (token != null && token.isNotEmpty) return token;
      return _prefs.getString(_keyToken);
    } catch (_) {
      return _prefs.getString(_keyToken);
    }
  }

  @override
  Future<void> saveToken(String token) async {
    try {
      await _secureStorage.write(key: _keyToken, value: token);
    } catch (_) {
      // Fallback to shared preferences if secure storage is unavailable on device
    }
    await _prefs.setString(_keyToken, token);
  }

  @override
  Future<void> deleteToken() async {
    try {
      await _secureStorage.delete(key: _keyToken);
    } catch (_) {}
    await _prefs.remove(_keyToken);
  }

  @override
  Future<bool> hasToken() async {
    final token = await getToken();
    return token != null && token.isNotEmpty;
  }

  @override
  Future<void> saveGradeLevelId(int gradeLevelId) async {
    await _prefs.setInt(_keyGradeLevelId, gradeLevelId);
  }

  @override
  Future<int?> getGradeLevelId() async {
    return _prefs.getInt(_keyGradeLevelId);
  }

  @override
  Future<void> saveGradeLevelName(String gradeLevelName) async {
    await _prefs.setString(_keyGradeLevelName, gradeLevelName);
  }

  @override
  Future<String?> getGradeLevelName() async {
    return _prefs.getString(_keyGradeLevelName);
  }

  @override
  Future<void> saveUser(User user) async {
    final map = {
      'id': user.id,
      'name': user.name,
      'phone': user.phone,
      'email': user.email,
      'grade_level_id': user.gradeLevelId,
      'grade_level_name': user.gradeLevelName,
      'wallet_balance': user.walletBalance,
    };
    await _prefs.setString(_keyUser, jsonEncode(map));
  }

  @override
  Future<User?> getUser() async {
    final jsonStr = _prefs.getString(_keyUser);
    if (jsonStr == null || jsonStr.isEmpty) return null;
    try {
      final map = jsonDecode(jsonStr) as Map<String, dynamic>;
      return UserModel.fromJson(map);
    } catch (_) {
      return null;
    }
  }

  @override
  Future<void> clearAll() async {
    await deleteToken();
    await _prefs.remove(_keyGradeLevelId);
    await _prefs.remove(_keyGradeLevelName);
    await _prefs.remove(_keyUser);
  }
}
