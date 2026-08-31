import 'dart:math';

import '../core/assets.dart';
import '../core/odds.dart';

enum RoundPhase { idle, hopping, landed, dying, smashed, cashed }

/// A car sliding top to bottom down one lane. [y] is a fraction of the
/// canvas height measured at the car centre.
class CarGhost {
  CarGhost({
    required this.lane,
    required this.art,
    required this.y,
    required this.speed,
    this.killer = false,
    this.pastBarrier = false,
  });

  final int lane;
  final String art;
  bool killer;
  double y;
  double speed;
  double current = 0;
  bool pastBarrier;
  bool didHit = false;
}

/// One feather flung off the hen on impact. Offsets are in canvas-heights
/// relative to the hatch, matching the original burst.
class FeatherBit {
  FeatherBit({
    required this.part,
    required this.x,
    required this.y,
    required this.vx,
    required this.vy,
    required this.spin,
    required this.scale,
    this.angle = 0,
  });

  final int part;
  double x;
  double y;
  double vx;
  double vy;
  double spin;
  double scale;
  double angle;
  double life = 0;

  double get opacity => (1.0 - life / 1.6).clamp(0.0, 1.0);
}

/// One closed-road barrier. [t] is the drop-in animation, 0 → 1.
class LaneGate {
  LaneGate(this.lane, {this.t = 0});

  final int lane;
  double t;

  bool get dropped => t >= 0.38;
  bool get ready => t >= 1;
}

class RoadWorld {
  RoadWorld({Random? rng}) : rng = rng ?? Random();

  final Random rng;

  static const double carEnter = -0.42;
  static const double deathEnter = -0.55;
  static const double carLeave = 1.55;
  static const double hatchAt = 0.626;
  static const double barrierStop = 0.205;
  static const double gateDropSec = 0.22;
  static const double winSec = 1.30;

  /// How many open lanes ahead of the hen still get traffic. Farther lanes
  /// stay empty so a car is never already mid-road when the camera arrives.
  static const int visibleAhead = 2;

  ModeSpec spec = Odds.easy;
  RoundPhase phase = RoundPhase.idle;

  int step = -1;
  bool hopCrash = false;
  double bet = 3;
  double lastPayout = 0;
  double winT = 0;
  double _spawnWait = 0.55;
  bool justSmashed = false;

  final List<CarGhost> cars = <CarGhost>[];
  final List<LaneGate> gates = <LaneGate>[];
  final List<FeatherBit> feathers = <FeatherBit>[];
  final Set<int> traps = <int>{};

  double get mult => step < 0 ? 1.0 : spec.at(step);
  double get cashValue {
    if (step < 0) return 0;
    if (phase == RoundPhase.smashed || phase == RoundPhase.dying) return 0;
    if (phase == RoundPhase.hopping && hopCrash) return 0;
    return bet * spec.at(step);
  }

  bool get inRound =>
      phase == RoundPhase.hopping ||
      phase == RoundPhase.landed ||
      phase == RoundPhase.dying;
  bool get lastLane => step >= spec.steps - 1;
  bool get celebrating => phase == RoundPhase.cashed;

  bool gated(int lane) => gates.any((LaneGate g) => g.lane == lane);

  void resetIdle() {
    phase = RoundPhase.idle;
    step = -1;
    hopCrash = false;
    lastPayout = 0;
    winT = 0;
    justSmashed = false;
    _spawnWait = 0.55;
    cars.clear();
    gates.clear();
    feathers.clear();
    traps.clear();
  }

  void beginRound(ModeSpec next, double stake) {
    spec = next;
    bet = stake;
    phase = RoundPhase.landed;
    step = -1;
    hopCrash = false;
    lastPayout = 0;
    winT = 0;
    justSmashed = false;
    _spawnWait = 0.35;
    cars.clear();
    gates.clear();
    feathers.clear();
    traps
      ..clear()
      ..addAll(Odds.drawTraps(spec, rng));
  }

  bool commitHop({bool? crash}) {
    final int target = step + 1;
    hopCrash = crash ?? traps.contains(target);
    phase = RoundPhase.hopping;
    if (target == 0) Odds.noteFirstHop(crashed: hopCrash);

    if (hopCrash) {
      _armKiller(target);
    } else {
      gates.add(LaneGate(target));
      for (final CarGhost car in cars) {
        if (car.lane != target || car.killer) continue;
        if (car.y <= barrierStop) continue;
        car.pastBarrier = true;
        if (car.y < 0.95) {
          car.speed = max(car.speed, 3.4);
          car.current = max(car.current, car.speed);
        }
      }
    }
    return hopCrash;
  }

