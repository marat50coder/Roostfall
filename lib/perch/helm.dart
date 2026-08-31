import 'dart:async';
import 'dart:io';

import 'gist/berth.dart';
import 'ledger/roost_mark.dart';
import 'vein/ember_pipe.dart';
import 'vein/frost_tap.dart';
import 'vein/nest_box.dart';
import 'vein/ruling_post.dart';
import 'vein/tide_sniff.dart';
import 'vein/trail_hook.dart';

class HarborHelm {
  HarborHelm({
    required this.nest,
    required this.sniff,
    required this.trail,
    required this.ruling,
    required this.ember,
  });

  final NestBox nest;
  final TideSniff sniff;
  final TrailHook trail;
  final RulingPost ruling;
  final EmberPipe ember;

  Future<Berth>? _busy;

  Future<Berth> settle({void Function(double)? onLift}) {
    return _busy ??= _run(onLift ?? (_) {}).whenComplete(() => _busy = null);
  }

  Future<Berth> _run(void Function(double) onLift) async {
    if (!RoostMark.stackReady) {
      onLift(1);
      return const YardBerth();
    }

    ember.onTokenShift = _onTokenShift;

    final String? frost = await FrostTap.take(nest);
    if (frost != null && frost.isNotEmpty) {
      await nest.writeTrace(PathTrace.harbor);
      unawaited(_sidePost());
      onLift(1);
      return HarborBerth(frost, fromFrost: true);
    }

    onLift(0.18);
    return switch (nest.trace) {
      PathTrace.idle => _firstOpen(onLift),
      PathTrace.harbor => _backToHarbor(onLift),
      PathTrace.yard => _backToYard(onLift),
    };
  }

  Future<Berth> _firstOpen(void Function(double) onLift) async {
    if (!await sniff.hasLink()) {
      return const MuteBerth(backToYard: false);
    }
    onLift(0.34);
    try {
      await ember.light();
    } catch (_) {}
    if (!await sniff.canReach()) {
      return const MuteBerth(backToYard: false);
    }
    onLift(0.52);
    await trail.light();
    await trail.waitSignals(installSeconds: RoostMark.firstSignalSeconds);
    onLift(0.71);
    final Ruling answer = await _ask();
    onLift(1);
    if (answer.hasHref) {
      await nest.writeTrace(PathTrace.harbor);
      return HarborBerth(answer.href!);
    }
    await nest.writeTrace(PathTrace.yard);
    return const YardBerth();
  }

  Future<Berth> _backToHarbor(void Function(double) onLift) async {
    if (!await sniff.hasLink()) {
      return const MuteBerth(backToYard: false);
    }
    final String? parked = await nest.takeParkedHref();
    if (parked != null && parked.isNotEmpty) {
      onLift(1);
      return HarborBerth(parked);
    }
    final String? cached = await nest.storedHref();
    if (cached != null && !nest.hrefStale) {
      onLift(1);
      return HarborBerth(cached);
    }

    await Future.wait<void>(<Future<void>>[
      ember.light(),
      trail.light(),
    ]);
    if (!await sniff.canReach()) {
      if (cached != null) return HarborBerth(cached);
      return const MuteBerth(backToYard: false);
    }
    onLift(0.58);
    await trail.waitSignals(installSeconds: RoostMark.againSignalSeconds);
    final Ruling answer = await _ask();
    onLift(1);
    if (answer.hasHref) return HarborBerth(answer.href!);
    if (cached != null) return HarborBerth(cached);
    return const MuteBerth(backToYard: false);
  }

  Future<Berth> _backToYard(void Function(double) onLift) async {
    if (!await sniff.hasLink()) {
      onLift(1);
      return const YardBerth();
    }
    try {
      await Future.wait<void>(<Future<void>>[
        ember.light(),
        trail.light(),
      ]);
    } catch (_) {}
    if (!await sniff.canReach()) {
      onLift(1);
      return const YardBerth();
    }
    onLift(0.49);
    await trail.waitSignals(installSeconds: RoostMark.againSignalSeconds);
    final Ruling answer = await _ask();
    onLift(1);
    if (!answer.hasHref) return const YardBerth();
    await nest.writeTrace(PathTrace.harbor);
    return HarborBerth(answer.href!);
  }

  Future<Ruling> _ask({String? token}) async {
    final Map<String, dynamic> body = await trail.assemble(
      locale: Platform.localeName.replaceAll('-', '_'),
      pushToken: token ?? ember.token,
    );
    return ruling.ask(body);
  }

  Future<void> _sidePost() async {
    try {
      await Future.wait<void>(<Future<void>>[
        ember.light(),
        trail.light(),
      ]);
      await trail.waitSignals(installSeconds: RoostMark.againSignalSeconds);
      await _ask();
    } catch (_) {}
  }

  Future<void> _onTokenShift(String token) async {
    try {
      await _ask(token: token);
    } catch (_) {}
  }
}
