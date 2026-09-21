import 'package:flutter/material.dart';

import '../client_monitor/client_monitor_controller.dart';
import '../client_monitor/client_url_store.dart';
import '../models/client_endpoint.dart';

/// Dialog providing a dedicated text area to paste and manage all client URLs to check.
class EditUrlsDialog extends StatefulWidget {
  const EditUrlsDialog({required this.controller, super.key});

  final ClientMonitorController controller;

  @override
  State<EditUrlsDialog> createState() => _EditUrlsDialogState();
}

class _EditUrlsDialogState extends State<EditUrlsDialog> {
  late final TextEditingController _textController;
  List<ClientEndpoint> _parsed = const [];

  @override
  void initState() {
    super.initState();
    final initialText = ClientUrlStore.toMultiline(widget.controller.endpoints);
    _textController = TextEditingController(text: initialText);
    _parsed = ClientUrlStore.parseMultiline(initialText);
  }

  @override
  void dispose() {
    _textController.dispose();
    super.dispose();
  }

  void _onTextChanged(String text) {
    setState(() {
      _parsed = ClientUrlStore.parseMultiline(text);
    });
  }

  Future<void> _save() async {
    await widget.controller.updateEndpoints(_parsed);
    if (mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    return AlertDialog(
      title: const Row(
        children: [
          Icon(Icons.edit_note, size: 28),
          SizedBox(width: 8),
          Text('Manage Monitored Client URLs'),
        ],
      ),
      content: SizedBox(
        width: 640,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Paste or type the client URLs to check (one per line). '
              'The subdomain name will be extracted automatically for alerts and reports.',
              style: TextStyle(fontSize: 13),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _textController,
              onChanged: _onTextChanged,
              minLines: 8,
              maxLines: 15,
              style: const TextStyle(fontFamily: 'monospace', fontSize: 13),
              decoration: InputDecoration(
                hintText: 'https://allstate.myflo.com.au/\n'
                    'https://allaspects.myflo.com.au/\n'
                    'https://austfumi.myflo.com.au/',
                border: const OutlineInputBorder(),
                filled: true,
                fillColor: scheme.surfaceContainerHighest.withValues(alpha: 0.3),
              ),
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Icon(
                  _parsed.isNotEmpty ? Icons.check_circle_outline : Icons.info_outline,
                  size: 16,
                  color: _parsed.isNotEmpty ? Colors.green : scheme.outline,
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    _parsed.isEmpty
                        ? 'No valid URLs entered yet.'
                        : '${_parsed.length} client URL(s) detected: ${_parsed.map((e) => e.subdomain).join(', ')}',
                    style: TextStyle(
                      fontSize: 12,
                      color: _parsed.isNotEmpty ? scheme.onSurface : scheme.outline,
                      fontWeight: _parsed.isNotEmpty ? FontWeight.w500 : FontWeight.normal,
                    ),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
          ],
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
