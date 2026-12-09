// Gene - Dec, 9, 2026: import dart:convert, dart:io, file_picker, and app_config_backup for all-in-one config backup/restore
import 'dart:convert';
import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';

// Gene - Nov, 19, 2026: Imported BrokerRow and teams_notifier for live preview of the Teams alert description template.
import '../models/broker_row.dart';
import '../models/settings.dart';
import '../models/teams_webhook.dart';
import '../monitor_controller.dart';
import '../notify/teams_notifier.dart';
import '../settings/app_config_backup.dart';
// Gene - Nov, 12, 2026: Imported skeuomorphic hardware panel widgets for SettingsDialog.
import 'skeuomorphic_widgets.dart';
import 'ui_components.dart';

class SettingsDialog extends StatefulWidget {
  /*
  const SettingsDialog({required this.controller, super.key});

  final MonitorController controller;
  */
  // Gene - Dec, 9, 2026: allow optional export/import file callbacks for widget tests
  const SettingsDialog({
    required this.controller,
    this.onExportConfigFile,
    this.onImportConfigFile,
    super.key,
  });

  final MonitorController controller;
  final Future<String?> Function(String jsonContent, String suggestedFileName)?
      onExportConfigFile;
  final Future<String?> Function()? onImportConfigFile;

  @override
  State<SettingsDialog> createState() => _SettingsDialogState();
}

class _SettingsDialogState extends State<SettingsDialog> {
  // late final Settings _initial = widget.controller.settings;
  // Gene - Dec, 9, 2026: allow _initial to sync when importing a full config backup
  late Settings _initial = widget.controller.settings;
  String? _backupStatusMessage;
  bool _backupStatusIsWarning = false;
  late final _url = TextEditingController(text: _initial.monitorUrl);
  // Gene - Nov, 20, 2026: Controller for the secondary (VPN off) Broker URL.
  late final _secondaryUrl =
      TextEditingController(text: _initial.secondaryMonitorUrl);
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
  late final List<TeamsWebhook> _webhooks = List.of(_initial.effectiveWebhooks);
  final Map<String, String> _testResults = {};
  final Set<String> _testingIds = {};
  late bool _desktop = _initial.desktopNotifications;
  late bool _teams = _initial.teamsEnabled;
  late bool _sound = _initial.soundAlarm;
  late bool _alarmRepeat = _initial.alarmRepeat;
  late bool _unreachable = _initial.unreachableAlerts;
  // Gene - Dec, 9, 2026: controller for consecutive failures threshold before unreachable alert fires
  late final _unreachableAfter =
      TextEditingController(text: '${_initial.unreachableAfterFailures}');
  late String _theme = _initial.themeMode;
  late bool _repeatOngoing = _initial.repeatOngoingAlerts;
  late bool _brokerCheck = _initial.brokerCheckEnabled;
  late bool _scheduleEnabled = _initial.scheduleEnabled;
  late Set<int> _scheduleDays = Set<int>.from(_initial.scheduleDays);
  late final _startTime =
      TextEditingController(text: _initial.scheduleStartTime);
  late final _endTime = TextEditingController(text: _initial.scheduleEndTime);
  // Gene - Nov, 19, 2026: Controller for the modifiable Teams alert description template.
  late final _teamsAlertDescription =
      TextEditingController(text: _initial.teamsAlertDescription);

  @override
  void dispose() {
    /*
    for (final c in [
      _url, _interval, _timeout, _titleFilter, _indexes, _cooldown,
      _alarmEvery, _startTime, _endTime,
    ]) {
      c.dispose();
    }
    */
    /*
    // Gene - Nov, 19, 2026: Dispose _teamsAlertDescription alongside existing controllers.
    for (final c in [
      _url, _interval, _timeout, _titleFilter, _indexes, _cooldown,
      _alarmEvery, _startTime, _endTime, _teamsAlertDescription,
    ]) {
      c.dispose();
    }
    */
    /*
    // Gene - Nov, 20, 2026: Dispose _secondaryUrl controller alongside existing controllers.
    for (final c in [
      _url, _secondaryUrl, _interval, _timeout, _titleFilter, _indexes,
      _cooldown, _alarmEvery, _startTime, _endTime, _teamsAlertDescription,
    ]) {
      c.dispose();
    }
    */
    // Gene - Dec, 9, 2026: dispose _unreachableAfter controller
    for (final c in [
      _url, _secondaryUrl, _interval, _timeout, _titleFilter, _indexes,
      _cooldown, _alarmEvery, _unreachableAfter, _startTime, _endTime,
      _teamsAlertDescription,
    ]) {
      c.dispose();
    }
    super.dispose();
  }

  Settings _build() => _initial.copyWith(
        monitorUrl: _url.text.trim(),
        // Gene - Nov, 20, 2026: Persist secondary (VPN off) Broker URL on Save.
        secondaryMonitorUrl: _secondaryUrl.text.trim(),
        pollIntervalSeconds: _int(_interval, _initial.pollIntervalSeconds, min: 10),
        requestTimeoutSeconds:
            _int(_timeout, _initial.requestTimeoutSeconds, min: 5),
        tableTitleFilter: _titleFilter.text.trim(),
        tableIndexes: Settings.parseIndexes(_indexes.text),
        cooldownMinutes: _int(_cooldown, _initial.cooldownMinutes, min: 1),
        desktopNotifications: _desktop,
        teamsEnabled: _teams,
        teamsWebhooks: _webhooks,
        teamsWebhookUrl: _webhooks.firstOrNull?.url ?? '',
        // Gene - Nov, 19, 2026: Persist modified Teams alert description template on Save.
        teamsAlertDescription: _teamsAlertDescription.text.trim(),
        soundAlarm: _sound,
        alarmRepeat: _alarmRepeat,
        alarmRepeatSeconds:
            _int(_alarmEvery, _initial.alarmRepeatSeconds, min: 10),
        // Gene - Dec, 9, 2026: save consecutive failed poll threshold with minimum of 1
        unreachableAfterFailures:
            _int(_unreachableAfter, _initial.unreachableAfterFailures, min: 1),
        unreachableAlerts: _unreachable,
        themeMode: _theme,
        repeatOngoingAlerts: _repeatOngoing,
        brokerCheckEnabled: _brokerCheck,
        scheduleEnabled: _scheduleEnabled,
        scheduleDays: _scheduleDays,
        scheduleStartTime:
            _validTime(_startTime.text.trim(), fallback: '08:00'),
        scheduleEndTime: _validTime(_endTime.text.trim(), fallback: '18:00'),
      );

