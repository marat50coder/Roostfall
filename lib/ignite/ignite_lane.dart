import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../core/assets.dart';
import '../core/audio.dart';
import '../core/save.dart';
import '../perch/gist/berth.dart';
import '../perch/helm.dart';
import '../perch/panes/pane_browser.dart';
import '../perch/panes/pane_nudge.dart';
import '../perch/panes/pane_silent.dart';
import '../perch/vein/ember_pipe.dart';
import '../perch/vein/nest_box.dart';
import '../perch/vein/tide_sniff.dart';
import '../screens/start_menu_screen.dart';
import '../theme/palette.dart';
import '../widgets/panel.dart';

class IgniteLane extends StatefulWidget {
  const IgniteLane({
    super.key,
    required this.helm,
    required this.nest,
    required this.ember,
  });

  final HarborHelm helm;
  final NestBox nest;
  final EmberPipe ember;

  @override
  State<IgniteLane> createState() => _IgniteLaneState();
}

class _IgniteLaneState extends State<IgniteLane> {
  Timer? _dotsTick;
  Timer? _fillTick;
  int _dots = 0;
  double _shown = 0;
  bool _artsReady = false;
  bool _settled = false;
  bool _handed = false;
  bool _online = false;
  bool _gating = true;
  Berth? _berth;

  @override
  void initState() {
    super.initState();
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
    SystemChrome.setPreferredOrientations(DeviceOrientation.values);
    _dotsTick = Timer.periodic(const Duration(milliseconds: 420), (_) {
      if (mounted) setState(() => _dots = (_dots + 1) % 4);
    });
    _openGate();
  }

  Future<void> _openGate() async {
    final bool linked = await TideSniff().hasLink();
    if (!mounted) return;
    // Organic / white path is offline-capable. Only first-open and
    // the web lane need a live adapter before the loading art is shown.
    if (!linked && widget.nest.trace != PathTrace.yard) {
      _berth = const MuteBerth(backToYard: false);
      _jumpSilent();
      return;
    }
    setState(() {
      _gating = false;
      _online = true;
    });
    _fillTick = Timer.periodic(const Duration(milliseconds: 20), _stepFill);
    _warmArts();
    _runHelm();
  }

  void _stepFill(Timer _) {
    if (!mounted) return;
    if (_berth is MuteBerth) {
      _fillTick?.cancel();
      _jumpSilent();
      return;
    }
    final bool ready = _artsReady && _settled;
    double next = _shown;
    if (!ready) {
      if (_shown < 0.90) {
        next = (_shown + 0.0055).clamp(0.0, 0.90);
      }
    } else {
      next = (_shown + 0.0075).clamp(0.0, 1.0);
    }
    setState(() => _shown = next);
    if (ready && next >= 1.0) {
      _fillTick?.cancel();
      _handOff();
    }
  }

  Future<void> _warmArts() async {
    await RoostStore.instance.load();
    await AudioHub.instance.init();
    if (!mounted) return;
    try {
      await Future.wait(<Future<void>>[
        precacheImage(const AssetImage(A.loadV), context),
        precacheImage(const AssetImage(A.loadH), context),
        precacheImage(const AssetImage(A.nudgeV), context),
        precacheImage(const AssetImage(A.nudgeH), context),
        precacheImage(const AssetImage(A.nameWide), context),
        precacheImage(const AssetImage(A.chicken), context),
        precacheImage(const AssetImage(A.chickenDead), context),
        precacheImage(const AssetImage(A.feathers), context),
        precacheImage(const AssetImage(A.bgStart), context),
        precacheImage(const AssetImage(A.bgEnd), context),
        precacheImage(const AssetImage(A.hatchGray), context),
        precacheImage(const AssetImage(A.hatchGold), context),
        precacheImage(const AssetImage(A.barrier), context),
        precacheImage(const AssetImage(A.tape), context),
        for (final String car in A.cars)
          precacheImage(AssetImage(car), context),
      ]);
    } catch (_) {}
    if (!mounted) return;
    _artsReady = true;
  }

  Future<void> _runHelm() async {
    final Berth berth = await widget.helm.settle();
    if (!mounted) return;
    _berth = berth;
    if (berth is MuteBerth) {
      _fillTick?.cancel();
      _jumpSilent();
      return;
    }
    _settled = true;
  }

