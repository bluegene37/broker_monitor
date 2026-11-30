import 'dart:convert';
import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';

import '../monitor_controller.dart';
import '../rules/rule.dart';
import '../rules/rules_store.dart';
import 'rule_editor_dialog.dart';
// Gene - Nov, 12, 2026: Imported skeuomorphic hardware widgets for beveled rule modules and jewel severity LEDs.
import 'skeuomorphic_widgets.dart';
// Gene - Nov, 30, 2026: Imported ui_components for battery-colored StatusBadge severity pills on RulesPage.
import 'ui_components.dart';

class RulesPage extends StatelessWidget {
  const RulesPage({required this.controller, super.key});

  final MonitorController controller;

  Future<void> _save(List<Rule> rules) => controller.updateRules(rules);

  Future<void> _edit(BuildContext context, Rule rule, {bool isNew = false}) async {
    final result = await showDialog<Rule>(
      context: context,
      builder: (_) => RuleEditorDialog(rule: rule, controller: controller, isNew: isNew),
    );
    if (result == null) return;
    final rules = [...controller.rules];
    final i = rules.indexWhere((r) => r.id == result.id);
    if (i < 0) {
      rules.add(result);
    } else {
      rules[i] = result;
    }
    await _save(rules);
  }

  Future<void> _add(BuildContext context) => _edit(
        context,
        Rule(id: Rule.newId(), name: '', conditions: const [
          Condition(field: RuleField.elapse, op: ConditionOp.lessOrEqual, value: '1'),
        ]),
        isNew: true,
      );

  Future<void> _duplicate(Rule rule) => _save([
        ...controller.rules,
        rule.copyWith(id: Rule.newId(), name: '${rule.name} (copy)'),
      ]);

