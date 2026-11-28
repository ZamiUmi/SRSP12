import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';

/// Токен админки. Должен совпадать с ADMIN_TOKEN в backend/.env.
const String kAdminToken =
    String.fromEnvironment('ADMIN_TOKEN', defaultValue: 'admin12345');

/// Адрес сервера.
/// - Android-эмулятор: нужен 10.0.2.2
/// - Chrome / Windows: localhost
/// - Реальный телефон: flutter run --dart-define=API_URL=http://IP_КОМПЬЮТЕРА:3000
String get kBaseUrl {
  const fromEnv = String.fromEnvironment('API_URL');
  if (fromEnv.isNotEmpty) return fromEnv;
  if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
    return 'http://10.0.2.2:3000';
  }
  return 'http://localhost:3000';
}

enum ApiErrorType { offline, timeout, rateLimit, config, server }

class ApiException implements Exception {
  final ApiErrorType type;
  final String message;

  ApiException(this.type, this.message);

  @override
  String toString() => message;
}

class ApiService {
  final Dio _dio = Dio(
    BaseOptions(
      baseUrl: kBaseUrl,
      connectTimeout: const Duration(seconds: 10),
      sendTimeout: const Duration(seconds: 15),
      receiveTimeout: const Duration(seconds: 90),
      headers: {'Content-Type': 'application/json'},
    ),
  );

  ApiException _mapError(DioException e) {
    final code = e.response?.statusCode;

    if (e.type == DioExceptionType.connectionError) {
      return ApiException(
        ApiErrorType.offline,
        'Нет соединения с сервером или интернетом',
      );
    }
    if (e.type == DioExceptionType.connectionTimeout ||
        e.type == DioExceptionType.sendTimeout ||
        e.type == DioExceptionType.receiveTimeout) {
      return ApiException(
        ApiErrorType.timeout,
        'Превышено время ожидания ответа',
      );
    }
    if (code == 429) {
      return ApiException(
        ApiErrorType.rateLimit,
        'Слишком много запросов. Попробуйте позже',
      );
    }
    if (code == 503) {
      return ApiException(
        ApiErrorType.config,
        'На сервере не настроен API-ключ',
      );
    }
    return ApiException(
      ApiErrorType.server,
      'Ошибка сервера${code != null ? ' ($code)' : ''}',
    );
  }

  Future<String> sendMessage({
    required String message,
    required String conversationId,
    String role = 'assistant',
  }) async {
    try {
      final response = await _dio.post(
        '/api/chat',
        data: {
          'message': message,
          'conversationId': conversationId,
          'role': role,
        },
      );
      if (response.data['success'] == true) {
        return response.data['reply'] as String;
      }
      throw ApiException(ApiErrorType.server, 'Не удалось получить ответ');
    } on DioException catch (e) {
      throw _mapError(e);
    }
  }

  Stream<String> sendMessageStream({
    required String message,
    required String conversationId,
    String role = 'assistant',
  }) async* {
    try {
      final response = await _dio.post<ResponseBody>(
        '/api/chat/stream',
        data: {
          'message': message,
          'conversationId': conversationId,
          'role': role,
        },
        options: Options(responseType: ResponseType.stream),
      );

      final lines = response.data!.stream
          .cast<List<int>>()
          .transform(utf8.decoder)
          .transform(const LineSplitter());

      await for (final line in lines) {
        if (!line.startsWith('data: ')) continue;

        final data = line.substring(6);
        if (data == '[DONE]') return;

        final decoded = jsonDecode(data);
        if (decoded['error'] != null) {
          throw ApiException(ApiErrorType.server, decoded['error'].toString());
        }
        if (decoded['chunk'] != null) {
          yield decoded['chunk'].toString();
        }
      }
    } on DioException catch (e) {
      throw _mapError(e);
    }
  }

  Future<List<Map<String, dynamic>>> getChatHistory(
    String conversationId,
  ) async {
    try {
      final response = await _dio.get('/api/history/$conversationId');
      if (response.data['success'] == true) {
        return List<Map<String, dynamic>>.from(response.data['messages']);
      }
      throw ApiException(ApiErrorType.server, 'Не удалось загрузить историю');
    } on DioException catch (e) {
      throw _mapError(e);
    }
  }

  Future<Map<String, dynamic>> getAdminStats() async {
    try {
      final response = await _dio.get(
        '/api/admin/stats',
        options: Options(headers: {'x-admin-token': kAdminToken}),
      );
      if (response.data['success'] == true) {
        return Map<String, dynamic>.from(response.data['stats']);
      }
      throw ApiException(ApiErrorType.server, 'Не удалось загрузить статистику');
    } on DioException catch (e) {
      if (e.response?.statusCode == 401) {
        throw ApiException(
          ApiErrorType.server,
          'Нет доступа: неверный токен администратора',
        );
      }
      throw _mapError(e);
    }
  }
}