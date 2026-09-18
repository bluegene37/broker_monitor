/// Decides when the alarm sound plays. Pure: the controller feeds it the
/// current critical match keys and the clock; it never touches audio.
class AlarmScheduler {
  AlarmScheduler({required this.repeatEvery, required this.repeatEnabled});

  Duration repeatEvery;
  bool repeatEnabled;

  Set<String> _keys = const {};
  bool _acknowledged = false;
  DateTime? _lastPlayedAt;

  /// True while there are critical matches nobody has acknowledged.
  bool get isActive => _keys.isNotEmpty && !_acknowledged;

  /// Feed the critical keys seen on this poll. Returns true when a key not
  /// seen before arrived, meaning the sound should play right now.
  bool update(Set<String> criticalKeys, DateTime now) {
    final fresh = criticalKeys.difference(_keys).isNotEmpty;
    _keys = Set.unmodifiable(criticalKeys);
    if (_keys.isEmpty) _acknowledged = false;
    if (fresh) {
      _acknowledged = false;
      _lastPlayedAt = now;
    }
    return fresh;
  }

  /// Poll this on a timer; true when a repeat is owed.
  bool due(DateTime now) {
    if (!repeatEnabled || !isActive) return false;
    final last = _lastPlayedAt;
    if (last != null && now.difference(last) < repeatEvery) return false;
    _lastPlayedAt = now;
    return true;
  }

  void acknowledge() => _acknowledged = true;
}
