// Gene - Dec, 8, 2026: GitHub Releases update checker and macOS DMG installer service.
import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../app_info.dart';
import 'semver.dart';
import 'update_info.dart';

/// Fetches the latest release JSON payload (injectable for tests).
typedef ReleaseFetcher = Future<Map<String, dynamic>> Function(Uri url);

enum UpdateStatus { upToDate, available, skipped, failed }

class UpdateCheckResult {
  const UpdateCheckResult(this.status, {this.info, this.error});

  final UpdateStatus status;
  final UpdateInfo? info;
  final Object? error;
}

/// Checks GitHub Releases for a newer version and handles macOS DMG self-update.
class UpdateService {
  UpdateService({
    String? currentVersion,
    UpdatePlatform? platform,
    ReleaseFetcher? fetchRelease,
    DateTime Function()? now,
    this.checkInterval = const Duration(hours: 24),
  })  : currentVersion = Semver.parse(currentVersion ?? AppInfo.appVersion),
        platform = platform ?? _currentPlatform(),
        _fetchRelease = fetchRelease ?? fetchReleaseHttp,
        _now = now ?? DateTime.now;

  static const String repoSlug = AppInfo.repoSlug;
  static final Uri latestReleaseUrl = Uri.parse(
    'https://api.github.com/repos/$repoSlug/releases/latest',
  );

  static const String _lastCheckKey = 'broker_monitor.update_last_check_epoch_ms';
  static const String _cachedReleaseKey =
      'broker_monitor.update_cached_release_json';
  static const String _skippedVersionKey =
      'broker_monitor.update_skipped_version';

  final Semver currentVersion;
  final UpdatePlatform platform;
  final Duration checkInterval;
  final ReleaseFetcher _fetchRelease;
  final DateTime Function() _now;

  static UpdatePlatform _currentPlatform() {
    if (Platform.isWindows) return UpdatePlatform.windows;
    if (Platform.isMacOS) return UpdatePlatform.macos;
    return UpdatePlatform.linux;
  }

  /// Checks whether a newer release exists. Never throws.
  Future<UpdateCheckResult> checkForUpdate({
    bool force = false,
    bool ignoreSkipped = false,
  }) async {
    if (AppInfo.isStoreBuild) {
      return const UpdateCheckResult(UpdateStatus.upToDate);
    }
    try {
      return await _checkForUpdate(force: force, ignoreSkipped: ignoreSkipped);
    } catch (e) {
      debugPrint('UpdateService: check failed: $e');
      return UpdateCheckResult(UpdateStatus.failed, error: e);
    }
  }

  Future<UpdateCheckResult> _checkForUpdate({
    required bool force,
    required bool ignoreSkipped,
  }) async {
    final prefs = await SharedPreferences.getInstance();

    Map<String, dynamic>? releaseJson;
    final lastCheckMs = prefs.getInt(_lastCheckKey);
    final withinWindow = lastCheckMs != null &&
        _now().difference(DateTime.fromMillisecondsSinceEpoch(lastCheckMs)) <
            checkInterval;

    if (!force && withinWindow) {
      final cached = prefs.getString(_cachedReleaseKey);
      if (cached == null) return const UpdateCheckResult(UpdateStatus.upToDate);
      releaseJson = jsonDecode(cached) as Map<String, dynamic>;
    } else {
      try {
        releaseJson = await _fetchRelease(latestReleaseUrl);
      } catch (e) {
        debugPrint('UpdateService: fetch failed: $e');
        return UpdateCheckResult(UpdateStatus.failed, error: e);
      }
      await prefs.setString(_cachedReleaseKey, jsonEncode(releaseJson));
      await prefs.setInt(_lastCheckKey, _now().millisecondsSinceEpoch);
    }

    final info = UpdateInfo.tryFromReleaseJson(releaseJson, platform);
    if (info == null) {
      return UpdateCheckResult(
        UpdateStatus.failed,
        error: FormatException(
          'Latest release tag is not a version: ${releaseJson['tag_name']}',
        ),
      );
    }

    if (!info.version.isNewerThan(currentVersion)) {
      return UpdateCheckResult(UpdateStatus.upToDate, info: info);
    }
    if (!ignoreSkipped &&
        prefs.getString(_skippedVersionKey) == info.version.toString()) {
      return UpdateCheckResult(UpdateStatus.skipped, info: info);
    }
    return UpdateCheckResult(UpdateStatus.available, info: info);
  }

