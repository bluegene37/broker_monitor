import 'package:flutter/material.dart';

import '../models/broker_row.dart';
// Gene - Nov, 24, 2026: Imported ClientEndpoint to preview matched App base URLs in RuleEditorDialog.
import '../models/client_endpoint.dart';
// Gene - Nov, 30, 2026: Imported Settings and teams_notifier for per-rule Teams alert description fallback and live preview.
import '../models/settings.dart';
import '../monitor_controller.dart';
import '../notify/teams_notifier.dart';
import '../rules/rule.dart';
// Gene - Nov, 24, 2026: Imported RuleEvaluator to detect live-poll 0-match status conditions.
import '../rules/rule_evaluator.dart';
// Gene - Nov, 30, 2026: Imported Neumorphic widgets for grouped RuleEditorDialog cards, carved headers, and battery status LEDs.
import 'neumorphic_widgets.dart';

/// Edits one rule. Pops the edited [Rule] on Save, null on Cancel.
class RuleEditorDialog extends StatefulWidget {
  const RuleEditorDialog({
    required this.rule,
    required this.controller,
    this.isNew = false,
    super.key,
  });

  final Rule rule;
  final MonitorController controller;
  final bool isNew;

  @override
  State<RuleEditorDialog> createState() => _RuleEditorDialogState();
}

class _ConditionDraft {
  _ConditionDraft(Condition c)
      : field = c.field,
        op = c.op,
        value = TextEditingController(text: c.value);

  RuleField field;
  ConditionOp op;
  final TextEditingController value;

  Condition build() => Condition(field: field, op: op, value: value.text);
}

class _RuleEditorDialogState extends State<RuleEditorDialog> {
  late final _name = TextEditingController(text: widget.rule.name);
  late final _cooldown = TextEditingController(
    text: widget.rule.cooldownMinutes?.toString() ?? '',
  );
  late RuleKind _kind = widget.rule.kind;
  late Severity _severity = widget.rule.severity;
  late bool _desktop = widget.rule.desktop;
  late bool _sound = widget.rule.sound;
  late bool _teams = widget.rule.teams;
  // Gene - Nov, 30, 2026: Fallback sample row for previewing Teams alert description when no poll/matched rows exist yet.
  static const _previewSampleRow = BrokerRow(
    tableIndex: 0,
    tableTitle: 'Last hour Failed requests',
    app: 'ProPest',
    program: 'SaveJobPortal',
    server: 'WEB2',
    time: '13:08:54',
    elapse: 0,
    status: 'FAIL',
  );

  // Gene - Nov, 24, 2026: State for per-rule Client Base URL down verification toggle and multi-check interval inputs.
  late bool _checkClientUrlDown = widget.rule.checkClientUrlDown;
  late final _clientUrlCheckCount = TextEditingController(
    text: '${widget.rule.clientUrlCheckCount}',
  );
  late final _clientUrlCheckInterval = TextEditingController(
    text: '${widget.rule.clientUrlCheckIntervalSeconds}',
  );
  // Gene - Nov, 30, 2026: State for per-rule Teams alert description on/off toggle and custom template controller.
  late bool _teamsAlertDescriptionEnabled =
      widget.rule.teamsAlertDescriptionEnabled;
  late final _teamsAlertDescription = TextEditingController(
    text: widget.rule.teamsAlertDescription ?? '',
  );
  late final List<_ConditionDraft> _conditions = [
    for (final c in widget.rule.conditions) _ConditionDraft(c),
  ];

  @override
  void dispose() {
    _name.dispose();
    _cooldown.dispose();
    _clientUrlCheckCount.dispose();
    _clientUrlCheckInterval.dispose();
    // Gene - Nov, 30, 2026: Dispose per-rule Teams alert description controller.
    _teamsAlertDescription.dispose();
    for (final c in _conditions) {
      c.value.dispose();
    }
    super.dispose();
  }

