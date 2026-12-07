// Gene - Dec, 8, 2026: Central app metadata and compile-time Microsoft Store build flag.
class AppInfo {
  AppInfo._();

  static const String appName = 'Broker Monitor';

  /// Mirrors pubspec.yaml `version:` without the `+build` suffix.
  static const String appVersion = '1.0.0';

  static const String publisher = 'genexis.dev';
  static const String repoSlug = 'bluegene37/broker_monitor';

  /// Set via `--dart-define=STORE_BUILD=true` for Microsoft Store builds so
  /// GitHub Releases update checks and installers are disabled.
  static const bool isStoreBuild = bool.fromEnvironment(
    'STORE_BUILD',
    defaultValue: false,
  );
}
