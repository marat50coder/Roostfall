import 'dart:math';

import '../core/assets.dart';
import '../core/save.dart';

enum Kind {
  coin,
  bigCoin,
  crystal,
  goldenEgg,
  lamp,
  lantern,
  altar,
  totem,
  shadow,
  chaser,
  crate,
  planks,
  logs,
  fence,
  cart,
  fallenTree,
  gate,
  trap,
  signpost,
  tree,
  bush,
  rock,
  plant,
  barn,
  house,
  moonGate,
  nest,
  coop,
}

class Spark {
  Spark(this.x, this.y, this.vx, this.vy, this.life, this.maxLife, this.gold);
  double x, y, vx, vy, life, maxLife;
  bool gold;
}

class Prop {
  Prop(
    this.kind,
    this.x,
    this.y, {
    this.variant = 0,
    this.hp = 1,
    this.radius = 0.08,
  });
  Kind kind;
  double x;
  double y;
  int variant;
  double hp;
  double radius;
  bool dead = false;
  double phase = 0;
  double burn = 0;
  double seen = 0;
}

class RunOutcome {
  RunOutcome({
    required this.won,
    required this.zoneIndex,
    required this.coins,
    required this.crystals,
    required this.eggValue,
    required this.stars,
    required this.chased,
    required this.penalty,
    required this.achievements,
  });
  final bool won;
  final int zoneIndex;
  final int coins;
  final int crystals;
  final int eggValue;
  final int stars;
  final bool chased;
  final int penalty;
  final Set<String> achievements;
}

class World {
  static const xSpan = 0.46;
  static const ySpan = 3.55;
  static const bound = 1.05;
  static const chickenScreenY = 0.68;
  static const aspect = 9 / 16;
  static const trackLen = 2.35;
}

class RunSim {
  RunSim(this.zoneIndex) {
    _build();
  }

  final int zoneIndex;
  final Random _rng = Random();

  double distance = 0;
  double speed = 0;
  double chickenX = 0;
  double aimX = 0;
  double lightAngle = 0;
  double energy = 100;
  double maxEnergy = 100;
  double egg = 100;
  int coins = 0;
  int crystals = 0;
  bool chasing = false;
  bool paused = false;
  bool ended = false;
  bool won = false;
  double hitCool = 0;
  double time = 0;
  double chaseAt = 0.70;
  bool goldFound = false;
  bool repelled = false;
  bool chaseCompleted = false;
  bool chaseAnnounced = false;
  bool delivering = false;
  double deliverT = 0;
  final List<String> cues = [];

  late double range;
  late double halfCone;
  late double drain;
  late double steer;
  late int eggArmor;
  late double baseSpeed;

  final List<Prop> props = [];
  final List<Spark> sparks = [];

