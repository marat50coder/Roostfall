import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../core/assets.dart';
import '../core/audio.dart';
import '../core/save.dart';
import '../theme/palette.dart';
import '../widgets/panel.dart';
import 'start_menu_screen.dart';

class LoadingScreen extends StatefulWidget {
  const LoadingScreen({super.key});

  @override
  State<LoadingScreen> createState() => _LoadingScreenState();
}

class _LoadingScreenState extends State<LoadingScreen>
    with TickerProviderStateMixin {
  static const _rampDuration = Duration(milliseconds: 2400);
  static const _finishDuration = Duration(milliseconds: 320);
  static const _holdAt = 0.92;

  late final AnimationController _ramp = AnimationController(
    vsync: this,
    duration: _rampDuration,
  );
  late final Animation<double> _progress = CurvedAnimation(
    parent: _ramp,
    curve: Curves.easeOutCubic,
  ).drive(Tween(begin: 0.0, end: _holdAt));
  late final AnimationController _finish = AnimationController(
    vsync: this,
    duration: _finishDuration,
  );

  Timer? _dotsTimer;
  int _dots = 0;
  bool _ready = false;
  bool _handed = false;

  @override
  void initState() {
    super.initState();
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
    SystemChrome.setPreferredOrientations(DeviceOrientation.values);
    _ramp.forward();
    _ramp.addStatusListener((s) {
      if (s == AnimationStatus.completed) _maybeFinish();
    });
    _finish.addStatusListener((s) {
      if (s == AnimationStatus.completed) _handOver();
    });
    _dotsTimer = Timer.periodic(const Duration(milliseconds: 380), (_) {
      if (mounted) setState(() => _dots = (_dots + 1) % 4);
    });
    _bootstrap();
  }

  Future<void> _bootstrap() async {
    await RoostStore.instance.load();
    await AudioHub.instance.init();
    if (!mounted) return;
    try {
      await Future.wait(<Future<void>>[
        precacheImage(const AssetImage(A.loadV), context),
        precacheImage(const AssetImage(A.loadH), context),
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
    _ready = true;
    _maybeFinish();
  }

  void _maybeFinish() {
    if (!_ready || !_ramp.isCompleted) return;
    if (_finish.status == AnimationStatus.dismissed) _finish.forward();
  }

  Future<void> _handOver() async {
    if (_handed) return;
    _handed = true;
    await Future<void>.delayed(const Duration(milliseconds: 140));
    if (!mounted) return;
    await SystemChrome.setPreferredOrientations(const <DeviceOrientation>[
      DeviceOrientation.portraitUp,
      DeviceOrientation.portraitDown,
    ]);
    if (!mounted) return;
    Navigator.of(context).pushReplacement(
      PageRouteBuilder<void>(
        transitionDuration: const Duration(milliseconds: 420),
        pageBuilder: (_, _, _) => const StartMenuScreen(),
        transitionsBuilder: (_, animation, _, child) =>
            FadeTransition(opacity: animation, child: child),
      ),
    );
  }

  @override
  void dispose() {
    _dotsTimer?.cancel();
    _ramp.dispose();
    _finish.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final Size size = MediaQuery.sizeOf(context);
    final bool landscape = size.width > size.height;
    final String art = landscape ? A.loadH : A.loadV;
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
                left: size.width * (landscape ? 0.16 : 0.10),
                right: size.width * (landscape ? 0.16 : 0.10),
                bottom: landscape ? shortest * 0.08 : shortest * 0.14,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  AnimatedBuilder(
                    animation: Listenable.merge(<Listenable>[_ramp, _finish]),
                    builder: (BuildContext context, _) {
                      final double value = _finish.value > 0
                          ? _holdAt + (1 - _holdAt) * _finish.value
                          : _progress.value;
                      return LoadBar(value: value, height: shortest * 0.038);
                    },
                  ),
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
