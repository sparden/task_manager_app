import 'package:dio/dio.dart';
import '../models/task_model.dart';

class ApiException implements Exception {
  final String message;
  final int? statusCode;

  ApiException(this.message, {this.statusCode});

  @override
  String toString() => 'ApiException: $message (Status: $statusCode)';
}

class ApiService {
  static const String baseUrl = 'https://jsonplaceholder.typicode.com';

  final Dio _dio;

  ApiService({Dio? dio})
      : _dio = dio ??
            Dio(BaseOptions(
              baseUrl: baseUrl,
              connectTimeout: const Duration(seconds: 10),
              receiveTimeout: const Duration(seconds: 10),
              headers: {
                'Content-Type': 'application/json',
              },
            ));

  static const int defaultPageSize = 20;

  Future<List<Task>> getTodos({int start = 0, int limit = defaultPageSize}) async {
    try {
      final response = await _dio.get(
        '/todos',
        queryParameters: {
          '_start': start,
          '_limit': limit,
        },
      );

      if (response.statusCode == 200) {
        final List<dynamic> data = response.data;
        return data.map((json) => Task.fromJson(json)).toList();
      } else {
        throw ApiException(
          'Failed to load todos',
          statusCode: response.statusCode,
        );
      }
    } on DioException catch (e) {
      throw _handleDioError(e);
    }
  }

  Future<Task> createTodo(Task task) async {
    try {
      final response = await _dio.post('/todos', data: task.toJson());

      if (response.statusCode == 201) {
        return Task.fromJson(response.data);
      } else {
        throw ApiException(
          'Failed to create todo',
          statusCode: response.statusCode,
        );
      }
    } on DioException catch (e) {
      throw _handleDioError(e);
    }
  }

  Future<Task> updateTodo(Task task) async {
    try {
      final response = await _dio.patch(
        '/todos/${task.id}',
        data: task.toJson(),
      );

      if (response.statusCode == 200) {
        return Task.fromJson(response.data);
      } else {
        throw ApiException(
          'Failed to update todo',
          statusCode: response.statusCode,
        );
      }
    } on DioException catch (e) {
      throw _handleDioError(e);
    }
  }

  Future<bool> deleteTodo(int id) async {
    try {
      final response = await _dio.delete('/todos/$id');

      if (response.statusCode == 200) {
        return true;
      } else {
        throw ApiException(
          'Failed to delete todo',
          statusCode: response.statusCode,
        );
      }
    } on DioException catch (e) {
      throw _handleDioError(e);
    }
  }

  ApiException _handleDioError(DioException e) {
    switch (e.type) {
      case DioExceptionType.connectionTimeout:
      case DioExceptionType.sendTimeout:
      case DioExceptionType.receiveTimeout:
        return ApiException('Connection timeout. Please check your internet connection.');
      case DioExceptionType.connectionError:
        return ApiException('No internet connection. Working offline.');
      case DioExceptionType.badResponse:
        return ApiException(
          'Server error: ${e.response?.statusMessage}',
          statusCode: e.response?.statusCode,
        );
      case DioExceptionType.cancel:
        return ApiException('Request cancelled');
      default:
        return ApiException('An unexpected error occurred: ${e.message}');
    }
  }
}
