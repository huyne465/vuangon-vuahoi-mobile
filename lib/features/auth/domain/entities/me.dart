import 'package:equatable/equatable.dart';

/// Name and phone number the store sees on a reservation.
class Profile extends Equatable {
  const Profile({required this.fullName, required this.phone});
  final String fullName;

  /// As the API stores it: E.164, e.g. +84912345678.
  final String phone;

  @override
  List<Object?> get props => [fullName, phone];
}

/// The signed-in account, from `GET /me`.
class Me extends Equatable {
  const Me({required this.id, required this.email, required this.isAdmin, required this.profile});
  final String id;
  final String? email;
  final bool isAdmin;

  /// Null until the user saves a name and phone number.
  final Profile? profile;

  Me withProfile(Profile profile) => Me(id: id, email: email, isAdmin: isAdmin, profile: profile);

  @override
  List<Object?> get props => [id, email, isAdmin, profile];
}
