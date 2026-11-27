class ServerException implements Exception {
  final String message;
  final int? statusCode;
  final String? code;
  final String? reason;

  ServerException(this.message, {this.statusCode, this.code, this.reason});

  @override
  String toString() => message;
}

class CacheException implements Exception {
  final String message;
  CacheException(this.message);

  @override
  String toString() => message;
}

class NetworkException implements Exception {
  final String message;
  NetworkException(this.message);

  @override
  String toString() => message;
}
