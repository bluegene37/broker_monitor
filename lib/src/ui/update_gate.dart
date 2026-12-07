// Gene - Dec, 8, 2026: Post-frame startup update check trigger and dialog presenter.
import 'package:flutter/material.dart';

import '../update/update_controller.dart';
import 'update_dialog.dart';

/// Runs the throttled startup update check and opens [UpdateDialog] when a
/// newer release is found.
class UpdateGate extends StatefulWidget {
  const UpdateGate({
    required this.controller,
    required this.child,
    super.key,
  });

  final UpdateController controller;
  final Widget child;

  @override
  State<UpdateGate> createState() => _UpdateGateState();
}

class _UpdateGateState extends State<UpdateGate> {
  bool _dialogVisible = false;

  @override
  void initState() {
    super.initState();
    widget.controller.addListener(_onUpdateStateChanged);
    if (widget.controller.updatesDisabled) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      widget.controller.checkSilently();
    });
  }

  @override
  void didUpdateWidget(UpdateGate oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.controller != widget.controller) {
      oldWidget.controller.removeListener(_onUpdateStateChanged);
      widget.controller.addListener(_onUpdateStateChanged);
    }
  }

  @override
  void dispose() {
    widget.controller.removeListener(_onUpdateStateChanged);
    super.dispose();
  }

  void _onUpdateStateChanged() {
    if (!mounted || _dialogVisible || widget.controller.updatesDisabled) return;
    if (widget.controller.availableUpdate == null) return;
    _dialogVisible = true;
    showDialog<void>(
      context: context,
      builder: (_) => UpdateDialog(controller: widget.controller),
    ).whenComplete(() => _dialogVisible = false);
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
