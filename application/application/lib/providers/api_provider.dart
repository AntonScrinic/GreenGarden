import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import '../data/remote/api_client.dart';
import '../data/remote/auth_repository.dart';
import '../data/remote/file_repository.dart';
import '../data/remote/token_storage.dart';
import 'auth_provider.dart';

final tokenStorageProvider = Provider(
  (ref) => TokenStorage(const FlutterSecureStorage()),
);
final apiClientProvider = Provider((ref) {
  final api = ApiClient(
    ref.watch(tokenStorageProvider),
    onSessionExpired: () async =>
        ref.read(authProvider.notifier).sessionExpired(),
  );
  ref.onDispose(api.close);
  return api;
});
final authRepositoryProvider = Provider(
  (ref) => AuthRepository(ref.watch(apiClientProvider)),
);
final fileRepositoryProvider = Provider(
  (ref) => FileRepository(ref.watch(apiClientProvider)),
);
