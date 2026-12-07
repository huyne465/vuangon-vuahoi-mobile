/// Build-time settings: `flutter run --dart-define=API_BASE_URL=http://10.0.2.2:3000`.
/// Defaults point at staging so a plain `flutter run` works.
const apiBaseUrl = String.fromEnvironment('API_BASE_URL', defaultValue: 'https://api.vnvh.huybuu.site');
