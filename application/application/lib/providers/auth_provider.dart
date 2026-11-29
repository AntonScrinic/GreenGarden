import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/app_exception.dart';
import '../data/remote/token_storage.dart';
import 'api_provider.dart';

enum AuthStatus { unauthenticated, authenticated, loading, error }

class AuthState {
  const AuthState(this.status, {this.session, this.error});
  final AuthStatus status;
  final AuthSession? session;
  final AppException? error;
  bool get isAuthenticated => status == AuthStatus.authenticated;
  bool get isLoading => status == AuthStatus.loading;
}

class AuthNotifier extends Notifier<AuthState> {
  @override
  AuthState build() {
    scheduleMicrotask(restore);
    return const AuthState(AuthStatus.loading);
  }

  Future<void> restore() async {
    try {
      final session = await ref.read(authRepositoryProvider).restore();
      if (!ref.mounted) return;
      state = AuthState(
        session == null ? AuthStatus.unauthenticated : AuthStatus.authenticated,
        session: session,
      );
    } catch (error) {
      if (ref.mounted) {
        state = AuthState(AuthStatus.error, error: AppException.from(error));
      }
    }
  }

  Future<bool> login(String email, String password) => _authenticate(
    () => ref.read(authRepositoryProvider).login(email, password),
  );
  Future<bool> register(String name, String email, String password) =>
      _authenticate(
        () => ref.read(authRepositoryProvider).register(name, email, password),
      );

  Future<bool> _authenticate(Future<AuthSession> Function() action) async {
    if (state.isLoading) return false;
    state = const AuthState(AuthStatus.loading);
    try {
      final session = await action();
      if (!ref.mounted) return false;
      state = AuthState(AuthStatus.authenticated, session: session);
      return true;
    } catch (error) {
      if (ref.mounted) {
        state = AuthState(AuthStatus.error, error: AppException.from(error));
      }
      return false;
    }
  }

  Future<void> logout() async {
    try {
      await ref.read(authRepositoryProvider).logout();
      if (ref.mounted) state = const AuthState(AuthStatus.unauthenticated);
    } catch (error) {
      if (ref.mounted) {
        state = AuthState(AuthStatus.error, error: AppException.from(error));
      }
    }
  }

  void sessionExpired() {
    state = const AuthState(AuthStatus.unauthenticated);
  }
}

final authProvider = NotifierProvider<AuthNotifier, AuthState>(
  AuthNotifier.new,
);
