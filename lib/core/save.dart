import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'catalog.dart';

class RoostStore extends ChangeNotifier {
  RoostStore._();
  static final RoostStore instance = RoostStore._();

  late SharedPreferences _p;

  int coins = 0;
  int crystals = 0;
  List<int> upgrades = List<int>.filled(Catalog.upgrades.length, 0);
  final Set<String> chickens = {'default'};
  String selectedChicken = 'default';
  int unlockedZones = 1;
  List<int> bestStars = List<int>.filled(Catalog.zones.length, 0);
  final Set<String> tints = {'gold'};
  int tintIndex = 0;
  final Set<String> achievements = {};
  bool music = true;
  bool sfx = true;
  bool vibration = true;
  int quality = 2;
  bool seenTutorial = false;

  Future<void> load() async {
    _p = await SharedPreferences.getInstance();
    coins = _p.getInt('coins') ?? 0;
    crystals = _p.getInt('crystals') ?? 0;
    upgrades = [
      for (var i = 0; i < Catalog.upgrades.length; i++)
        (_p.getInt('up_$i') ?? 0).clamp(0, Catalog.upgrades[i].maxLevel),
    ];
    chickens
      ..clear()
      ..addAll(_p.getStringList('chickens') ?? const ['default']);
    selectedChicken = _p.getString('chicken') ?? 'default';
    unlockedZones = (_p.getInt('zones') ?? 1).clamp(1, Catalog.zones.length);
    bestStars = [
      for (var i = 0; i < Catalog.zones.length; i++) _p.getInt('star_$i') ?? 0,
    ];
    tints
      ..clear()
      ..addAll(_p.getStringList('tints') ?? const ['gold']);
    tintIndex = _p.getInt('tint') ?? 0;
    achievements
      ..clear()
      ..addAll(_p.getStringList('ach') ?? const []);
    music = _p.getBool('music') ?? true;
    sfx = _p.getBool('sfx') ?? true;
    vibration = _p.getBool('vib') ?? true;
    quality = _p.getInt('quality') ?? 2;
    seenTutorial = _p.getBool('tutorial') ?? false;
    notifyListeners();
  }

  Future<void> _flush() async {
    await _p.setInt('coins', coins);
    await _p.setInt('crystals', crystals);
    for (var i = 0; i < upgrades.length; i++) {
      await _p.setInt('up_$i', upgrades[i]);
    }
    await _p.setStringList('chickens', chickens.toList());
    await _p.setString('chicken', selectedChicken);
    await _p.setInt('zones', unlockedZones);
    for (var i = 0; i < bestStars.length; i++) {
      await _p.setInt('star_$i', bestStars[i]);
    }
    await _p.setStringList('tints', tints.toList());
    await _p.setInt('tint', tintIndex);
    await _p.setStringList('ach', achievements.toList());
    await _p.setBool('music', music);
    await _p.setBool('sfx', sfx);
    await _p.setBool('vib', vibration);
    await _p.setInt('quality', quality);
    await _p.setBool('tutorial', seenTutorial);
    notifyListeners();
  }

  int get totalStars => bestStars.fold<int>(0, (a, b) => a + b);

  int get upgradeRange => upgrades[0];
  int get upgradeWidth => upgrades[1];
  int get upgradeSpin => upgrades[2];
  int get upgradeEnergy => upgrades[3];
  int get upgradeEgg => upgrades[4];

  ChickenDef get chicken {
    return Catalog.chickens.firstWhere(
      (c) => c.id == selectedChicken,
      orElse: () => Catalog.chickens.first,
    );
  }

  Future<bool> buyUpgrade(int index) async {
    final def = Catalog.upgrades[index];
    final lvl = upgrades[index];
    if (lvl >= def.maxLevel) return false;
    final cost = def.costs[lvl];
    if (coins < cost) return false;
    coins -= cost;
    upgrades[index] = lvl + 1;
    await _flush();
    return true;
  }

  Future<bool> buyChicken(ChickenDef def) async {
    if (chickens.contains(def.id)) return false;
    if (coins < def.cost) return false;
    coins -= def.cost;
    chickens.add(def.id);
    selectedChicken = def.id;
    await _flush();
    return true;
  }

  Future<void> selectChicken(String id) async {
    if (!chickens.contains(id)) return;
    selectedChicken = id;
    await _flush();
  }

  Future<bool> buyTint(int index) async {
    final def = Catalog.tints[index];
    if (tints.contains(def.id)) {
      tintIndex = index;
      await _flush();
      return true;
    }
    if (coins < def.cost) return false;
    coins -= def.cost;
    tints.add(def.id);
    tintIndex = index;
    await _flush();
    return true;
  }

  Future<void> markTutorial() async {
    seenTutorial = true;
    await _flush();
  }

  Future<void> setMusic(bool v) async {
    music = v;
    await _flush();
  }

  Future<void> setSfx(bool v) async {
    sfx = v;
    await _flush();
  }

  Future<void> setVibration(bool v) async {
    vibration = v;
    await _flush();
  }

  Future<void> setQuality(int v) async {
    quality = v.clamp(0, 2);
    await _flush();
  }

  Future<void> unlockAchievement(String id) async {
    if (achievements.contains(id)) return;
    achievements.add(id);
    await _flush();
  }

  Future<void> applyRun({
    required int zoneIndex,
    required int coinsGained,
    required int crystalsGained,
    required int stars,
    required bool won,
    required Set<String> newAchievements,
  }) async {
    coins = (coins + coinsGained).clamp(0, 999999);
    crystals = (crystals + crystalsGained).clamp(0, 999999);
    if (won) {
      if (stars > bestStars[zoneIndex]) bestStars[zoneIndex] = stars;
      if (zoneIndex + 1 >= unlockedZones &&
          unlockedZones < Catalog.zones.length) {
        unlockedZones = zoneIndex + 2;
      }
      if (unlockedZones >= Catalog.zones.length) {
        newAchievements.add('cartographer');
      }
    }
    for (final id in newAchievements) {
      achievements.add(id);
    }
    await _flush();
  }
}
