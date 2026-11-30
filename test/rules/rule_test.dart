import 'dart:convert';

import 'package:broker_monitor/src/rules/rule.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const failedTable = Condition(field: RuleField.table, op: ConditionOp.contains, value: 'failed');
  const lowElapse = Condition(field: RuleField.elapse, op: ConditionOp.lessOrEqual, value: '1');

  group('Condition', () {
    test('describes itself in words', () {
      expect(failedTable.describe(), "Table contains 'failed'");
      expect(lowElapse.describe(), 'Elapse is at or below 1');
      expect(
        const Condition(field: RuleField.elapse, op: ConditionOp.isEmpty).describe(),
        'Elapse is empty / not a number',
      );
    });

    test('validates numeric values, regexes, and operator/field fit', () {
      expect(lowElapse.validationError, isNull);
      expect(
        const Condition(field: RuleField.elapse, op: ConditionOp.less, value: 'abc').validationError,
        'needs a number',
      );
      expect(
        const Condition(field: RuleField.server, op: ConditionOp.regex, value: '(').validationError,
        startsWith('bad regex'),
      );
      expect(
        const Condition(field: RuleField.server, op: ConditionOp.regex, value: r'WEB\d+').validationError,
        isNull,
      );
      expect(
        const Condition(field: RuleField.server, op: ConditionOp.lessOrEqual, value: '1').validationError,
        'operator does not fit field',
      );
    });

    test('operators are split by field type', () {
      expect(ConditionOp.forField(RuleField.elapse), everyElement((ConditionOp o) => o.numeric));
      expect(ConditionOp.forField(RuleField.app), everyElement((ConditionOp o) => !o.numeric));
    });
  });

  group('Rule', () {
    final rule = Rule(
      id: 'r1',
      name: 'Failed broker',
      conditions: const [failedTable, lowElapse],
      cooldownMinutes: 5,
    );

    test('round-trips through JSON', () {
      final json = jsonDecode(jsonEncode(rule.toJson())) as Map<String, Object?>;
      final back = Rule.fromJson(json);
      expect(back.id, 'r1');
      expect(back.name, 'Failed broker');
      expect(back.enabled, isTrue);
      expect(back.kind, RuleKind.alert);
      expect(back.severity, Severity.critical);
      expect(back.conditions.length, 2);
      expect(back.conditions[1].op, ConditionOp.lessOrEqual);
      expect(back.desktop && back.sound && back.teams, isTrue);
      expect(back.cooldownMinutes, 5);
      expect(back.cooldown, const Duration(minutes: 5));
    });

    test('fromJson ignores unknown keys and rejects unknown enum names', () {
      final json = {...rule.toJson(), 'extra': 1};
      expect(Rule.fromJson(json).id, 'r1');
      expect(
        () => Rule.fromJson({...rule.toJson(), 'kind': 'bogus'}),
        throwsFormatException,
      );
      expect(() => Rule.fromJson({'name': 'x'}), throwsFormatException, reason: 'id is required');
    });

    test('summary joins conditions with AND', () {
      expect(rule.summary, "Table contains 'failed' AND Elapse is at or below 1");
      expect(rule.copyWith(conditions: const []).summary, 'every row');
    });

    test('validationError reports the first problem', () {
      expect(rule.validationError, isNull);
      expect(rule.copyWith(name: ' ').validationError, 'name is empty');
      final bad = rule.copyWith(conditions: const [
        failedTable,
        Condition(field: RuleField.app, op: ConditionOp.regex, value: '['),
      ]);
      expect(bad.validationError, startsWith('condition 2: bad regex'));
      expect(bad.isValid, isFalse);
    });

    test('newId is unique enough', () {
      final ids = {for (var i = 0; i < 100; i++) Rule.newId()};
      expect(ids.length, 100);
    });

    // Gene - Nov, 19, 2026: Verify distinctPrograms numeric classification, operators, validation, description, and JSON round-trip.
    test('distinctPrograms field uses numeric operators and round-trips through JSON', () {
      expect(RuleField.distinctPrograms.isNumeric, isTrue);
      expect(
        ConditionOp.forField(RuleField.distinctPrograms),
        everyElement((ConditionOp o) => o.numeric),
      );
      const cond = Condition(
        field: RuleField.distinctPrograms,
        op: ConditionOp.greaterOrEqual,
        value: '2',
      );
      expect(cond.describe(), 'Distinct programs (App) is at or above 2');
      expect(cond.validationError, isNull);
      expect(
        const Condition(
          field: RuleField.distinctPrograms,
          op: ConditionOp.lessOrEqual,
          value: 'abc',
        ).validationError,
        'needs a number',
      );

      final aggregateRule = Rule(
        id: 'agg',
        name: 'Multi-program failure',
        conditions: const [cond],
      );
      final roundTrip = Rule.fromJson(
        jsonDecode(jsonEncode(aggregateRule.toJson())) as Map<String, Object?>,
      );
      expect(roundTrip.conditions.single.field, RuleField.distinctPrograms);
      expect(roundTrip.conditions.single.op, ConditionOp.greaterOrEqual);
      expect(roundTrip.conditions.single.value, '2');
    });

    // Gene - Nov, 19, 2026: Verify distinctApps numeric & aggregate flags, operators, description, validation, and JSON round-trip.
    test('distinctApps field uses numeric operators, reports aggregate flag, and round-trips through JSON', () {
      expect(RuleField.distinctApps.isNumeric, isTrue);
      expect(RuleField.distinctApps.isAggregate, isTrue);
      expect(RuleField.distinctPrograms.isAggregate, isTrue);
      expect(RuleField.elapse.isAggregate, isFalse);
      expect(
        ConditionOp.forField(RuleField.distinctApps),
        everyElement((ConditionOp o) => o.numeric),
      );
      const cond = Condition(
        field: RuleField.distinctApps,
        op: ConditionOp.greater,
        value: '2',
      );
      expect(cond.describe(), 'Distinct apps is above 2');
      expect(cond.validationError, isNull);
      expect(
        const Condition(
          field: RuleField.distinctApps,
          op: ConditionOp.greater,
          value: 'not-a-number',
        ).validationError,
        'needs a number',
      );

      final multiAppRule = Rule(
        id: 'multi-app',
        name: 'Multiple apps failing',
        conditions: const [cond],
      );
      final roundTrip = Rule.fromJson(
        jsonDecode(jsonEncode(multiAppRule.toJson())) as Map<String, Object?>,
      );
      expect(roundTrip.conditions.single.field, RuleField.distinctApps);
      expect(roundTrip.conditions.single.op, ConditionOp.greater);
      expect(roundTrip.conditions.single.value, '2');
    });

    // Gene - Nov, 19, 2026: Verify appCount numeric & aggregate flags, operators, description, validation, and JSON round-trip.
    test('appCount field uses numeric operators, reports aggregate flag, and round-trips through JSON', () {
      expect(RuleField.appCount.isNumeric, isTrue);
      expect(RuleField.appCount.isAggregate, isTrue);
      expect(
        ConditionOp.forField(RuleField.appCount),
        everyElement((ConditionOp o) => o.numeric),
      );
      const cond = Condition(
        field: RuleField.appCount,
        op: ConditionOp.greater,
        value: '5',
      );
      expect(cond.describe(), 'App count (repeated) is above 5');
      expect(cond.validationError, isNull);
      expect(
        const Condition(
          field: RuleField.appCount,
          op: ConditionOp.greater,
          value: 'abc',
        ).validationError,
        'needs a number',
      );

      final repeatedAppRule = Rule(
        id: 'app-repeat',
        name: 'Repeated app failures',
        conditions: const [cond],
      );
      final roundTrip = Rule.fromJson(
        jsonDecode(jsonEncode(repeatedAppRule.toJson())) as Map<String, Object?>,
      );
      expect(roundTrip.conditions.single.field, RuleField.appCount);
      expect(roundTrip.conditions.single.op, ConditionOp.greater);
      expect(roundTrip.conditions.single.value, '5');
    });

    // Gene - Nov, 24, 2026: Verify non-blocking validationWarning and suggestedFix on Condition and Rule.
    test('validationWarning and suggestedFix flag typos without invalidating the rule', () {
      const statusFails = Condition(
        field: RuleField.status,
        op: ConditionOp.contains,
        value: 'fails',
      );
      expect(statusFails.validationError, isNull);
      expect(statusFails.validationWarning, contains('"FAIL" or "FAILED"'));
      expect(statusFails.suggestedFix?.field, RuleField.status);
      expect(statusFails.suggestedFix?.op, ConditionOp.contains);
      expect(statusFails.suggestedFix?.value, 'fail');

      const statusFail = Condition(
        field: RuleField.status,
        op: ConditionOp.contains,
        value: 'fail',
      );
      expect(statusFail.validationWarning, isNull);
      expect(statusFail.suggestedFix, isNull);

      const statusEqFail = Condition(
        field: RuleField.status,
        op: ConditionOp.equals,
        value: 'FAIL',
      );
      expect(statusEqFail.validationWarning, contains('contains fail'));
      expect(statusEqFail.suggestedFix?.op, ConditionOp.contains);
      expect(statusEqFail.suggestedFix?.value, 'fail');

      const statusEqFailed = Condition(
        field: RuleField.status,
        op: ConditionOp.equals,
        value: 'FAILED',
      );
      expect(statusEqFailed.validationWarning, contains('contains fail'));
      expect(statusEqFailed.suggestedFix?.op, ConditionOp.contains);
      expect(statusEqFailed.suggestedFix?.value, 'fail');

      const tableFails = Condition(
        field: RuleField.table,
        op: ConditionOp.contains,
        value: 'fails',
      );
      expect(tableFails.validationWarning, contains('"failed"'));
      expect(tableFails.suggestedFix?.field, RuleField.table);
      expect(tableFails.suggestedFix?.value, 'failed');

      const emptyContains = Condition(
        field: RuleField.app,
        op: ConditionOp.contains,
        value: '  ',
      );
      expect(emptyContains.validationWarning, 'Empty value matches every row.');
      expect(emptyContains.suggestedFix, isNull);

      final warningRule = Rule(
        id: 'warn-rule',
        name: 'Burst check',
        conditions: const [failedTable, statusFails],
      );
      expect(warningRule.isValid, isTrue);
      expect(warningRule.validationError, isNull);
      expect(warningRule.validationWarning, startsWith('condition 2:'));
      expect(rule.validationWarning, isNull);

      // Gene - Nov, 25, 2026: Verify space-separated "in progress" triggers non-blocking warning and suggestedFix to "IN_PROGRESS".
      const inProgressTypo = Condition(
        field: RuleField.status,
        op: ConditionOp.contains,
        value: 'in progress',
      );
      expect(inProgressTypo.validationError, isNull);
      expect(inProgressTypo.validationWarning, contains('IN_PROGRESS'));
      expect(inProgressTypo.suggestedFix?.value, 'IN_PROGRESS');
    });

    /*
    // Gene - Nov, 24, 2026: Verify checkClientUrlDown defaults, copyWith, JSON round-trip, legacy decode fallback, and summary formatting.
    test('checkClientUrlDown defaults false, round-trips JSON, and updates summary for alert rules', () {
      expect(rule.checkClientUrlDown, isFalse);

      final gated = rule.copyWith(checkClientUrlDown: true);
      expect(gated.checkClientUrlDown, isTrue);
      expect(
        gated.summary,
        "Table contains 'failed' AND Elapse is at or below 1 AND Client URL is down",
      );

      final ignoreWithFlag = gated.copyWith(kind: RuleKind.ignore);
      expect(
        ignoreWithFlag.summary,
        "Table contains 'failed' AND Elapse is at or below 1",
      );

      final decoded = Rule.fromJson(
        jsonDecode(jsonEncode(gated.toJson())) as Map<String, Object?>,
      );
      expect(decoded.checkClientUrlDown, isTrue);

      final legacyJson = Map<String, Object?>.from(rule.toJson())
        ..remove('checkClientUrlDown');
      expect(Rule.fromJson(legacyJson).checkClientUrlDown, isFalse);
    });
    */
    // Gene - Nov, 24, 2026: Verify checkClientUrlDown defaults (5x every 60s), summary formatting, validation errors, JSON round-trip, and legacy decode fallback.
    test('checkClientUrlDown defaults 5x every 60s, validates count/interval, round-trips JSON, and formats summary', () {
      expect(rule.checkClientUrlDown, isFalse);
      expect(rule.clientUrlCheckCount, 5);
      expect(rule.clientUrlCheckIntervalSeconds, 60);
      expect(rule.clientUrlCheckInterval, const Duration(seconds: 60));

      final gated = rule.copyWith(checkClientUrlDown: true);
      expect(gated.checkClientUrlDown, isTrue);
      expect(
        gated.summary,
        "Table contains 'failed' AND Elapse is at or below 1 AND Client URL is down (5x every 1m)",
      );

      expect(
        gated.copyWith(clientUrlCheckCount: 1).summary,
        "Table contains 'failed' AND Elapse is at or below 1 AND Client URL is down",
      );
      expect(
        gated
            .copyWith(clientUrlCheckCount: 3, clientUrlCheckIntervalSeconds: 30)
            .summary,
        "Table contains 'failed' AND Elapse is at or below 1 AND Client URL is down (3x every 30s)",
      );

      final ignoreWithFlag = gated.copyWith(kind: RuleKind.ignore);
      expect(
        ignoreWithFlag.summary,
        "Table contains 'failed' AND Elapse is at or below 1",
      );

      // Validation boundaries
      expect(gated.copyWith(clientUrlCheckCount: 0).validationError, isNotNull);
      expect(gated.copyWith(clientUrlCheckCount: 21).validationError, isNotNull);
      expect(
        gated.copyWith(clientUrlCheckCount: 3, clientUrlCheckIntervalSeconds: 0).validationError,
        isNotNull,
      );
      expect(
        gated.copyWith(clientUrlCheckCount: 1, clientUrlCheckIntervalSeconds: 0).validationError,
        isNull,
      );

      final custom = gated.copyWith(
        clientUrlCheckCount: 4,
        clientUrlCheckIntervalSeconds: 45,
      );
      final decoded = Rule.fromJson(
        jsonDecode(jsonEncode(custom.toJson())) as Map<String, Object?>,
      );
      expect(decoded.checkClientUrlDown, isTrue);
      expect(decoded.clientUrlCheckCount, 4);
      expect(decoded.clientUrlCheckIntervalSeconds, 45);

      final legacyJson = Map<String, Object?>.from(rule.toJson())
        ..remove('checkClientUrlDown')
        ..remove('clientUrlCheckCount')
        ..remove('clientUrlCheckIntervalSeconds');
      final fromLegacy = Rule.fromJson(legacyJson);
      expect(fromLegacy.checkClientUrlDown, isFalse);
      expect(fromLegacy.clientUrlCheckCount, 5);
      expect(fromLegacy.clientUrlCheckIntervalSeconds, 60);
    });

    // Gene - Nov, 30, 2026: Verify per-rule teamsAlertDescriptionEnabled and teamsAlertDescription defaults, resolution, copyWith, and JSON round-trip.
    test('per-rule Teams alert description defaults, resolves, toggles, clears, and round-trips JSON', () {
      expect(rule.teamsAlertDescriptionEnabled, isTrue);
      expect(rule.teamsAlertDescription, isNull);
      expect(
        rule.resolveTeamsAlertDescription('Global {appname}'),
        'Global {appname}',
      );
      expect(rule.resolveTeamsAlertDescription('   '), '');

      final custom = rule.copyWith(
        teamsAlertDescription: () => 'Check {appname} ({elapse}s)',
      );
      expect(custom.teamsAlertDescription, 'Check {appname} ({elapse}s)');
      expect(
        custom.resolveTeamsAlertDescription('Global {appname}'),
        'Check {appname} ({elapse}s)',
      );
      expect(
        custom.resolveTeamsAlertDescription('   '),
        'Check {appname} ({elapse}s)',
      );

      final disabled = custom.copyWith(teamsAlertDescriptionEnabled: false);
      expect(disabled.teamsAlertDescriptionEnabled, isFalse);
      expect(disabled.teamsAlertDescription, 'Check {appname} ({elapse}s)');
      expect(disabled.resolveTeamsAlertDescription('Global {appname}'), '');

      final cleared = custom.copyWith(teamsAlertDescription: () => null);
      expect(cleared.teamsAlertDescription, isNull);
      expect(
        cleared.resolveTeamsAlertDescription('Global {appname}'),
        'Global {appname}',
      );

      final roundTrip = Rule.fromJson(
        jsonDecode(jsonEncode(disabled.toJson())) as Map<String, Object?>,
      );
      expect(roundTrip.teamsAlertDescriptionEnabled, isFalse);
      expect(roundTrip.teamsAlertDescription, 'Check {appname} ({elapse}s)');

      final blankJson = Map<String, Object?>.from(rule.toJson())
        ..['teamsAlertDescription'] = '   ';
      expect(Rule.fromJson(blankJson).teamsAlertDescription, isNull);

      final legacyJson = Map<String, Object?>.from(rule.toJson())
        ..remove('teamsAlertDescriptionEnabled')
        ..remove('teamsAlertDescription');
      final fromLegacy = Rule.fromJson(legacyJson);
      expect(fromLegacy.teamsAlertDescriptionEnabled, isTrue);
      expect(fromLegacy.teamsAlertDescription, isNull);
    });
  });
}
