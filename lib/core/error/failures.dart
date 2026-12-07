import 'package:equatable/equatable.dart';

/// Domain-layer errors: what a use case hands to a bloc in `Left`.
/// The UI picks the wording from the type; [message] is for logs.
sealed class Failure extends Equatable {
  const Failure(this.message);
  final String message;

  @override
  List<Object?> get props => [message];
}

/// The API refused. [code] is the backend's `{code}` (NOT_FOUND, RATE_LIMITED, …).
class ServerFailure extends Failure {
  const ServerFailure(super.message, {required this.code, this.statusCode});
  final String code;
  final int? statusCode;

  @override
  List<Object?> get props => [message, code, statusCode];

  @override
  String toString() => 'ServerFailure($code)';
}

/// No answer: offline or timed out. The UI says "check your connection".
class NetworkFailure extends Failure {
  const NetworkFailure(super.message);

  @override
  String toString() => 'NetworkFailure($message)';
}

/// A bug on our side (e.g. the response did not parse). Logged with stack by `guard`.
class UnexpectedFailure extends Failure {
  const UnexpectedFailure(super.message);

  @override
  String toString() => 'UnexpectedFailure($message)';
}
