import 'package:broker_monitor/src/models/teams_webhook.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('TeamsWebhook defaults and properties', () {
    const webhook = TeamsWebhook(
      id: 'hook-1',
      name: 'Ops Chat',
      url: 'https://webhook.office.com/webhookb2/xyz',
    );

    expect(webhook.id, 'hook-1');
    expect(webhook.name, 'Ops Chat');
    expect(webhook.url, 'https://webhook.office.com/webhookb2/xyz');
    expect(webhook.isEnabled, isTrue);
    expect(webhook.displayName, 'Ops Chat');
  });

  test('TeamsWebhook displayName fallbacks', () {
    const unnamedWithHost = TeamsWebhook(
      id: 'h2',
      url: 'https://contoso.webhook.office.com/abc',
    );
    expect(unnamedWithHost.displayName, 'contoso.webhook.office.com');

    const empty = TeamsWebhook(id: 'h3', url: '');
    expect(empty.displayName, 'Unnamed Chat');
  });

  test('TeamsWebhook copyWith preserves or updates values', () {
    const original = TeamsWebhook(
      id: 'h1',
      name: 'Dev',
      url: 'https://dev.example/hook',
      isEnabled: true,
    );

    final updated = original.copyWith(
      name: 'Dev Channel',
      isEnabled: false,
    );

    expect(updated.id, 'h1');
    expect(updated.name, 'Dev Channel');
    expect(updated.url, 'https://dev.example/hook');
    expect(updated.isEnabled, isFalse);
  });

  test('TeamsWebhook toJson and fromJson round-trip', () {
    const webhook = TeamsWebhook(
      id: 'hook-123',
      name: 'Incident Response',
      url: 'https://incident.teams.local/hook',
      isEnabled: false,
    );

    final json = webhook.toJson();
    expect(json['id'], 'hook-123');
    expect(json['name'], 'Incident Response');
    expect(json['url'], 'https://incident.teams.local/hook');
    expect(json['isEnabled'], isFalse);

    final restored = TeamsWebhook.fromJson(json);
    expect(restored.id, 'hook-123');
    expect(restored.name, 'Incident Response');
    expect(restored.url, 'https://incident.teams.local/hook');
    expect(restored.isEnabled, isFalse);
  });

  test('TeamsWebhook newId generates unique non-empty strings', () {
    final id1 = TeamsWebhook.newId();
    final id2 = TeamsWebhook.newId();
    expect(id1, isNotEmpty);
    expect(id2, isNotEmpty);
    expect(id1, isNot(id2));
  });
}
