import 'package:broker_monitor/src/models/settings.dart';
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
    expect(Settings.fromMap({'tableTitleFilter': 'failed'}).tableTitleFilter,
        BrokerPageParser.defaultTableTitleFilter);
    expect(Settings.fromMap({'tableTitleFilter': 'Custom'}).tableTitleFilter, 'Custom');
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
}
