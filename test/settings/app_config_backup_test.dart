// Gene - Dec, 9, 2026: unit and widget tests for all-in-one Settings, Rules, and Client URLs export/import
import 'dart:convert';

import 'package:broker_monitor/src/client_monitor/client_monitor_controller.dart';
import 'package:broker_monitor/src/client_monitor/client_url_checker.dart';
import 'package:broker_monitor/src/client_monitor/client_url_store.dart';
import 'package:broker_monitor/src/client_monitor/internet_connectivity_checker.dart';
import 'package:broker_monitor/src/models/client_endpoint.dart';
import 'package:broker_monitor/src/models/settings.dart';
import 'package:broker_monitor/src/models/teams_webhook.dart';
import 'package:broker_monitor/src/monitor_controller.dart';
import 'package:broker_monitor/src/notify/desktop_notifier.dart';
import 'package:broker_monitor/src/notify/teams_notifier.dart';
import 'package:broker_monitor/src/rules/rule.dart';
import 'package:broker_monitor/src/rules/rules_store.dart';
import 'package:broker_monitor/src/settings/app_config_backup.dart';
import 'package:broker_monitor/src/settings/settings_store.dart';
import 'package:broker_monitor/src/ui/settings_dialog.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _NoopDesktopNotifier extends DesktopNotifier {
  @override
  Future<void> show(dynamic event) async {}

  @override
  Future<void> showNotification({
    required String title,
    required String body,
  }) async {}
}

class _NoopTeamsNotifier extends TeamsNotifier {
  @override
  Future<void> send(String webhookUrl, Map<String, Object?> payload) async {}
}

class _StubConnectivityChecker extends InternetConnectivityChecker {
  @override
  Future<bool> isInternetAlive({
    Duration timeout = const Duration(seconds: 3),
  }) async =>
      true;
}

