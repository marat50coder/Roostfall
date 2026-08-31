import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'odds.dart';

class RoostStore extends ChangeNotifier {
  RoostStore._();
  static final RoostStore instance = RoostStore._();

  static const _kZeni = 'zeni_v1';
  static const _kSound = 'sound_v1';
  static const _kMode = 'mode_v1';

  late SharedPreferences _prefs;
  double zeni = 10000;
  bool soundOn = true;
  RoadMode mode = RoadMode.easy;

  Future<void> load() async {
    _prefs = await SharedPreferences.getInstance();
    zeni = _prefs.getDouble(_kZeni) ?? 10000;
    soundOn = _prefs.getBool(_kSound) ?? true;
    final int? raw = _prefs.getInt(_kMode);
    if (raw != null && raw >= 0 && raw < RoadMode.values.length) {
      mode = RoadMode.values[raw];
    }
    notifyListeners();
  }

  Future<void> setSound(bool on) async {
    soundOn = on;
    await _prefs.setBool(_kSound, on);
    notifyListeners();
  }

  Future<void> setMode(RoadMode next) async {
    mode = next;
    await _prefs.setInt(_kMode, next.index);
    notifyListeners();
  }

  Future<void> addZeni(double delta) async {
    zeni = (zeni + delta).clamp(0, 99999999);
    await _prefs.setDouble(_kZeni, zeni);
    notifyListeners();
  }
}
