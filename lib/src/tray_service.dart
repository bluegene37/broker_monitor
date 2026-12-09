import 'dart:io';

import 'package:tray_manager/tray_manager.dart';
import 'package:window_manager/window_manager.dart';

import 'models/broker_row.dart';

/// Tray icon that turns red while brokers are failing. Closing the window
/// hides it; the tray menu brings it back, acknowledges the alarm, or quits.
class TrayService with TrayListener, WindowListener {
  TrayService({required this.onPollNow, required this.onAcknowledge});

  final Future<void> Function() onPollNow;
  final void Function() onAcknowledge;
  bool _alerting = false;

  static String _icon(bool alerting) {
    final name = alerting ? 'alert' : 'ok';
    final ext = Platform.isWindows ? 'ico' : 'png';
    return 'assets/tray/$name.$ext';
  }

  Future<void> setup() async {
    trayManager.addListener(this);
    windowManager.addListener(this);
    await windowManager.setPreventClose(true);
    await trayManager.setIcon(_icon(false));
    await trayManager.setToolTip('Broker Monitor: no failures');
    await trayManager.setContextMenu(Menu(items: [
      MenuItem(key: 'show', label: 'Show window'),
      MenuItem(key: 'poll', label: 'Poll now'),
      MenuItem(key: 'ack', label: 'Acknowledge alarm'),
      MenuItem.separator(),
      MenuItem(key: 'quit', label: 'Quit Broker Monitor'),
    ]));
  }

  /*
  Future<void> update(List<BrokerRow> failing, {required bool alarmActive}) async {
    final alerting = failing.isNotEmpty;
    if (alerting != _alerting) {
      _alerting = alerting;
      await trayManager.setIcon(_icon(alerting));
    }
    await trayManager.setToolTip(
      alerting
          ? 'Broker Monitor: ${failing.length} failing${alarmActive ? ' (ALARM)' : ''} - '
              '${failing.map((r) => '${r.program}@${r.server}').join(', ')}'
          : 'Broker Monitor: no failures',
    );
  }
  */
  // Gene - Nov, 12, 2026: Updated TrayService.update to reflect both Broker Table failures and Client URL outages in the tray icon and tooltip.
  /*
  static String formatTooltip(
    List<BrokerRow> failing, {
    required bool alarmActive,
    List<String> failingClients = const [],
  }) {
    if (failing.isEmpty && failingClients.isEmpty) {
      return 'Broker Monitor: no failures';
    }
    final parts = <String>[];
    if (failing.isNotEmpty) {
      parts.add(
        '${failing.length} broker(s) (${failing.take(4).map((r) => '${r.program}@${r.server}').join(', ')})',
      );
    }
    if (failingClients.isNotEmpty) {
      parts.add(
        '${failingClients.length} client URL(s) (${failingClients.take(4).join(', ')})',
      );
    }
    return 'Broker Monitor${alarmActive ? ' [ALARM]' : ''}: ${parts.join(' • ')}';
  }

  Future<void> update(
    List<BrokerRow> failing, {
    required bool alarmActive,
    List<String> failingClients = const [],
  }) async {
    final alerting = failing.isNotEmpty || failingClients.isNotEmpty;
    if (alerting != _alerting) {
      _alerting = alerting;
      await trayManager.setIcon(_icon(alerting));
    }
    await trayManager.setToolTip(
      formatTooltip(
        failing,
        alarmActive: alarmActive,
        failingClients: failingClients,
      ),
    );
  }
  */
  // Gene - Dec, 9, 2026: reflect unreachable broker URL alerts in tray icon and tooltip
  static String formatTooltip(
    List<BrokerRow> failing, {
    required bool alarmActive,
    List<String> failingClients = const [],
    bool brokerUnreachable = false,
  }) {
    if (failing.isEmpty && failingClients.isEmpty && !brokerUnreachable) {
      return 'Broker Monitor: no failures';
    }
    final parts = <String>[];
    if (brokerUnreachable) {
      parts.add('Broker URL unreachable');
    }
    if (failing.isNotEmpty) {
      parts.add(
        '${failing.length} broker(s) (${failing.take(4).map((r) => '${r.program}@${r.server}').join(', ')})',
      );
    }
    if (failingClients.isNotEmpty) {
      parts.add(
        '${failingClients.length} client URL(s) (${failingClients.take(4).join(', ')})',
      );
    }
    return 'Broker Monitor${alarmActive ? ' [ALARM]' : ''}: ${parts.join(' • ')}';
  }

  Future<void> update(
    List<BrokerRow> failing, {
    required bool alarmActive,
    List<String> failingClients = const [],
    bool brokerUnreachable = false,
  }) async {
    final alerting =
        failing.isNotEmpty || failingClients.isNotEmpty || brokerUnreachable;
    if (alerting != _alerting) {
      _alerting = alerting;
      await trayManager.setIcon(_icon(alerting));
    }
    await trayManager.setToolTip(
      formatTooltip(
        failing,
        alarmActive: alarmActive,
        failingClients: failingClients,
        brokerUnreachable: brokerUnreachable,
      ),
    );
  }

  Future<void> _show() async {
    await windowManager.show();
    await windowManager.focus();
  }

  @override
  void onTrayIconMouseDown() => _show();

  @override
  void onTrayIconRightMouseDown() => trayManager.popUpContextMenu();

  @override
  void onTrayMenuItemClick(MenuItem menuItem) {
    switch (menuItem.key) {
      case 'show':
        _show();
      case 'poll':
        onPollNow();
      case 'ack':
        onAcknowledge();
      case 'quit':
        windowManager.setPreventClose(false).then((_) => windowManager.destroy());
    }
  }

  @override
  void onWindowClose() => windowManager.hide();

  void dispose() {
    trayManager.removeListener(this);
    windowManager.removeListener(this);
  }
}
