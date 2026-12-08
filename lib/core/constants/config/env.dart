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

/// Pages the store reviews require, opened in the browser. Override per build with --dart-define.
const privacyUrl = String.fromEnvironment('PRIVACY_URL', defaultValue: 'https://vnvh.huybuu.site/privacy');
const termsUrl = String.fromEnvironment('TERMS_URL', defaultValue: 'https://vnvh.huybuu.site/terms');
const supportUrl = String.fromEnvironment('SUPPORT_URL', defaultValue: 'https://vnvh.huybuu.site/support');
const accountDeletionUrl = String.fromEnvironment('ACCOUNT_DELETION_URL', defaultValue: 'https://vnvh.huybuu.site/account-deletion');
const partnerTermsUrl = String.fromEnvironment('PARTNER_TERMS_URL', defaultValue: 'https://vnvh.huybuu.site/partner-terms');