  /// The car already in this lane becomes the killer. A new one is spawned
  /// only when the lane is empty, so the player never sees a swap.
  void _armKiller(int lane) {
    final double hopSec = spec.hopMs / 1000.0;
    CarGhost? incoming;
    for (final CarGhost c in cars) {
      if (c.lane != lane || c.y >= hatchAt) continue;
      if (incoming == null || c.y > incoming.y) incoming = c;
    }
    if (incoming != null) {
      incoming.killer = true;
      incoming.pastBarrier = true;
      final double dist = max(0.04, hatchAt - incoming.y);
      incoming.speed = max(incoming.speed, dist / hopSec);
      incoming.current = incoming.speed;
      return;
    }
    final double speed = (hatchAt - deathEnter) / hopSec;
    cars.add(
      CarGhost(
        lane: lane,
        art: A.cars[rng.nextInt(A.cars.length)],
        y: deathEnter,
        speed: speed,
        killer: true,
      )..current = speed,
    );
  }

  void finishHop() {
    step += 1;
    if (hopCrash) {
      phase = RoundPhase.dying;
      _trySmash();
      return;
    }
    if (step >= spec.steps - 1) {
      phase = RoundPhase.cashed;
      lastPayout = bet * spec.at(step);
      winT = 0;
      Odds.noteWin();
    } else {
      phase = RoundPhase.landed;
    }
  }

  void cashNow() {
    lastPayout = cashValue;
    phase = RoundPhase.cashed;
    winT = 0;
    Odds.noteWin();
  }

  void tick(double dt) {
    justSmashed = false;
    for (final LaneGate g in gates) {
      if (g.t < 1) g.t = min(1.0, g.t + dt / gateDropSec);
    }
    if (phase == RoundPhase.cashed) {
      winT = min(1.0, winT + dt / winSec);
    }
    _tickCars(dt);
    _tickFeathers(dt);
    if (phase == RoundPhase.landed ||
        (phase == RoundPhase.hopping && !hopCrash)) {
      _spawnWait -= dt;
      if (_spawnWait <= 0) {
        _spawnWait = 0.55 + rng.nextDouble() * 1.25;
        _spawnAmbient();
      }
    }
  }

  void _tickCars(double dt) {
    for (final CarGhost c in cars) {
      final bool held =
          !c.killer &&
          !c.pastBarrier &&
          gated(c.lane) &&
          c.y >= barrierStop - 0.02;
      if (held && c.y >= barrierStop) {
        c.y = barrierStop;
        c.speed = 0;
        c.current = 0;
        continue;
      }
      c.current = min(c.speed, c.current + 6.0 * dt);
      c.y += c.current * dt;
      if (!c.killer && !c.pastBarrier && gated(c.lane) && c.y > barrierStop) {
        c.y = barrierStop;
        c.speed = 0;
        c.current = 0;
      }
    }
    _trySmash();
    cars.removeWhere((CarGhost c) => c.y > carLeave);
  }

  void _trySmash() {
    if (phase != RoundPhase.dying) return;
    for (final CarGhost c in cars) {
      if (!c.killer || c.didHit || c.y < hatchAt) continue;
      c.didHit = true;
      phase = RoundPhase.smashed;
      justSmashed = true;
      _burstFeathers();
      return;
    }
  }

  void _burstFeathers() {
    feathers.clear();
    final int count = 11 + rng.nextInt(4);
    for (int i = 0; i < count; i++) {
      final double angle = rng.nextDouble() * pi * 2;
      final double speed = 0.32 + rng.nextDouble() * 0.58;
      feathers.add(
        FeatherBit(
          part: rng.nextInt(5),
          x: (rng.nextDouble() - 0.5) * 0.10,
          y: (rng.nextDouble() - 0.5) * 0.08,
          vx: cos(angle) * speed,
          vy: sin(angle) * speed - 0.16,
          spin: (rng.nextDouble() - 0.5) * 5.0,
          scale: 0.45 + rng.nextDouble() * 0.55,
          angle: rng.nextDouble() * pi * 2,
        ),
      );
    }
  }

  void _tickFeathers(double dt) {
    for (final FeatherBit f in feathers) {
      f.life += dt;
      f.x += f.vx * dt;
      f.y += f.vy * dt;
      f.vx *= pow(0.16, dt).toDouble();
      f.vy = f.vy * pow(0.4, dt).toDouble() + 0.30 * dt;
      f.angle += f.spin * dt;
      f.spin *= pow(0.5, dt).toDouble();
    }
    feathers.removeWhere((FeatherBit f) => f.life > 1.7);
  }

  void _spawnAmbient() {
    final int cam = max(step, 0);
    final int first = cam;
    final int last = min(spec.steps - 1, cam + visibleAhead);
    final List<int> open = <int>[];
    for (int i = first; i <= last; i++) {
      if (gated(i)) continue;
      if (phase == RoundPhase.hopping && i == step + 1) continue;
      if (cars.any((CarGhost c) => c.lane == i && c.y < 0.55)) continue;
      open.add(i);
    }
    if (open.isEmpty) return;
    final int lane = open[rng.nextInt(open.length)];
    cars.add(
      CarGhost(
        lane: lane,
        art: A.cars[rng.nextInt(A.cars.length)],
        y: carEnter,
        speed: 0.62 + rng.nextDouble() * 0.50,
      ),
    );
  }
}
