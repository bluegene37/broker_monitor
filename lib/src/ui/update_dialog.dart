// Gene - Dec, 8, 2026: Modal dialog prompting the user to install or download an update.
import 'package:flutter/material.dart';

import '../app_info.dart';
import '../update/update_controller.dart';
import 'neumorphic_widgets.dart';

/// Prompts the user when a newer GitHub release is available.
class UpdateDialog extends StatelessWidget {
  const UpdateDialog({required this.controller, super.key});

  final UpdateController controller;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final np = NeumorphicPalette.of(context);

    return ListenableBuilder(
      listenable: controller,
      builder: (context, _) {
        final update = controller.availableUpdate;
        if (update == null) {
          return const SizedBox.shrink();
        }
        final directInstall = controller.canInstallDirectly;

        return Dialog(
          backgroundColor: theme.dialogTheme.backgroundColor ?? np.baseClay,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
            side: BorderSide(color: np.rimBorder, width: 1.2),
          ),
          child: Container(
            width: 430,
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(
                      Icons.system_update_alt_rounded,
                      color: scheme.primary,
                    ),
                    const SizedBox(width: 12),
                    Text(
                      'Update Available',
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                Text(
                  '${AppInfo.appName} ${update.version} is available. '
                  'You are on ${controller.currentVersion}.',
                  style: theme.textTheme.bodyMedium,
                ),
                const SizedBox(height: 8),
                Text(
                  directInstall
                      ? 'The DMG downloads in the background, updates the app, and restarts automatically.'
                      : 'The release page opens in your browser.',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: scheme.onSurfaceVariant,
                  ),
                ),
                if (controller.isDownloading) ...[
                  const SizedBox(height: 16),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(6),
                    child: LinearProgressIndicator(
                      value: controller.downloadProgress,
                      minHeight: 8,
                      backgroundColor: np.concaveTopLeft,
                      color: scheme.primary,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Downloading... '
                    '${(controller.downloadProgress * 100).toStringAsFixed(0)}%',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                ],
                if (controller.installError != null) ...[
                  const SizedBox(height: 12),
                  Text(
                    'Update failed: ${controller.installError}. '
                    'Use the release page to download it manually.',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: scheme.error,
                    ),
                  ),
                  TextButton(
                    style: TextButton.styleFrom(padding: EdgeInsets.zero),
                    onPressed: controller.openReleasePage,
                    child: const Text('Open release page'),
                  ),
                ],
                const SizedBox(height: 20),
                Wrap(
                  alignment: WrapAlignment.end,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    TextButton(
                      onPressed: controller.isDownloading
                          ? null
                          : () async {
                              final navigator = Navigator.of(context);
                              await controller.skipAvailableVersion();
                              if (navigator.mounted) navigator.pop();
                            },
                      child: const Text('Skip this version'),
                    ),
                    TextButton(
                      onPressed: controller.isDownloading
                          ? null
                          : () {
                              controller.dismiss();
                              Navigator.of(context).pop();
                            },
                      child: const Text('Later'),
                    ),
                    FilledButton(
                      onPressed: controller.isDownloading
                          ? null
                          : controller.applyUpdate,
                      child: Text(
                        directInstall ? 'Install & Restart' : 'Download',
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
