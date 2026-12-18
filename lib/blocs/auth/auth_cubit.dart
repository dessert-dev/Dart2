import 'package:flutter_bloc/flutter_bloc.dart';

import '../../services/secure_vault.dart';
import 'auth_state.dart';

/// LW12: login as a Cubit. There is no auth server in this project, so the
/// demo account is checked here and the session token is made locally; it
/// is kept in the encrypted vault so the user stays logged in after a
/// restart.
class AuthCubit extends Cubit<AuthState> {
  static const demoEmail = 'traveler@narxoz.kz';
  static const demoPassword = 'steppe2026';

  final SecureVault vault;
  final Duration delay;
  int _attempts = 0;

  AuthCubit(
    this.vault, {
    Session? savedSession,
    this.delay = const Duration(milliseconds: 1200),
  }) : super(
         savedSession == null
             ? const AuthInitial()
             : AuthSuccess(savedSession.email),
       );

  static final _emailPattern = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');

  Future<void> login(String email, String password) async {
    if (state is AuthLoading) return;
    final normalized = email.trim().toLowerCase();
    emit(const AuthLoading());
    await Future<void>.delayed(delay); // pretend to call a server

    if (!_emailPattern.hasMatch(normalized)) {
      emit(AuthError('Enter a valid e-mail address', ++_attempts));
      return;
    }
    if (normalized != demoEmail || password != demoPassword) {
      emit(AuthError('Wrong e-mail or password', ++_attempts));
      return;
    }

    try {
      await vault.saveSession(
        Session(email: normalized, token: SecureVault.randomToken(32)),
      );
    } catch (_) {
      // The keystore failed: still log in, just not remembered next time.
    }
    emit(AuthSuccess(normalized));
  }

  Future<void> logout() async {
    try {
      await vault.clearSession();
    } catch (_) {}
    emit(const AuthInitial());
  }
}
