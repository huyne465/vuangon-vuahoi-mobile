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

enum StoreRole { owner, staff }

/// A store this account works for, from `GET /me`.
class StoreMembership extends Equatable {
  const StoreMembership({required this.id, required this.slug, required this.name, required this.role});
  final String id;
  final String slug;
  final String name;
  final StoreRole role;

  @override
  List<Object?> get props => [id, slug, name, role];
}

/// The signed-in account, from `GET /me`.
class Me extends Equatable {
  const Me({required this.id, required this.email, required this.isAdmin, required this.profile, this.stores = const []});
  final String id;
  final String? email;
  final bool isAdmin;

  /// Null until the user saves a name and phone number.
  final Profile? profile;

  /// Stores the account is a member of, by name; empty for a buyer.
  final List<StoreMembership> stores;

  Me withProfile(Profile profile) => Me(id: id, email: email, isAdmin: isAdmin, profile: profile, stores: stores);

  @override
  List<Object?> get props => [id, email, isAdmin, profile, stores];
}
