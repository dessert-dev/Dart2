import 'package:equatable/equatable.dart';

/// LW12: the four states of the login machine.
sealed class AuthState extends Equatable {
  const AuthState();

  @override
  List<Object?> get props => [];
}

/// Nobody is logged in; the form is idle.
class AuthInitial extends AuthState {
  const AuthInitial();
}

/// Credentials are being checked: the button shows a spinner.
class AuthLoading extends AuthState {
  const AuthLoading();
}

class AuthSuccess extends AuthState {
  final String email;
  const AuthSuccess(this.email);

  @override
  List<Object?> get props => [email];
}

class AuthError extends AuthState {
  final String message;

  /// Changes on every failed attempt, so the same message twice in a row is
  /// still a new state and the SnackBar shows again.
  final int attempt;
  const AuthError(this.message, this.attempt);

  @override
  List<Object?> get props => [message, attempt];
}
