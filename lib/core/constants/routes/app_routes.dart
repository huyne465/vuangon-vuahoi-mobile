/// Every route path in one place, so screens never hand-build URLs.
abstract final class AppRoutes {
  static const welcome = '/welcome';
  static const discover = '/discover';
  static const tickets = '/tickets';
  static const account = '/account';
  static const store = '/store';

  static const editProfile = '$account/profile';
  static const settings = '$account/settings';
  static const deleteAccount = '$settings/delete';

  /// The store application form (`extra`: a rejected StoreApplication to pre-fill from); pops with `true` once sent.
  static const apply = '$account/apply';

  /// Where the latest application stands.
  static const applyStatus = '$apply/status';

  static String bag(String id) => '$discover/bag/$id';

  /// Sign-in and profile, opened from a bag; closes with `true` once the user can book.
  static String signInToBook(String bagId) => '${bag(bagId)}/sign-in';

  /// The scanner, above the tab bar, for one store.
  static String scan(String storeId) => '$store/scan/$storeId';

  /// Store owners' revenue, above the tab bar.
  static String revenue(String storeId) => '$store/revenue/$storeId';

  /// A store's daily schedule, above the tab bar; `extra` is whether the user may change it (owners).
  static String schedule(String storeId) => '$store/schedule/$storeId';

  /// A store's bag templates, above the tab bar; `extra` is whether the user may edit them (owners).
  static String templates(String storeId) => '$store/templates/$storeId';

  /// Add (`extra` null) or edit (`extra` the template) one bag template.
  static String editTemplate(String storeId) => '${templates(storeId)}/edit';

  /// [booked]: opened right after booking, so the ticket gets stamped.
  static String ticket(String id, {bool booked = false}) => '$tickets/$id${booked ? '?booked=1' : ''}';

  /// Report a problem with the picked-up bags; pops with `true` once sent.
  static String issue(String id) => '${ticket(id)}/issue';

  /// VNPay for a ticket held for payment; pops with the ticket as last seen.
  static String pay(String id) => '${ticket(id)}/pay';
}
