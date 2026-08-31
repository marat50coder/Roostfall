import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:roostfall/core/odds.dart';
import 'package:roostfall/game/road_world.dart';

void main() {
  setUp(() {
    Odds.forceReleaseOdds = true;
    Odds.resetSession();
  });
  tearDown(() {
    Odds.forceReleaseOdds = false;
    Odds.resetSession();
  });

  test('four road modes ship regulated ladders', () {
    expect(Odds.easy.ladders.first, 1.01);
    expect(Odds.hardcore.ladders[0], 1.44);
    expect(Odds.hardcore.ladders[1], 2.21);
    expect(Odds.hardcore.ladders[2], 3.45);
    expect(RoadMode.values.length, 4);
  });

  test('safe hops keep every previous gate', () {
    final RoadWorld w = RoadWorld();
    w.beginRound(Odds.easy, 3);
    w.commitHop(crash: false);
    expect(w.gates.map((LaneGate g) => g.lane), <int>[0]);
    w.finishHop();
    w.commitHop(crash: false);
    w.finishHop();
    w.commitHop(crash: false);
    w.finishHop();
    expect(w.gates.map((LaneGate g) => g.lane).toList(), <int>[0, 1, 2]);
    expect(w.step, 2);
  });

  test('a crash lands on the target cell and never drops a gate there', () {
    final RoadWorld w = RoadWorld();
    w.beginRound(Odds.easy, 3);
    w.commitHop(crash: false);
    w.finishHop();
    w.commitHop(crash: false);
    w.finishHop();
    expect(w.step, 1);
    expect(w.gates.length, 2);

    w.commitHop(crash: true);
    expect(w.gates.length, 2);
    expect(w.cars.where((CarGhost c) => c.killer).length, 1);
    w.finishHop();
    expect(w.phase, RoundPhase.dying);
    expect(w.step, 2);
    expect(w.gates.any((LaneGate g) => g.lane == 2), isFalse);
    expect(w.cashValue, 0);
    expect(w.cars.where((CarGhost c) => c.killer).length, 1);
  });

  test('a crash keeps the car already in the lane instead of swapping it', () {
    final RoadWorld w = RoadWorld();
    w.beginRound(Odds.easy, 3);
    w.cars.add(CarGhost(lane: 0, art: 'keep', y: 0.12, speed: 0.7));
    w.commitHop(crash: true);
    expect(w.cars.length, 1);
    expect(w.cars.single.art, 'keep');
    expect(w.cars.single.killer, isTrue);
    w.finishHop();
    expect(w.cars.length, 1);
    expect(w.cars.single.art, 'keep');
  });

  test('the killer reaches the hen as the hop ends, with no extra wait', () {
    final RoadWorld w = RoadWorld();
    w.beginRound(Odds.easy, 3);
    w.commitHop(crash: true);
    final CarGhost killer = w.cars.singleWhere((CarGhost c) => c.killer);
    final int frames = (w.spec.hopMs / 16).ceil();
    for (int i = 0; i < frames; i++) {
      w.tick(0.016);
    }
    w.finishHop();
    expect(w.phase, RoundPhase.smashed);
    expect(killer.y, greaterThanOrEqualTo(RoadWorld.hatchAt - 0.03));
  });

  test('a smash flings feathers and the killer keeps driving past', () {
    final RoadWorld w = RoadWorld();
    w.beginRound(Odds.easy, 3);
    w.commitHop(crash: true);
    final CarGhost killer = w.cars.singleWhere((CarGhost c) => c.killer);
    expect(killer.y, RoadWorld.deathEnter);
    w.finishHop();

    double? yAtHit;
    for (int i = 0; i < 80; i++) {
      w.tick(0.016);
      if (w.phase == RoundPhase.smashed && yAtHit == null) {
        yAtHit = killer.y;
      }
    }
    expect(w.phase, RoundPhase.smashed);
    expect(w.feathers.length, greaterThanOrEqualTo(11));
    expect(yAtHit, isNotNull);
    expect(yAtHit!, greaterThanOrEqualTo(RoadWorld.hatchAt - 0.02));
    expect(killer.y, greaterThan(yAtHit));
    expect(killer.y, greaterThan(RoadWorld.hatchAt));
    expect(killer.speed, greaterThan(0));
  });

  test('ambient cars only spawn from the top of nearby open lanes', () {
    final RoadWorld w = RoadWorld();
    w.beginRound(Odds.easy, 3);
    for (int i = 0; i < 200; i++) {
      w.tick(0.016);
    }
    expect(w.cars, isNotEmpty);
    for (final CarGhost c in w.cars) {
      expect(c.lane, lessThanOrEqualTo(RoadWorld.visibleAhead));
    }
    w.commitHop(crash: false);
    w.finishHop();
    w.commitHop(crash: false);
    w.finishHop();
    expect(w.step, 1);
    for (int i = 0; i < 80; i++) {
      w.tick(0.016);
    }
    for (final CarGhost c in w.cars) {
      expect(c.lane, lessThanOrEqualTo(1 + RoadWorld.visibleAhead));
    }
  });

  test('a car already past the gate keeps driving instead of parking', () {
    final RoadWorld w = RoadWorld();
    w.beginRound(Odds.easy, 3);
    w.cars.add(CarGhost(lane: 0, art: '', y: 0.42, speed: 0.8));
    w.commitHop(crash: false);
    final CarGhost runner = w.cars.singleWhere((CarGhost c) => c.lane == 0);
    expect(runner.pastBarrier, isTrue);
    for (int i = 0; i < 40; i++) {
      w.tick(0.016);
    }
    expect(runner.y, greaterThan(0.42));
    expect(runner.speed, greaterThan(0));
  });

  test('traffic parks in front of a dropped gate', () {
    final RoadWorld w = RoadWorld();
    w.beginRound(Odds.easy, 3);
    w.commitHop(crash: false);
    w.finishHop();
    w.gates.first.t = 1;
    w.cars.add(CarGhost(lane: 0, art: '', y: -0.1, speed: 1.2));
    for (int i = 0; i < 80; i++) {
      w.tick(0.016);
    }
    final CarGhost parked = w.cars.firstWhere(
      (CarGhost c) => c.lane == 0 && c.y < 0.5,
    );
    expect(parked.y, closeTo(RoadWorld.barrierStop, 0.03));
    expect(parked.speed, 0);
  });

  test('a killer car is not blocked by a neighbour gate', () {
    final RoadWorld w = RoadWorld();
    w.beginRound(Odds.easy, 3);
    w.commitHop(crash: false);
    w.finishHop();
    w.gates.first.t = 1;
    w.commitHop(crash: true);
    w.finishHop();
    final CarGhost killer = w.cars.singleWhere((CarGhost c) => c.killer);
    expect(killer.lane, 1);
    for (int i = 0; i < 18; i++) {
      w.tick(0.016);
    }
    expect(killer.y, greaterThan(0.2));
    expect(killer.y, greaterThan(RoadWorld.barrierStop));
  });

  test('release pity keeps the first hatch open after two opening deaths', () {
    Odds.noteFirstHop(crashed: true);
    Odds.noteFirstHop(crashed: true);
    for (int i = 0; i < 60; i++) {
      expect(Odds.drawTraps(Odds.hardcore, Random(i)).contains(0), isFalse);
    }
  });

  test('a release win gives two opening hops that cannot crash', () {
    Odds.noteWin();
    for (int i = 0; i < 40; i++) {
      expect(
        Odds.drawTraps(Odds.hardcore, Random(i + 200)).contains(0),
        isFalse,
      );
    }
    Odds.noteFirstHop(crashed: false);
    Odds.noteFirstHop(crashed: false);
    var sawFirst = false;
    for (int i = 0; i < 200; i++) {
      if (Odds.drawTraps(Odds.hardcore, Random(i + 400)).contains(0)) {
        sawFirst = true;
        break;
      }
    }
    expect(sawFirst, isTrue);
  });

  test('hardcore full clears stay rare on the release table', () {
    var clears = 0;
    for (int i = 0; i < 2500; i++) {
      if (Odds.drawTraps(Odds.hardcore, Random(i)).isEmpty) clears++;
    }
    expect(clears, lessThan(15));
  });

  test('debug boost never plants a trap on the opening cells', () {
    Odds.forceReleaseOdds = false;
    for (int i = 0; i < 80; i++) {
      final Set<int> traps = Odds.drawTraps(Odds.hardcore, Random(i));
      expect(traps.length, 1);
      expect(traps.single, greaterThanOrEqualTo(3));
    }
  });
}
