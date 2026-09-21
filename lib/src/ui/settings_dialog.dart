import 'package:flutter/material.dart';

import '../models/settings.dart';
import '../monitor_controller.dart';

class SettingsDialog extends StatefulWidget {
  const SettingsDialog({required this.controller, super.key});

  final MonitorController controller;

  @override
  State<SettingsDialog> createState() => _SettingsDialogState();
}

class _SettingsDialogState extends State<SettingsDialog> {
  late final Settings _initial = widget.controller.settings;
  late final _url = TextEditingController(text: _initial.monitorUrl);
  late final _interval =
      TextEditingController(text: '${_initial.pollIntervalSeconds}');
  late final _timeout =
      TextEditingController(text: '${_initial.requestTimeoutSeconds}');
  late final _titleFilter =
      TextEditingController(text: _initial.tableTitleFilter);
  late final _indexes =
      TextEditingController(text: _initial.tableIndexes.join(','));
  late final _cooldown =
      TextEditingController(text: '${_initial.cooldownMinutes}');
  late final _alarmEvery =
      TextEditingController(text: '${_initial.alarmRepeatSeconds}');
  late final _webhook = TextEditingController(text: _initial.teamsWebhookUrl);
  late bool _desktop = _initial.desktopNotifications;
  late bool _teams = _initial.teamsEnabled;
  late bool _sound = _initial.soundAlarm;
  late bool _alarmRepeat = _initial.alarmRepeat;
  late bool _unreachable = _initial.unreachableAlerts;
  late String _theme = _initial.themeMode;
  late bool _repeatOngoing = _initial.repeatOngoingAlerts;
  late bool _brokerCheck = _initial.brokerCheckEnabled;
  String? _testResult;
  bool _testing = false;

  @override
  void dispose() {
    for (final c in [
      _url, _interval, _timeout, _titleFilter, _indexes, _cooldown,
      _alarmEvery, _webhook,
    ]) {
      c.dispose();
    }
    super.dispose();
  }

  Settings _build() => _initial.copyWith(
        monitorUrl: _url.text.trim(),
        pollIntervalSeconds: _int(_interval, _initial.pollIntervalSeconds, min: 10),
        requestTimeoutSeconds:
            _int(_timeout, _initial.requestTimeoutSeconds, min: 5),
        tableTitleFilter: _titleFilter.text.trim(),
        tableIndexes: Settings.parseIndexes(_indexes.text),
        cooldownMinutes: _int(_cooldown, _initial.cooldownMinutes, min: 1),
        desktopNotifications: _desktop,
        teamsEnabled: _teams,
        teamsWebhookUrl: _webhook.text.trim(),
        soundAlarm: _sound,
        alarmRepeat: _alarmRepeat,
        alarmRepeatSeconds:
            _int(_alarmEvery, _initial.alarmRepeatSeconds, min: 10),
        unreachableAlerts: _unreachable,
        themeMode: _theme,
        repeatOngoingAlerts: _repeatOngoing,
        brokerCheckEnabled: _brokerCheck,
      );

  int _int(TextEditingController c, int fallback, {required int min}) {
    final v = int.tryParse(c.text.trim()) ?? fallback;
    return v < min ? min : v;
  }

  Future<void> _test() async {
    setState(() {
      _testing = true;
      _testResult = null;
    });
    final result = await widget.controller.testTeams(_webhook.text.trim());
    if (mounted) {
      setState(() {
        _testing = false;
        _testResult = result;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Settings'),
      content: SizedBox(
        width: 520,
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Enable broker table checking'),
                subtitle: const Text(
                  'Turn on or off automatic background polling of the broker tables.',
                ),
                value: _brokerCheck,
                onChanged: (v) => setState(() => _brokerCheck = v),
              ),
              const SizedBox(height: 8),
              _field(_url, 'Monitor URL'),
              const Text(
                'What counts as a failure is defined under Rules (list icon in the toolbar).',
                style: TextStyle(fontSize: 12),
              ),
              const SizedBox(height: 12),
              Row(children: [
                Expanded(child: _field(_interval, 'Poll every (seconds)')),
                const SizedBox(width: 12),
                Expanded(child: _field(_timeout, 'Request timeout (seconds)')),
              ]),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Repeat alerts for ongoing failures'),
                subtitle: const Text(
                  'Off: a failure alerts once and stays quiet until it recovers and fails again.',
                ),
                value: _repeatOngoing,
                onChanged: (v) => setState(() => _repeatOngoing = v),
              ),
              if (_repeatOngoing)
                _field(_cooldown, 'Repeat after (minutes, unless a rule overrides)'),
              const Divider(height: 24),
              _heading('Appearance'),
              DropdownButtonFormField<String>(
                initialValue: _theme,
                decoration: const InputDecoration(labelText: 'Theme', isDense: true),
                items: const [
                  DropdownMenuItem(value: 'system', child: Text('Follow system')),
                  DropdownMenuItem(value: 'light', child: Text('Light')),
                  DropdownMenuItem(value: 'dark', child: Text('Dark')),
                ],
                onChanged: (v) => setState(() => _theme = v ?? _theme),
              ),
              const SizedBox(height: 12),
              const Divider(height: 24),
              _heading('Page scope'),
              _field(_titleFilter, 'Table headings to read (comma-separated, any may match)'),
              _field(_indexes, 'Table indexes to watch (blank = all matching)'),
              const Divider(height: 24),
              _heading('Alarm'),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Play alarm sound'),
                subtitle: const Text(
                  'Rules choose whether they use sound; this is the master switch.',
                ),
                value: _sound,
                onChanged: (v) => setState(() => _sound = v),
              ),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Repeat until acknowledged (critical rules)'),
                value: _alarmRepeat,
                onChanged:
                    _sound ? (v) => setState(() => _alarmRepeat = v) : null,
              ),
              _field(_alarmEvery, 'Repeat every (seconds)'),
              const Divider(height: 24),
              _heading('Notifications'),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Desktop notifications'),
                value: _desktop,
                onChanged: (v) => setState(() => _desktop = v),
              ),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Post to Teams'),
                value: _teams,
                onChanged: (v) => setState(() => _teams = v),
              ),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Alert when the page is unreachable'),
                value: _unreachable,
                onChanged: (v) => setState(() => _unreachable = v),
              ),
              _field(_webhook, 'Teams webhook URL'),
              Row(children: [
                FilledButton.tonal(
                  onPressed: _testing || _webhook.text.trim().isEmpty ? null : _test,
                  child: Text(_testing ? 'Sending...' : 'Send test to Teams'),
                ),
                const SizedBox(width: 12),
                if (_testResult != null)
                  Expanded(child: Text(_testResult!, softWrap: true)),
              ]),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: () async {
            await widget.controller.updateSettings(_build());
            if (context.mounted) Navigator.of(context).pop();
          },
          child: const Text('Save'),
        ),
      ],
    );
  }

  Widget _heading(String text) => Padding(
        padding: const EdgeInsets.only(top: 4, bottom: 8),
        child: Text(text, style: Theme.of(context).textTheme.titleSmall),
      );

  Widget _field(TextEditingController c, String label) => Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: TextField(
          controller: c,
          decoration: InputDecoration(labelText: label, isDense: true),
          onChanged: (_) => setState(() {}),
        ),
      );
}