  void _build() {
    final s = RoostStore.instance;
    final d = zoneIndex;
    maxEnergy = 100 + s.upgradeEnergy * 14;
    energy = maxEnergy;
    range = 0.082 + s.upgradeRange * 0.014;
    halfCone = 0.46 + s.upgradeWidth * 0.06;
    drain = max(1.05, 1.55 - s.upgradeEnergy * 0.10);
    steer = 7.6;
    eggArmor = 22 - s.upgradeEgg * 3;
    baseSpeed = 0.024 + d * 0.0014;
    chaseAt = World.trackLen * (0.68 - d * 0.012);
    egg = 100;
    aimX = 0;
    chickenX = 0;

    bool occupied(double x, double y, double r, Kind kind) {
      final placingDanger = isHazard(kind) || kind == Kind.shadow;
      final placingSafe = isPickup(kind);
      for (final p in props) {
        final dx = (p.x - x).abs();
        final dy = (p.y - y).abs();
        final otherDanger = isHazard(p.kind) || p.kind == Kind.shadow;
        final otherSafe = isPickup(p.kind);
        final mixed = (placingDanger && otherSafe) || (placingSafe && otherDanger);
        final needX = p.radius + r + (mixed ? 0.20 : 0.08);
        final needY = (p.radius + r) * (mixed ? 0.62 : 0.42) + (mixed ? 0.048 : 0.028);
        if (dx < needX && dy < needY) return true;
      }
      return false;
    }

    bool add(
      Kind k,
      double x,
      double y, {
      int variant = 0,
      double r = 0.08,
      double hp = 1,
      int tries = 14,
      bool force = false,
    }) {
      var px = x.clamp(-World.bound, World.bound);
      var py = y;
      for (var i = 0; i < tries; i++) {
        if (force || !occupied(px, py, r, k)) {
          props.add(
            Prop(k, px, py, variant: variant, radius: r, hp: hp),
          );
          return true;
        }
        px = (x + (_rng.nextDouble() - 0.5) * 0.40).clamp(-World.bound, World.bound);
        py = (y + (_rng.nextDouble() - 0.5) * 0.06)
            .clamp(0.04, World.trackLen - 0.08);
      }
      return false;
    }

    add(Kind.moonGate, 0, World.trackLen - 0.05, r: 0.16, force: true);
    add(Kind.nest, 0, World.trackLen - 0.02, r: 0.12, force: true);
    add(Kind.coop, 0, World.trackLen + 0.03, r: 0.18, force: true);
    add(Kind.chaser, 0, -0.08, r: 0.14, hp: 99, force: true);

    const lanes = [-0.52, 0.0, 0.52];
    final end = World.trackLen - 0.12;
    final obs = [
      Kind.crate,
      Kind.planks,
      Kind.logs,
      Kind.fence,
      Kind.cart,
      Kind.fallenTree,
      Kind.gate,
      Kind.trap,
      Kind.rock,
    ];
    for (var y = 0.14; y < end; y += 0.145 - d * 0.006) {
      var lane = lanes[_rng.nextInt(3)];
      if (d < 2 && lane == 0 && _rng.nextBool()) {
        lane = lanes[_rng.nextBool() ? 0 : 2];
      }
      add(
        obs[_rng.nextInt(obs.length)],
        lane,
        y,
        variant: _rng.nextInt(4),
        r: 0.085,
      );
    }
    add(Kind.signpost, _side(), 0.11, r: 0.08);

    final shadowGap = 0.10 - d * 0.006;
    for (var y = 0.14; y < end; y += shadowGap) {
      final side = _rng.nextBool() ? 1.0 : -1.0;
      add(
        Kind.shadow,
        side * (0.24 + _rng.nextDouble() * 0.34),
        y,
        r: 0.095,
        hp: 1.0,
      );
    }

    final coinGap = 0.034 - d * 0.0010;
    for (var y = 0.06; y < end; y += coinGap) {
      final lane = lanes[_rng.nextInt(3)];
      add(Kind.coin, lane, y, variant: _rng.nextInt(4), r: 0.042, tries: 12);
    }
    for (var y = 0.16; y < end; y += 0.15 - d * 0.005) {
      add(Kind.crystal, lanes[_rng.nextInt(3)], y, r: 0.05, tries: 12);
    }
    if (d >= 2 && _rng.nextDouble() < 0.7) {
      add(
        Kind.goldenEgg,
        lanes[_rng.nextBool() ? 0 : 2],
        World.trackLen * 0.55,
        r: 0.06,
      );
    }
    if (_rng.nextDouble() < 0.6) {
      add(Kind.bigCoin, lanes[1], World.trackLen * 0.32, r: 0.055, tries: 8);
    }

    for (var y = 0.18; y < end; y += 0.22) {
      add(Kind.lamp, _rng.nextDouble() * 0.5 - 0.25, y, r: 0.06, tries: 8);
    }
    add(Kind.lantern, 0.18, World.trackLen * 0.22, r: 0.06, tries: 8);
    add(Kind.altar, -0.22, World.trackLen * 0.48, r: 0.08, tries: 8);
    add(Kind.totem, 0.26, World.trackLen * 0.72, r: 0.08, tries: 8);

    final decorN = 28;
    for (var i = 0; i < decorN; i++) {
      final t = i / decorN;
      add(
        Kind.tree,
        _side(),
        0.05 + t * end,
        variant: _rng.nextInt(4),
        r: 0.11,
        tries: 8,
      );
      add(
        Kind.bush,
        _side(),
        0.07 + t * end,
        variant: _rng.nextInt(4),
        r: 0.09,
        tries: 8,
      );
      add(
        Kind.plant,
        _side(),
        0.06 + t * end,
        variant: _rng.nextInt(4),
        r: 0.08,
        tries: 8,
      );
    }
  }

  double _side() =>
      (_rng.nextBool() ? 1 : -1) * (0.88 + _rng.nextDouble() * 0.16);

  void tap() {}

