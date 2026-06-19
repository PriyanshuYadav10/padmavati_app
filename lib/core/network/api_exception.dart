import 'package:dio/dio.dart';

/// Normalised network error with a user-friendly message and field details.
class ApiException implements Exception {
  ApiException(this.message, {this.statusCode, this.details});

  final String message;
  final int? statusCode;
  final List<dynamic>? details;

  @override
  String toString() => message;

  /// Builds a friendly exception from a DioException.
  factory ApiException.fromDio(DioException e) {
    switch (e.type) {
      case DioExceptionType.connectionTimeout:
      case DioExceptionType.sendTimeout:
      case DioExceptionType.receiveTimeout:
        return ApiException('Connection timed out. Please try again.');
      case DioExceptionType.connectionError:
        return ApiException('Cannot reach the server. Check your connection / API URL.');
      case DioExceptionType.badResponse:
        final data = e.response?.data;
        final msg = (data is Map && data['message'] != null)
            ? data['message'].toString()
            : 'Request failed (${e.response?.statusCode}).';
        final details = (data is Map && data['details'] is List) ? data['details'] as List : null;
        return ApiException(msg, statusCode: e.response?.statusCode, details: details);
      default:
        return ApiException('Something went wrong. Please try again.');
    }
  }
}
