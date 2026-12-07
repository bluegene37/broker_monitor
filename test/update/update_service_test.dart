import 'dart:io';

import 'package:broker_monitor/src/app_info.dart';
import 'package:broker_monitor/src/update/semver.dart';
import 'package:broker_monitor/src/update/update_info.dart';
import 'package:broker_monitor/src/update/update_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  test('AppInfo.appVersion and msix_config.msix_version match pubspec.yaml', () {
    final pubspec = File('pubspec.yaml').readAsStringSync();
    final verMatch = RegExp(
      r'^version:\s*([0-9]+\.[0-9]+\.[0-9]+)(?:\+[0-9]+)?',
      multiLine: true,
    ).firstMatch(pubspec);
    expect(verMatch, isNotNull);
    final pubspecVersion = verMatch!.group(1)!;
    expect(AppInfo.appVersion, pubspecVersion);

    final msixMatch = RegExp(
      r'^\s*msix_version:\s*"?([0-9]+\.[0-9]+\.[0-9]+\.[0-9]+)"?',
      multiLine: true,
    ).firstMatch(pubspec);
    expect(msixMatch, isNotNull);
    expect(msixMatch!.group(1), '$pubspecVersion.0');
  });

  test('UpdateInfo.tryFromReleaseJson selects platform assets and skips bad tags', () {
    final payload = <String, dynamic>{
      'tag_name': 'v1.2.0',
      'html_url': 'https://github.com/bluegene37/broker_monitor/releases/tag/v1.2.0',
      'assets': [
        {
          'name': 'BrokerMonitor-1.2.0.dmg',
          'browser_download_url': 'https://example.test/BrokerMonitor-1.2.0.dmg',
          'size': 1024,
        },
        {
          'name': 'BrokerMonitor-1.2.0-installer.exe',
          'browser_download_url': 'https://example.test/BrokerMonitor.exe',
          'size': 2048,
        },
        {
          'name': 'broker-monitor.deb',
          'browser_download_url': 'https://example.test/broker-monitor.deb',
          'size': 512,
        },
      ],
    };

    final macInfo = UpdateInfo.tryFromReleaseJson(payload, UpdatePlatform.macos);
    expect(macInfo, isNotNull);
    expect(macInfo!.version, const Semver(1, 2, 0));
    expect(macInfo.asset?.name, 'BrokerMonitor-1.2.0.dmg');

    final winInfo = UpdateInfo.tryFromReleaseJson(payload, UpdatePlatform.windows);
    expect(winInfo?.asset?.name, 'BrokerMonitor-1.2.0-installer.exe');

    final linuxInfo = UpdateInfo.tryFromReleaseJson(payload, UpdatePlatform.linux);
    expect(linuxInfo?.asset?.name, 'broker-monitor.deb');

    expect(
      UpdateInfo.tryFromReleaseJson({'tag_name': 'nightly'}, UpdatePlatform.macos),
      isNull,
    );
  });

  test('UpdateService throttles checks, honors skipped versions, and handles failures', () async {
    var fetchCalls = 0;
    var now = DateTime(2026, 12, 8, 10);
    var shouldFail = false;

    final service = UpdateService(
      currentVersion: '1.0.0',
      platform: UpdatePlatform.macos,
      now: () => now,
      fetchRelease: (_) async {
        fetchCalls++;
        if (shouldFail) throw const SocketException('offline');
        return {
          'tag_name': 'v1.1.0',
          'html_url': 'https://example.test/release/v1.1.0',
          'assets': [
            {
              'name': 'BrokerMonitor-1.1.0.dmg',
              'browser_download_url': 'https://example.test/BrokerMonitor-1.1.0.dmg',
              'size': 42,
            },
          ],
        };
      },
    );

    // Failed fetch does not start throttle window.
    shouldFail = true;
    final failed = await service.checkForUpdate();
    expect(failed.status, UpdateStatus.failed);
    expect(fetchCalls, 1);

    // Next check hits network again and finds 1.1.0.
    shouldFail = false;
    final available = await service.checkForUpdate();
    expect(available.status, UpdateStatus.available);
    expect(available.info?.version, const Semver(1, 1, 0));
    expect(fetchCalls, 2);

    // Check inside 24h uses cached response without network call.
    now = now.add(const Duration(hours: 2));
    final cached = await service.checkForUpdate();
    expect(cached.status, UpdateStatus.available);
    expect(fetchCalls, 2);

    // Skip version keeps silent checks quiet, unless ignoreSkipped is true.
    await service.skipVersion(const Semver(1, 1, 0));
    final skipped = await service.checkForUpdate();
    expect(skipped.status, UpdateStatus.skipped);
    expect(fetchCalls, 2);

    final forced = await service.checkForUpdate(force: true, ignoreSkipped: true);
    expect(forced.status, UpdateStatus.available);
    expect(fetchCalls, 3);
  });

  test('UpdateService.downloadAsset verifies length and cleans up mismatches', () async {
    final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    addTearDown(server.close);
    server.listen((req) async {
      req.response.statusCode = HttpStatus.ok;
      req.response.add('hello-dmg-bytes'.codeUnits);
      await req.response.close();
    });

    final tempDir = await Directory.systemTemp.createTemp('bm_test_dl_');
    addTearDown(() {
      if (tempDir.existsSync()) tempDir.deleteSync(recursive: true);
    });

    final url = 'http://${server.address.address}:${server.port}/BrokerMonitor-1.1.0.dmg';
    var lastReceived = 0;
    final okFile = await UpdateService.downloadAsset(
      UpdateAsset(
        name: '../BrokerMonitor-1.1.0.dmg',
        downloadUrl: url,
        size: 'hello-dmg-bytes'.length,
      ),
      dir: tempDir,
      onProgress: (r, _) => lastReceived = r,
    );
    expect(okFile.existsSync(), isTrue);
    expect(okFile.uri.pathSegments.last, '.._BrokerMonitor-1.1.0.dmg');
    expect(lastReceived, 'hello-dmg-bytes'.length);

    await expectLater(
      UpdateService.downloadAsset(
        UpdateAsset(
          name: 'bad-size.dmg',
          downloadUrl: url,
          size: 9999,
        ),
        dir: tempDir,
      ),
      throwsStateError,
    );
    expect(File('${tempDir.path}/bad-size.dmg').existsSync(), isFalse);
  });

  test('macOS bundle helpers validate paths and generate safe swap script', () {
    expect(
      UpdateService.macosAppBundlePath(
        '/Applications/Broker Monitor.app/Contents/MacOS/Broker Monitor',
      ),
      '/Applications/Broker Monitor.app',
    );
    expect(
      () => UpdateService.macosAppBundlePath('/usr/local/bin/broker_monitor'),
      throwsStateError,
    );

    expect(
      () => UpdateService.ensureSwappableBundle('/Volumes/Broker Monitor/Broker Monitor.app'),
      throwsStateError,
    );
    expect(
      () => UpdateService.ensureSwappableBundle(
        '/private/var/folders/x/AppTranslocation/y/d/Broker Monitor.app',
      ),
      throwsStateError,
    );

    final writableDir = Directory.systemTemp.createTempSync('bm_swap_');
    addTearDown(() => writableDir.deleteSync(recursive: true));
    UpdateService.ensureSwappableBundle('${writableDir.path}/Broker Monitor.app');

    final script = UpdateService.buildMacosInstallScript();
    expect(script, contains('hdiutil attach "\$DMG" -nobrowse -noautoopen -mountpoint "\$MOUNT"'));
    expect(script, contains('.broker-monitor-update-staged.app'));
    expect(script, contains('/bin/mv "\$APP" "\$OLD" && /bin/mv "\$STAGED" "\$APP"'));
    expect(script, contains('/usr/bin/hdiutil detach "\$MOUNT" -force'));
    expect(script, contains('/usr/bin/open "\$APP"'));
  });

  test('openUrlCommand handles macOS, Linux, and Windows escaping', () {
    expect(
      UpdateService.openUrlCommand(UpdatePlatform.macos, 'https://example.com/a?x=1&y=2'),
      ['open', 'https://example.com/a?x=1&y=2'],
    );
    expect(
      UpdateService.openUrlCommand(UpdatePlatform.linux, 'https://example.com/a'),
      ['xdg-open', 'https://example.com/a'],
    );
    expect(
      UpdateService.openUrlCommand(
        UpdatePlatform.windows,
        'https://example.com/a?x=1&y=2|z^<>',
      ),
      ['cmd.exe', '/c', 'start', '', 'https://example.com/a?x=1^&y=2^|z^^^<^>'],
    );
  });
}
