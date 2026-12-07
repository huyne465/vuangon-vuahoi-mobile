import 'package:equatable/equatable.dart';

sealed class SignInEvent extends Equatable {
  const SignInEvent();

  @override
  List<Object?> get props => [];
}

/// "Gửi mã", and "Gửi lại mã".
class SignInCodeRequested extends SignInEvent {
  const SignInCodeRequested(this.email);
  final String email;

  @override
  List<Object?> get props => [email];
}

class SignInCodeSubmitted extends SignInEvent {
  const SignInCodeSubmitted(this.code);
  final String code;

  @override
  List<Object?> get props => [code];
}

class SignInPasswordSubmitted extends SignInEvent {
  const SignInPasswordSubmitted(this.email, this.password);
  final String email;
  final String password;

  @override
  List<Object?> get props => [email]; // never the password, not even in logs
}

/// Back to the start: "Đổi email", or switching between code and password.
class SignInReset extends SignInEvent {
  const SignInReset();
}
