/// Every route path in one place, so screens never hand-build URLs.
abstract final class AppRoutes {
  static const discover = '/discover';
  static const tickets = '/tickets';
  static const account = '/account';
  static const store = '/store';

  static const editProfile = '$account/profile';

  static String bag(String id) => '$discover/bag/$id';

  /// Sign-in and profile, opened from a bag; closes with `true` once the user can book.
  static String signInToBook(String bagId) => '${bag(bagId)}/sign-in';

  static String ticket(String id) => '$tickets/$id';
}