  void steerTo(double x) {
    aimX = x.clamp(-World.bound, World.bound);
  }

  void steerStick(double nx) {
    aimX = (nx * World.bound * 0.76).clamp(-World.bound, World.bound);
  }

  void aimLight(double angle) {
    var d = angle - lightAngle;
    while (d > pi) {
      d -= 2 * pi;
    }
    while (d < -pi) {
      d += 2 * pi;
    }
    lightAngle += d * 0.56;
  }

  void releaseLight() {}

  static bool isHazard(Kind k) {
    switch (k) {
      case Kind.crate:
      case Kind.planks:
      case Kind.logs:
      case Kind.fence:
      case Kind.cart:
      case Kind.fallenTree:
      case Kind.gate:
      case Kind.trap:
      case Kind.rock:
        return true;
      default:
        return false;
    }
  }

  static bool isPickup(Kind k) {
    switch (k) {
      case Kind.coin:
      case Kind.bigCoin:
      case Kind.crystal:
      case Kind.goldenEgg:
      case Kind.lamp:
      case Kind.lantern:
      case Kind.altar:
      case Kind.totem:
        return true;
      default:
        return false;
    }
  }

  static bool isGoal(Kind k) {
    switch (k) {
      case Kind.nest:
      case Kind.coop:
      case Kind.moonGate:
        return true;
      default:
        return false;
    }
  }

  static bool isDecor(Kind k) {
    switch (k) {
      case Kind.tree:
      case Kind.bush:
      case Kind.plant:
      case Kind.barn:
      case Kind.house:
      case Kind.signpost:
      case Kind.moonGate:
      case Kind.nest:
      case Kind.coop:
        return true;
      default:
        return false;
    }
  }

  double get reach {
    final weak = energy < 18 ? 0.62 + energy / 18 * 0.38 : 1.0;
    return range * weak;
  }

  bool lit(Prop p) {
    final d = _visual(p);
    final reach = this.reach * World.ySpan;
    if (d.dist < 0.0008 || d.dist > reach) return false;
    final lx = sin(lightAngle);
    final ly = cos(lightAngle);
    final dot = (d.dx * lx + d.dy * ly) / d.dist;
    return acos(dot.clamp(-1.0, 1.0)) <= halfCone;
  }

  ({double dx, double dy, double dist}) _visual(Prop p) {
    final dx = (p.x - chickenX) * World.xSpan * World.aspect;
    final dy = (p.y - distance) * World.ySpan;
    return (dx: dx, dy: dy, dist: sqrt(dx * dx + dy * dy));
  }

  bool _spriteHit(Prop p, {double pad = 0}) {
    final d = _visual(p);
    if (d.dy.abs() > 0.10) return false;
    final obj = 0.030 * scale(p.kind) + pad;
    const hen = 0.042;
    final r = obj + hen;
    return d.dist <= r;
  }

  void tick(double dt) {
    if (paused || ended) return;
    time += dt;
    if (delivering) {
      _deliverTick(dt);
      return;
    }
    hitCool = max(0, hitCool - dt);
    final mul = chasing ? 1.18 : 1.0;
    final ramp = 1 + time * 0.038 + distance * 0.22;
    speed = baseSpeed * min(ramp, 2.35) * mul;
    if (hitCool > 0.7) speed *= 0.62;
    distance += speed * dt;

    chickenX += (aimX - chickenX) * min(1.0, dt * steer);
    chickenX = chickenX.clamp(-World.bound, World.bound);

    energy = max(0, energy - drain * dt * (chasing ? 1.12 : 1));

    if (!chasing && distance >= chaseAt) {
      chasing = true;
      if (!chaseAnnounced) {
        chaseAnnounced = true;
        cues.add('chase');
      }
    }
    if (distance >= World.trackLen - 0.02) {
      delivering = true;
      cues.add('win');
      return;
    }

    for (final p in props) {
      if (p.dead) continue;
      p.phase += dt;
      _updateSeen(p, dt);
      if (p.kind == Kind.shadow) {
        _shadow(p, dt);
      } else if (p.kind == Kind.chaser) {
        _chaser(p, dt);
      } else {
        _touch(p);
      }
    }

    for (final s in sparks) {
      s.x += s.vx * dt;
      s.y += s.vy * dt;
      s.life -= dt;
    }
    sparks.removeWhere((s) => s.life <= 0);
  }

