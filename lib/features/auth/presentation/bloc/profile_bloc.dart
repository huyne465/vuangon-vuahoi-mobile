import 'package:bloc_concurrency/bloc_concurrency.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/abstracts/base_state.dart';
import '../../../../core/error/failures.dart';
import '../../domain/entities/me.dart';
import '../../domain/usecases/auth_usecases.dart';

class ProfileSubmitted extends Equatable {
  const ProfileSubmitted(this.profile);
  final Profile profile;

  @override
  List<Object?> get props => [profile];
}

class ProfileState extends Equatable {
  const ProfileState({this.status = Status.initial, this.saved, this.failure});
  final Status status;

  /// What the API stored (trimmed name, +84 phone), once saved.
  final Profile? saved;
  final Failure? failure;

  @override
  List<Object?> get props => [status, saved, failure];

  @override
  String toString() => '${status.name}(${failure ?? ''})';
}

/// Saves the name and phone number. The form tells [AuthBloc] once it succeeds.
class ProfileBloc extends Bloc<ProfileSubmitted, ProfileState> {
  ProfileBloc({required this.saveProfile}) : super(const ProfileState()) {
    on<ProfileSubmitted>(_onSubmitted, transformer: droppable());
  }

  final SaveProfileUsecase saveProfile;

  Future<void> _onSubmitted(ProfileSubmitted event, Emitter<ProfileState> emit) async {
    emit(const ProfileState(status: Status.loading));
    final result = await saveProfile(event.profile);
    emit(result.fold(
      (failure) => ProfileState(status: Status.failure, failure: failure),
      (saved) => ProfileState(status: Status.success, saved: saved),
    ));
  }
}
