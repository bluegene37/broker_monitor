// Gene - Dec, 8, 2026: Toolbar button for manual update checks.
import 'package:flutter/material.dart';

import '../app_info.dart';
import '../update/update_controller.dart';
import '../update/update_service.dart';
import 'skeuomorphic_widgets.dart';

/// AppBar button triggering a manual check for updates and surfacing status
/// feedback via a floating SnackBar when no dialog is shown.
class UpdateCheckButton extends StatelessWidget {
  const UpdateCheckButton({required this.controller, super.key});

  final UpdateController controller;

  Future<void> _check(BuildContext context) async {
    final messenger = ScaffoldMessenger.of(context);
    await controller.checkManually();

    final status = controller.lastResult?.status;
    if (status == UpdateStatus.upToDate) {
      messenger.hideCurrentSnackBar();
      messenger.showSnackBar(
        SnackBar(
          content: Text(
            '${AppInfo.appName} ${controller.currentVersion} is up to date.',
          ),
          behavior: SnackBarBehavior.floating,
        ),
      );
    } else if (status == UpdateStatus.failed) {
      messenger.hideCurrentSnackBar();
      messenger.showSnackBar(
        const SnackBar(
          content: Text('Could not check for updates. Are you online?'),
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    if (controller.updatesDisabled) {
      return const SizedBox.shrink();
    }
    return ListenableBuilder(
      listenable: controller,
      builder: (context, _) {
        final isChecking = controller.isChecking;
        return Padding(
          padding: const EdgeInsets.symmetric(horizontal: 3),
          child: SkeuoButton(
            compact: true,
            tooltip: 'Check for updates',
            onPressed: isChecking ? null : () => _check(context),
            icon: isChecking
                ? const SizedBox(
                    width: 15,
                    height: 15,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.system_update_alt_rounded),
          ),
        );
      },
    );
  }
}
