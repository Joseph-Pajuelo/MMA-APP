import 'package:audioplayers/audioplayers.dart';

class SoundService {
  SoundService._();
  static final SoundService instance = SoundService._();

  bool enabled = true;
  AudioPlayer? _hitPlayer;
  AudioPlayer? _missPlayer;
  AudioPlayer? _levelUpPlayer;
  AudioPlayer? _bellPlayer;

  Future<void> _play(AudioPlayer? Function() getter, void Function(AudioPlayer) setter, String asset) async {
    if (!enabled) return;
    try {
      var player = getter();
      if (player == null) {
        player = AudioPlayer();
        setter(player);
      }
      await player.stop();
      await player.play(AssetSource(asset), volume: 0.72);
    } catch (_) {
      // Safe no-op in headless unit tests or restricted web autoplay contexts
    }
  }

  Future<void> playHit() =>
      _play(() => _hitPlayer, (p) => _hitPlayer = p, 'audio/hit.wav');

  Future<void> playMiss() =>
      _play(() => _missPlayer, (p) => _missPlayer = p, 'audio/miss.wav');

  Future<void> playLevelUp() =>
      _play(() => _levelUpPlayer, (p) => _levelUpPlayer = p, 'audio/levelup.wav');

  Future<void> playBell() =>
      _play(() => _bellPlayer, (p) => _bellPlayer = p, 'audio/bell.wav');
}
