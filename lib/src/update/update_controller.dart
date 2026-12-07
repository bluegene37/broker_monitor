// Gene - Dec, 8, 2026: ChangeNotifier holding update check, download, and install state.
import 'package:flutter/foundation.dart';

import '../app_info.dart';
import 'update_info.dart';
import 'update_service.dart';

/// UI state controller for GitHub release update checks and macOS DMG installs.
class UpdateController extends ChangeNotifier {
  UpdateController({UpdateService? service, bool? updatesDisabled})
      : _service = service ?? UpdateService(),
        _updatesDisabled = updatesDisabled ?? AppInfo.isStoreBuild;

  final UpdateService _service;
  final bool _updatesDisabled;

  bool get updatesDisabled => _updatesDisabled;

  UpdateInfo? _availableUpdate;
  UpdateCheckResult? _lastResult;
  bool _isChecking = false;
  bool _isDownloading = false;
  double _downloadProgress = 0;
  Object? _installError;

  UpdateInfo? get availableUpdate => _availableUpdate;
  UpdateCheckResult? get lastResult => _lastResult;
  bool get isChecking => _isChecking;
  bool get isDownloading => _isDownloading;
  double get downloadProgress => _downloadProgress;
  Object? get installError => _installError;
  UpdatePlatform get platform => _service.platform;
  String get currentVersion => _service.currentVersion.toString();

  /// Startup check throttled to once per 24h and quiet on network errors.
  Future<void> checkSilently() async {
    try {
      await _check(force: false, ignoreSkipped: false);
    } catch (e) {
      debugPrint('Silent update check failed: $e');
    }
  }

  /// User-triggered check that bypasses throttling and skipped-version state.
  Future<void> checkManually() => _check(force: true, ignoreSkipped: true);

  Future<void> _check({
    required bool force,
    required bool ignoreSkipped,
  }) async {
    if (_updatesDisabled) return;
    _isChecking = true;
    notifyListeners();
    try {
      final result = await _service.checkForUpdate(
        force: force,
        ignoreSkipped: ignoreSkipped,
      );
      _lastResult = result;
      _availableUpdate =
          result.status == UpdateStatus.available ? result.info : null;
    } finally {
      _isChecking = false;
      notifyListeners();
    }
  }

  /// Marks the currently offered version as skipped.
  Future<void> skipAvailableVersion() async {
    final update = _availableUpdate;
    if (update == null) return;
    await _service.skipVersion(update.version);
    _availableUpdate = null;
    notifyListeners();
  }

  /// Hides the update prompt for this session only.
  void dismiss() {
    _availableUpdate = null;
    notifyListeners();
  }

  /// True on non-Store macOS builds when the release includes a `.dmg` asset.
  bool get canInstallDirectly {
    if (_updatesDisabled || _availableUpdate?.asset == null) return false;
    return platform == UpdatePlatform.macos;
  }

  /// Downloads and installs the macOS DMG in place, or opens the release page.
  Future<void> applyUpdate() async {
    if (_updatesDisabled) return;
    final update = _availableUpdate;
    if (update == null) return;
    _installError = null;

    if (canInstallDirectly) {
      _isDownloading = true;
      _downloadProgress = 0;
      notifyListeners();
      void onProgress(int received, int total) {
        _downloadProgress = total > 0 ? received / total : 0;
        notifyListeners();
      }

      try {
        await _service.downloadAndInstallMacos(
          update,
          onProgress: onProgress,
        );
      } catch (e) {
        _installError = e;
      } finally {
        _isDownloading = false;
        notifyListeners();
      }
    } else {
      await openReleasePage();
    }
  }

  /// Opens the GitHub release page in the user's browser.
  Future<void> openReleasePage() async {
    final update = _availableUpdate;
    if (update == null) return;
    try {
      await _service.openReleasePage(update);
    } catch (e) {
      _installError = e;
      notifyListeners();
    }
  }
}