  /*
  Rule _draft() => widget.rule.copyWith(
        name: _name.text.trim(),
        kind: _kind,
        severity: _severity,
        desktop: _desktop,
        sound: _sound,
        teams: _teams,
        conditions: [for (final c in _conditions) c.build()],
        cooldownMinutes: () {
          final v = int.tryParse(_cooldown.text.trim());
          return v == null || v < 1 ? null : v;
        },
      );
  */
  /*
  // Gene - Nov, 24, 2026: Persist checkClientUrlDown in _draft() for alert rules (always false for ignore rules).
  Rule _draft() => widget.rule.copyWith(
        name: _name.text.trim(),
        kind: _kind,
        severity: _severity,
        desktop: _desktop,
        sound: _sound,
        teams: _teams,
        conditions: [for (final c in _conditions) c.build()],
        cooldownMinutes: () {
          final v = int.tryParse(_cooldown.text.trim());
          return v == null || v < 1 ? null : v;
        },
        checkClientUrlDown:
            _kind == RuleKind.alert ? _checkClientUrlDown : false,
      );
  */
  /*
  // Gene - Nov, 24, 2026: Persist clientUrlCheckCount and clientUrlCheckIntervalSeconds alongside checkClientUrlDown in _draft().
  Rule _draft() {
    final isGatedAlert = _kind == RuleKind.alert && _checkClientUrlDown;
    final rawCount = int.tryParse(_clientUrlCheckCount.text.trim());
    final rawInterval = int.tryParse(_clientUrlCheckInterval.text.trim());
    return widget.rule.copyWith(
      name: _name.text.trim(),
      kind: _kind,
      severity: _severity,
      desktop: _desktop,
      sound: _sound,
      teams: _teams,
      conditions: [for (final c in _conditions) c.build()],
      cooldownMinutes: () {
        final v = int.tryParse(_cooldown.text.trim());
        return v == null || v < 1 ? null : v;
      },
      checkClientUrlDown: isGatedAlert,
      clientUrlCheckCount:
          isGatedAlert ? (rawCount ?? 0) : widget.rule.clientUrlCheckCount,
      clientUrlCheckIntervalSeconds: isGatedAlert && (rawCount ?? 0) > 1
          ? (rawInterval ?? 0)
          : (rawInterval != null && rawInterval >= 1
              ? rawInterval
              : widget.rule.clientUrlCheckIntervalSeconds),
    );
  }
  */
  // Gene - Nov, 30, 2026: Persist per-rule teamsAlertDescriptionEnabled and trimmed teamsAlertDescription in _draft().
  Rule _draft() {
    final isGatedAlert = _kind == RuleKind.alert && _checkClientUrlDown;
    final rawCount = int.tryParse(_clientUrlCheckCount.text.trim());
    final rawInterval = int.tryParse(_clientUrlCheckInterval.text.trim());
    final trimmedDesc = _teamsAlertDescription.text.trim();
    return widget.rule.copyWith(
      name: _name.text.trim(),
      kind: _kind,
      severity: _severity,
      desktop: _desktop,
      sound: _sound,
      teams: _teams,
      conditions: [for (final c in _conditions) c.build()],
      cooldownMinutes: () {
        final v = int.tryParse(_cooldown.text.trim());
        return v == null || v < 1 ? null : v;
      },
      checkClientUrlDown: isGatedAlert,
      clientUrlCheckCount:
          isGatedAlert ? (rawCount ?? 0) : widget.rule.clientUrlCheckCount,
      clientUrlCheckIntervalSeconds: isGatedAlert && (rawCount ?? 0) > 1
          ? (rawInterval ?? 0)
          : (rawInterval != null && rawInterval >= 1
              ? rawInterval
              : widget.rule.clientUrlCheckIntervalSeconds),
      teamsAlertDescriptionEnabled: _teamsAlertDescriptionEnabled,
      teamsAlertDescription: () => trimmedDesc.isEmpty ? null : trimmedDesc,
    );
  }

  void _addCondition() => setState(() {
        _conditions.add(_ConditionDraft(
          const Condition(
            field: RuleField.elapse,
            op: ConditionOp.lessOrEqual,
            value: '1',
          ),
        ));
      });

