import 'package:audioplayers/audioplayers.dart';

import 'assets.dart';
import 'save.dart';

class AudioHub {
  AudioHub._();
  static final AudioHub instance = AudioHub._();

  AudioPlayer? _fxSlot;
  AudioPlayer? _loopSlot;
  bool _ready = false;

  // Players are built on first use so a muted session never spins up the
  // platform side at all.
  AudioPlayer get _fx => _fxSlot ??= AudioPlayer();
  AudioPlayer get _loop => _loopSlot ??= AudioPlayer();

  Future<void> init() async {
    if (_ready || !RoostStore.instance.soundOn) return;
    try {
      await _fx.setReleaseMode(ReleaseMode.stop);
      await _loop.setReleaseMode(ReleaseMode.loop);
      await _loop.setVolume(0.28);
      _ready = true;
    } catch (_) {}
  }

  Future<void> tap() => _one(A.tap, 0.7);
  Future<void> pick() => _one(A.select, 0.55);
  Future<void> fail() => _one(A.error, 0.8);
  Future<void> smash() => _one(A.defeat, 0.9);
  Future<void> win() => _one(A.victory, 0.85);
  Future<void> cash() => _one(A.reward, 0.8);
  Future<void> done() => _one(A.complete, 0.75);

  Future<void> startLoop() async {
    if (!RoostStore.instance.soundOn) return;
    try {
      await init();
      await _loop.stop();
      await _loop.play(AssetSource(A.menuLoop.replaceFirst('assets/', '')));
    } catch (_) {}
  }

  Future<void> hushLoop() async {
    if (_loopSlot == null) return;
    try {
      await _loopSlot!.stop();
    } catch (_) {}
  }

  Future<void> _one(String path, double vol) async {
    if (!RoostStore.instance.soundOn) return;
    try {
      await init();
      await _fx.stop();
      await _fx.setVolume(vol);
      await _fx.play(AssetSource(path.replaceFirst('assets/', '')));
    } catch (_) {}
  }
}