  void _updateSeen(Prop p, double dt) {
    if (isGoal(p.kind)) {
      p.seen = 1;
      return;
    }
    if (p.kind == Kind.chaser && chasing) {
      p.seen = 1;
      return;
    }
    final hide = isHazard(p.kind) || p.kind == Kind.shadow;
    if (hide) {
      p.seen = lit(p)
          ? min(1.0, p.seen + dt * 9)
          : max(0.0, p.seen - dt * 6);
    } else if (isDecor(p.kind)) {
      p.seen = lit(p)
          ? min(1.0, p.seen + dt * 7)
          : max(0.18, p.seen - dt * 3);
    } else {
      p.seen = lit(p)
          ? min(1.0, p.seen + dt * 8)
          : max(0.28, p.seen - dt * 3);
    }
  }

  void _deliverTick(double dt) {
    deliverT = min(1.0, deliverT + dt / 2.15);
    chickenX += (0 - chickenX) * min(1.0, dt * 5.2);
    final nestY = World.trackLen - 0.02;
    distance += (nestY - distance) * min(1.0, dt * 4.4);
    if ((deliverT * 14).floor() != ((deliverT - dt / 2.15) * 14).floor()) {
      _burst(0, nestY, deliverT > 0.45);
    }
    for (final s in sparks) {
      s.x += s.vx * dt;
      s.y += s.vy * dt;
      s.life -= dt;
    }
    sparks.removeWhere((s) => s.life <= 0);
    if (deliverT >= 1) _finish(true);
  }

  void _shadow(Prop p, double dt) {
    final dx = chickenX - p.x;
    final dy = distance - p.y;
    final dist = sqrt(dx * dx + dy * dy) + 0.0001;
    if (lit(p)) {
      p.burn = min(1.0, p.burn + dt * 3.4);
      p.hp -= dt * 4.6;
      p.x -= dx / dist * dt * 0.08;
      if (p.hp <= 0) {
        p.dead = true;
        repelled = true;
        cues.add('repel');
        _burst(p.x, p.y, false);
      }
    } else {
      p.burn = max(0.0, p.burn - dt * 2.2);
      final rush = 0.10 + zoneIndex * 0.012 + (chasing ? 0.03 : 0);
      p.x += dx / dist * dt * rush;
      p.y += dy / dist * dt * (0.035 + zoneIndex * 0.005);
      if (hitCool <= 0 && _spriteHit(p, pad: 0.006)) _hit();
    }
  }

  void _chaser(Prop p, double dt) {
    if (!chasing) {
      p.y = distance - 0.14;
      p.x += (chickenX - p.x) * dt * 0.6;
      return;
    }
    if (lit(p)) {
      p.burn = 1;
      p.y -= dt * 0.04;
    } else {
      p.burn = max(0.0, p.burn - dt);
      p.y += ((distance - 0.06) - p.y) * dt * 1.7;
      p.x += (chickenX - p.x) * dt * 1.35;
    }
    if (_spriteHit(p, pad: 0.01)) {
      _finish(false);
    }
  }

  void _touch(Prop p) {
    if (isDecor(p.kind)) return;
    if (!_spriteHit(p, pad: isPickup(p.kind) ? 0.004 : 0)) return;
    final dx = p.x - chickenX;
    switch (p.kind) {
      case Kind.coin:
        p.dead = true;
        coins += 1;
        cues.add('coin');
        _burst(p.x, p.y, true);
      case Kind.bigCoin:
        p.dead = true;
        coins += 8;
        cues.add('coin');
        _burst(p.x, p.y, true);
      case Kind.crystal:
        p.dead = true;
        crystals += 1;
        energy = min(maxEnergy, energy + 26);
        cues.add('crystal');
        _burst(p.x, p.y, false);
      case Kind.goldenEgg:
        p.dead = true;
        goldFound = true;
        egg = min(100, egg + 18);
        coins += 12;
        cues.add('coin');
      case Kind.lamp:
      case Kind.lantern:
      case Kind.altar:
      case Kind.totem:
        p.dead = true;
        energy = min(maxEnergy, energy + 38);
        cues.add('lamp');
        _burst(p.x, p.y, false);
      case Kind.crate:
      case Kind.planks:
      case Kind.logs:
      case Kind.fence:
      case Kind.cart:
      case Kind.fallenTree:
      case Kind.gate:
      case Kind.trap:
      case Kind.rock:
        if (hitCool <= 0) {
          _hit();
          chickenX = (chickenX + (dx > 0 ? -0.05 : 0.05))
              .clamp(-World.bound, World.bound);
        }
      default:
        break;
    }
  }