  @override
  Widget build(BuildContext context) {
    final draft = _draft();
    final error = draft.validationError;
    final isAlert = _kind == RuleKind.alert;
    final sample = widget.controller.previewRows ?? widget.controller.allRows;
    final matched = error == null
        ? widget.controller.rowsMatching(draft)
        : const <BrokerRow>[];
    final source = widget.controller.previewName ?? 'the last poll';
    final titleStyle = Theme.of(context).textTheme.titleSmall;
    // Gene - Nov, 30, 2026: Styled RuleEditorDialog header with live battery severity LED and grouped Rule Identity inside a NeumorphicPanel.
    final np = NeumorphicPalette.of(context);
    final ruleAccentColor = _kind == RuleKind.ignore
        ? const Color(0xFF8B5CF6)
        : switch (_severity) {
            Severity.critical => np.accentRose,
            Severity.warning => np.accentAmber,
            Severity.info => np.accentTeal,
          };

    /*
    return AlertDialog(
      title: Text(widget.isNew ? 'New rule' : 'Edit rule'),
      content: SizedBox(
        width: 680,
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              TextField(
                controller: _name,
                decoration: const InputDecoration(labelText: 'Rule name', isDense: true),
                onChanged: (_) => setState(() {}),
              ),
              const SizedBox(height: 12),
    */
    return AlertDialog(
      title: Row(
        children: [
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
            child: Icon(Icons.rule_outlined, size: 18, color: ruleAccentColor),
          ),
          const SizedBox(width: 10),
          Expanded(child: Text(widget.isNew ? 'New rule' : 'Edit rule')),
          NeumorphicLed(color: ruleAccentColor, size: 10),
        ],
      ),
      content: SizedBox(
        width: 680,
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              NeumorphicPanel(
                depth: 3.0,
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    TextField(
                      controller: _name,
                      decoration: const InputDecoration(
                        labelText: 'Rule name',
                        isDense: true,
                      ),
                      onChanged: (_) => setState(() {}),
                    ),
                    const SizedBox(height: 12),
              /*
              Row(children: [
                Expanded(
                  child: DropdownButtonFormField<RuleKind>(
                    initialValue: _kind,
                    decoration: const InputDecoration(labelText: 'Kind', isDense: true),
                    items: const [
                      DropdownMenuItem(value: RuleKind.alert, child: Text('Alert when matched')),
                      DropdownMenuItem(value: RuleKind.ignore, child: Text('Ignore matched rows')),
                    ],
                    onChanged: (v) => setState(() => _kind = v ?? _kind),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: DropdownButtonFormField<Severity>(
                    initialValue: _severity,
                    decoration: const InputDecoration(labelText: 'Severity', isDense: true),
                    items: [
                      for (final s in Severity.values)
                        DropdownMenuItem(value: s, child: Text(s.name)),
                    ],
                    onChanged: isAlert
                        ? (v) => setState(() => _severity = v ?? _severity)
                        : null,
                  ),
                ),
              ]),
              */
              // Gene - Nov, 24, 2026: Enable isExpanded on Kind and Severity dropdowns to avoid RenderFlex horizontal overflow in narrow/default themes.
              Row(children: [
                Expanded(
                  child: DropdownButtonFormField<RuleKind>(
                    initialValue: _kind,
                    isExpanded: true,
                    decoration: const InputDecoration(labelText: 'Kind', isDense: true),
                    items: const [
                      DropdownMenuItem(value: RuleKind.alert, child: Text('Alert when matched')),
                      DropdownMenuItem(value: RuleKind.ignore, child: Text('Ignore matched rows')),
                    ],
                    onChanged: (v) => setState(() => _kind = v ?? _kind),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: DropdownButtonFormField<Severity>(
                    initialValue: _severity,
                    isExpanded: true,
                    decoration: const InputDecoration(labelText: 'Severity', isDense: true),
                    items: [
                      for (final s in Severity.values)
                        DropdownMenuItem(value: s, child: Text(s.name)),
                    ],
                    onChanged: isAlert
                        ? (v) => setState(() => _severity = v ?? _severity)
                        : null,
                  ),
                ),
              ]),
              /*
              const SizedBox(height: 16),
              Text('Conditions (all must match)', style: titleStyle),
              const SizedBox(height: 4),
              if (_conditions.isEmpty)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 8),
                  child: Text('No conditions: this rule matches every row.'),
                ),
              */
              // Gene - Nov, 30, 2026: Closed Rule Identity card and opened Conditions NeumorphicPanel card.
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
                    Row(
                      children: [
                        Icon(
                          Icons.filter_alt_outlined,
                          size: 17,
                          color: np.accentTeal,
                        ),
                        const SizedBox(width: 7),
                        Text('Conditions (all must match)', style: titleStyle),
                      ],
                    ),
                    const SizedBox(height: 8),
                    if (_conditions.isEmpty)
                      const Padding(
                        padding: EdgeInsets.symmetric(vertical: 8),
                        child: Text('No conditions: this rule matches every row.'),
                      ),
              /*
              for (var i = 0; i < _conditions.length; i++) _conditionRow(i),
              */
              // Gene - Nov, 24, 2026: Pass live sample rows to _conditionRow for inline warnings and observed status hints.
              for (var i = 0; i < _conditions.length; i++) _conditionRow(i, sample),
              TextButton.icon(
                onPressed: _addCondition,
                icon: const Icon(Icons.add),
                label: const Text('Add condition'),
              ),
              /*
              const Divider(height: 24),
              if (isAlert) ...[
                // Gene - Nov, 24, 2026: Added Final verification toggle for checking the matched App's Client Base URL before alerting.
                Text('Final verification', style: titleStyle),
                SwitchListTile(
                  key: const ValueKey('rule_check_client_url_toggle'),
                  contentPadding: EdgeInsets.zero,
                  dense: true,
                  title: const Text('Check client base URL is down before alerting'),
                  subtitle: const Text(
                    "After broker conditions match, test the App's URL from Client URLs. "
                    'Suppress alert if OK (busy); send alert only if down.',
                  ),
                  value: _checkClientUrlDown,
                  onChanged: (v) => setState(() => _checkClientUrlDown = v),
                ),
                // Gene - Nov, 24, 2026: Added configurable check count and interval fields for follow-up Client Base URL checks.
                if (_checkClientUrlDown) ...[
                  const SizedBox(height: 8),
                  Row(children: [
                    Expanded(
                      child: TextField(
                        key: const ValueKey('rule_client_url_check_count'),
                        controller: _clientUrlCheckCount,
                        decoration: const InputDecoration(
                          labelText: 'Checks (1-20)',
                          hintText: 'e.g. 5',
                          isDense: true,
                        ),
                        onChanged: (_) => setState(() {}),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: TextField(
                        key: const ValueKey('rule_client_url_check_interval'),
                        controller: _clientUrlCheckInterval,
                        enabled: (int.tryParse(_clientUrlCheckCount.text.trim()) ?? 0) > 1,
                        decoration: const InputDecoration(
                          labelText: 'Interval (seconds)',
                          hintText: 'e.g. 60',
                          isDense: true,
                        ),
                        onChanged: (_) => setState(() {}),
                      ),
                    ),
                  ]),
                  const SizedBox(height: 6),
                  Text(
                    _clientUrlWatchHint(
                      draft.clientUrlCheckCount,
                      draft.clientUrlCheckIntervalSeconds,
                    ),
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: Theme.of(context).colorScheme.onSurfaceVariant,
                        ),
                  ),
                ],
                const Divider(height: 24),
                Text('Actions', style: titleStyle),
                Row(children: [
                  _check('Desktop notification', _desktop, (v) => _desktop = v),
                  _check('Sound', _sound, (v) => _sound = v),
                  _check('Teams', _teams, (v) => _teams = v),
                ]),
                TextField(
                  controller: _cooldown,
                  decoration: const InputDecoration(
                    labelText: 'Repeat alert after (minutes, blank = global setting)',
                    isDense: true,
                  ),
                  onChanged: (_) => setState(() {}),
                ),
                // Gene - Nov, 30, 2026: Added per-rule Teams alert description ON/OFF toggle, editable template, and live preview.
                ..._buildTeamsAlertDescriptionSection(
                  context,
                  draft,
                  matched,
                  sample,
                ),
                const Divider(height: 24),
              ],
              Text('Test against $source', style: titleStyle),
              const SizedBox(height: 4),
              if (error != null)
                Text(error, style: TextStyle(color: Theme.of(context).colorScheme.error))
              else if (sample.isEmpty)
                const Text('Nothing to test yet: poll once or open a preview file.')
              else ...[
                Text('Matches ${matched.length} of ${sample.length} rows.'),
              */
              // Gene - Nov, 30, 2026: Closed Conditions card and grouped Final verification, Actions/Teams description, and Test preview inside NeumorphicPanel cards.
                  ],
                ),
              ),
              const SizedBox(height: 12),
              if (isAlert) ...[
                NeumorphicPanel(
                  depth: 3.0,
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          NeumorphicLed(
                            color: _checkClientUrlDown
                                ? np.accentTeal
                                : NeumorphicPalette.batterySlate,
                            size: 8.5,
                            glow: _checkClientUrlDown,
                          ),
                          const SizedBox(width: 8),
                          Icon(
                            Icons.language_outlined,
                            size: 17,
                            color: np.accentTeal,
                          ),
                          const SizedBox(width: 7),
                          Text('Final verification', style: titleStyle),
                        ],
                      ),
                      SwitchListTile(
                        key: const ValueKey('rule_check_client_url_toggle'),
                        contentPadding: EdgeInsets.zero,
                        dense: true,
                        title: const Text(
                            'Check client base URL is down before alerting'),
                        subtitle: const Text(
                          "After broker conditions match, test the App's URL from Client URLs. "
                          'Suppress alert if OK (busy); send alert only if down.',
                        ),
                        value: _checkClientUrlDown,
                        onChanged: (v) =>
                            setState(() => _checkClientUrlDown = v),
                      ),
                      if (_checkClientUrlDown) ...[
                        const SizedBox(height: 8),
                        Row(children: [
                          Expanded(
                            child: TextField(
                              key: const ValueKey('rule_client_url_check_count'),
                              controller: _clientUrlCheckCount,
                              decoration: const InputDecoration(
                                labelText: 'Checks (1-20)',
                                hintText: 'e.g. 5',
                                isDense: true,
                              ),
                              onChanged: (_) => setState(() {}),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: TextField(
                              key: const ValueKey(
                                  'rule_client_url_check_interval'),
                              controller: _clientUrlCheckInterval,
                              enabled: (int.tryParse(
                                          _clientUrlCheckCount.text.trim()) ??
                                      0) >
                                  1,
                              decoration: const InputDecoration(
                                labelText: 'Interval (seconds)',
                                hintText: 'e.g. 60',
                                isDense: true,
                              ),
                              onChanged: (_) => setState(() {}),
                            ),
                          ),
                        ]),
                        const SizedBox(height: 6),
                        Text(
                          _clientUrlWatchHint(
                            draft.clientUrlCheckCount,
                            draft.clientUrlCheckIntervalSeconds,
                          ),
                          style:
                              Theme.of(context).textTheme.bodySmall?.copyWith(
                                    color: Theme.of(context)
                                        .colorScheme
                                        .onSurfaceVariant,
                                  ),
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
                      Row(
                        children: [
                          Icon(
                            Icons.notifications_active_outlined,
                            size: 17,
                            color: np.accentTeal,
                          ),
                          const SizedBox(width: 7),
                          Text('Actions', style: titleStyle),
                        ],
                      ),
                      Row(children: [
                        _check('Desktop notification', _desktop,
                            (v) => _desktop = v),
                        _check('Sound', _sound, (v) => _sound = v),
                        _check('Teams', _teams, (v) => _teams = v),
                      ]),
                      TextField(
                        controller: _cooldown,
                        decoration: const InputDecoration(
                          labelText:
                              'Repeat alert after (minutes, blank = global setting)',
                          isDense: true,
                        ),
                        onChanged: (_) => setState(() {}),
                      ),
                      ..._buildTeamsAlertDescriptionSection(
                        context,
                        draft,
                        matched,
                        sample,
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
              ],
              NeumorphicPanel(
                depth: 3.0,
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        NeumorphicLed(
                          color: error != null
                              ? np.accentRose
                              : (matched.isNotEmpty
                                  ? np.accentAmber
                                  : np.accentEmerald),
                          size: 8.5,
                        ),
                        const SizedBox(width: 8),
                        Icon(
                          Icons.science_outlined,
                          size: 17,
                          color: np.accentTeal,
                        ),
                        const SizedBox(width: 7),
                        Text('Test against $source', style: titleStyle),
                      ],
                    ),
                    const SizedBox(height: 8),
                    NeumorphicInsetWell(
                      padding: const EdgeInsets.all(10),
                      borderRadius: 12,
                      child: SizedBox(
                        width: double.infinity,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            if (error != null)
                              Text(
                                error,
                                style: TextStyle(color: np.accentRose),
                              )
                            else if (sample.isEmpty)
                              const Text(
                                'Nothing to test yet: poll once or open a preview file.',
                              )
                            else ...[
                              Text(
                                'Matches ${matched.length} of ${sample.length} rows.',
                              ),
                for (final r in matched.take(20))
                  Text(
                    /*
                    '  ${r.program} on ${r.server}  (${r.tableTitle}, elapse ${r.elapse ?? '?'}, ${r.status})',
                    */
                    // Gene - Nov, 19, 2026: Display occurrence multiplier (e.g. x6) in RuleEditorDialog test preview when duplicate rows exist.
                    '  ${r.program} on ${r.server}  (${r.tableTitle}, elapse ${r.elapse ?? '?'}, ${r.status}${r.occurrences > 1 ? ', x${r.occurrences}' : ''})',
                    /*
                    style: const TextStyle(fontFamily: 'monospace', fontSize: 12),
                    */
                    // Gene - Nov, 30, 2026: Use bundled JetBrains Mono font in RuleEditorDialog match preview.
                    style: const TextStyle(
                      fontFamily: kMonoFontFamily,
                      fontFamilyFallback: kMonoFontFallback,
                      fontSize: 12,
                    ),
                  ),
                if (matched.length > 20) Text('  ... and ${matched.length - 20} more'),
                // Gene - Nov, 24, 2026: Zero-network preview of Client URL mappings and last-known statuses when Final verification is enabled.
                if (isAlert && _checkClientUrlDown && matched.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  Text(
                    'Base URL verification targets (live check runs on poll):',
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          fontWeight: FontWeight.w600,
                        ),
                  ),
                  ..._buildBaseUrlPreviewLines(matched),
                ],
              ],
                          ],
                        ),
                      ),
                    ),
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
          onPressed: error == null ? () => Navigator.of(context).pop(draft) : null,
          child: const Text('Save'),
        ),
      ],
    );
  }

  // Gene - Nov, 30, 2026: Build per-rule Teams alert description toggle, editable template field, and live preview.
  List<Widget> _buildTeamsAlertDescriptionSection(
    BuildContext context,
    Rule draft,
    List<BrokerRow> matched,
    List<BrokerRow> sample,
  ) {
    final scheme = Theme.of(context).colorScheme;
    final globalTemplate =
        widget.controller.settings.teamsAlertDescription.trim();
    final customTemplate = _teamsAlertDescription.text.trim();
    final previewRow = matched.isNotEmpty
        ? matched.first
        : (sample.isNotEmpty ? sample.first : _previewSampleRow);
    final effectiveTemplate = draft.resolveTeamsAlertDescription(globalTemplate);

    return [
      const SizedBox(height: 8),
      SwitchListTile(
        key: const ValueKey('rule_teams_alert_description_toggle'),
        contentPadding: EdgeInsets.zero,
        dense: true,
        title: const Text('Teams alert description'),
        subtitle: Text(
          _teams
              ? 'Include copy-paste message and "Copy message" button on Teams alerts.'
              : 'Teams alerts are currently off for this rule.',
        ),
        value: _teamsAlertDescriptionEnabled,
        onChanged: (v) => setState(() => _teamsAlertDescriptionEnabled = v),
      ),
      if (_teamsAlertDescriptionEnabled) ...[
        const SizedBox(height: 8),
        TextField(
          key: const ValueKey('rule_teams_alert_description_field'),
          controller: _teamsAlertDescription,
          minLines: 1,
          maxLines: 2,
          decoration: InputDecoration(
            labelText: 'Teams alert description (blank = global default)',
            hintText: globalTemplate.isNotEmpty
                ? globalTemplate
                : Settings.defaultTeamsAlertDescription,
            helperText:
                'Placeholders: {appname}, {program}, {server}, {status}, {elapse}, {table}',
            helperMaxLines: 2,
            isDense: true,
            suffixIcon: customTemplate.isNotEmpty
                ? IconButton(
                    key: const ValueKey(
                        'rule_reset_teams_alert_description_button'),
                    icon: const Icon(Icons.restore, size: 20),
                    tooltip: 'Reset to global default',
                    onPressed: () =>
                        setState(() => _teamsAlertDescription.clear()),
                  )
                : (globalTemplate.isNotEmpty
                    ? IconButton(
                        key: const ValueKey(
                            'rule_copy_default_teams_alert_description_button'),
                        icon: const Icon(Icons.edit_outlined, size: 20),
                        tooltip: 'Load global default to edit',
                        onPressed: () => setState(
                          () => _teamsAlertDescription.text = globalTemplate,
                        ),
                      )
                    : null),
          ),
          onChanged: (_) => setState(() {}),
        ),
        const SizedBox(height: 6),
        /*
        if (effectiveTemplate.isNotEmpty)
          Text(
            customTemplate.isEmpty
                ? 'Preview (global default): ${formatTeamsAlertDescription(effectiveTemplate, previewRow)}'
                : 'Preview: ${formatTeamsAlertDescription(effectiveTemplate, previewRow)}',
            key: const ValueKey('rule_teams_alert_description_preview'),
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: scheme.onSurfaceVariant,
                ),
          )
        else
          Text(
            'Global default is blank — enter a custom description above or set one in Settings.',
            key: const ValueKey('rule_teams_alert_description_preview'),
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: scheme.onSurfaceVariant,
                ),
          ),
        */
        // Gene - Nov, 30, 2026: Framed per-rule Teams alert description preview inside a recessed NeumorphicInsetWell.
        NeumorphicInsetWell(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
          borderRadius: 10,
          child: SizedBox(
            width: double.infinity,
            child: effectiveTemplate.isNotEmpty
                ? Text(
                    customTemplate.isEmpty
                        ? 'Preview (global default): ${formatTeamsAlertDescription(effectiveTemplate, previewRow)}'
                        : 'Preview: ${formatTeamsAlertDescription(effectiveTemplate, previewRow)}',
                    key: const ValueKey('rule_teams_alert_description_preview'),
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: scheme.onSurfaceVariant,
                        ),
                  )
                : Text(
                    'Global default is blank — enter a custom description above or set one in Settings.',
                    key: const ValueKey('rule_teams_alert_description_preview'),
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: scheme.onSurfaceVariant,
                        ),
                  ),
          ),
        ),
      ],
    ];
  }

  // Gene - Nov, 24, 2026: Explanatory window summary for multi-check Client Base URL verification.
  static String _clientUrlWatchHint(int count, int intervalSeconds) {
    if (count == 1) {
      return 'Checks once immediately after broker conditions match.';
    }
    if (count < 1 || count > 20 || intervalSeconds < 1) {
      return 'Enter 1-20 checks and an interval of at least 1 second.';
    }
    final totalSeconds = (count - 1) * intervalSeconds;
    final windowLabel = totalSeconds >= 60 && totalSeconds % 60 == 0
        ? '${totalSeconds ~/ 60}m'
        : '${totalSeconds}s';
    return 'Checks immediately (1/$count), then re-checks every ${intervalSeconds}s '
        'up to $count times (~$windowLabel window). Alerts as soon as URL fails.';
  }

  // Gene - Nov, 24, 2026: Build deduplicated Client URL preview lines for matched Apps without performing network requests.
  List<Widget> _buildBaseUrlPreviewLines(List<BrokerRow> matched) {
    final endpoints = widget.controller.clientMonitor.endpoints;
    final latestResults = widget.controller.clientMonitor.latestResults;
    final seenApps = <String>{};
    final lines = <Widget>[];
    for (final row in matched) {
      final appName = row.app.trim();
      final key = appName.toLowerCase();
      if (!seenApps.add(key)) continue;
      final displayApp = appName.isEmpty ? '(blank App)' : appName;
      final endpoint = ClientEndpoint.matchForApp(appName, endpoints);
      final String line;
      if (endpoint == null) {
        /*
        line = '  $displayApp -> no matching URL in Client URLs (will alert on broker rule)';
        */
        // Gene - Dec, 2, 2026: Hint that unmapped broker App names can be linked via aliases in Client URLs.
        line = '  $displayApp -> no matching URL in Client URLs (add an alias in Client URLs, or will alert on broker rule)';
      } else {
        final last = latestResults[endpoint.url];
        final statusHint = last == null
            ? 'will verify live on poll'
            : last.isUp
                ? 'last check: UP HTTP ${last.statusCode ?? 200} — would suppress'
                : 'last check: DOWN (${last.error ?? 'error'}) — would alert';
        line = '  $displayApp -> ${endpoint.url} ($statusHint)';
      }
      lines.add(
        Text(
          line,
          /*
          style: const TextStyle(fontFamily: 'monospace', fontSize: 12),
          */
          // Gene - Nov, 30, 2026: Use JetBrains Mono font in base URL verification preview lines.
          style: const TextStyle(
            fontFamily: kMonoFontFamily,
            fontFamilyFallback: kMonoFontFallback,
            fontSize: 12,
          ),
        ),
      );
      if (lines.length >= 10) break;
    }
    return lines;
  }

  Widget _check(String label, bool value, void Function(bool) set) => Expanded(
        child: CheckboxListTile(
          contentPadding: EdgeInsets.zero,
          dense: true,
          controlAffinity: ListTileControlAffinity.leading,
          title: Text(label),
          value: value,
          onChanged: (v) => setState(() => set(v ?? false)),
        ),
      );

  /*
  Widget _conditionRow(int i) {
    final c = _conditions[i];
    final needsValue = c.op != ConditionOp.isEmpty;
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(children: [
        SizedBox(
          /*
          width: 130,
          */
          // Gene - Nov, 19, 2026: Widened field dropdown to fit "Distinct programs (App)" without clipping.
          width: 185,
          child: DropdownButtonFormField<RuleField>(
            initialValue: c.field,
            isExpanded: true,
            decoration: const InputDecoration(isDense: true),
            items: [
              for (final f in RuleField.values)
                DropdownMenuItem(
                  value: f,
                  child: Text(f.label, overflow: TextOverflow.ellipsis),
                ),
            ],
            onChanged: (f) => setState(() {
              if (f == null) return;
              c.field = f;
              if (c.op.numeric != f.isNumeric) c.op = ConditionOp.forField(f).first;
            }),
          ),
        ),
        const SizedBox(width: 8),
        SizedBox(
          /*
          width: 220,
          */
          // Gene - Nov, 19, 2026: Slightly narrowed operator dropdown to balance the wider field dropdown inside the 680px dialog.
          width: 200,
          child: DropdownButtonFormField<ConditionOp>(
            key: ValueKey('$i-${c.field.name}'),
            initialValue: c.op,
            isExpanded: true,
            decoration: const InputDecoration(isDense: true),
            items: [
              for (final o in ConditionOp.forField(c.field))
                DropdownMenuItem(
                  value: o,
                  child: Text(o.label, overflow: TextOverflow.ellipsis),
                ),
            ],
            onChanged: (o) => setState(() => c.op = o ?? c.op),
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: needsValue
              ? TextField(
                  controller: c.value,
                  decoration: InputDecoration(
                    isDense: true,
                    hintText: c.field.isNumeric ? 'number' : 'text',
                  ),
                  onChanged: (_) => setState(() {}),
                )
              : const SizedBox.shrink(),
        ),
        IconButton(
          tooltip: 'Remove condition',
          icon: const Icon(Icons.close),
          onPressed: () => setState(() => _conditions.removeAt(i).value.dispose()),
        ),
      ]),
    );
  }
  */
  // Gene - Nov, 24, 2026: Field-specific value hints, non-blocking inline warnings, one-click quick-fix, and live-poll status hints.
  static String _hintForField(RuleField field) => switch (field) {
        /*
        RuleField.table => 'e.g. failed',
        */
        // Gene - Nov, 25, 2026: Mention Long Requests and IN_PROGRESS in field value hints.
        RuleField.table => 'e.g. failed or long',
        RuleField.app => 'e.g. WaterBrothers',
        RuleField.program => 'e.g. DisplayJobImage',
        RuleField.server => 'e.g. WEB2',
        RuleField.time => 'e.g. 13:45',
        /*
        RuleField.status => 'e.g. fail (matches FAIL / FAILED)',
        */
        RuleField.status => 'e.g. fail or IN_PROGRESS',
        RuleField.elapse => 'seconds (e.g. 0)',
        RuleField.distinctPrograms => 'count (e.g. 2)',
        RuleField.distinctApps => 'count (e.g. 2)',
        RuleField.appCount => 'count (e.g. 5)',
      };

  static String? _liveConditionWarning(Condition cond, List<BrokerRow> sample) {
    final staticWarning = cond.validationWarning;
    if (staticWarning != null) return staticWarning;
    if (cond.field == RuleField.status &&
        cond.validationError == null &&
        cond.value.trim().isNotEmpty &&
        sample.isNotEmpty) {
      final matches = RuleEvaluator.rowsMatching(
        Rule(id: '_probe', name: '_probe', conditions: [cond]),
        sample,
      );
      if (matches.isEmpty) {
        final observed = <String>[];
        final seen = <String>{};
        for (final r in sample) {
          final status = r.status.trim();
          if (status.isNotEmpty && seen.add(status)) {
            observed.add(status);
            if (observed.length >= 4) break;
          }
        }
        if (observed.isNotEmpty) {
          return 'Matches 0 rows in the last poll. Observed statuses: ${observed.join(', ')}';
        }
      }
    }
    return null;
  }

  Widget _conditionRow(int i, List<BrokerRow> sample) {
    final c = _conditions[i];
    final needsValue = c.op != ConditionOp.isEmpty;
    final cond = c.build();
    final warning = _liveConditionWarning(cond, sample);
    final fix = cond.suggestedFix;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final warningColor =
        isDark ? const Color(0xFFFBBF24) : const Color(0xFFB45309);

    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(children: [
            SizedBox(
              width: 185,
              child: DropdownButtonFormField<RuleField>(
                initialValue: c.field,
                isExpanded: true,
                decoration: const InputDecoration(isDense: true),
                items: [
                  for (final f in RuleField.values)
                    DropdownMenuItem(
                      value: f,
                      child: Text(f.label, overflow: TextOverflow.ellipsis),
                    ),
                ],
                onChanged: (f) => setState(() {
                  if (f == null) return;
                  c.field = f;
                  if (c.op.numeric != f.isNumeric) {
                    c.op = ConditionOp.forField(f).first;
                  }
                }),
              ),
            ),
            const SizedBox(width: 8),
            SizedBox(
              width: 200,
              child: DropdownButtonFormField<ConditionOp>(
                key: ValueKey('$i-${c.field.name}-${c.op.name}'),
                initialValue: c.op,
                isExpanded: true,
                decoration: const InputDecoration(isDense: true),
                items: [
                  for (final o in ConditionOp.forField(c.field))
                    DropdownMenuItem(
                      value: o,
                      child: Text(o.label, overflow: TextOverflow.ellipsis),
                    ),
                ],
                onChanged: (o) => setState(() => c.op = o ?? c.op),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: needsValue
                  ? TextField(
                      controller: c.value,
                      decoration: InputDecoration(
                        isDense: true,
                        hintText: _hintForField(c.field),
                      ),
                      onChanged: (_) => setState(() {}),
                    )
                  : const SizedBox.shrink(),
            ),
            IconButton(
              tooltip: 'Remove condition',
              icon: const Icon(Icons.close),
              onPressed: () => setState(() => _conditions.removeAt(i).value.dispose()),
            ),
          ]),
          if (warning != null)
            Padding(
              padding: const EdgeInsets.only(top: 4, left: 4),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Icon(Icons.warning_amber_rounded, size: 16, color: warningColor),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      warning,
                      style: Theme.of(context)
                          .textTheme
                          .bodySmall
                          ?.copyWith(color: warningColor),
                    ),
                  ),
                  if (fix != null)
                    TextButton(
                      style: TextButton.styleFrom(
                        visualDensity: VisualDensity.compact,
                        padding: const EdgeInsets.symmetric(horizontal: 8),
                      ),
                      onPressed: () => setState(() {
                        c.op = fix.op;
                        c.value.text = fix.value;
                      }),
                      child: Text('Use "${fix.value}"'),
                    ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}
