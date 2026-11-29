import 'package:dio/dio.dart';

import '../../core/app_exception.dart';
import '../../core/constants.dart';
import 'token_storage.dart';

class ApiClient {
  ApiClient(
    this.tokens, {
    required this.onSessionExpired,
    Dio? dio,
    Dio? authDio,
  }) : dio = dio ?? Dio(options()),
       authDio = authDio ?? Dio(options()) {
    this.dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (request, handler) async {
          try {
            final session = await tokens.read();
            request.extra['sessionRevision'] = tokens.revision;
            request.extra['sessionEpoch'] = tokens.epoch;
            if (session != null) {
              request.headers['Authorization'] =
                  'Bearer ${session.accessToken}';
            }
            handler.next(request);
          } catch (error) {
            handler.reject(
              DioException(
                requestOptions: request,
                error: AppException.from(error),
              ),
            );
          }
        },
        onError: (error, handler) async {
          final request = error.requestOptions;
          if (error.response?.statusCode != 401) {
            handler.next(error);
            return;
          }
          if (request.extra['sessionEpoch'] != tokens.epoch) {
            handler.next(error);
            return;
          }
          final revision = request.extra['sessionRevision'];
          try {
            if (request.extra['retried'] == true) {
              if (revision == tokens.revision) await _expire();
              handler.next(error);
              return;
            }
            if (revision == tokens.revision) {
              await (_refreshing ??= _refresh().whenComplete(
                () => _refreshing = null,
              ));
            }
            final session = await tokens.read();
            if (request.extra['sessionEpoch'] != tokens.epoch ||
                session == null) {
              handler.next(error);
              return;
            }
            // Multipart streams must be rebuilt when a request is retried.
            if (request.data is FormData) {
              request.data = (request.data as FormData).clone();
            }
            request.extra['retried'] = true;
            handler.resolve(await this.dio.fetch<dynamic>(request));
          } on DioException catch (retryError) {
            handler.next(retryError);
          } catch (_) {
            handler.next(error);
          }
        },
      ),
    );
  }

  static BaseOptions options() => BaseOptions(
    baseUrl: AppConstants.baseUrl,
    connectTimeout: const Duration(seconds: 15),
    receiveTimeout: const Duration(seconds: 20),
    sendTimeout: const Duration(seconds: 30),
  );

  final Dio dio;
  final Dio authDio;
  final TokenStorage tokens;
  final Future<void> Function() onSessionExpired;
  Future<void>? _refreshing;

  Future<void> _expire() async {
    try {
      await tokens.clear();
    } finally {
      await onSessionExpired();
    }
  }

  Future<void> _refresh() async {
    final revision = tokens.revision;
    try {
      final session = await tokens.read();
      if (session?.refreshToken == null) {
        throw const AppException('Please log in again.');
      }
      final response = await authDio.post<Map<String, dynamic>>(
        '/auth/refresh',
        data: {'refreshToken': session!.refreshToken},
      );
      final data = response.data!;
      final refreshed = AuthSession.fromJson({
        ...data,
        'refreshToken': data['refreshToken'] ?? session.refreshToken,
        'user': session.user,
      });
      if (revision != tokens.revision) {
        throw const AppException('Session changed.');
      }
      await tokens.write(refreshed);
    } catch (_) {
      if (revision == tokens.revision) await _expire();
      rethrow;
    }
  }

  Map<String, dynamic> modelJson(Map<String, dynamic> json) => {
    ...json,
    for (final field in ['id', 'userId', 'plantId'])
      if (json[field] != null) field: json[field].toString(),
    if (json['photoUrl'] is String)
      'photoUrl': Uri.parse(dio.options.baseUrl)
          .resolve(json['photoUrl'] as String)
          .toString(),
  };

  Future<List<T>> collection<T>(
    String path,
    T Function(Map<String, dynamic>) decode, {
    String? plantId,
    int? page,
    int limit = 20,
    String? search,
  }) => run(() async {
    final items = <T>[];
    var current = page ?? 1;
    while (true) {
      final response = await dio.get<Map<String, dynamic>>(
        path,
        queryParameters: {
          'page': current,
          'limit': limit,
          'plantId': ?plantId,
          'search': ?search,
        },
      );
      final envelope = response.data!;
      final batch = envelope['items'] as List;
      items.addAll(
        batch.map((item) => decode(modelJson(item as Map<String, dynamic>))),
      );
      if (page != null ||
          batch.isEmpty ||
          current * limit >= (envelope['total'] as int)) {
        break;
      }
      current++;
    }
    return items;
  });

  Future<T> run<T>(Future<T> Function() action) async {
    try {
      return await action();
    } catch (error) {
      throw AppException.from(error);
    }
  }

  void close() {
    dio.close(force: true);
    authDio.close(force: true);
  }
}
