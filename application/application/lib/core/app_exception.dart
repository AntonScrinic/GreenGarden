import 'package:dio/dio.dart';

class AppException implements Exception {
  const AppException(this.message);
  final String message;

  factory AppException.from(Object error) {
    if (error is AppException) return error;
    if (error is DioException) {
      if (error.error is AppException) return error.error as AppException;
      final data = error.response?.data;
      if (data is Map && data['error'] is Map) {
        final envelope = data['error'] as Map;
        final message = switch (envelope['code']) {
          'EMAIL_TAKEN' => 'An account with this email already exists.',
          'UNAUTHORIZED' =>
            error.requestOptions.path.startsWith('/auth/')
                ? 'Invalid email or password.'
                : 'Your session has expired. Please log in again.',
          'NOT_FOUND' => 'The requested item was not found.',
          'VALIDATION_ERROR' => 'Check the submitted fields and try again.',
          _ => 'The request failed. Please try again.',
        };
        return AppException(message);
      }
      return AppException(switch (error.response?.statusCode) {
        401 => 'Your session has expired. Please log in again.',
        403 => 'You do not have permission for this action.',
        404 => 'The requested item was not found.',
        409 => 'This item already exists.',
        _ => switch (error.type) {
          DioExceptionType.connectionTimeout ||
          DioExceptionType.receiveTimeout ||
          DioExceptionType.sendTimeout =>
            'The server took too long to respond.',
          DioExceptionType.connectionError =>
            'Cannot connect to the server. Check your connection.',
          _ => 'The request failed. Please try again.',
        },
      });
    }
    if (error is FormatException || error is TypeError) {
      return const AppException('The server returned an unexpected response.');
    }
    return const AppException('Unable to process the data. Please try again.');
  }

  @override
  String toString() => message;
}