MonitorController _createController() {
  final settingsStore = SettingsStore();
  final desktop = _NoopDesktopNotifier();
  final teams = _NoopTeamsNotifier();
  final connectivity = _StubConnectivityChecker();
  final mockHttp = MockClient((_) async => http.Response('OK', 200));
  final clientMonitor = ClientMonitorController(
    store: ClientUrlStore(),
    checker: ClientUrlChecker(client: mockHttp),
    settingsStore: settingsStore,
    desktop: desktop,
    teams: teams,
    connectivityChecker: connectivity,
  );
  return MonitorController(
    store: settingsStore,
    rulesStore: RulesStore(),
    desktop: desktop,
    teams: teams,
    connectivityChecker: connectivity,
    clientMonitor: clientMonitor,
    fetcher: (_, _) async => '<html><body></body></html>',
  );
}

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  test('encodeAppConfigBackup and decodeAppConfigBackup round-trip all sections without secrets', () {
    final settings = Settings(
      monitorUrl: 'https://example_user:secret_pw@broker-primary.example.com:8443/monitor',
      secondaryMonitorUrl: 'https://example_user:secret_pw@broker-backup.example.com/',
      pollIntervalSeconds: 45,
      requestTimeoutSeconds: 30,
      tableTitleFilter: 'Last hour Failed requests, Custom Table',
      tableIndexes: const {0, 2},
      cooldownMinutes: 10,
      desktopNotifications: false,
      teamsEnabled: true,
      teamsWebhookUrl: 'https://teams.example/secret-ops-hook',
      teamsWebhooks: const [
        TeamsWebhook(
          id: 'w-ops',
          name: 'Operations',
          url: 'https://teams.example/secret-ops-hook',
          isEnabled: true,
        ),
        TeamsWebhook(
          id: 'w-dev',
          name: 'Dev Chat',
          url: 'https://teams.example/secret-dev-hook',
          isEnabled: false,
        ),
      ],
      teamsAlertDescription: 'Check {appname} on {server}',
      unreachableAfterFailures: 5,
      soundAlarm: false,
      alarmRepeat: false,
      alarmRepeatSeconds: 120,
      unreachableAlerts: false,
      themeMode: 'dark',
      repeatOngoingAlerts: true,
      brokerCheckEnabled: false,
      scheduleEnabled: true,
      scheduleDays: const {1, 3, 5},
      scheduleStartTime: '09:15',
      scheduleEndTime: '17:45',
    );

    final rules = [
      const Rule(
        id: 'r1',
        name: 'Custom Alert Rule',
        kind: RuleKind.alert,
        severity: Severity.critical,
        conditions: [
          Condition(
            field: RuleField.status,
            op: ConditionOp.equals,
            value: 'FAIL',
          ),
        ],
        cooldownMinutes: 5,
        checkClientUrlDown: true,
        clientUrlCheckCount: 3,
      ),
    ];

    final clientUrls = [
      ClientEndpoint(
        url: 'https://demo_user:demo_pass@alpha.example.com/',
        isEnabled: true,
        brokerAppAliases: const ['AlphaApp', 'AlphaPortal'],
      ),
      ClientEndpoint(
        url: 'https://beta.example.com/',
        isEnabled: false,
      ),
    ];

    final jsonText = encodeAppConfigBackup(
      settings: settings,
      rules: rules,
      clientUrls: clientUrls,
      exportedAt: DateTime.utc(2026, 12, 9, 6, 30),
    );

    // Zero-secrets checks on raw JSON text and parsed structure.
    expect(jsonText, isNot(contains('secret-ops-hook')));
    expect(jsonText, isNot(contains('secret-dev-hook')));
    expect(jsonText, isNot(contains('example_user')));
    expect(jsonText, isNot(contains('secret_pw')));
    expect(jsonText, isNot(contains('demo_user')));
    expect(jsonText, isNot(contains('demo_pass')));

    final rawMap = jsonDecode(jsonText) as Map<String, Object?>;
    expect(rawMap['kind'], appConfigBackupKind);
    expect(rawMap['version'], appConfigBackupVersion);
    expect(rawMap['secretsOmitted'], ['teamsWebhookUrl', 'teamsWebhooks[].url']);
    final rawSettings = rawMap['settings'] as Map<String, Object?>;
    expect(rawSettings.containsKey('teamsWebhookUrl'), isFalse);
    expect(
      rawSettings['monitorUrl'],
      'https://broker-primary.example.com:8443/monitor',
    );
    expect(
      rawSettings['secondaryMonitorUrl'],
      'https://broker-backup.example.com/',
    );
    for (final item in (rawSettings['teamsWebhooks'] as List).cast<Map>()) {
      expect(item.containsKey('url'), isFalse);
    }

    final decoded = decodeAppConfigBackup(jsonText);
    expect(decoded.exportedAt, DateTime.utc(2026, 12, 9, 6, 30));
    expect(
      decoded.settings.monitorUrl,
      'https://broker-primary.example.com:8443/monitor',
    );
    expect(
      decoded.settings.secondaryMonitorUrl,
      'https://broker-backup.example.com/',
    );
    expect(decoded.settings.pollIntervalSeconds, 45);
    expect(decoded.settings.requestTimeoutSeconds, 30);
    expect(decoded.settings.tableTitleFilter, 'Last hour Failed requests, Custom Table');
    expect(decoded.settings.tableIndexes, {0, 2});
    expect(decoded.settings.cooldownMinutes, 10);
    expect(decoded.settings.desktopNotifications, isFalse);
    expect(decoded.settings.teamsEnabled, isTrue);
    expect(decoded.settings.teamsWebhookUrl, '');
    expect(decoded.settings.teamsWebhooks.length, 2);
    expect(decoded.settings.teamsWebhooks[0].id, 'w-ops');
    expect(decoded.settings.teamsWebhooks[0].name, 'Operations');
    expect(decoded.settings.teamsWebhooks[0].url, '');
    expect(decoded.settings.teamsWebhooks[0].isEnabled, isTrue);
    expect(decoded.settings.teamsWebhooks[1].isEnabled, isFalse);
    expect(decoded.settings.teamsAlertDescription, 'Check {appname} on {server}');
    expect(decoded.settings.unreachableAfterFailures, 5);
    expect(decoded.settings.soundAlarm, isFalse);
    expect(decoded.settings.alarmRepeat, isFalse);
    expect(decoded.settings.alarmRepeatSeconds, 120);
    expect(decoded.settings.unreachableAlerts, isFalse);
    expect(decoded.settings.themeMode, 'dark');
    expect(decoded.settings.repeatOngoingAlerts, isTrue);
    expect(decoded.settings.brokerCheckEnabled, isFalse);
    expect(decoded.settings.scheduleEnabled, isTrue);
    expect(decoded.settings.scheduleDays, {1, 3, 5});
    expect(decoded.settings.scheduleStartTime, '09:15');
    expect(decoded.settings.scheduleEndTime, '17:45');

    expect(decoded.rules.length, 1);
    expect(decoded.rules.single.id, 'r1');
    expect(decoded.rules.single.name, 'Custom Alert Rule');
    expect(decoded.rules.single.checkClientUrlDown, isTrue);
    expect(decoded.rules.single.clientUrlCheckCount, 3);

    expect(decoded.clientUrls.length, 2);
    expect(decoded.clientUrls[0].url, 'https://alpha.example.com/');
    expect(decoded.clientUrls[0].isEnabled, isTrue);
    expect(
      decoded.clientUrls[0].brokerAppAliases,
      ['AlphaApp', 'AlphaPortal'],
    );
    expect(decoded.clientUrls[1].url, 'https://beta.example.com/');
    expect(decoded.clientUrls[1].isEnabled, isFalse);
  });

  test('decodeAppConfigBackup rejects invalid, wrong-kind, rules-only, and client-urls-only JSON', () {
    expect(() => decodeAppConfigBackup('not json'), throwsFormatException);
    expect(() => decodeAppConfigBackup('[]'), throwsFormatException);
    expect(
      () => decodeAppConfigBackup('{"kind":"other_app","version":1}'),
      throwsFormatException,
    );
    expect(
      () => decodeAppConfigBackup(
        '{"kind":"broker_monitor_config","version":99,"settings":{},"rules":[],"clientUrls":[]}',
      ),
      throwsFormatException,
    );
    expect(
      () => decodeAppConfigBackup(
        encodeRules(defaultRules()),
      ),
      throwsFormatException,
    );
    expect(
      () => decodeAppConfigBackup(
        ClientUrlStore.encodeEndpointsJson([
          ClientEndpoint(url: 'https://alpha.example.com/'),
        ]),
      ),
      throwsFormatException,
    );
    expect(
      () => decodeAppConfigBackup(
        '{"kind":"broker_monitor_config","version":1,"settings":{},"rules":["bad"],"clientUrls":[]}',
      ),
      throwsFormatException,
    );
  });

  test('mergeImportedSettingsWithLocalWebhooks preserves URLs by id and case-insensitive name and reports missing ones', () {
    const current = Settings(
      teamsWebhooks: [
        TeamsWebhook(
          id: 'id-1',
          name: 'Ops',
          url: 'https://teams.example/local-1',
        ),
        TeamsWebhook(
          id: 'id-local-2',
          name: 'Dev Alerts',
          url: 'https://teams.example/local-2',
        ),
      ],
    );
    const imported = Settings(
      teamsEnabled: true,
      teamsWebhooks: [
        TeamsWebhook(id: 'id-1', name: 'Ops Renamed', url: '', isEnabled: true),
        TeamsWebhook(id: 'other-id', name: 'dev alerts', url: '', isEnabled: false),
        TeamsWebhook(id: 'new-id', name: 'Management', url: '', isEnabled: true),
      ],
    );

    final merged = mergeImportedSettingsWithLocalWebhooks(
      imported: imported,
      current: current,
    );

    expect(merged.settings.teamsWebhooks.length, 3);
    expect(merged.settings.teamsWebhooks[0].url, 'https://teams.example/local-1');
    expect(merged.settings.teamsWebhooks[1].url, 'https://teams.example/local-2');
    expect(merged.settings.teamsWebhooks[1].isEnabled, isFalse);
    expect(merged.settings.teamsWebhooks[2].url, '');
    expect(merged.settings.teamsWebhookUrl, 'https://teams.example/local-1');
    expect(merged.missingUrlWebhooks.map((w) => w.name), ['Management']);
  });

  test('MonitorController.importAllConfig persists Settings, Rules, and Client URLs while keeping local webhook URLs', () async {
    final controller = _createController();
    addTearDown(controller.dispose);

    await controller.updateSettings(
      const Settings(
        monitorUrl: 'https://old.example.com/',
        teamsEnabled: true,
        teamsWebhooks: [
          TeamsWebhook(
            id: 'w-ops',
            name: 'Operations',
            url: 'https://teams.example/local-ops',
            isEnabled: true,
          ),
        ],
      ),
    );

    final backupJson = encodeAppConfigBackup(
      settings: const Settings(
        monitorUrl: 'https://new-broker.example.com/',
        pollIntervalSeconds: 30,
        unreachableAlerts: false,
        unreachableAfterFailures: 4,
        teamsEnabled: true,
        teamsWebhooks: [
          TeamsWebhook(
            id: 'w-ops',
            name: 'Operations',
            url: 'https://teams.example/should-not-leak',
            isEnabled: true,
          ),
          TeamsWebhook(
            id: 'w-extra',
            name: 'Leadership',
            url: 'https://teams.example/should-not-leak-2',
            isEnabled: true,
          ),
        ],
      ),
      rules: [
        const Rule(id: 'imported-rule', name: 'Imported Rule'),
      ],
      clientUrls: [
        ClientEndpoint(
          url: 'https://imported-client.example.com/',
          brokerAppAliases: const ['ImportedApp'],
        ),
      ],
    );

    final result = await controller.importAllConfig(
      decodeAppConfigBackup(backupJson),
    );

    expect(result.rulesCount, 1);
    expect(result.clientUrlsCount, 1);
    expect(result.missingUrlWebhooks.map((w) => w.name), ['Leadership']);

    expect(controller.settings.monitorUrl, 'https://new-broker.example.com/');
    expect(controller.settings.pollIntervalSeconds, 30);
    expect(controller.settings.unreachableAlerts, isFalse);
    expect(controller.settings.unreachableAfterFailures, 4);
    expect(
      controller.settings.teamsWebhooks.firstWhere((w) => w.id == 'w-ops').url,
      'https://teams.example/local-ops',
    );
    expect(
      controller.settings.teamsWebhooks.firstWhere((w) => w.id == 'w-extra').url,
      '',
    );

    // Reload directly from all three stores to confirm persistence.
    final loadedSettings = await SettingsStore().load();
    final loadedRules = await RulesStore().load();
    final loadedUrls = await ClientUrlStore().load();
    expect(loadedSettings.monitorUrl, 'https://new-broker.example.com/');
    expect(loadedSettings.unreachableAfterFailures, 4);
    expect(loadedRules.map((r) => r.id), ['imported-rule']);
    expect(loadedUrls.map((u) => u.url), ['https://imported-client.example.com/']);
    expect(loadedUrls.single.brokerAppAliases, ['ImportedApp']);
  });

  testWidgets('SettingsDialog exports sanitized JSON, imports full backup, highlights missing webhook URL, and rejects bad files', (tester) async {
    final controller = _createController();
    addTearDown(controller.dispose);

    await controller.updateSettings(
      const Settings(
        monitorUrl: 'https://before.example.com/',
        teamsEnabled: true,
        teamsWebhooks: [
          TeamsWebhook(
            id: 'w-ops',
            name: 'Operations',
            url: 'https://teams.example/local-ops-secret',
            isEnabled: true,
          ),
        ],
      ),
    );
    await controller.updateRules([
      const Rule(id: 'before-rule', name: 'Before Rule'),
    ]);
    await controller.clientMonitor.updateEndpoints([
      ClientEndpoint(url: 'https://before-client.example.com/'),
    ]);

    String? exportedJson;
    String? nextImportPayload;

    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => Scaffold(
            body: Center(
              child: ElevatedButton(
                onPressed: () => showDialog<void>(
                  context: context,
                  builder: (_) => SettingsDialog(
                    controller: controller,
                    onExportConfigFile: (jsonContent, fileName) async {
                      exportedJson = jsonContent;
                      return '/tmp/$fileName';
                    },
                    onImportConfigFile: () async => nextImportPayload,
                  ),
                ),
                child: const Text('Open'),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();

    // 1) Export All omits secret webhook URL and displays status message.
    final exportBtn = find.byKey(const ValueKey('export_all_config_button'));
    await tester.ensureVisible(exportBtn);
    await tester.pumpAndSettle();
    await tester.tap(exportBtn);
    await tester.pumpAndSettle();

    expect(exportedJson, isNotNull);
    expect(exportedJson, isNot(contains('local-ops-secret')));
    expect(
      find.byKey(const ValueKey('backup_status_message')),
      findsOneWidget,
    );
    expect(find.textContaining('Exported all settings'), findsOneWidget);

    // 2) Invalid import file shows error dialog and preserves existing settings.
    nextImportPayload = '{"invalid": true}';
    final importBtn = find.byKey(const ValueKey('import_all_config_button'));
    await tester.ensureVisible(importBtn);
    await tester.pumpAndSettle();
    await tester.tap(importBtn);
    await tester.pumpAndSettle();

    expect(find.text('Import failed'), findsOneWidget);
    await tester.tap(find.widgetWithText(TextButton, 'OK'));
    await tester.pumpAndSettle();
    expect(controller.settings.monitorUrl, 'https://before.example.com/');

    // 3) Valid import prompts confirmation, applies everything, preserves matching webhook, and marks missing webhook as NEEDS URL.
    nextImportPayload = encodeAppConfigBackup(
      settings: const Settings(
        monitorUrl: 'https://after.example.com/',
        unreachableAlerts: false,
        unreachableAfterFailures: 6,
        teamsEnabled: true,
        teamsWebhooks: [
          TeamsWebhook(id: 'w-ops', name: 'Operations', url: ''),
          TeamsWebhook(id: 'w-new', name: 'New Channel', url: ''),
        ],
      ),
      rules: [
        const Rule(id: 'r-after-1', name: 'After Rule 1'),
        const Rule(id: 'r-after-2', name: 'After Rule 2'),
      ],
      clientUrls: [
        ClientEndpoint(url: 'https://after-client.example.com/'),
      ],
    );

    await tester.ensureVisible(importBtn);
    await tester.pumpAndSettle();
    await tester.tap(importBtn);
    await tester.pumpAndSettle();

    expect(find.text('Import all settings?'), findsOneWidget);
    await tester.tap(find.widgetWithText(FilledButton, 'Import'));
    await tester.pumpAndSettle();

    // Dialog form controls reflect imported values immediately.
    final urlField = find.byKey(const ValueKey('broker_url_field'));
    expect(
      tester.widget<TextField>(urlField).controller?.text,
      'https://after.example.com/',
    );
    expect(find.text('ACTIVE'), findsOneWidget);
    expect(find.text('NEEDS URL'), findsOneWidget);
    expect(
      find.text('Webhook URL not set - click edit to add'),
      findsOneWidget,
    );
    expect(
      find.textContaining('Re-enter Teams webhook URL(s) for New Channel'),
      findsOneWidget,
    );

    // Stores persisted all 3 sections cleanly.
    expect(controller.rules.map((r) => r.id), ['r-after-1', 'r-after-2']);
    expect(
      controller.clientMonitor.endpoints.map((u) => u.url),
      ['https://after-client.example.com/'],
    );
    expect(
      controller.settings.teamsWebhooks.firstWhere((w) => w.id == 'w-ops').url,
      'https://teams.example/local-ops-secret',
    );
    expect((await SettingsStore().load()).monitorUrl, 'https://after.example.com/');
    expect((await RulesStore().load()).length, 2);
    expect((await ClientUrlStore().load()).length, 1);
  });
}
