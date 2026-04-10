import 'package:audioplayers/audioplayers.dart';

class SoundService {
  static final SoundService _singleton = SoundService._internal();
  static SoundService get instance => _singleton;
  factory SoundService() => _singleton;
  SoundService._internal();
  final Map<String, AudioPlayer> _players = {};
  bool enabled = true;
  Future<void> init() async {}
  AudioPlayer _playerFor(String name) {
    return _players.putIfAbsent(name, () {
      final p = AudioPlayer();
      try {
        p.setReleaseMode(ReleaseMode.stop);
        p.setPlayerMode(PlayerMode.lowLatency);
      } catch (_) {}
      return p;
    });
  }

  Future<void> play(String name) async {
    if (!enabled) return;
    try {
      final p = _playerFor(name);
      await p.stop();
      await p.setVolume(1.0);
      await p.play(AssetSource('sounds/$name.wav'));
    } catch (_) {}
  }

  Future<void> playTap() => play('tap');
  Future<void> playFail() => play('fail');
  Future<void> playGameOver() => play('gameover');
  Future<void> playLevelUp() => play('levelup');
  Future<void> dispose() async {
    for (final p in _players.values) {
      try {
        await p.dispose();
      } catch (_) {}
    }
    _players.clear();
  }
}