  String _validTime(String input, {required String fallback}) {
    final parts = input.trim().split(':');
    if (parts.length != 2) return fallback;
    final h = int.tryParse(parts[0]);
    final m = int.tryParse(parts[1]);
    if (h == null || m == null || h < 0 || h > 23 || m < 0 || m > 59) {
      return fallback;
    }
    return '${h.toString().padLeft(2, '0')}:${m.toString().padLeft(2, '0')}';
  }

  int _int(TextEditingController c, int fallback, {required int min}) {
    final v = int.tryParse(c.text.trim()) ?? fallback;
    return v < min ? min : v;
  }

  Future<void> _testWebhook(TeamsWebhook webhook) async {
    final id = webhook.id;
    setState(() {
      _testingIds.add(id);
      _testResults.remove(id);
    });
    /*
    final result = await widget.controller.testTeams(webhook.url.trim());
    */
    // Gene - Nov, 19, 2026: Pass current description field value when testing a Teams webhook.
    final result = await widget.controller.testTeams(
      webhook.url.trim(),
      descriptionTemplate: _teamsAlertDescription.text,
    );
    if (mounted) {
      setState(() {
        _testingIds.remove(id);
        _testResults[id] = result;
      });
    }
  }

  // Gene - Dec, 9, 2026: refresh form controls after importing a full config backup
  void _syncFromSettings(Settings s) {
    _initial = s;
    _url.text = s.monitorUrl;
    _secondaryUrl.text = s.secondaryMonitorUrl;
    _interval.text = '${s.pollIntervalSeconds}';
    _timeout.text = '${s.requestTimeoutSeconds}';
    _titleFilter.text = s.tableTitleFilter;
    _indexes.text = s.tableIndexes.join(',');
    _cooldown.text = '${s.cooldownMinutes}';
    _alarmEvery.text = '${s.alarmRepeatSeconds}';
    _unreachableAfter.text = '${s.unreachableAfterFailures}';
    _startTime.text = s.scheduleStartTime;
    _endTime.text = s.scheduleEndTime;
    _teamsAlertDescription.text = s.teamsAlertDescription;
    _desktop = s.desktopNotifications;
    _teams = s.teamsEnabled;
    _sound = s.soundAlarm;
    _alarmRepeat = s.alarmRepeat;
    _unreachable = s.unreachableAlerts;
    _theme = s.themeMode;
    _repeatOngoing = s.repeatOngoingAlerts;
    _brokerCheck = s.brokerCheckEnabled;
    _scheduleEnabled = s.scheduleEnabled;
    _scheduleDays = Set<int>.from(s.scheduleDays);
    _webhooks
      ..clear()
      ..addAll(s.effectiveWebhooks);
    _testResults.clear();
    _testingIds.clear();
  }

  Future<void> _exportAllConfig() async {
    final json = widget.controller.exportAllConfigJson(
      settingsOverride: _build(),
    );
    String? savedPath;
    if (widget.onExportConfigFile != null) {
      savedPath = await widget.onExportConfigFile!(
        json,
        'broker-monitor-config.json',
      );
    } else {
      final saved = await FilePicker.saveFile(
        dialogTitle: 'Export all settings',
        fileName: 'broker-monitor-config.json',
        mimeType: 'application/json',
        type: FileType.custom,
        allowedExtensions: const ['json'],
        bytes: utf8.encode(json),
      );
      savedPath = saved?.toFilePath();
    }
    if (savedPath == null || !mounted) return;
    final rulesCount = widget.controller.rules.length;
    final urlsCount = widget.controller.clientMonitor.endpoints.length;
    setState(() {
      _backupStatusIsWarning = false;
      _backupStatusMessage =
          'Exported all settings, $rulesCount rule(s), and $urlsCount client URL(s) '
          'to $savedPath (Teams webhook URLs omitted).';
    });
    ScaffoldMessenger.maybeOf(context)?.showSnackBar(
      SnackBar(content: Text('Exported full config to $savedPath')),
    );
  }