  /// Persists [version] so automatic checks ignore it.
  Future<void> skipVersion(Semver version) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_skippedVersionKey, version.toString());
  }

  /// GET [url] with GitHub REST media type and identifying User-Agent.
  @visibleForTesting
  static Future<Map<String, dynamic>> fetchReleaseHttp(Uri url) async {
    final client = HttpClient()
      ..connectionTimeout = const Duration(seconds: 15);
    try {
      final request = await client.getUrl(url);
      request.headers.set(
        HttpHeaders.acceptHeader,
        'application/vnd.github+json',
      );
      request.headers.set(
        HttpHeaders.userAgentHeader,
        '${AppInfo.appName}/${AppInfo.appVersion}',
      );
      final response = await request.close();
      final body = await utf8.decodeStream(response);
      if (response.statusCode != HttpStatus.ok) {
        throw HttpException(
          'GET $url returned ${response.statusCode}',
          uri: url,
        );
      }
      return jsonDecode(body) as Map<String, dynamic>;
    } finally {
      client.close();
    }
  }

  /// Downloads [asset] into [dir] and verifies byte length when provided.
  static Future<File> downloadAsset(
    UpdateAsset asset, {
    Directory? dir,
    void Function(int received, int total)? onProgress,
  }) async {
    final targetDir =
        dir ?? await Directory.systemTemp.createTemp('broker_monitor_update_');
    final safeName = asset.name.replaceAll(RegExp(r'[/\\]'), '_');
    final file = File('${targetDir.path}${Platform.pathSeparator}$safeName');

    final client = HttpClient()
      ..connectionTimeout = const Duration(seconds: 15);
    try {
      final request = await client.getUrl(Uri.parse(asset.downloadUrl));
      request.headers.set(
        HttpHeaders.userAgentHeader,
        '${AppInfo.appName}/${AppInfo.appVersion}',
      );
      final response = await request.close();
      if (response.statusCode != HttpStatus.ok) {
        throw HttpException(
          'GET ${asset.downloadUrl} returned ${response.statusCode}',
        );
      }
      final sink = file.openWrite();
      var received = 0;
      try {
        await for (final chunk in response) {
          received += chunk.length;
          sink.add(chunk);
          onProgress?.call(received, asset.size);
        }
      } finally {
        await sink.close();
      }
      if (asset.size > 0 && received != asset.size) {
        try {
          file.deleteSync();
        } catch (_) {}
        throw StateError(
          'Downloaded ${asset.name} is $received bytes, expected ${asset.size}',
        );
      }
      return file;
    } finally {
      client.close();
    }
  }

  /// Resolves the `.app` bundle root from [executablePath].
  static String macosAppBundlePath(String executablePath) {
    var dir = File(executablePath).parent;
    while (dir.path != dir.parent.path) {
      if (dir.path.endsWith('.app')) return dir.path;
      dir = dir.parent;
    }
    throw StateError('$executablePath is not inside a .app bundle');
  }

  /// Fixed shell helper that waits for the app PID, mounts the DMG, stages the
  /// new bundle next to the target, swaps atomically, detaches, and relaunches.
  /// All paths arrive as positional arguments so spaces in "Broker Monitor.app"
  /// or special characters in filenames cannot break the script.
  static String buildMacosInstallScript() {
    return const [
      r'#!/bin/sh',
      r'# Broker Monitor update helper. Args: 1=dmg 2=app bundle 3=work dir 4=app pid.',
      r'DMG="$1"; APP="$2"; WORK="$3"; APP_PID="$4"',
      r'MOUNT="$WORK/mount"',
      r'TRIES=0',
      r'while /bin/kill -0 "$APP_PID" 2>/dev/null; do',
      r'  /bin/sleep 0.2',
      r'  TRIES=$((TRIES + 1))',
      r'  if [ "$TRIES" -ge 150 ]; then break; fi',
      r'done',
      r'STATUS=1',
      r'if /usr/bin/hdiutil attach "$DMG" -nobrowse -noautoopen -mountpoint "$MOUNT"; then',
      r'  PARENT="$(/usr/bin/dirname "$APP")"',
      r'  SRC="$MOUNT/$(/usr/bin/basename "$APP")"',
      r'  if [ ! -d "$SRC" ]; then',
      r'    N=0',
      r'    for CAND in "$MOUNT"/*.app; do',
      r'      if [ -d "$CAND" ]; then SRC="$CAND"; N=$((N + 1)); fi',
      r'    done',
      r'    if [ "$N" -ne 1 ]; then SRC=""; fi',
      r'  fi',
      r'  STAGED="$PARENT/.broker-monitor-update-staged.app"',
      r'  OLD="$PARENT/.broker-monitor-update-old.app"',
      r'  /bin/rm -rf "$STAGED" "$OLD"',
      r'  if [ -n "$SRC" ] && /usr/bin/ditto "$SRC" "$STAGED"; then',
      r'    if /bin/mv "$APP" "$OLD" && /bin/mv "$STAGED" "$APP"; then',
      r'      /bin/rm -rf "$OLD"',
      r'      STATUS=0',
      r'    else',
      r'      if [ ! -d "$APP" ] && [ -d "$OLD" ]; then /bin/mv "$OLD" "$APP"; fi',
      r'      /bin/rm -rf "$STAGED"',
      r'    fi',
      r'  fi',
      r'  /usr/bin/hdiutil detach "$MOUNT" -force',
      r'fi',
      r'/usr/bin/open "$APP"',
      r'if ! /sbin/mount | /usr/bin/grep -qF "$MOUNT"; then',
      r'  /bin/rm -rf "$WORK"',
      r'fi',
      r'exit "$STATUS"',
    ].join('\n');
  }

  /// Checks upfront that [bundlePath] is outside `/Volumes/`, outside
  /// `/AppTranslocation/`, and inside a writable directory.
  static void ensureSwappableBundle(String bundlePath) {
    if (bundlePath.startsWith('/Volumes/')) {
      throw StateError(
        '${AppInfo.appName} is running from its disk image. '
        'Move it to Applications first, then update.',
      );
    }
    if (bundlePath.contains('/AppTranslocation/')) {
      throw StateError(
        'macOS is running ${AppInfo.appName} from a temporary location. '
        'Move it to Applications first, then update.',
      );
    }
    final parent = File(bundlePath).parent;
    final probe = File('${parent.path}/.broker-monitor-update-probe');
    try {
      probe.writeAsStringSync('');
      probe.deleteSync();
    } on FileSystemException {
      throw StateError(
        '${AppInfo.appName} cannot replace itself in ${parent.path}. '
        'Download the update from the release page instead.',
      );
    }
  }

  /// Downloads the macOS DMG, starts the detached swap helper, and exits.
  Future<void> downloadAndInstallMacos(
    UpdateInfo info, {
    void Function(int received, int total)? onProgress,
    void Function()? exitApp,
  }) async {
    if (AppInfo.isStoreBuild) {
      throw StateError(
        'In-app self-update is disabled in Microsoft Store builds.',
      );
    }
    final asset = info.asset;
    if (asset == null) {
      throw StateError('No macOS disk image asset on this release');
    }
    if (!kReleaseMode) {
      throw StateError(
        'In-app install is release-only because it replaces the running app bundle.',
      );
    }
    final bundlePath = macosAppBundlePath(Platform.resolvedExecutable);
    ensureSwappableBundle(bundlePath);
    final workDir =
        await Directory.systemTemp.createTemp('broker_monitor_update_');
    try {
      final dmg = await downloadAsset(
        asset,
        dir: workDir,
        onProgress: onProgress,
      );
      final script = File(
        '${workDir.path}${Platform.pathSeparator}install_update.sh',
      );
      await script.writeAsString(buildMacosInstallScript());
      await Process.start(
        '/bin/sh',
        [
          script.path,
          dmg.path,
          bundlePath,
          workDir.path,
          '$pid',
        ],
        mode: ProcessStartMode.detached,
      );
    } catch (e) {
      try {
        workDir.deleteSync(recursive: true);
      } catch (_) {}
      rethrow;
    }
    (exitApp ?? () => exit(0))();
  }

  /// Command used to open [url] in the default browser on [platform].
  static List<String> openUrlCommand(UpdatePlatform platform, String url) {
    switch (platform) {
      case UpdatePlatform.macos:
        return ['open', url];
      case UpdatePlatform.linux:
        return ['xdg-open', url];
      case UpdatePlatform.windows:
        final escapedUrl = url
            .replaceAll('^', '^^')
            .replaceAll('&', '^&')
            .replaceAll('|', '^|')
            .replaceAll('<', '^<')
            .replaceAll('>', '^>');
        return ['cmd.exe', '/c', 'start', '', escapedUrl];
    }
  }

  /// Opens the GitHub release page in the default browser.
  Future<void> openReleasePage(UpdateInfo info) async {
    final cmd = openUrlCommand(platform, info.releasePageUrl);
    await Process.start(
      cmd.first,
      cmd.sublist(1),
      mode: ProcessStartMode.detached,
    );
  }
}
