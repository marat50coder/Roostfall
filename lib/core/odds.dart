import 'dart:math';

import 'package:flutter/foundation.dart';

enum RoadMode { easy, medium, hard, hardcore }

class ModeSpec {
  const ModeSpec({
    required this.mode,
    required this.label,
    required this.ladders,
    required this.traps,
    required this.hopMs,
    required this.carPx,
  });

  final RoadMode mode;
  final String label;
  final List<double> ladders;

  /// Fatal cells drawn among [steps] + [traps] slots. Phantom slots past the
  /// last hatch are what make a full clear possible, just rare.
  final int traps;
  final int hopMs;
  final double carPx;

  int get steps => ladders.length;
  double at(int step) => ladders[step.clamp(0, ladders.length - 1)];
}

/// Hypergeometric traps plus a short first-cell pity in release. Debug builds
/// thin the traps so a run can actually be playtested to the end.
class Odds {
  Odds._();

  static List<double> _grow({
    required double start,
    required double ratio,
    required int count,
  }) {
    final List<double> out = <double>[];
    double v = start;
    for (int i = 0; i < count; i++) {
      out.add(double.parse(v.toStringAsFixed(2)));
      v *= ratio;
    }
    return out;
  }

  static final ModeSpec easy = ModeSpec(
    mode: RoadMode.easy,
    label: 'Easy',
    ladders: const <double>[
      1.01,
      1.03,
      1.08,
      1.14,
      1.21,
      1.31,
      1.43,
      1.58,
      1.76,
      1.98,
      2.25,
      2.58,
      2.99,
      3.50,
      4.15,
      4.98,
      6.05,
      7.45,
      9.30,
      11.80,
    ],
    traps: 1,
    hopMs: 300,
    carPx: 420,
  );

  static final ModeSpec medium = ModeSpec(
    mode: RoadMode.medium,
    label: 'Medium',
    ladders: _grow(start: 1.08, ratio: 1.155, count: 16),
    traps: 2,
    hopMs: 300,
    carPx: 520,
  );

  static final ModeSpec hard = ModeSpec(
    mode: RoadMode.hard,
    label: 'Hard',
    ladders: _grow(start: 1.21, ratio: 1.235, count: 14),
    traps: 3,
    hopMs: 300,
    carPx: 620,
  );

  static final ModeSpec hardcore = ModeSpec(
    mode: RoadMode.hardcore,
    label: 'Hardcore',
    ladders: const <double>[
      1.44,
      2.21,
      3.45,
      5.53,
      8.61,
      13.40,
      20.85,
      32.40,
      50.30,
      78.20,
    ],
    traps: 5,
    hopMs: 300,
    carPx: 740,
  );

  static ModeSpec of(RoadMode mode) => switch (mode) {
    RoadMode.easy => easy,
    RoadMode.medium => medium,
    RoadMode.hard => hard,
    RoadMode.hardcore => hardcore,
  };

  /// Tests pin this so they see the store odds, not the debug boost.
  @visibleForTesting
  static bool forceReleaseOdds = false;

  static bool get _boosted => kDebugMode && !forceReleaseOdds;

  static int _firstDeaths = 0;
  static int _grace = 0;

  @visibleForTesting
  static void resetSession() {
    _firstDeaths = 0;
    _grace = 0;
  }

  /// One trap, never on the opening cells — debug / profile playtesting only.
  static Set<int> _debugTraps(ModeSpec spec, Random rng) {
    final int from = min(spec.steps - 1, max(3, spec.steps ~/ 2));
    final int span = spec.steps - from;
    return <int>{from + rng.nextInt(span)};
  }

  static Set<int> drawTraps(ModeSpec spec, Random rng) {
    if (_boosted) return _debugTraps(spec, rng);

    final int t = spec.traps;
    final int pool = spec.steps + t;
    final List<int> slots = List<int>.generate(pool, (int i) => i);
    slots.shuffle(rng);
    final Set<int> traps = slots
        .take(t)
        .where((int i) => i < spec.steps)
        .toSet();
    if (_grace > 0 || _firstDeaths >= 2) {
      traps.remove(0);
    }
    return traps;
  }

  static void noteFirstHop({required bool crashed}) {
    if (crashed) {
      _firstDeaths++;
    } else {
      _firstDeaths = 0;
    }
    if (_grace > 0) _grace--;
  }

  static void noteWin() {
    _firstDeaths = 0;
    if (!_boosted) _grace = 2;
  }
}
