import 'package:dio/dio.dart';

/// `GET /me` and `PUT /me/profile` as the API answers them, keeping the saved
/// profile in memory. Any other request goes to [fallback] (e.g. the catalog).
Object? Function(RequestOptions options) fakeMeApi({
  Map<String, Object?>? profile,
  List<Map<String, Object?>> stores = const [],
  Map<String, int> rescued = const {'bags': 0, 'saved': 0},
  Object? Function(RequestOptions options)? fallback,
}) {
  var saved = profile;
  return (options) {
    if (options.path == '/me') {
      return {'id': 'user-1', 'email': 'an@example.com', 'isAdmin': false, 'profile': saved, 'stores': stores, 'rescued': rescued};
    }
    if (options.path == '/me/profile' && options.method == 'PUT') {
      final body = options.data as Map;
      final digits = (body['phone'] as String).replaceAll(RegExp(r'\D'), '');
      return saved = {'fullName': (body['fullName'] as String).trim(), 'phone': '+84${digits.substring(digits.length - 9)}'};
    }
    return fallback?.call(options);
  };
}
