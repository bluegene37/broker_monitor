// Gene - Nov, 12, 2026: Upgraded EditUrlsDialog with stateful mergeMultiline (preserving paused state), live search filter, Enable/Pause All controls, JSON/TXT Import & Export, and skeuomorphic styling.
import 'dart:convert';
import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';

import '../client_monitor/client_monitor_controller.dart';
import '../client_monitor/client_url_store.dart';
import '../models/client_endpoint.dart';
import 'skeuomorphic_widgets.dart';
// Gene - Dec, 2, 2026: Imported ui_components for alias pill badges inside EditBrokerAliasesDialog.
import 'ui_components.dart';

/// Dialog providing a dedicated text area and interactive search/toggles to manage all client URLs to check.
class EditUrlsDialog extends StatefulWidget {
  const EditUrlsDialog({required this.controller, super.key});

  final ClientMonitorController controller;

  @override
  State<EditUrlsDialog> createState() => _EditUrlsDialogState();
}

class _EditUrlsDialogState extends State<EditUrlsDialog> {
  late final TextEditingController _textController;
  final TextEditingController _searchController = TextEditingController();
  List<ClientEndpoint> _parsed = const [];
  String _searchQuery = '';

  @override
  void initState() {
    super.initState();
    final initialText = ClientUrlStore.toMultiline(widget.controller.endpoints);
    _textController = TextEditingController(text: initialText);
    /*
    _parsed = ClientUrlStore.parseMultiline(initialText);
    */
    // Gene - Nov, 12, 2026: Preserve existing endpoint isEnabled states on dialog open.
    _parsed = ClientUrlStore.mergeMultiline(
      initialText,
      widget.controller.endpoints,
    );
  }

  @override
  void dispose() {
    _textController.dispose();
    _searchController.dispose();
    super.dispose();
  }

  void _onTextChanged(String text) {
    setState(() {
      /*
      _parsed = ClientUrlStore.parseMultiline(text);
      */
      /*
      // Gene - Nov, 12, 2026: Merge multiline edits against current _parsed + controller endpoints so paused states are never lost.
      _parsed = ClientUrlStore.mergeMultiline(
        text,
        [..._parsed, ...widget.controller.endpoints],
      );
      */
      // Gene - Dec, 2, 2026: Parse inline "url | Alias1, Alias2" edits live while keeping toggled chip states.
      _parsed = ClientUrlStore.mergeMultiline(
        text,
        [...widget.controller.endpoints, ..._parsed],
        preserveAliasesWhenOmitted: false,
      );
    });
  }

  void _toggleSingle(ClientEndpoint target) {
    setState(() {
      _parsed = [
        for (final e in _parsed)
          if (e.url == target.url) e.copyWith(isEnabled: !e.isEnabled) else e,
      ];
    });
  }

  void _setAllEnabled(bool enabled) {
    setState(() {
      _parsed = [for (final e in _parsed) e.copyWith(isEnabled: enabled)];
    });
  }

