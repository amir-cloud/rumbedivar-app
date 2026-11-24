// Configure your WordPress site base URL here.
// Override at build/run: --dart-define=WP_BASE_URL=https://staging.example.com
const String wpBaseUrl = String.fromEnvironment(
  'WP_BASE_URL',
  defaultValue: 'https://app.roombedivar.com',
);
const String wpApiNamespace = 'rumbedivar/v1';
