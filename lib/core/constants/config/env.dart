/// Build-time settings: `flutter run --dart-define=API_BASE_URL=http://10.0.2.2:3000`.
/// Defaults point at staging so a plain `flutter run` works.
const apiBaseUrl = String.fromEnvironment('API_BASE_URL', defaultValue: 'https://api.vnvh.huybuu.site');

/// Supabase project used for sign-in only. The publishable key is public by design
/// (it ships in every app); the tables stay closed to it through RLS.
const supabaseUrl = String.fromEnvironment('SUPABASE_URL', defaultValue: 'https://ybedetvphckpzomzpboe.supabase.co');
const supabasePublishableKey = String.fromEnvironment(
  'SUPABASE_PUBLISHABLE_KEY',
  defaultValue: 'sb_publishable_3wSq2GolNg5VQ8kv1hABLQ_0sgkOZuc',
);
