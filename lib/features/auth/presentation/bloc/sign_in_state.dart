import 'package:equatable/equatable.dart';

import '../../../../core/abstracts/base_state.dart';
import '../../../../core/error/failures.dart';

class SignInState extends Equatable {
  const SignInState({this.status = Status.initial, this.codeSentTo, this.failure});

  final Status status;

  /// Set once a code was emailed: the form then asks for the code.
  final String? codeSentTo;
  final Failure? failure;

  @override
  List<Object?> get props => [status, codeSentTo, failure];

  @override
  String toString() => '${status.name}(${codeSentTo == null ? 'email' : 'code'}${failure == null ? '' : ', $failure'})';
}