  Future<void> _delete(BuildContext context, Rule rule) async {
    final yes = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete rule?'),
        content: Text('"${rule.name}" will be removed.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Delete')),
        ],
      ),
    );
    if (yes == true) await _save(controller.rules.where((r) => r.id != rule.id).toList());
  }

  Future<void> _toggle(Rule rule, bool enabled) => _save([
        for (final r in controller.rules) r.id == rule.id ? r.copyWith(enabled: enabled) : r,
      ]);

  Future<void> _export(BuildContext context) async {
    final bytes = utf8.encode(encodeRules(controller.rules));
    final saved = await FilePicker.saveFile(
      dialogTitle: 'Export rules',
      fileName: 'broker-monitor-rules.json',
      mimeType: 'application/json',
      type: FileType.custom,
      allowedExtensions: const ['json'],
      bytes: bytes,
    );
    if (saved != null && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Exported to ${saved.toFilePath()}')),
      );
    }
  }

  Future<void> _import(BuildContext context) async {
    final picked = await FilePicker.pickFiles(
      dialogTitle: 'Import rules',
      type: FileType.custom,
      allowedExtensions: const ['json'],
    );
    if (picked.isEmpty || picked.first.path == null) return;
    final List<Rule> incoming;
    try {
      incoming = decodeRules(await File(picked.first.path!).readAsString());
    } on FormatException catch (e) {
      if (context.mounted) {
        await showDialog<void>(
          context: context,
          builder: (ctx) => AlertDialog(
            title: const Text('Import failed'),
            content: Text('That file is not a rules export: ${e.message}'),
            actions: [
              TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('OK')),
            ],
          ),
        );
      }
      return;
    }
    if (!context.mounted) return;
    final yes = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Replace rules?'),
        content: Text(
          'Replace the current ${controller.rules.length} rule(s) with '
          '${incoming.length} imported rule(s)?',
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Replace')),
        ],
      ),
    );
    if (yes == true) await _save(incoming);
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: controller,
      builder: (context, _) {
        final rules = controller.rules;
        final invalid = controller.invalidRules;
        /*
        return Scaffold(
          appBar: AppBar(
            title: const Text('Rules'),
            actions: [
              IconButton(
                tooltip: 'Import rules from JSON',
                onPressed: () => _import(context),
                icon: const Icon(Icons.file_upload_outlined),
              ),
              IconButton(
                tooltip: 'Export rules to JSON',
                onPressed: rules.isEmpty ? null : () => _export(context),
                icon: const Icon(Icons.file_download_outlined),
              ),
              IconButton(
                tooltip: 'New rule',
                onPressed: () => _add(context),
                icon: const Icon(Icons.add),
              ),
            ],
          ),
          body: rules.isEmpty
              ? const Center(child: Text('No rules. Click + to add one.'))
        */
        // Gene - Nov, 30, 2026: Upgraded RulesPage to NeumorphicBackground, extruded clay AppBar with NeumorphicButtons, and Neumorphic empty state.
        final np = NeumorphicPalette.of(context);
        return NeumorphicBackground(
          child: Scaffold(
            backgroundColor: Colors.transparent,
            appBar: AppBar(
              backgroundColor: Colors.transparent,
              flexibleSpace: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [np.convexTopLeft, np.convexBottomRight],
                  ),
                  border: Border(
                    top: BorderSide(
                      color: np.lightShadow.withValues(alpha: np.isDark ? 0.65 : 0.95),
                      width: 1.0,
                    ),
                    bottom: BorderSide(
                      color: np.darkShadow.withValues(alpha: 0.7),
                      width: 1.2,
                    ),
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: np.darkShadow.withValues(alpha: np.isDark ? 0.6 : 0.45),
                      offset: const Offset(0, 4),
                      blurRadius: 10,
                    ),
                  ],
                ),
              ),
              title: const Text('Rules'),
              actions: [
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 3),
                  child: NeumorphicButton(
                    compact: true,
                    tooltip: 'Import rules from JSON',
                    onPressed: () => _import(context),
                    icon: const Icon(Icons.file_upload_outlined),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 3),
                  child: NeumorphicButton(
                    compact: true,
                    tooltip: 'Export rules to JSON',
                    onPressed: rules.isEmpty ? null : () => _export(context),
                    icon: const Icon(Icons.file_download_outlined),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.only(left: 3, right: 12),
                  child: NeumorphicButton(
                    compact: true,
                    tone: NeumorphicButtonTone.primary,
                    tooltip: 'New rule',
                    onPressed: () => _add(context),
                    icon: const Icon(Icons.add),
                    label: 'New rule',
                  ),
                ),
              ],
            ),
            body: rules.isEmpty
                ? Center(
                    child: NeumorphicPanel(
                      depth: 4,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 32,
                        vertical: 28,
                      ),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.rule_folder_outlined,
                            size: 40,
                            color: np.accentTeal,
                          ),
                          const SizedBox(height: 12),
                          const Text(
                            'No rules. Click + to add one.',
                            style: TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: 14),
                          NeumorphicButton(
                            tone: NeumorphicButtonTone.primary,
                            icon: const Icon(Icons.add),
                            label: 'New rule',
                            onPressed: () => _add(context),
                          ),
                        ],
                      ),
                    ),
                  )
              /*
              : ListView.separated(
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  itemCount: rules.length,
                  separatorBuilder: (_, _) => const Divider(height: 1),
                  itemBuilder: (context, i) { ... },
                ),
              */
              // Gene - Nov, 12, 2026: Styled RulesPage rule items inside skeuomorphic beveled rack panels with severity jewel LEDs.
              : ListView.separated(
                  padding: const EdgeInsets.all(16),
                  itemCount: rules.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 10),
                  itemBuilder: (context, i) {
                    final r = rules[i];
                    final error = r.validationError ?? invalid[r.id];
                    // Gene - Nov, 24, 2026: Surface non-blocking condition warnings on rule cards in RulesPage.
                    final warning = error == null ? r.validationWarning : null;
                    final scheme = Theme.of(context).colorScheme;
                    final isDark = Theme.of(context).brightness == Brightness.dark;
                    /*
                    final warningColor =
                        isDark ? const Color(0xFFF59E0B) : const Color(0xFFD97706);
                    final ledColor = !r.enabled
                        ? const Color(0xFF64748B)
                        : r.kind == RuleKind.ignore
                            ? const Color(0xFF8B5CF6)
                            : switch (r.severity) {
                                Severity.critical => const Color(0xFFEF4444),
                                Severity.warning => const Color(0xFFF59E0B),
                                Severity.info => const Color(0xFF3B82F6),
                              };
                    return SkeuoPanel(
                      isAlert: error != null,
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                      child: ListTile(
                        leading: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            SkeuoLed(color: ledColor, size: 9, glow: r.enabled),
                            const SizedBox(width: 8),
                            Switch(
                              value: r.enabled,
                              onChanged: (v) => _toggle(r, v),
                            ),
                          ],
                        ),
                    */
                    // Gene - Nov, 30, 2026: Applied Neumorphic card depth, battery-color severity accents, and NeumorphicToggleSwitch on RulesPage.
                    final warningColor =
                        isDark ? np.accentAmber : const Color(0xFFD97706);
                    final severityColor = switch (r.severity) {
                      Severity.critical => np.accentRose,
                      Severity.warning => np.accentAmber,
                      Severity.info => np.accentTeal,
                    };
                    final ledColor = !r.enabled
                        ? NeumorphicPalette.batterySlate
                        : r.kind == RuleKind.ignore
                            ? const Color(0xFF8B5CF6)
                            : severityColor;
                    return SkeuoPanel(
                      depth: 3.5,
                      isAlert: error != null,
                      accentBorderColor: error != null
                          ? null
                          : (r.enabled && r.kind == RuleKind.alert
                              ? severityColor.withValues(alpha: isDark ? 0.42 : 0.48)
                              : null),
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                      child: ListTile(
                        leading: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            SkeuoLed(color: ledColor, size: 9, glow: r.enabled),
                            const SizedBox(width: 10),
                            NeumorphicToggleSwitch(
                              value: r.enabled,
                              tooltip: r.enabled ? 'Disable rule' : 'Enable rule',
                              onChanged: (v) => _toggle(r, v),
                            ),
                          ],
                        ),
                        title: Text(
                          r.name.isEmpty ? '(unnamed)' : r.name,
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                        /*
                        subtitle: Text(
                          '${r.kind == RuleKind.ignore ? 'IGNORE when ' : ''}${r.summary}'
                          '${error == null ? '' : '\nInvalid: $error'}',
                          style: error == null ? null : TextStyle(color: scheme.error),
                        ),
                        isThreeLine: error != null,
                        */
                        // Gene - Nov, 24, 2026: Render rule summary plus non-blocking warning in amber when present.
                        subtitle: error != null
                            ? Text(
                                '${r.kind == RuleKind.ignore ? 'IGNORE when ' : ''}${r.summary}\nInvalid: $error',
                                style: TextStyle(color: scheme.error),
                              )
                            : warning != null
                                ? Text.rich(
                                    TextSpan(
                                      text:
                                          '${r.kind == RuleKind.ignore ? 'IGNORE when ' : ''}${r.summary}',
                                      children: [
                                        TextSpan(
                                          text: '\nWarning: $warning',
                                          style: TextStyle(color: warningColor),
                                        ),
                                      ],
                                    ),
                                  )
                                : Text(
                                    '${r.kind == RuleKind.ignore ? 'IGNORE when ' : ''}${r.summary}',
                                  ),
                        isThreeLine: error != null || warning != null,
                        trailing: Wrap(
                          spacing: 6,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            if (r.kind == RuleKind.alert) ...[
                              /*
                              Chip(
                                label: Text(r.severity.name),
                                visualDensity: VisualDensity.compact,
                              ),
                              */
                              // Gene - Nov, 30, 2026: Replaced flat Material Chip with battery-colored StatusBadge severity pill.
                              StatusBadge(
                                label: r.severity.name,
                                color: r.enabled
                                    ? severityColor
                                    : NeumorphicPalette.batterySlate,
                                isPill: true,
                              ),
                              // Gene - Nov, 24, 2026: Show language icon indicator on RulesPage when a rule also verifies Client Base URL down status.
                              if (r.checkClientUrlDown)
                                Tooltip(
                                  message: 'Checks Client URL is down before alerting',
                                  child: Icon(
                                    Icons.language_outlined,
                                    size: 18,
                                    color: scheme.primary,
                                  ),
                                ),
                              Icon(Icons.notifications_outlined,
                                  size: 18,
                                  color: r.desktop ? null : scheme.outlineVariant),
                              Icon(Icons.volume_up_outlined,
                                  size: 18,
                                  color: r.sound ? null : scheme.outlineVariant),
                              Icon(Icons.groups_outlined,
                                  size: 18,
                                  color: r.teams ? null : scheme.outlineVariant),
                              // Gene - Nov, 30, 2026: Surface per-rule Teams alert description status (Off or customized) on RulesPage.
                              if (r.teams && !r.teamsAlertDescriptionEnabled)
                                Tooltip(
                                  message: 'Teams alert description: Off',
                                  child: Icon(
                                    Icons.speaker_notes_off_outlined,
                                    size: 18,
                                    color: scheme.outlineVariant,
                                  ),
                                )
                              else if (r.teams &&
                                  (r.teamsAlertDescription?.trim().isNotEmpty ??
                                      false))
                                Tooltip(
                                  message:
                                      'Custom Teams description: ${r.teamsAlertDescription!.trim()}',
                                  child: Icon(
                                    Icons.chat_outlined,
                                    size: 18,
                                    color: scheme.primary,
                                  ),
                                ),
                            ],
                            PopupMenuButton<String>(
                              onSelected: (v) => switch (v) {
                                'edit' => _edit(context, r),
                                'dup' => _duplicate(r),
                                _ => _delete(context, r),
                              },
                              itemBuilder: (_) => const [
                                PopupMenuItem(value: 'edit', child: Text('Edit')),
                                PopupMenuItem(value: 'dup', child: Text('Duplicate')),
                                PopupMenuItem(value: 'del', child: Text('Delete')),
                              ],
                            ),
                          ],
                        ),
                        onTap: () => _edit(context, r),
                      ),
                    );
                  },
                ),
          ),
        );
      },
    );
  }
}
