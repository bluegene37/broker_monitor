import 'package:audioplayers/audioplayers.dart';

/// Plays the bundled alarm clip. One player, restarted on every play so
/// overlapping requests do not stack.
class AlarmService {
  AlarmService({AudioPlayer? player}) : _player = player ?? AudioPlayer();

  final AudioPlayer _player;

  Future<void> play() async {
    await _player.stop();
    await _player.play(AssetSource('sound/alarm.wav'), volume: 1);
  }

  Future<void> dispose() => _player.dispose();
}
