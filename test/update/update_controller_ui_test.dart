import 'package:broker_monitor/src/ui/app_theme.dart';
import 'package:broker_monitor/src/ui/update_check_button.dart';
import 'package:broker_monitor/src/ui/update_dialog.dart';
import 'package:broker_monitor/src/ui/update_gate.dart';
import 'package:broker_monitor/src/update/update_controller.dart';
import 'package:broker_monitor/src/update/update_service.dart';
import 'package:broker_monitor/src/update/update_info.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  Map<String, dynamic> releasePayload({String tag = 'v2.0.0'}) => {
        'tag_name': tag,
        'html_url': 'https://github.com/bluegene37/broker_monitor/releases/tag/$tag',
        'assets': [
          {
            'name': 'BrokerMonitor-${tag.replaceFirst('v', '')}.dmg',
            'browser_download_url':
                'https://github.com/bluegene37/broker_monitor/releases/download/$tag/BrokerMonitor.dmg',
            'size': 12345,
          },
        ],
      };

  test('UpdateController respects updatesDisabled for Store builds', () async {
    var fetchCalls = 0;
    final service = UpdateService(
      currentVersion: '1.0.0',
      platform: UpdatePlatform.macos,
      fetchRelease: (_) async {
        fetchCalls++;
        return releasePayload();
      },
    );
    final ctrl = UpdateController(service: service, updatesDisabled: true);

    await ctrl.checkSilently();
    await ctrl.checkManually();
    await ctrl.applyUpdate();

    expect(ctrl.updatesDisabled, isTrue);
    expect(ctrl.canInstallDirectly, isFalse);
    expect(ctrl.availableUpdate, isNull);
    expect(fetchCalls, 0);
  });

  testWidgets('UpdateGate checks silently and presents UpdateDialog with macOS direct install',
      (tester) async {
    final service = UpdateService(
      currentVersion: '1.0.0',
      platform: UpdatePlatform.macos,
      fetchRelease: (_) async => releasePayload(),
    );
    final ctrl = UpdateController(service: service, updatesDisabled: false);

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightTheme,
        home: UpdateGate(
          controller: ctrl,
          child: const Scaffold(body: Text('Home')),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byType(UpdateDialog), findsOneWidget);
    expect(find.text('Update Available'), findsOneWidget);
    expect(
      find.text('Broker Monitor 2.0.0 is available. You are on 1.0.0.'),
      findsOneWidget,
    );
    expect(find.text('Install & Restart'), findsOneWidget);

    await tester.tap(find.text('Later'));
    await tester.pumpAndSettle();
    expect(find.byType(UpdateDialog), findsNothing);
    expect(ctrl.availableUpdate, isNull);
  });

  testWidgets('UpdateDialog Skip this version persists skipped state', (tester) async {
    final service = UpdateService(
      currentVersion: '1.0.0',
      platform: UpdatePlatform.macos,
      fetchRelease: (_) async => releasePayload(),
    );
    final ctrl = UpdateController(service: service, updatesDisabled: false);
    await ctrl.checkManually();

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightTheme,
        home: Scaffold(
          body: UpdateDialog(controller: ctrl),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Skip this version'));
    await tester.pumpAndSettle();

    expect(ctrl.availableUpdate, isNull);
    final nextCheck = await service.checkForUpdate(force: true, ignoreSkipped: false);
    expect(nextCheck.status, UpdateStatus.skipped);
  });

  testWidgets('UpdateCheckButton hides when disabled and shows SnackBar on up-to-date/failure',
      (tester) async {
    final disabledCtrl = UpdateController(updatesDisabled: true);
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightTheme,
        home: Scaffold(body: UpdateCheckButton(controller: disabledCtrl)),
      ),
    );
    expect(find.byTooltip('Check for updates'), findsNothing);

    var fail = false;
    final service = UpdateService(
      currentVersion: '1.0.0',
      platform: UpdatePlatform.macos,
      fetchRelease: (_) async {
        if (fail) throw Exception('network error');
        return releasePayload(tag: 'v1.0.0');
      },
    );
    final ctrl = UpdateController(service: service, updatesDisabled: false);

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightTheme,
        home: Scaffold(
          appBar: AppBar(actions: [UpdateCheckButton(controller: ctrl)]),
          body: const SizedBox.shrink(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Check for updates'));
    await tester.pumpAndSettle();
    expect(find.text('Broker Monitor 1.0.0 is up to date.'), findsOneWidget);

    fail = true;
    await tester.tap(find.byTooltip('Check for updates'));
    await tester.pump();
    await tester.pumpAndSettle();
    expect(
      find.text('Could not check for updates. Are you online?'),
      findsOneWidget,
    );
  });
}
