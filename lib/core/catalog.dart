import 'assets.dart';

class ZoneDef {
  const ZoneDef({
    required this.id,
    required this.name,
    required this.blurb,
    required this.background,
  });
  final String id;
  final String name;
  final String blurb;
  final String background;
}

class UpgradeDef {
  const UpgradeDef({
    required this.id,
    required this.name,
    required this.blurb,
    required this.costs,
  });
  final String id;
  final String name;
  final String blurb;
  final List<int> costs;
  int get maxLevel => costs.length;
}

class ChickenDef {
  const ChickenDef({
    required this.id,
    required this.name,
    required this.blurb,
    required this.spriteIndex,
    required this.cost,
  });
  final String id;
  final String name;
  final String blurb;
  final int spriteIndex;
  final int cost;
  bool get free => cost <= 0;
}

class AchievementDef {
  const AchievementDef({
    required this.id,
    required this.name,
    required this.blurb,
  });
  final String id;
  final String name;
  final String blurb;
}

class LightTintDef {
  const LightTintDef({
    required this.id,
    required this.name,
    required this.cost,
  });
  final String id;
  final String name;
  final int cost;
}

class Catalog {
  static const privacyUrl = 'https://roostfall.com/privacy-policy.html';
  static const supportUrl = 'https://roostfall.com/support.html';

  static const zones = [
    ZoneDef(
      id: 'farm',
      name: 'Moonlit Farm',
      blurb: 'Learn the light on quiet night fields.',
      background: A.bgFarm,
    ),
    ZoneDef(
      id: 'forest',
      name: 'Misty Forest',
      blurb: 'Shadows hide between the moonlit trees.',
      background: A.bgForest,
    ),
    ZoneDef(
      id: 'barn',
      name: 'Old Barn',
      blurb: 'Narrow yards and restless mechanisms.',
      background: A.bgBarn,
    ),
    ZoneDef(
      id: 'corn',
      name: 'Cornfield',
      blurb: 'Tall rows, risky coin trails, less light.',
      background: A.bgCorn,
    ),
    ZoneDef(
      id: 'mill',
      name: 'Abandoned Mill',
      blurb: 'Broken carts and a hungrier night.',
      background: A.bgMill,
    ),
    ZoneDef(
      id: 'valley',
      name: 'Moonlit Valley',
      blurb: 'The longest chase under a full moon.',
      background: A.bgValley,
    ),
  ];

  static const upgrades = [
    UpgradeDef(
      id: 'range',
      name: 'Light Range',
      blurb: 'How far the lantern beam reaches.',
      costs: [60, 140, 260, 480, 820],
    ),
    UpgradeDef(
      id: 'width',
      name: 'Light Width',
      blurb: 'How wide the cone of safety is.',
      costs: [70, 150, 280, 500, 860],
    ),
    UpgradeDef(
      id: 'spin',
      name: 'Rotation Speed',
      blurb: 'How quickly the beam turns.',
      costs: [50, 120, 230, 420, 740],
    ),
    UpgradeDef(
      id: 'energy',
      name: 'Light Energy',
      blurb: 'Bigger reserve and slower drain.',
      costs: [80, 170, 310, 540, 900],
    ),
    UpgradeDef(
      id: 'egg',
      name: 'Egg Durability',
      blurb: 'The glowing egg withstands more hits.',
      costs: [90, 190, 340, 580, 940],
    ),
  ];

  static const chickens = [
    ChickenDef(
      id: 'default',
      name: 'Default',
      blurb: 'A brave farm hen with a steady gait.',
      spriteIndex: 0,
      cost: 0,
    ),
    ChickenDef(
      id: 'hood',
      name: 'Night Hood',
      blurb: 'A blue kerchief for moonlit runs.',
      spriteIndex: 1,
      cost: 400,
    ),
    ChickenDef(
      id: 'cap',
      name: 'Feather Cap',
      blurb: 'Beaded charm and a lucky plume.',
      spriteIndex: 3,
      cost: 800,
    ),
    ChickenDef(
      id: 'farmer',
      name: 'Farmer',
      blurb: 'Speckled coat and a work collar.',
      spriteIndex: 2,
      cost: 1200,
    ),
  ];

  static const tints = [
    LightTintDef(id: 'gold', name: 'Lantern Gold', cost: 0),
    LightTintDef(id: 'cyan', name: 'Moon Cyan', cost: 350),
    LightTintDef(id: 'white', name: 'Harvest White', cost: 350),
  ];

  static const achievements = [
    AchievementDef(
      id: 'first_light',
      name: 'First Light',
      blurb: 'Repel a shadow with the lantern beam.',
    ),
    AchievementDef(
      id: 'coin_hunter',
      name: 'Coin Hunter',
      blurb: 'Collect 100 coins in a single night.',
    ),
    AchievementDef(
      id: 'night_survivor',
      name: 'Night Survivor',
      blurb: 'Finish a run after Night Chase begins.',
    ),
    AchievementDef(
      id: 'egg_keeper',
      name: 'Egg Keeper',
      blurb: 'Deliver an egg still worth 80 or more.',
    ),
    AchievementDef(
      id: 'golden_finder',
      name: 'Golden Finder',
      blurb: 'Pick up a rare golden egg.',
    ),
    AchievementDef(
      id: 'cartographer',
      name: 'Cartographer',
      blurb: 'Open every night zone on the map.',
    ),
  ];
}
