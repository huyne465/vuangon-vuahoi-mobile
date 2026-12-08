import '../../domain/entities/me.dart';

class ProfileModel extends Profile {
  const ProfileModel({required super.fullName, required super.phone});

  factory ProfileModel.fromJson(Map<String, dynamic> json) =>
      ProfileModel(fullName: json['fullName'] as String, phone: json['phone'] as String);

  /// Body of `PUT /me/profile`; the API trims the name and formats the phone.
  static Map<String, Object> toJson(Profile profile) => {'fullName': profile.fullName, 'phone': profile.phone};
}

class MeModel extends Me {
  const MeModel({required super.id, required super.email, required super.isAdmin, required super.profile, super.stores, super.rescued});

  factory MeModel.fromJson(Map<String, dynamic> json) => MeModel(
        id: json['id'] as String,
        email: json['email'] as String?,
        isAdmin: json['isAdmin'] as bool,
        profile: switch (json['profile']) {
          final Map<String, dynamic> profile => ProfileModel.fromJson(profile),
          _ => null,
        },
        rescued: switch (json['rescued']) {
          final Map<String, dynamic> r => Rescued(bags: (r['bags'] as num?)?.toInt() ?? 0, saved: (r['saved'] as num?)?.toInt() ?? 0),
          _ => const Rescued(),
        },
        stores: [
          for (final s in (json['stores'] as List? ?? const []).cast<Map<String, dynamic>>())
            StoreMembership(
              id: s['id'] as String,
              slug: s['slug'] as String,
              name: s['name'] as String,
              role: s['role'] == 'owner' ? StoreRole.owner : StoreRole.staff,
            ),
        ],
      );
}