  void _hit() {
    hitCool = 1.15;
    egg = max(0, egg - eggArmor);
    cues.add('hit');
    _burst(chickenX, distance, false);
    if (egg <= 0) _finish(false);
  }

  void _burst(double x, double y, bool gold) {
    final n = RoostStore.instance.quality == 0
        ? 0
        : (RoostStore.instance.quality == 1 ? 5 : 9);
    for (var i = 0; i < n; i++) {
      sparks.add(
        Spark(
          x,
          y,
          (_rng.nextDouble() - 0.5) * 0.7,
          (_rng.nextDouble() - 0.5) * 0.4,
          0.35 + _rng.nextDouble() * 0.25,
          0.6,
          gold,
        ),
      );
    }
  }

  void _finish(bool success) {
    if (ended) return;
    ended = true;
    won = success;
    if (success && chasing) chaseCompleted = true;
    if (!success) cues.add('lose');
  }

  RunOutcome outcome() {
    final gained = achievements();
    var payout = coins;
    var penalty = 0;
    var stars = 0;
    if (won) {
      payout += (egg * 0.35).round();
      if (chaseCompleted) payout += (coins * 0.45).round() + 20;
      if (goldFound) payout += 30;
      stars = 1;
      if (egg >= 60) stars = 2;
      if (egg >= 80 && chaseCompleted) stars = 3;
    } else {
      penalty = min(50, payout);
      payout = max(0, payout - penalty);
    }
    return RunOutcome(
      won: won,
      zoneIndex: zoneIndex,
      coins: payout,
      crystals: crystals,
      eggValue: egg.round(),
      stars: stars,
      chased: chaseCompleted,
      penalty: penalty,
      achievements: gained,
    );
  }

  Set<String> achievements() {
    final a = <String>{};
    if (repelled) a.add('first_light');
    if (coins >= 100) a.add('coin_hunter');
    if (won && chaseCompleted) a.add('night_survivor');
    if (won && egg >= 80) a.add('egg_keeper');
    if (goldFound) a.add('golden_finder');
    return a;
  }

  static String sprite(Prop p) {
    switch (p.kind) {
      case Kind.coin:
        return A.coin(p.variant % 4);
      case Kind.bigCoin:
        return A.coinLarge;
      case Kind.crystal:
        return A.crystal;
      case Kind.goldenEgg:
        return A.eggGold;
      case Kind.lamp:
        return A.lamp;
      case Kind.lantern:
        return A.lantern;
      case Kind.altar:
        return A.altar;
      case Kind.totem:
        return A.totem;
      case Kind.shadow:
        return A.shadow;
      case Kind.chaser:
        return A.chaser;
      case Kind.crate:
        return A.crate;
      case Kind.planks:
        return A.planks;
      case Kind.logs:
        return A.logs;
      case Kind.fence:
        return A.fence;
      case Kind.cart:
        return A.cart;
      case Kind.fallenTree:
        return A.fallenTree;
      case Kind.gate:
        return A.gate;
      case Kind.trap:
        return A.trap(p.variant % 4);
      case Kind.signpost:
        return A.signpost;
      case Kind.tree:
        return A.tree(p.variant % 4);
      case Kind.bush:
        return A.bush(p.variant % 4);
      case Kind.rock:
        return A.rock(p.variant % 4);
      case Kind.plant:
        return A.plant(p.variant % 4);
      case Kind.barn:
        return A.barn;
      case Kind.house:
        return A.house;
      case Kind.moonGate:
        return A.moonGate;
      case Kind.nest:
        return A.nest;
      case Kind.coop:
        return A.coop;
    }
  }

  static double scale(Kind k) {
    switch (k) {
      case Kind.tree:
      case Kind.barn:
      case Kind.house:
      case Kind.coop:
      case Kind.moonGate:
      case Kind.chaser:
        return 1.35;
      case Kind.gate:
      case Kind.cart:
      case Kind.fallenTree:
      case Kind.altar:
      case Kind.totem:
      case Kind.nest:
        return 1.15;
      case Kind.coin:
      case Kind.crystal:
        return 0.72;
      default:
        return 1.0;
    }
  }
}
