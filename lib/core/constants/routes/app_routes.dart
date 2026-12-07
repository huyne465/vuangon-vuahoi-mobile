/// Every route path in one place, so screens never hand-build URLs.
abstract final class AppRoutes {
  static const discover = '/discover';
  static const tickets = '/tickets';
  static const account = '/account';
  static const store = '/store';

  static const editProfile = '$account/profile';

  static String bag(String id) => '$discover/bag/$id';
}
