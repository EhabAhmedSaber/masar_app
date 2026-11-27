import 'dart:convert';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:dio/dio.dart';
import '../constants/api_endpoints.dart';
import '../errors/exceptions.dart';
import '../utils/lock_reason_helper.dart';
import 'auth_interceptor.dart';

class ApiClient {
  final Dio _dio;

  ApiClient({required AuthInterceptor authInterceptor, Dio? dio})
      : _dio = dio ??
            Dio(
              BaseOptions(
                baseUrl: ApiEndpoints.baseUrl,
                connectTimeout: const Duration(seconds: 15),
                receiveTimeout: const Duration(seconds: 15),
                headers: {
                  'Accept': 'application/json',
                  'Content-Type': 'application/json',
                },
              ),
            ) {
    _dio.interceptors.add(authInterceptor);
  }

  Future<dynamic> get(
    String path, {
    Map<String, dynamic>? queryParameters,
    Options? options,
  }) async {
    return _execute(() => _dio.get(
          path,
          queryParameters: queryParameters,
          options: options,
        ));
  }

  Future<dynamic> post(
    String path, {
    dynamic data,
    Map<String, dynamic>? queryParameters,
    Options? options,
  }) async {
    return _execute(() => _dio.post(
          path,
          data: data,
          queryParameters: queryParameters,
          options: options,
        ));
  }

  Future<dynamic> put(
    String path, {
    dynamic data,
    Map<String, dynamic>? queryParameters,
    Options? options,
  }) async {
    return _execute(() => _dio.put(
          path,
          data: data,
          queryParameters: queryParameters,
          options: options,
        ));
  }

  Future<dynamic> delete(
    String path, {
    dynamic data,
    Map<String, dynamic>? queryParameters,
    Options? options,
  }) async {
    return _execute(() => _dio.delete(
          path,
          data: data,
          queryParameters: queryParameters,
          options: options,
        ));
  }

  Future<dynamic> _execute(Future<Response<dynamic>> Function() requestFn) async {
    try {
      final response = await requestFn();
      return response.data;
    } on DioException catch (e) {
      _handleDioException(e);
    } catch (e) {
      throw ServerException('حدث خطأ غير متوقع: $e');
    }
  }

  Never _handleDioException(DioException e) {
    if (kDebugMode) {
      debugPrint('[ApiClient] DioException: ${e.type} | Message: ${e.message} | Error: ${e.error}');
      debugPrint('[ApiClient] Request URL: ${e.requestOptions.uri}');
    }

    if (e.type == DioExceptionType.connectionTimeout ||
        e.type == DioExceptionType.sendTimeout ||
        e.type == DioExceptionType.receiveTimeout) {
      throw NetworkException('انتهت مهلة الاتصال بالخادم، يرجى المحاولة لاحقاً');
    }

    if (e.type == DioExceptionType.connectionError ||
        e.error is SocketException) {
      throw NetworkException(
        'تعذر الاتصال بالخادم، يرجى التأكد من اتصال الإنترنت والمحاولة لاحقاً',
      );
    }

    final response = e.response;
    if (response != null) {
      final statusCode = response.statusCode;
      String message = 'حدث خطأ في الخادم ($statusCode)';
      String? code;
      String? reason;

      dynamic data = response.data;
      if (data is String && data.trim().startsWith('{')) {
        try {
          data = jsonDecode(data);
        } catch (_) {}
      }

      if (data is Map) {
        final dataMap = Map<String, dynamic>.from(data);
        code = dataMap['code']?.toString();
        reason = dataMap['reason']?.toString();

        if (dataMap.containsKey('message') &&
            dataMap['message'] != null &&
            dataMap['message'].toString().trim().isNotEmpty) {
          message = dataMap['message'].toString();
        } else if (dataMap.containsKey('error') && dataMap['error'] != null) {
          message = dataMap['error'].toString();
        } else if (reason != null && (statusCode == 403 || code == 'locked')) {
          message = LockReasonHelper.getReasonArabicMessage(reason);
        }

        // Check for validation errors dict { errors: { field: [msg1, msg2] } }
        if (dataMap.containsKey('errors') && dataMap['errors'] is Map) {
          final errorsMap = dataMap['errors'] as Map;
          final List<String> fieldErrors = [];
          for (final value in errorsMap.values) {
            if (value is List && value.isNotEmpty) {
              fieldErrors.add(value.first.toString());
            } else if (value is String) {
              fieldErrors.add(value);
            }
          }
          if (fieldErrors.isNotEmpty) {
            message = fieldErrors.join('\n');
          }
        }
      }

      throw ServerException(
        message,
        statusCode: statusCode,
        code: code,
        reason: reason,
      );
    }

    throw ServerException('حدث خطأ غير متوقع: ${e.message}');
  }
}