  Future<void> _exportUrls() async {
    final bytes = utf8.encode(ClientUrlStore.encodeEndpointsJson(_parsed));
    final saved = await FilePicker.saveFile(
      dialogTitle: 'Export Client URLs',
      fileName: 'broker-monitor-client-urls.json',
      mimeType: 'application/json',
      type: FileType.custom,
      allowedExtensions: const ['json'],
      bytes: bytes,
    );
    if (saved != null && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Exported ${_parsed.length} URLs to ${saved.toFilePath()}')),
      );
    }
  }

  Future<void> _importUrls() async {
    final picked = await FilePicker.pickFiles(
      dialogTitle: 'Import Client URLs (JSON or TXT)',
      type: FileType.custom,
      allowedExtensions: const ['json', 'txt'],
    );
    if (picked.isEmpty || picked.first.path == null) return;
    try {
      final raw = await File(picked.first.path!).readAsString();
      final imported = ClientUrlStore.decodeImportContent(
        raw,
        existing: _parsed,
      );
      if (mounted) {
        setState(() {
          _parsed = imported;
          _textController.text = ClientUrlStore.toMultiline(imported);
        });
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Import failed: $e')),
        );
      }
    }
  }

  Future<void> _save() async {
    await widget.controller.updateEndpoints(_parsed);
    if (mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final q = _searchQuery.trim().toLowerCase();
    final filteredChips = q.isEmpty
        ? _parsed
        : _parsed
            /*
            .where((e) =>
                e.subdomain.toLowerCase().contains(q) ||
                e.url.toLowerCase().contains(q))
            */
            // Gene - Dec, 2, 2026: Filter chips by broker App aliases as well as subdomain and URL.
            .where((e) =>
                e.subdomain.toLowerCase().contains(q) ||
                e.url.toLowerCase().contains(q) ||
                e.brokerAppAliases.any((a) => a.toLowerCase().contains(q)))
            .toList();
    final enabledCount = _parsed.where((e) => e.isEnabled).length;

    return AlertDialog(
      title: Row(
        children: [
          const Icon(Icons.edit_note, size: 26),
          const SizedBox(width: 8),
          const Expanded(child: Text('Manage Monitored Client URLs')),
          SkeuoButton(
            compact: true,
            tooltip: 'Import URLs from JSON or TXT',
            icon: const Icon(Icons.file_upload_outlined),
            label: 'Import',
            onPressed: _importUrls,
          ),
          const SizedBox(width: 6),
          SkeuoButton(
            compact: true,
            tooltip: 'Export URLs to JSON',
            icon: const Icon(Icons.file_download_outlined),
            label: 'Export',
            onPressed: _parsed.isEmpty ? null : _exportUrls,
          ),
        ],
      ),
      content: SizedBox(
        width: 680,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              /*
              const Text(
                'Paste or edit client URLs (one per line). Existing paused/enabled states are preserved automatically.',
                style: TextStyle(fontSize: 12.5),
              ),
              */
              // Gene - Dec, 2, 2026: Show optional inline broker App alias syntax above the multiline editor.
              const Text(
                'Paste or edit client URLs (one per line). Optional broker App aliases: https://site.example.com/ | Alias1, Alias2',
                style: TextStyle(fontSize: 12.5),
              ),
              const SizedBox(height: 10),
              SkeuoInsetWell(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                child: TextField(
                  controller: _textController,
                  onChanged: _onTextChanged,
                  minLines: 7,
                  maxLines: 12,
                  /*
                  style: const TextStyle(fontFamily: 'monospace', fontSize: 12.5),
                  decoration: const InputDecoration(
                    hintText: 'https://allstate.myflo.com.au/\n'
                        'https://allaspects.myflo.com.au/\n'
                        'https://austfumi.myflo.com.au/',
                    border: InputBorder.none,
                    isDense: true,
                  ),
                  */
                  // Gene - Nov, 30, 2026: Use JetBrains Mono font and disable nested InputDecoration fill inside SkeuoInsetWell.
                  style: const TextStyle(
                    fontFamily: kMonoFontFamily,
                    fontFamilyFallback: kMonoFontFallback,
                    fontSize: 12.5,
                  ),
                  decoration: const InputDecoration(
                    hintText: 'https://allstate.myflo.com.au/\n'
                        'https://allaspects.myflo.com.au/\n'
                        'https://austfumi.myflo.com.au/',
                    filled: false,
                    border: InputBorder.none,
                    enabledBorder: InputBorder.none,
                    focusedBorder: InputBorder.none,
                    isDense: true,
                  ),
                ),
              ),
              const SizedBox(height: 12),
              if (_parsed.isNotEmpty) ...[
                Row(
                  children: [
                    Expanded(
                      child: SkeuoSearchField(
                        key: const ValueKey('edit_urls_search_field'),
                        controller: _searchController,
                        hintText: 'Filter detected client chips (tap chip to pause/enable)...',
                        onChanged: (v) => setState(() => _searchQuery = v),
                      ),
                    ),
                    const SizedBox(width: 8),
                    SkeuoButton(
                      compact: true,
                      label: 'Enable All',
                      onPressed: () => _setAllEnabled(true),
                    ),
                    const SizedBox(width: 6),
                    SkeuoButton(
                      compact: true,
                      label: 'Pause All',
                      onPressed: () => _setAllEnabled(false),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                ConstrainedBox(
                  constraints: const BoxConstraints(maxHeight: 130),
                  child: SingleChildScrollView(
                    child: Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: [
                        for (final ep in filteredChips)
                          /*
                          SkeuoButton(
                            compact: true,
                            isSelected: ep.isEnabled,
                            tooltip: '${ep.url} (${ep.isEnabled ? "Active" : "Paused"} - tap to toggle)',
                            icon: SkeuoLed(
                              size: 7.5,
                              color: ep.isEnabled
                                  ? const Color(0xFF10B981)
                                  : const Color(0xFF64748B),
                              glow: ep.isEnabled,
                            ),
                            label: ep.subdomain,
                            onPressed: () => _toggleSingle(ep),
                          ),
                          */
                          // Gene - Dec, 2, 2026: Show mapped broker App aliases on chips and tooltips in EditUrlsDialog.
                          SkeuoButton(
                            compact: true,
                            isSelected: ep.isEnabled,
                            tooltip: ep.brokerAppAliases.isEmpty
                                ? '${ep.url} (${ep.isEnabled ? "Active" : "Paused"} - tap to toggle)'
                                : '${ep.url} | ${ep.brokerAppAliases.join(', ')} (${ep.isEnabled ? "Active" : "Paused"} - tap to toggle)',
                            icon: SkeuoLed(
                              size: 7.5,
                              color: ep.isEnabled
                                  ? const Color(0xFF10B981)
                                  : const Color(0xFF64748B),
                              glow: ep.isEnabled,
                            ),
                            label: ep.brokerAppAliases.isEmpty
                                ? ep.subdomain
                                : '${ep.subdomain} (${ep.brokerAppAliases.first}${ep.brokerAppAliases.length > 1 ? ' +${ep.brokerAppAliases.length - 1}' : ''})',
                            onPressed: () => _toggleSingle(ep),
                          ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 10),
              ],
              Row(
                children: [
                  SkeuoLed(
                    size: 8.5,
                    color: _parsed.isNotEmpty
                        ? const Color(0xFF10B981)
                        : const Color(0xFF64748B),
                    glow: _parsed.isNotEmpty,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      _parsed.isEmpty
                          ? 'No valid URLs entered yet.'
                          : '${_parsed.length} client URL(s) configured ($enabledCount active, ${_parsed.length - enabledCount} paused)',
                      style: TextStyle(
                        fontSize: 12,
                        color: _parsed.isNotEmpty ? scheme.onSurface : scheme.outline,
                        fontWeight: _parsed.isNotEmpty ? FontWeight.w600 : FontWeight.normal,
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
        FilledButton.icon(
          onPressed: _parsed.isEmpty ? null : _save,
          icon: const Icon(Icons.save_outlined),
          label: const Text('Save & Check Now'),
        ),
      ],
    );
  }
}

// Gene - Dec, 2, 2026: Dialog to edit broker App name aliases for a single ClientEndpoint.
class EditBrokerAliasesDialog extends StatefulWidget {
  const EditBrokerAliasesDialog({
    required this.endpoint,
    required this.allEndpoints,
    super.key,
  });

  final ClientEndpoint endpoint;
  final List<ClientEndpoint> allEndpoints;

  @override
  State<EditBrokerAliasesDialog> createState() =>
      _EditBrokerAliasesDialogState();
}

class _EditBrokerAliasesDialogState extends State<EditBrokerAliasesDialog> {
  late final TextEditingController _controller;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(
      text: widget.endpoint.brokerAppAliases.join(', '),
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  static String _normalizeToken(String value) =>
      value.toLowerCase().replaceAll(RegExp(r'[^a-z0-9]'), '');

  List<String> get _parsedAliases =>
      ClientEndpoint.parseAliasText(_controller.text);

  List<String> _findConflicts(List<String> aliases) {
    final conflicts = <String>[];
    final seen = <String>{};
    for (final alias in aliases) {
      final lower = alias.toLowerCase();
      final norm = _normalizeToken(alias);
      for (final other in widget.allEndpoints) {
        if (other.url == widget.endpoint.url) continue;
        for (final otherAlias in other.brokerAppAliases) {
          final matches = otherAlias.toLowerCase() == lower ||
              (norm.isNotEmpty && _normalizeToken(otherAlias) == norm);
          if (matches && seen.add('$lower|${other.url}')) {
            conflicts.add('$alias (already on ${other.subdomain})');
            break;
          }
        }
      }
    }
    return conflicts;
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final np = NeumorphicPalette.of(context);
    final parsed = _parsedAliases;
    final conflicts = _findConflicts(parsed);

    return AlertDialog(
      title: Row(
        children: [
          const Icon(Icons.label_outline_rounded, size: 22),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              'Broker App Aliases - ${widget.endpoint.subdomain}',
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
      content: SizedBox(
        width: 500,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SkeuoInsetWell(
                padding: const EdgeInsets.all(10),
                borderRadius: 10,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      widget.endpoint.url,
                      style: const TextStyle(
                        fontFamily: kMonoFontFamily,
                        fontFamilyFallback: kMonoFontFallback,
                        fontSize: 12,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Auto-matches broker App: ${widget.endpoint.subdomain}',
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                            color: scheme.onSurfaceVariant,
                          ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                key: const ValueKey('broker_aliases_input'),
                controller: _controller,
                autofocus: true,
                minLines: 1,
                maxLines: 3,
                onChanged: (_) => setState(() {}),
                decoration: const InputDecoration(
                  labelText: 'Broker App aliases',
                  hintText: 'e.g. AcmePortal, Acme_Prod',
                  helperText:
                      'Comma-separated broker App names (case-insensitive). Leave blank to match by subdomain only.',
                  helperMaxLines: 2,
                  isDense: true,
                ),
              ),
              if (parsed.isNotEmpty) ...[
                const SizedBox(height: 10),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    for (final alias in parsed)
                      StatusBadge(
                        label: alias,
                        color: np.accentTeal,
                        icon: Icons.link_rounded,
                      ),
                  ],
                ),
              ],
              if (conflicts.isNotEmpty) ...[
                const SizedBox(height: 10),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(
                      Icons.warning_amber_rounded,
                      size: 16,
                      color: np.accentAmber,
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        'Already mapped elsewhere: ${conflicts.join(', ')}',
                        style: Theme.of(context)
                            .textTheme
                            .bodySmall
                            ?.copyWith(color: np.accentAmber),
                      ),
                    ),
                  ],
                ),
              ],
            ],
          ),
        ),
      ),
      actions: [
        if (_controller.text.trim().isNotEmpty)
          TextButton(
            onPressed: () => setState(() => _controller.clear()),
            child: const Text('Clear'),
          ),
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: () => Navigator.of(context).pop(parsed),
          child: const Text('Save'),
        ),
      ],
    );
  }
}
