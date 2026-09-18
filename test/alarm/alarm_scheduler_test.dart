import 'package:broker_monitor/src/alarm/alarm_scheduler.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final t0 = DateTime(2026, 9, 18, 9);
  DateTime at(int seconds) => t0.add(Duration(seconds: seconds));

  AlarmScheduler make({bool repeat = true}) =>
      AlarmScheduler(repeatEvery: const Duration(seconds: 60), repeatEnabled: repeat);

  test('a new key sounds immediately and makes the alarm active', () {
    final s = make();
    expect(s.update({'a'}, t0), isTrue);
    expect(s.isActive, isTrue);
    expect(s.update({'a'}, at(10)), isFalse, reason: 'same key is not new');
  });

  test('repeats on the interval while active', () {
    final s = make();
    s.update({'a'}, t0);
    expect(s.due(at(30)), isFalse);
    expect(s.due(at(60)), isTrue);
    expect(s.due(at(90)), isFalse);
    expect(s.due(at(120)), isTrue);
  });

  test('acknowledge silences repeats but keeps the keys', () {
    final s = make();
    s.update({'a'}, t0);
    s.acknowledge();
    expect(s.isActive, isFalse);
    expect(s.due(at(600)), isFalse);
    expect(s.update({'a'}, at(700)), isFalse);
    expect(s.isActive, isFalse, reason: 'still acknowledged');
  });

  test('a new key after acknowledge restarts the alarm', () {
    final s = make();
    s.update({'a'}, t0);
    s.acknowledge();
    expect(s.update({'a', 'b'}, at(100)), isTrue);
    expect(s.isActive, isTrue);
    expect(s.due(at(160)), isTrue);
  });

  test('clears when all keys recover, so the next failure is fresh', () {
    final s = make();
    s.update({'a'}, t0);
    s.acknowledge();
    expect(s.update({}, at(100)), isFalse);
    expect(s.isActive, isFalse);
    expect(s.update({'a'}, at(200)), isTrue);
    expect(s.isActive, isTrue);
  });

  test('repeat disabled: sounds once per new key, never repeats', () {
    final s = make(repeat: false);
    expect(s.update({'a'}, t0), isTrue);
    expect(s.due(at(600)), isFalse);
    expect(s.isActive, isTrue, reason: 'still shows as needing acknowledgement');
  });
}