  Future<void> _importAllConfig() async {
    String? raw;
    if (widget.onImportConfigFile != null) {
      raw = await widget.onImportConfigFile!();
    } else {
      final picked = await FilePicker.pickFiles(
        dialogTitle: 'Import all settings',
        type: FileType.custom,
        allowedExtensions: const ['json'],
      );
      if (picked.isEmpty || picked.first.path == null) return;
      raw = await File(picked.first.path!).readAsString();
    }
    if (raw == null || raw.trim().isEmpty || !mounted) return;

    final AppConfigBackup backup;
    try {
      backup = decodeAppConfigBackup(raw);
    } catch (e) {
      final detail = e is FormatException ? e.message : e.toString();
      if (!mounted) return;
      await showDialog<void>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Text('Import failed'),
          content: Text('That file is not a valid config backup: $detail'),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('OK'),
            ),
          ],
        ),
      );
      return;
    }
    if (!mounted) return;

    final currentRules = widget.controller.rules.length;
    final currentUrls = widget.controller.clientMonitor.endpoints.length;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Import all settings?'),
        content: Text(
          'Replace your current Settings, $currentRules rule(s), and '
          '$currentUrls client URL(s) with the backup (${backup.rules.length} '
          'rule(s), ${backup.clientUrls.length} client URL(s))?\n\n'
          'Matching local Teams webhook URLs are preserved automatically.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Import'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    final result = await widget.controller.importAllConfig(backup);
    if (!mounted) return;
    final missingNames = [
      for (final w in result.missingUrlWebhooks)
        w.name.trim().isNotEmpty ? w.name.trim() : w.id,
    ];
    setState(() {
      _syncFromSettings(widget.controller.settings);
      _backupStatusIsWarning = missingNames.isNotEmpty;
      _backupStatusMessage = missingNames.isEmpty
          ? 'Imported Settings, ${result.rulesCount} rule(s), and ${result.clientUrlsCount} client URL(s).'
          : 'Imported Settings, ${result.rulesCount} rule(s), and ${result.clientUrlsCount} client URL(s). '
              'Re-enter Teams webhook URL(s) for ${missingNames.join(', ')} in Teams Webhooks & Chats.';
    });
  }

  Future<void> _openWebhookDialog({TeamsWebhook? existing, int? index}) async {
    final webhook = await showDialog<TeamsWebhook>(
      context: context,
      builder: (_) => _WebhookEditDialog(
        existing: existing,
        controller: widget.controller,
        // Gene - Nov, 19, 2026: Pass unsaved description template to webhook dialog test button.
        descriptionTemplate: _teamsAlertDescription.text,
      ),
    );

    if (webhook != null && mounted) {
      setState(() {
        if (index != null && index >= 0 && index < _webhooks.length) {
          _webhooks[index] = webhook;
        } else {
          _webhooks.add(webhook);
        }
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    /*
    return AlertDialog(
      title: const Text('Settings'),
      content: SizedBox(
        width: 520,
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
    */
    // Gene - Nov, 30, 2026: Added carved Neumorphic Settings dialog header and widened dialog to 560px for grouped NeumorphicPanel sections.
    final np = NeumorphicPalette.of(context);
    return AlertDialog(
      title: Row(
        children: [
          _carvedHeaderIcon(np, Icons.settings_outlined, np.accentTeal),
          const SizedBox(width: 10),
          const Expanded(child: Text('Settings')),
          NeumorphicLed(
            color: _teams ? np.accentEmerald : NeumorphicPalette.batterySlate,
            size: 9,
            glow: _teams,
          ),
        ],
      ),
      content: SizedBox(
        width: 560,
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              /*
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Enable broker table checking'),
                subtitle: const Text(
                  'Turn on or off automatic background polling of the broker tables.',
                ),
                value: _brokerCheck,
                onChanged: (v) => setState(() => _brokerCheck = v),
              ),
              */
              /*
              // Gene - Nov, 12, 2026: Highlighted Broker Tables module switch inside a skeuomorphic panel explaining that turning it off hides the Broker Tables tab and shows Client URLs directly.
              SkeuoPanel(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                child: SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text(
                    'Enable broker table checking',
                    style: TextStyle(fontWeight: FontWeight.w700),
                  ),
                  subtitle: const Text(
                    'When turned off, the Broker Tables tab is hidden and Client URLs becomes the standalone view.',
                  ),
                  value: _brokerCheck,
                  onChanged: (v) => setState(() => _brokerCheck = v),
                ),
              ),
              const SizedBox(height: 8),
              */
              // Gene - Nov, 30, 2026: Grouped Broker Monitoring & URLs inside a NeumorphicPanel card.
              NeumorphicPanel(
                depth: 3.0,
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _sectionHeading(
                      context,
                      np,
                      Icons.dns_outlined,
                      'Broker Monitoring & URLs',
                      _brokerCheck
                          ? np.accentEmerald
                          : NeumorphicPalette.batterySlate,
                      glow: _brokerCheck,
                    ),
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      dense: true,
                      title: const Text(
                        'Enable broker table checking',
                        style: TextStyle(fontWeight: FontWeight.w700),
                      ),
                      subtitle: const Text(
                        'When turned off, the Broker Tables tab is hidden and Client URLs becomes the standalone view.',
                      ),
                      value: _brokerCheck,
                      onChanged: (v) => setState(() => _brokerCheck = v),
                    ),
                    const SizedBox(height: 8),
              /*
              _field(_url, 'Monitor URL'),
              */
              // Gene - Nov, 13, 2026: Renamed Monitor URL to Broker URL with inline HTTP/HTTPS validation and one-click reset to the default broker URL.
                    /*
                    _buildBrokerUrlField(),
                    _buildSecondaryBrokerUrlField(),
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
                    _heading('Run Schedule'),
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      title: const Text('Run on schedule only'),
                      subtitle: const Text(
                        'When enabled, automated checks will only run during the configured days and hours window.',
                      ),
                      value: _scheduleEnabled,
                      onChanged: (v) => setState(() => _scheduleEnabled = v),
                    ),
                    if (_scheduleEnabled) ...[
                      const SizedBox(height: 4),
                      Row(
                        children: [
                          Text(
                            'Active days:',
                            style: Theme.of(context)
                                .textTheme
                                .bodySmall
                                ?.copyWith(fontWeight: FontWeight.w600),
                          ),
                          const Spacer(),
                          TextButton(
                            style: TextButton.styleFrom(
                                visualDensity: VisualDensity.compact),
                            onPressed: () =>
                                setState(() => _scheduleDays = {1, 2, 3, 4, 5}),
                            child: const Text('Weekdays'),
                          ),
                          TextButton(
                            style: TextButton.styleFrom(
                                visualDensity: VisualDensity.compact),
                            onPressed: () =>
                                setState(() => _scheduleDays = {1, 2, 3, 4, 5, 6, 7}),
                            child: const Text('All days'),
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Wrap(
                        spacing: 6,
                        runSpacing: 6,
                        children: [
                          for (final (day, label) in const [
                            (1, 'Mon'),
                            (2, 'Tue'),
                            (3, 'Wed'),
                            (4, 'Thu'),
                            (5, 'Fri'),
                            (6, 'Sat'),
                            (7, 'Sun'),
                          ])
                            FilterChip(
                              label: Text(label),
                              selected: _scheduleDays.contains(day),
                              onSelected: (selected) {
                                setState(() {
                                  if (selected) {
                                    _scheduleDays.add(day);
                                  } else if (_scheduleDays.length > 1) {
                                    _scheduleDays.remove(day);
                                  }
                                });
                              },
                            ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          Expanded(
                              child: _timeField(_startTime, 'Start time (24h)')),
                          const SizedBox(width: 12),
                          Expanded(
                              child: _timeField(_endTime, 'End time (24h)')),
                        ],
                      ),
                    ],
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
                    const SizedBox(height: 8),
                    // Gene - Nov, 19, 2026: Editable Teams alert description template field with preview and reset action.
                    _buildTeamsAlertDescriptionField(context),
                    const SizedBox(height: 8),
                    _buildTeamsWebhooksSection(context),
                    */
                    // Gene - Nov, 30, 2026: Organized SettingsDialog controls into grouped NeumorphicPanel cards for Broker, Schedule, Appearance/Scope, Alarm, and Notifications/Teams.
                    _buildBrokerUrlField(),
                    _buildSecondaryBrokerUrlField(),
                    const Text(
                      'What counts as a failure is defined under Rules (list icon in the toolbar).',
                      style: TextStyle(fontSize: 12),
                    ),
                    const SizedBox(height: 12),
                    Row(children: [
                      Expanded(child: _field(_interval, 'Poll every (seconds)')),
                      const SizedBox(width: 12),
                      Expanded(
                        child: _field(_timeout, 'Request timeout (seconds)'),
                      ),
                    ]),
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      dense: true,
                      title: const Text('Repeat alerts for ongoing failures'),
                      subtitle: const Text(
                        'Off: a failure alerts once and stays quiet until it recovers and fails again.',
                      ),
                      value: _repeatOngoing,
                      onChanged: (v) => setState(() => _repeatOngoing = v),
                    ),
                    if (_repeatOngoing)
                      _field(
                        _cooldown,
                        'Repeat after (minutes, unless a rule overrides)',
                      ),
                    // Gene - Dec, 9, 2026: place broker URL unreachable alert flag and threshold in Broker card
                    SwitchListTile(
                      key: const ValueKey('broker_unreachable_alerts_switch'),
                      contentPadding: EdgeInsets.zero,
                      dense: true,
                      title: const Text(
                        'Alert when Broker URL is unreachable or down',
                      ),
                      subtitle: const Text(
                        'Notify via Desktop, Teams, alarm sound, and tray when all configured Broker URLs fail to respond.',
                      ),
                      value: _unreachable,
                      onChanged: (v) => setState(() => _unreachable = v),
                    ),
                    if (_unreachable)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 12),
                        child: TextField(
                          key: const ValueKey('broker_unreachable_after_field'),
                          controller: _unreachableAfter,
                          keyboardType: TextInputType.number,
                          decoration: const InputDecoration(
                            labelText: 'Alert after (consecutive failed polls)',
                            helperText:
                                'Minimum 1. Triggers after this many failed polls in a row.',
                            isDense: true,
                          ),
                          onChanged: (_) => setState(() {}),
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              NeumorphicPanel(
                depth: 3.0,
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _sectionHeading(
                      context,
                      np,
                      Icons.schedule_outlined,
                      'Run Schedule',
                      _scheduleEnabled
                          ? np.accentTeal
                          : NeumorphicPalette.batterySlate,
                      glow: _scheduleEnabled,
                    ),
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      dense: true,
                      title: const Text('Run on schedule only'),
                      subtitle: const Text(
                        'When enabled, automated checks will only run during the configured days and hours window.',
                      ),
                      value: _scheduleEnabled,
                      onChanged: (v) => setState(() => _scheduleEnabled = v),
                    ),
                    if (_scheduleEnabled) ...[
                      const SizedBox(height: 4),
                      Row(
                        children: [
                          Text(
                            'Active days:',
                            style: Theme.of(context)
                                .textTheme
                                .bodySmall
                                ?.copyWith(fontWeight: FontWeight.w600),
                          ),
                          const Spacer(),
                          TextButton(
                            style: TextButton.styleFrom(
                                visualDensity: VisualDensity.compact),
                            onPressed: () =>
                                setState(() => _scheduleDays = {1, 2, 3, 4, 5}),
                            child: const Text('Weekdays'),
                          ),
                          TextButton(
                            style: TextButton.styleFrom(
                                visualDensity: VisualDensity.compact),
                            onPressed: () => setState(
                              () => _scheduleDays = {1, 2, 3, 4, 5, 6, 7},
                            ),
                            child: const Text('All days'),
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Wrap(
                        spacing: 6,
                        runSpacing: 6,
                        children: [
                          for (final (day, label) in const [
                            (1, 'Mon'),
                            (2, 'Tue'),
                            (3, 'Wed'),
                            (4, 'Thu'),
                            (5, 'Fri'),
                            (6, 'Sat'),
                            (7, 'Sun'),
                          ])
                            FilterChip(
                              label: Text(label),
                              selected: _scheduleDays.contains(day),
                              onSelected: (selected) {
                                setState(() {
                                  if (selected) {
                                    _scheduleDays.add(day);
                                  } else if (_scheduleDays.length > 1) {
                                    _scheduleDays.remove(day);
                                  }
                                });
                              },
                            ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          Expanded(
                              child: _timeField(_startTime, 'Start time (24h)')),
                          const SizedBox(width: 12),
                          Expanded(
                              child: _timeField(_endTime, 'End time (24h)')),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 12),
              NeumorphicPanel(
                depth: 3.0,
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _sectionHeading(
                      context,
                      np,
                      Icons.palette_outlined,
                      'Appearance',
                      np.accentTeal,
                    ),
                    DropdownButtonFormField<String>(
                      initialValue: _theme,
                      decoration:
                          const InputDecoration(labelText: 'Theme', isDense: true),
                      items: const [
                        DropdownMenuItem(
                            value: 'system', child: Text('Follow system')),
                        DropdownMenuItem(value: 'light', child: Text('Light')),
                        DropdownMenuItem(value: 'dark', child: Text('Dark')),
                      ],
                      onChanged: (v) => setState(() => _theme = v ?? _theme),
                    ),
                    const SizedBox(height: 14),
                    _sectionHeading(
                      context,
                      np,
                      Icons.table_rows_outlined,
                      'Page scope',
                      np.accentTeal,
                    ),
                    _field(_titleFilter,
                        'Table headings to read (comma-separated, any may match)'),
                    _field(_indexes, 'Table indexes to watch (blank = all matching)'),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              NeumorphicPanel(
                depth: 3.0,
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _sectionHeading(
                      context,
                      np,
                      Icons.volume_up_outlined,
                      'Alarm',
                      _sound
                          ? np.accentAmber
                          : NeumorphicPalette.batterySlate,
                      glow: _sound,
                    ),
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      dense: true,
                      title: const Text('Play alarm sound'),
                      subtitle: const Text(
                        'Rules choose whether they use sound; this is the master switch.',
                      ),
                      value: _sound,
                      onChanged: (v) => setState(() => _sound = v),
                    ),
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      dense: true,
                      title: const Text('Repeat until acknowledged (critical rules)'),
                      value: _alarmRepeat,
                      onChanged:
                          _sound ? (v) => setState(() => _alarmRepeat = v) : null,
                    ),
                    const SizedBox(height: 4),
                    _field(_alarmEvery, 'Repeat every (seconds)'),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              NeumorphicPanel(
                depth: 3.0,
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _sectionHeading(
                      context,
                      np,
                      Icons.notifications_active_outlined,
                      'Notifications',
                      (_desktop || _teams)
                          ? np.accentEmerald
                          : NeumorphicPalette.batterySlate,
                      glow: _desktop || _teams,
                    ),
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      dense: true,
                      title: const Text('Desktop notifications'),
                      value: _desktop,
                      onChanged: (v) => setState(() => _desktop = v),
                    ),
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      dense: true,
                      title: const Text('Post to Teams'),
                      value: _teams,
                      onChanged: (v) => setState(() => _teams = v),
                    ),
                    /*
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      dense: true,
                      title: const Text('Alert when the page is unreachable'),
                      value: _unreachable,
                      onChanged: (v) => setState(() => _unreachable = v),
                    ),
                    */
                    // Gene - Dec, 9, 2026: moved unreachable alert toggle into the Broker Monitoring & URLs panel
                    const SizedBox(height: 8),
                    _buildTeamsAlertDescriptionField(context),
                    const SizedBox(height: 12),
                    _buildTeamsWebhooksSection(context),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              // Gene - Dec, 9, 2026: all-in-one backup and restore card for settings, rules, and client URLs
              NeumorphicPanel(
                depth: 3.0,
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _sectionHeading(
                      context,
                      np,
                      Icons.import_export_outlined,
                      'Backup & Restore',
                      np.accentTeal,
                    ),
                    Text(
                      'Export or import Settings, ${widget.controller.rules.length} rule(s), '
                      'and ${widget.controller.clientMonitor.endpoints.length} client URL(s) '
                      'in one JSON file. Teams webhook URLs are omitted for security.',
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                            color:
                                Theme.of(context).colorScheme.onSurfaceVariant,
                          ),
                    ),
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 10,
                      runSpacing: 8,
                      children: [
                        NeumorphicButton(
                          key: const ValueKey('export_all_config_button'),
                          compact: true,
                          onPressed: _exportAllConfig,
                          icon: const Icon(
                            Icons.file_download_outlined,
                            size: 16,
                          ),
                          label: 'Export All',
                        ),
                        NeumorphicButton(
                          key: const ValueKey('import_all_config_button'),
                          compact: true,
                          onPressed: _importAllConfig,
                          icon: const Icon(
                            Icons.file_upload_outlined,
                            size: 16,
                          ),
                          label: 'Import All',
                        ),
                      ],
                    ),
                    if (_backupStatusMessage != null) ...[
                      const SizedBox(height: 10),
                      NeumorphicInsetWell(
                        padding: const EdgeInsets.all(10),
                        borderRadius: 10,
                        child: Text(
                          _backupStatusMessage!,
                          key: const ValueKey('backup_status_message'),
                          style:
                              Theme.of(context).textTheme.bodySmall?.copyWith(
                                    color: _backupStatusIsWarning
                                        ? np.accentAmber
                                        : Theme.of(context)
                                            .colorScheme
                                            .onSurfaceVariant,
                                    fontWeight: _backupStatusIsWarning
                                        ? FontWeight.w600
                                        : FontWeight.normal,
                                  ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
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
          /*
          onPressed: () async {
            await widget.controller.updateSettings(_build());
            if (context.mounted) Navigator.of(context).pop();
          },
          */
          /*
          // Gene - Nov, 13, 2026: Disable Save while Broker URL validation fails so invalid URLs cannot be saved.
          onPressed: _validateBrokerUrl(_url.text) != null
              ? null
              : () async {
                  await widget.controller.updateSettings(_build());
                  if (context.mounted) Navigator.of(context).pop();
                },
          */
          // Gene - Nov, 20, 2026: Disable Save when either primary or secondary Broker URL fails validation.
          onPressed: _validateBrokerUrl(_url.text) != null ||
                  _validateSecondaryBrokerUrl(_secondaryUrl.text) != null
              ? null
              : () async {
                  await widget.controller.updateSettings(_build());
                  if (context.mounted) Navigator.of(context).pop();
                },
          child: const Text('Save'),
        ),
      ],
    );
  }

  // Gene - Nov, 30, 2026: Shared carved header icon and Neumorphic section heading helpers for SettingsDialog cards.
  static Widget _carvedHeaderIcon(
    NeumorphicPalette np,
    IconData icon,
    Color color,
  ) =>
      Container(
        padding: const EdgeInsets.all(6),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [np.concaveTopLeft, np.concaveBottomRight],
          ),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: np.shadowDark.withValues(alpha: np.isDark ? 0.85 : 0.65),
            width: 0.9,
          ),
          boxShadow: [
            BoxShadow(
              color: np.shadowLight.withValues(alpha: np.isDark ? 0.35 : 0.85),
              offset: const Offset(1, 1),
              blurRadius: 1,
            ),
          ],
        ),
        child: Icon(icon, size: 18, color: color),
      );

  Widget _sectionHeading(
    BuildContext context,
    NeumorphicPalette np,
    IconData icon,
    String text,
    Color ledColor, {
    bool glow = true,
  }) =>
      Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: Row(
          children: [
            NeumorphicLed(color: ledColor, size: 8.5, glow: glow),
            const SizedBox(width: 8),
            Icon(icon, size: 17, color: np.accentTeal),
            const SizedBox(width: 7),
            Text(
              text,
              style: Theme.of(context).textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
            ),
          ],
        ),
      );

  /*
  Widget _heading(String text) => Padding(
        padding: const EdgeInsets.only(top: 4, bottom: 8),
        child: Text(text, style: Theme.of(context).textTheme.titleSmall),
      );
  */

  // Gene - Dec, 8, 2026: allow blank primary broker URL and use generic examples for public builds
  String? _validateBrokerUrl(String value) {
    final trimmed = value.trim();
    if (trimmed.isEmpty) return null;
    final uri = Uri.tryParse(trimmed);
    if (uri == null ||
        (uri.scheme != 'http' && uri.scheme != 'https') ||
        uri.host.isEmpty) {
      return 'Enter a valid http:// or https:// URL (e.g. https://broker-monitor.example.com/)';
    }
    return null;
  }

  Widget _buildBrokerUrlField() {
    final error = _validateBrokerUrl(_url.text);
    final isEmpty = _url.text.trim().isEmpty;
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: TextField(
        key: const ValueKey('broker_url_field'),
        controller: _url,
        decoration: InputDecoration(
          labelText: 'Primary Broker URL',
          hintText: 'https://broker-monitor.example.com/',
          helperText: 'URL of your UniPaaS broker monitor page',
          errorText: error,
          isDense: true,
          suffixIcon: isEmpty
              ? null
              : IconButton(
                  key: const ValueKey('reset_broker_url_button'),
                  icon: const Icon(Icons.clear, size: 20),
                  tooltip: 'Clear URL',
                  onPressed: () {
                    setState(() {
                      _url.text = Settings.defaultMonitorUrl;
                    });
                  },
                ),
        ),
        onChanged: (_) => setState(() {}),
      ),
    );
  }

  String? _validateSecondaryBrokerUrl(String value) {
    final trimmed = value.trim();
    if (trimmed.isEmpty) return null;
    final uri = Uri.tryParse(trimmed);
    if (uri == null ||
        (uri.scheme != 'http' && uri.scheme != 'https') ||
        uri.host.isEmpty) {
      return 'Enter a valid http:// or https:// URL (e.g. https://broker-backup.example.com/)';
    }
    return null;
  }

  Widget _buildSecondaryBrokerUrlField() {
    final error = _validateSecondaryBrokerUrl(_secondaryUrl.text);
    final isEmpty = _secondaryUrl.text.trim().isEmpty;
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: TextField(
        key: const ValueKey('secondary_broker_url_field'),
        controller: _secondaryUrl,
        decoration: InputDecoration(
          labelText: 'Secondary Broker URL (Fallback)',
          hintText: 'https://broker-backup.example.com/',
          helperText:
              'Optional fallback URL used automatically if primary is unreachable',
          errorText: error,
          isDense: true,
          suffixIcon: isEmpty
              ? null
              : IconButton(
                  key: const ValueKey('reset_secondary_broker_url_button'),
                  icon: const Icon(Icons.clear, size: 20),
                  tooltip: 'Clear URL',
                  onPressed: () {
                    setState(() {
                      _secondaryUrl.text = Settings.defaultSecondaryMonitorUrl;
                    });
                  },
                ),
        ),
        onChanged: (_) => setState(() {}),
      ),
    );
  }

  // Gene - Nov, 19, 2026: Sample row used to render a live preview of the Teams alert description template.
  static const _previewSampleRow = BrokerRow(
    tableIndex: 0,
    tableTitle: 'Last hour Failed requests',
    app: 'AcmeApp',
    program: 'SaveJobPortal',
    server: 'NODE-2',
    time: '13:08:54',
    elapse: 0,
    status: 'FAIL',
  );

  // Gene - Nov, 19, 2026: Field for editing the copy-pasteable Teams alert description template with reset and live preview.
  Widget _buildTeamsAlertDescriptionField(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final trimmed = _teamsAlertDescription.text.trim();
    final isDefault = trimmed == Settings.defaultTeamsAlertDescription;
    final preview =
        formatTeamsAlertDescription(_teamsAlertDescription.text, _previewSampleRow);
    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          TextField(
            key: const ValueKey('teams_alert_description_field'),
            controller: _teamsAlertDescription,
            minLines: 1,
            maxLines: 2,
            decoration: InputDecoration(
              labelText: 'Teams alert description',
              hintText: Settings.defaultTeamsAlertDescription,
              /*
              helperText:
                  'Placeholders: {appname}, {program}, {server} (leave blank to omit)',
              */
              /*
              // Gene - Nov, 24, 2026: Clarify that alert description template applies to both Broker & URL Monitor alerts and supports {url}.
              helperText:
                  'Placeholders: {appname}, {program}, {server}, {url} (Broker & URL Monitor alerts; leave blank to omit)',
              */
              // Gene - Nov, 30, 2026: Clarify Settings description is the global default that rules can override or turn off per rule.
              helperText:
                  'Default for Rules & URL Monitor (override or turn off per rule in Rules). Placeholders: {appname}, {program}, {server}, {status}, {elapse}, {url}',
              helperMaxLines: 2,
              isDense: true,
              suffixIcon: isDefault
                  ? null
                  : IconButton(
                      key: const ValueKey(
                          'reset_teams_alert_description_button'),
                      icon: const Icon(Icons.restore, size: 20),
                      tooltip: 'Reset to default',
                      onPressed: () {
                        setState(() {
                          _teamsAlertDescription.text =
                              Settings.defaultTeamsAlertDescription;
                        });
                      },
                    ),
            ),
            onChanged: (_) => setState(() {}),
          ),
          if (preview.isNotEmpty) ...[
            const SizedBox(height: 6),
            /*
            Text(
              'Preview: $preview',
              key: const ValueKey('teams_alert_description_preview'),
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: scheme.onSurfaceVariant,
                  ),
            ),
            */
            // Gene - Nov, 30, 2026: Framed live Teams description preview inside a recessed NeumorphicInsetWell.
            NeumorphicInsetWell(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
              borderRadius: 10,
              child: Text(
                'Preview: $preview',
                key: const ValueKey('teams_alert_description_preview'),
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: scheme.onSurfaceVariant,
                    ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _field(TextEditingController c, String label) => Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: TextField(
          controller: c,
          decoration: InputDecoration(labelText: label, isDense: true),
          onChanged: (_) => setState(() {}),
        ),
      );

  Widget _timeField(TextEditingController c, String label) => Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: TextField(
          controller: c,
          decoration: InputDecoration(
            labelText: label,
            isDense: true,
            hintText: '08:00',
            suffixIcon: IconButton(
              icon: const Icon(Icons.access_time, size: 20),
              tooltip: 'Select $label',
              onPressed: () async {
                final parts = c.text.split(':');
                final h = int.tryParse(parts.firstOrNull ?? '') ?? 8;
                final m = int.tryParse(parts.length > 1 ? parts[1] : '') ?? 0;
                final picked = await showTimePicker(
                  context: context,
                  initialTime:
                      TimeOfDay(hour: h.clamp(0, 23), minute: m.clamp(0, 59)),
                );
                if (picked != null) {
                  final hh = picked.hour.toString().padLeft(2, '0');
                  final mm = picked.minute.toString().padLeft(2, '0');
                  setState(() => c.text = '$hh:$mm');
                }
              },
            ),
          ),
          onChanged: (_) => setState(() {}),
        ),
      );

  Widget _buildTeamsWebhooksSection(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final isMasterOff = !_teams;

    /*
    return Card(
      elevation: 0,
      color: scheme.surfaceContainerLow,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(10),
        side: BorderSide(color: scheme.outlineVariant.withValues(alpha: 0.5)),
      ),
      child: Padding(
        padding: const EdgeInsets.all(12),
    */
    /*
    // Gene - Nov, 12, 2026: Upgraded Teams webhooks container to SkeuoPanel.
    return SkeuoPanel(
      padding: const EdgeInsets.all(12),
      child: Padding(
        padding: EdgeInsets.zero,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 8,
              runSpacing: 8,
              children: [
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.forum_outlined, size: 20),
                    const SizedBox(width: 8),
                    Text(
                      'Teams Webhooks & Chats',
                      style: Theme.of(context).textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w600,
                          ),
                    ),
                    const SizedBox(width: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
                      decoration: BoxDecoration(
                        color: scheme.surfaceContainerHighest.withValues(alpha: 0.5),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Text(
                        '${_webhooks.length}',
                        style: TextStyle(fontSize: 11, color: scheme.onSurfaceVariant),
                      ),
                    ),
                  ],
                ),
                FilledButton.tonalIcon(
                  style: FilledButton.styleFrom(
                    visualDensity: VisualDensity.compact,
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  ),
                  onPressed: () => _openWebhookDialog(),
                  icon: const Icon(Icons.add, size: 16),
                  label: const Text('Add Webhook'),
                ),
              ],
            ),
            if (isMasterOff)
              Padding(
                padding: const EdgeInsets.only(top: 6),
                child: Text(
                  'Teams notifications are disabled by the master switch above.',
                  style: TextStyle(
                    fontSize: 11,
                    fontStyle: FontStyle.italic,
                    color: scheme.error,
                  ),
                ),
              ),
            const SizedBox(height: 10),
            if (_webhooks.isEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 14),
                child: Center(
                  child: Column(
                    children: [
                      Icon(Icons.link_off, size: 32, color: scheme.outline),
                      const SizedBox(height: 6),
                      Text(
                        'No Teams webhooks added yet.',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w500,
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'Click "Add Webhook" to connect a chat or channel.',
                        style: TextStyle(fontSize: 11, color: scheme.outline),
                      ),
                    ],
                  ),
                ),
              )
            else
              for (int i = 0; i < _webhooks.length; i++) ...[
                if (i > 0) const Divider(height: 12),
                _buildWebhookItem(context, _webhooks[i], i),
              ],
          ],
        ),
      ),
    );
    */
    // Gene - Nov, 30, 2026: Styled Teams Webhooks list inside a carved NeumorphicInsetWell with NeumorphicButton and per-item NeumorphicPanel cards.
    final np = NeumorphicPalette.of(context);
    return NeumorphicInsetWell(
      padding: const EdgeInsets.all(12),
      borderRadius: 14,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 8,
            runSpacing: 8,
            children: [
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.forum_outlined, size: 19, color: np.accentTeal),
                  const SizedBox(width: 8),
                  Text(
                    'Teams Webhooks & Chats',
                    style: Theme.of(context).textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                  ),
                  const SizedBox(width: 8),
                  NeumorphicLcdDisplay(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 6, vertical: 1.5),
                    borderRadius: 6,
                    child: Text(
                      '${_webhooks.length}',
                      /*
                      style: const TextStyle(
                        fontFamily: 'monospace',
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFF5EEAD4),
                      ),
                      */
                      // Gene - Nov, 30, 2026: Switched Teams Webhooks LCD counter to JetBrains Mono and Sky-Blue LCD accent.
                      style: TextStyle(
                        fontFamily: kMonoFontFamily,
                        fontFamilyFallback: kMonoFontFallback,
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: np.lcdPrimaryAccent,
                      ),
                    ),
                  ),
                ],
              ),
              NeumorphicButton(
                compact: true,
                tone: NeumorphicButtonTone.primary,
                onPressed: () => _openWebhookDialog(),
                icon: const Icon(Icons.add),
                label: 'Add Webhook',
              ),
            ],
          ),
          if (isMasterOff)
            Padding(
              padding: const EdgeInsets.only(top: 6),
              child: Text(
                'Teams notifications are disabled by the master switch above.',
                style: TextStyle(
                  fontSize: 11,
                  fontStyle: FontStyle.italic,
                  color: np.accentRose,
                ),
              ),
            ),
          const SizedBox(height: 10),
          if (_webhooks.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 14),
              child: Center(
                child: Column(
                  children: [
                    Icon(Icons.link_off, size: 32, color: scheme.outline),
                    const SizedBox(height: 6),
                    Text(
                      'No Teams webhooks added yet.',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w500,
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Click "Add Webhook" to connect a chat or channel.',
                      style: TextStyle(fontSize: 11, color: scheme.outline),
                    ),
                  ],
                ),
              ),
            )
          else
            for (int i = 0; i < _webhooks.length; i++) ...[
              if (i > 0) const SizedBox(height: 8),
              NeumorphicPanel(
                depth: 2.0,
                borderRadius: 12,
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                child: _buildWebhookItem(context, _webhooks[i], i),
              ),
            ],
        ],
      ),
    );
  }

  Widget _buildWebhookItem(
      BuildContext context, TeamsWebhook webhook, int index) {
    final scheme = Theme.of(context).colorScheme;
    final np = NeumorphicPalette.of(context);
    final isTesting = _testingIds.contains(webhook.id);
    final testResult = _testResults[webhook.id];
    final isEnabled = webhook.isEnabled;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            /*
            // Enable / Disable switch toggle for this specific chat
            Switch.adaptive(
              key: ValueKey('webhook_switch_${webhook.id}'),
              value: isEnabled,
              onChanged: (val) {
                setState(() {
                  _webhooks[index] = webhook.copyWith(isEnabled: val);
                });
              },
            ),
            */
            // Gene - Nov, 30, 2026: Replaced Switch.adaptive with NeumorphicToggleSwitch (preserving webhook_switch_<id> ValueKey) and unified ACTIVE/PAUSED battery badges.
            NeumorphicToggleSwitch(
              key: ValueKey('webhook_switch_${webhook.id}'),
              value: isEnabled,
              onChanged: (val) {
                setState(() {
                  _webhooks[index] = webhook.copyWith(isEnabled: val);
                });
              },
            ),
            const SizedBox(width: 8),
            // Chat name & status badge
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Flexible(
                        child: Text(
                          webhook.displayName,
                          style: TextStyle(
                            fontWeight: FontWeight.w600,
                            fontSize: 13,
                            color: isEnabled
                                ? scheme.onSurface
                                : scheme.onSurface.withValues(alpha: 0.5),
                          ),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      const SizedBox(width: 6),
                      /*
                      StatusBadge(
                        label: isEnabled ? 'ACTIVE' : 'PAUSED',
                        color: isEnabled
                            ? np.accentEmerald
                            : NeumorphicPalette.batterySlate,
                        isPill: false,
                      ),
                      */
                      // Gene - Dec, 9, 2026: highlight imported webhooks whose secret URL needs re-entry
                      if (webhook.url.trim().isEmpty)
                        StatusBadge(
                          label: 'NEEDS URL',
                          color: np.accentAmber,
                          isPill: false,
                        )
                      else
                        StatusBadge(
                          label: isEnabled ? 'ACTIVE' : 'PAUSED',
                          color: isEnabled
                              ? np.accentEmerald
                              : NeumorphicPalette.batterySlate,
                          isPill: false,
                        ),
                    ],
                  ),
                  const SizedBox(height: 2),
                  /*
                  Text(
                    webhook.url,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    /*
                    style: TextStyle(
                      fontFamily: 'monospace',
                      fontSize: 11,
                      color: isEnabled
                          ? scheme.outline
                          : scheme.outline.withValues(alpha: 0.5),
                    ),
                    */
                    // Gene - Nov, 30, 2026: Use JetBrains Mono font for Teams webhook URL preview.
                    style: TextStyle(
                      fontFamily: kMonoFontFamily,
                      fontFamilyFallback: kMonoFontFallback,
                      fontSize: 11,
                      color: isEnabled
                          ? scheme.outline
                          : scheme.outline.withValues(alpha: 0.5),
                    ),
                  ),
                  */
                  // Gene - Dec, 9, 2026: show clear prompt when webhook URL is empty after import
                  Text(
                    webhook.url.trim().isEmpty
                        ? 'Webhook URL not set - click edit to add'
                        : webhook.url,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontFamily:
                          webhook.url.trim().isEmpty ? null : kMonoFontFamily,
                      fontFamilyFallback: webhook.url.trim().isEmpty
                          ? null
                          : kMonoFontFallback,
                      fontSize: 11,
                      color: webhook.url.trim().isEmpty
                          ? np.accentAmber
                          : (isEnabled
                              ? scheme.outline
                              : scheme.outline.withValues(alpha: 0.5)),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            // Actions: Test, Edit, Delete
            IconButton(
              visualDensity: VisualDensity.compact,
              icon: isTesting
                  ? const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.send_outlined, size: 18),
              tooltip: 'Send test card to this chat',
              onPressed: isTesting || webhook.url.trim().isEmpty
                  ? null
                  : () => _testWebhook(webhook),
            ),
            IconButton(
              visualDensity: VisualDensity.compact,
              icon: const Icon(Icons.edit_outlined, size: 18),
              tooltip: 'Edit webhook',
              onPressed: () =>
                  _openWebhookDialog(existing: webhook, index: index),
            ),
            IconButton(
              visualDensity: VisualDensity.compact,
              icon: Icon(Icons.delete_outline, size: 18, color: scheme.error),
              tooltip: 'Delete webhook',
              onPressed: () {
                setState(() {
                  _webhooks.removeAt(index);
                  _testResults.remove(webhook.id);
                  _testingIds.remove(webhook.id);
                });
              },
            ),
          ],
        ),
        if (testResult != null)
          Padding(
            padding: const EdgeInsets.only(left: 48, top: 4),
            child: Text(
              testResult,
              style: TextStyle(
                fontSize: 11,
                color: testResult.startsWith('Sent')
                    ? Colors.green
                    : scheme.error,
              ),
            ),
          ),
      ],
    );
  }
}

