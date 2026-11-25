import 'package:broker_monitor/src/models/settings.dart';
import 'package:broker_monitor/src/models/teams_webhook.dart';
import 'package:broker_monitor/src/parser/broker_page_parser.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('defaults', () {
    const s = Settings();
    expect(s.soundAlarm, isTrue);
    expect(s.alarmRepeat, isTrue);
    expect(s.alarmRepeatSeconds, 60);
    expect(s.alarmRepeatEvery, const Duration(seconds: 60));
    expect(s.unreachableAlerts, isTrue);
  });

  test('toMap/fromMap round-trip and legacy keys are ignored', () {
    const s = Settings(soundAlarm: false, alarmRepeat: false, alarmRepeatSeconds: 30, unreachableAlerts: false);
    final map = <String, Object?>{...s.toMap(), 'elapseThreshold': 1};
    final back = Settings.fromMap(map);
    expect(back.soundAlarm, isFalse);
    expect(back.alarmRepeat, isFalse);
    expect(back.alarmRepeatSeconds, 30);
    expect(back.unreachableAlerts, isFalse);
    expect(s.toMap().containsKey('elapseThreshold'), isFalse);
  });

  test('table filter defaults to the two Failed tables and upgrades the old value', () {
    expect(const Settings().tableTitleFilter, BrokerPageParser.defaultTableTitleFilter);
    expect(BrokerPageParser.defaultTableTitleFilter, contains('Long Requests'));
    expect(Settings.fromMap({'tableTitleFilter': 'failed'}).tableTitleFilter,
        BrokerPageParser.defaultTableTitleFilter);
    // Gene - Nov, 25, 2026: Verify legacy two-table default upgrades automatically to include Long Requests while preserving custom and blank filters.
    expect(
      Settings.fromMap({
        'tableTitleFilter':
            'Last hour Failed requests, Last hour Failed App In Use requests',
      }).tableTitleFilter,
      BrokerPageParser.defaultTableTitleFilter,
    );
    expect(
      Settings.fromMap({
        'tableTitleFilter':
            '  last hour failed requests , LAST HOUR FAILED APP IN USE REQUESTS ',
      }).tableTitleFilter,
      BrokerPageParser.defaultTableTitleFilter,
    );
    expect(Settings.fromMap({'tableTitleFilter': 'Custom'}).tableTitleFilter, 'Custom');
    expect(Settings.fromMap({'tableTitleFilter': ''}).tableTitleFilter, '');
    expect(Settings.fromMap({}).tableTitleFilter, BrokerPageParser.defaultTableTitleFilter);
  });

  test('themeMode defaults to system and rejects unknown values', () {
    expect(const Settings().themeMode, 'system');
    expect(Settings.fromMap({'themeMode': 'dark'}).themeMode, 'dark');
    expect(Settings.fromMap({'themeMode': 'purple'}).themeMode, 'system');
    expect(const Settings(themeMode: 'light').toMap()['themeMode'], 'light');
  });

  test('ongoing-failure repeats are off by default and round-trip', () {
    expect(const Settings().repeatOngoingAlerts, isFalse);
    expect(Settings.fromMap({'repeatOngoingAlerts': true}).repeatOngoingAlerts, isTrue);
    expect(const Settings(repeatOngoingAlerts: true).toMap()['repeatOngoingAlerts'], isTrue);
  });

  test('brokerCheckEnabled defaults to true and round-trips', () {
    expect(const Settings().brokerCheckEnabled, isTrue);
    expect(Settings.fromMap({'brokerCheckEnabled': false}).brokerCheckEnabled, isFalse);
    expect(const Settings(brokerCheckEnabled: false).toMap()['brokerCheckEnabled'], isFalse);
  });

  test('schedule defaults and serialization round-trip', () {
    const s = Settings();
    expect(s.scheduleEnabled, isFalse);
    expect(s.scheduleDays, {1, 2, 3, 4, 5});
    expect(s.scheduleStartTime, '08:00');
    expect(s.scheduleEndTime, '18:00');

    const custom = Settings(
      scheduleEnabled: true,
      scheduleDays: {1, 3, 5},
      scheduleStartTime: '09:30',
      scheduleEndTime: '17:15',
    );
    final map = custom.toMap();
    expect(map['scheduleEnabled'], isTrue);
    expect(map['scheduleDays'], '1,3,5');
    expect(map['scheduleStartTime'], '09:30');
    expect(map['scheduleEndTime'], '17:15');

    final loaded = Settings.fromMap(map);
    expect(loaded.scheduleEnabled, isTrue);
    expect(loaded.scheduleDays, {1, 3, 5});
    expect(loaded.scheduleStartTime, '09:30');
    expect(loaded.scheduleEndTime, '17:15');
  });

  test('isWithinSchedule handles days and hours', () {
    // 2026-09-22 is a Tuesday (weekday = 2)
    final tuesdayMorning = DateTime(2026, 9, 22, 10, 30);
    final tuesdayEarly = DateTime(2026, 9, 22, 7, 30);
    final tuesdayNight = DateTime(2026, 9, 22, 19, 0);
    // 2026-09-27 is a Sunday (weekday = 7)
    final sundayMidday = DateTime(2026, 9, 27, 12, 0);

    const disabled = Settings(scheduleEnabled: false);
    expect(disabled.isWithinSchedule(tuesdayMorning), isTrue);
    expect(disabled.isWithinSchedule(sundayMidday), isTrue);

    const weekdayWorkhours = Settings(
      scheduleEnabled: true,
      scheduleDays: {1, 2, 3, 4, 5},
      scheduleStartTime: '08:00',
      scheduleEndTime: '18:00',
    );

    expect(weekdayWorkhours.isWithinSchedule(tuesdayMorning), isTrue);
    expect(weekdayWorkhours.isWithinSchedule(tuesdayEarly), isFalse);
    expect(weekdayWorkhours.isWithinSchedule(tuesdayNight), isFalse);
    expect(weekdayWorkhours.isWithinSchedule(sundayMidday), isFalse);

    // Test overnight window: 22:00 to 06:00 on weekdays
    const overnight = Settings(
      scheduleEnabled: true,
      scheduleDays: {2}, // Tuesday only
      scheduleStartTime: '22:00',
      scheduleEndTime: '06:00',
    );
    expect(overnight.isWithinSchedule(DateTime(2026, 9, 22, 23, 15)), isTrue);
    expect(overnight.isWithinSchedule(DateTime(2026, 9, 22, 4, 30)), isTrue);
    expect(overnight.isWithinSchedule(DateTime(2026, 9, 22, 12, 0)), isFalse);
  });

  test('teamsWebhooks serialization round-trip and effectiveWebhooks fallback', () {
    const defaultSettings = Settings();
    expect(defaultSettings.teamsWebhooks, isEmpty);
    expect(defaultSettings.effectiveWebhooks, isEmpty);

    // Fallback from legacy teamsWebhookUrl
    const legacy = Settings(teamsWebhookUrl: 'https://legacy.webhook/hook', teamsEnabled: true);
    expect(legacy.effectiveWebhooks.length, 1);
    expect(legacy.effectiveWebhooks.first.url, 'https://legacy.webhook/hook');
    expect(legacy.effectiveWebhooks.first.isEnabled, isTrue);

    // Explicit multiple webhooks
    const custom = Settings(
      teamsEnabled: true,
      teamsWebhooks: [
        TeamsWebhook(id: '1', name: 'Ops', url: 'https://ops.hook/1', isEnabled: true),
        TeamsWebhook(id: '2', name: 'Dev', url: 'https://dev.hook/2', isEnabled: false),
      ],
    );

    expect(custom.effectiveWebhooks.length, 2);
    expect(custom.effectiveWebhooks.first.url, 'https://ops.hook/1');

    final map = custom.toMap();
    expect(map['teamsWebhookUrl'], 'https://ops.hook/1');
    expect(map['teamsWebhooks'], isA<String>());

    final loaded = Settings.fromMap(map);
    expect(loaded.teamsWebhooks.length, 2);
    expect(loaded.teamsWebhooks[0].name, 'Ops');
    expect(loaded.teamsWebhooks[0].isEnabled, isTrue);
    expect(loaded.teamsWebhooks[1].name, 'Dev');
    expect(loaded.teamsWebhooks[1].isEnabled, isFalse);
  });

  test('fromMap migrates legacy teamsWebhookUrl if teamsWebhooks is missing', () {
    final legacyMap = {
      'teamsEnabled': true,
      'teamsWebhookUrl': 'https://legacy.teams.com/webhook/123',
    };

    final loaded = Settings.fromMap(legacyMap);
    expect(loaded.teamsWebhooks.length, 1);
    expect(loaded.teamsWebhooks.first.url, 'https://legacy.teams.com/webhook/123');
    expect(loaded.teamsWebhooks.first.isEnabled, isTrue);
  });

  // Gene - Nov, 13, 2026: Added tests for the new default broker URL, legacy URL migration, and custom URL persistence.
  test('monitorUrl defaults to http://192.168.100.70:58801/ and migrates legacy default', () {
    const defaults = Settings();
    expect(defaults.monitorUrl, 'http://192.168.100.70:58801/');
    expect(Settings.defaultMonitorUrl, 'http://192.168.100.70:58801/');

    expect(
      Settings.fromMap({'monitorUrl': 'http://brokermonitor.enets.local/'}).monitorUrl,
      'http://192.168.100.70:58801/',
    );
    expect(
      Settings.fromMap({'monitorUrl': 'http://brokermonitor.enets.local'}).monitorUrl,
      'http://192.168.100.70:58801/',
    );
    expect(
      Settings.fromMap({'monitorUrl': '   '}).monitorUrl,
      'http://192.168.100.70:58801/',
    );
    expect(
      Settings.fromMap({'monitorUrl': 'http://10.1.2.3:8080/broker'}).monitorUrl,
      'http://10.1.2.3:8080/broker',
    );
  });

  // Gene - Nov, 19, 2026: Added tests for teamsAlertDescription default, custom persistence, explicit empty string, and missing-key migration.
  test('teamsAlertDescription defaults and round-trips including empty string', () {
    const defaults = Settings();
    expect(
      defaults.teamsAlertDescription,
      'Can anyone check {appname} if down?',
    );
    expect(
      Settings.fromMap({}).teamsAlertDescription,
      'Can anyone check {appname} if down?',
    );

    final custom = defaults.copyWith(
      teamsAlertDescription: 'Ops team: check {appname} on {server}',
    );
    final roundTripped = Settings.fromMap(custom.toMap());
    expect(
      roundTripped.teamsAlertDescription,
      'Ops team: check {appname} on {server}',
    );

    final blank = defaults.copyWith(teamsAlertDescription: '');
    expect(Settings.fromMap(blank.toMap()).teamsAlertDescription, '');
  });

  // Gene - Nov, 20, 2026: Added tests for secondaryMonitorUrl default, upgrade preservation, explicit blank, and configuredMonitorUrls deduplication.
  test('secondaryMonitorUrl defaults to VPN-off URL, round-trips blank, and deduplicates configuredMonitorUrls', () {
    const defaults = Settings();
    expect(
      defaults.secondaryMonitorUrl,
      'http://brokermonitor.myflo.com.au:58801/',
    );
    expect(
      Settings.defaultSecondaryMonitorUrl,
      'http://brokermonitor.myflo.com.au:58801/',
    );
    expect(
      Settings.fromMap({}).secondaryMonitorUrl,
      'http://brokermonitor.myflo.com.au:58801/',
    );
    expect(
      defaults.configuredMonitorUrls,
      [
        'http://192.168.100.70:58801/',
        'http://brokermonitor.myflo.com.au:58801/',
      ],
    );

    final custom = defaults.copyWith(
      secondaryMonitorUrl: 'https://broker-backup.myflo.com.au/',
    );
    final reloaded = Settings.fromMap(custom.toMap());
    expect(reloaded.secondaryMonitorUrl, 'https://broker-backup.myflo.com.au/');
    expect(reloaded.configuredMonitorUrls, [
      'http://192.168.100.70:58801/',
      'https://broker-backup.myflo.com.au/',
    ]);

    final blankSecondary = defaults.copyWith(secondaryMonitorUrl: '');
    final reloadedBlank = Settings.fromMap(blankSecondary.toMap());
    expect(reloadedBlank.secondaryMonitorUrl, '');
    expect(reloadedBlank.configuredMonitorUrls, ['http://192.168.100.70:58801/']);

    final duplicateSecondary = defaults.copyWith(
      secondaryMonitorUrl: 'HTTP://192.168.100.70:58801',
    );
    expect(
      duplicateSecondary.configuredMonitorUrls,
      ['http://192.168.100.70:58801/'],
    );
  });
}