  void _jumpSilent() {
    if (_handed || !mounted) return;
    _handed = true;
    Navigator.of(context).pushReplacement(
      PageRouteBuilder<void>(
        transitionDuration: Duration.zero,
        pageBuilder: (_, _, _) => _openMute(),
      ),
    );
  }

  Future<void> _handOff() async {
    if (_handed) return;
    _handed = true;
    if (!mounted) return;

    final Berth outcome = _berth ?? const YardBerth();
    if (outcome is MuteBerth) {
      _jumpSilent();
      return;
    }
    final Widget next = switch (outcome) {
      YardBerth() => await _openYard(),
      HarborBerth(href: final String href) => _openHarbor(href),
      MuteBerth() => _openMute(),
    };
    if (!mounted) return;
    Navigator.of(context).pushReplacement(
      PageRouteBuilder<void>(
        transitionDuration: const Duration(milliseconds: 380),
        pageBuilder: (_, _, _) => next,
        transitionsBuilder: (_, animation, _, child) =>
            FadeTransition(opacity: animation, child: child),
      ),
    );
  }

  Future<Widget> _openYard() async {
    await SystemChrome.setPreferredOrientations(const <DeviceOrientation>[
      DeviceOrientation.portraitUp,
      DeviceOrientation.portraitDown,
    ]);
    return const StartMenuScreen();
  }

  Widget _openHarbor(String href) {
    if (widget.nest.shouldOfferPush) {
      return PaneNudge(
        nest: widget.nest,
        ember: widget.ember,
        destination: href,
      );
    }
    return PaneBrowser(
      href: href,
      nest: widget.nest,
      ember: widget.ember,
    );
  }

  Widget _openMute() {
    final String? parked = widget.nest.lastKeptHref;
    final Uri? uri = parked == null ? null : Uri.tryParse(parked);
    final bool havePage = widget.nest.trace == PathTrace.harbor &&
        uri != null &&
        (uri.scheme == 'http' || uri.scheme == 'https');
    if (havePage) {
      return PaneSilent(
        onRetryBuild: (_) => PaneBrowser(
          href: parked!,
          nest: widget.nest,
          ember: widget.ember,
        ),
      );
    }
    return PaneSilent(
      onRetryBuild: (_) => IgniteLane(
        helm: widget.helm,
        nest: widget.nest,
        ember: widget.ember,
      ),
    );
  }

  @override
  void dispose() {
    _dotsTick?.cancel();
    _fillTick?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_gating || !_online) {
      return const Scaffold(
        backgroundColor: Color(0xFF1A1408),
        body: SizedBox.expand(),
      );
    }

    final Size size = MediaQuery.sizeOf(context);
    final bool wide = size.width > size.height;
    final String art = wide ? A.loadH : A.loadV;
    final double shortest = size.shortestSide;

    return Scaffold(
      backgroundColor: Palette.night,
      body: Stack(
        fit: StackFit.expand,
        children: <Widget>[
          Image.asset(
            art,
            fit: BoxFit.cover,
            filterQuality: FilterQuality.high,
            gaplessPlayback: true,
          ),
          const DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.center,
                end: Alignment.bottomCenter,
                colors: <Color>[Colors.transparent, Color(0xB3000000)],
              ),
            ),
          ),
          Align(
            alignment: Alignment.bottomCenter,
            child: Padding(
              padding: EdgeInsets.only(
                left: size.width * (wide ? 0.16 : 0.10),
                right: size.width * (wide ? 0.16 : 0.10),
                bottom: wide ? shortest * 0.08 : shortest * 0.14,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  LoadBar(value: _shown, height: shortest * 0.038),
                  SizedBox(height: shortest * 0.04),
                  Text(
                    'Loading${'.' * _dots}',
                    style: TextStyle(
                      fontFamily: 'Fredoka',
                      color: Colors.white,
                      fontSize: shortest * 0.046,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 0.8,
                      shadows: const <Shadow>[
                        Shadow(
                          color: Color(0xCC000000),
                          blurRadius: 8,
                          offset: Offset(0, 2),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