class _WebhookEditDialog extends StatefulWidget {
  final TeamsWebhook? existing;
  final MonitorController controller;
  // Gene - Nov, 19, 2026: Optional descriptionTemplate passed from SettingsDialog for live test previews.
  final String? descriptionTemplate;

  const _WebhookEditDialog({
    this.existing,
    required this.controller,
    this.descriptionTemplate,
  });

  @override
  State<_WebhookEditDialog> createState() => _WebhookEditDialogState();
}

class _WebhookEditDialogState extends State<_WebhookEditDialog> {
  late final TextEditingController _nameCtrl;
  late final TextEditingController _urlCtrl;
  late bool _isEnabled;
  String? _dialogTestResult;
  bool _dialogTesting = false;

  @override
  void initState() {
    super.initState();
    _nameCtrl = TextEditingController(text: widget.existing?.name ?? '');
    _urlCtrl = TextEditingController(text: widget.existing?.url ?? '');
    _isEnabled = widget.existing?.isEnabled ?? true;
    _urlCtrl.addListener(_onUrlChanged);
  }

  void _onUrlChanged() {
    setState(() {});
  }

  @override
  void dispose() {
    _urlCtrl.removeListener(_onUrlChanged);
    _nameCtrl.dispose();
    _urlCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final isFormValid = _urlCtrl.text.trim().isNotEmpty;
    final isEditing = widget.existing != null;

    return AlertDialog(
      title: Row(
        children: [
          Icon(
            isEditing ? Icons.edit_outlined : Icons.add_link,
            size: 24,
          ),
          const SizedBox(width: 8),
          Text(isEditing ? 'Edit Teams Webhook' : 'Add Teams Webhook'),
        ],
      ),
      content: SizedBox(
        width: 480,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              TextField(
                controller: _nameCtrl,
                decoration: const InputDecoration(
                  labelText: 'Chat or Channel Name',
                  hintText: 'e.g. Operations, Dev Alerts, Management',
                  isDense: true,
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _urlCtrl,
                minLines: 2,
                maxLines: 4,
                /*
                style: const TextStyle(fontFamily: 'monospace', fontSize: 12),
                */
                // Gene - Nov, 30, 2026: Use JetBrains Mono font for Teams webhook URL input.
                style: const TextStyle(
                  fontFamily: kMonoFontFamily,
                  fontFamilyFallback: kMonoFontFallback,
                  fontSize: 12,
                ),
                decoration: const InputDecoration(
                  labelText: 'Webhook URL',
                  hintText: 'https://...',
                  isDense: true,
                ),
              ),
              const SizedBox(height: 8),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Enable alerts for this chat'),
                subtitle: const Text('Turn on to send notifications to this chat'),
                value: _isEnabled,
                onChanged: (v) => setState(() => _isEnabled = v),
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  FilledButton.tonal(
                    onPressed: (!isFormValid || _dialogTesting)
                        ? null
                        : () async {
                            setState(() {
                              _dialogTesting = true;
                              _dialogTestResult = null;
                            });
                            /*
                            final res = await widget.controller
                                .testTeams(_urlCtrl.text.trim());
                            */
                            // Gene - Nov, 19, 2026: Forward unsaved descriptionTemplate when testing from the webhook dialog.
                            final res = await widget.controller.testTeams(
                              _urlCtrl.text.trim(),
                              descriptionTemplate: widget.descriptionTemplate,
                            );
                            if (mounted) {
                              setState(() {
                                _dialogTesting = false;
                                _dialogTestResult = res;
                              });
                            }
                          },
                    child: Text(_dialogTesting ? 'Testing...' : 'Test Webhook'),
                  ),
                  const SizedBox(width: 12),
                  if (_dialogTestResult != null)
                    Expanded(
                      child: Text(
                        _dialogTestResult!,
                        style: TextStyle(
                          fontSize: 12,
                          color: _dialogTestResult!.startsWith('Sent')
                              ? Colors.green
                              : scheme.error,
                        ),
                      ),
                    ),
                ],
              ),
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
          onPressed: isFormValid
              ? () {
                  Navigator.of(context).pop(TeamsWebhook(
                    id: widget.existing?.id ?? TeamsWebhook.newId(),
                    name: _nameCtrl.text.trim(),
                    url: _urlCtrl.text.trim(),
                    isEnabled: _isEnabled,
                  ));
                }
              : null,
          child: Text(isEditing ? 'Save' : 'Add'),
        ),
      ],
    );
  }
}


