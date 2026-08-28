import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/services.dart';

import 'assets.dart';
import 'save.dart';

class AudioHub {
  AudioHub._();
  static final AudioHub instance = AudioHub._();

  final Map<String, AudioPlayer> _pool = {};
  bool _ready = false;

  Future<void> init() async {
    if (_ready) return;
    _ready = true;
  }

  Future<void> play(String path, {bool sting = false, double volume = 0.42}) async {
    final store = RoostStore.instance;
    if (sting && !store.music) return;
    if (!sting && !store.sfx) return;
    try {
      final player = _pool.putIfAbsent(path, AudioPlayer.new);
      await player.stop();
      await player.setVolume(volume);
      await player.play(AssetSource(path.replaceFirst('assets/', '')));
    } catch (_) {}
  }

  void tap() => play(A.sTap, volume: 0.28);
  void open() => play(A.sOpen, volume: 0.30);
  void close() => play(A.sClose, volume: 0.30);
  void coin() => play(A.sCoin, volume: 0.32);
  void crystal() => play(A.sCrystal, volume: 0.32);
  void lantern() => play(A.sLantern, volume: 0.30);
  void repel() => play(A.sRepel, volume: 0.18);
  void eggBreak() => play(A.sEggBreak, volume: 0.26);
  void chase() => play(A.sChase, sting: true, volume: 0.34);
  void victory() => play(A.sVictory, sting: true, volume: 0.36);
  void defeat() => play(A.sDefeat, sting: true, volume: 0.32);
  void reward() => play(A.sReward, sting: true, volume: 0.34);
  void deliver() => play(A.sDeliver, sting: true, volume: 0.34);

  void buzz() {
    if (!RoostStore.instance.vibration) return;
    HapticFeedback.lightImpact();
  }

  void buzzHeavy() {
    if (!RoostStore.instance.vibration) return;
    HapticFeedback.mediumImpact();
  }
}
