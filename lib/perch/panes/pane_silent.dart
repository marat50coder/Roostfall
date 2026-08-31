import 'dart:async';
import 'dart:math' as math;

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../vein/tide_sniff.dart';
import 'ember_chip.dart';

class PaneSilent extends StatefulWidget {
  const PaneSilent({super.key, required this.onRetryBuild});

  final WidgetBuilder onRetryBuild;

  @override
  State<PaneSilent> createState() => _PaneSilentState();
}

class _PaneSilentState extends State<PaneSilent> with WidgetsBindingObserver {
  final TideSniff _sniff = TideSniff();
  StreamSubscription<List<ConnectivityResult>>? _linkSub;
  Timer? _sweep;
  bool _busy = false;
  bool _left = false;

  @override
  void initState() {
    super.initState();
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
    WidgetsBinding.instance.addObserver(this);
    _linkSub = _sniff.shifts.listen((List<ConnectivityResult> rows) {
      final bool live =
          rows.any((ConnectivityResult e) => e != ConnectivityResult.none);
      if (live) unawaited(_tryLeave());
    });
    _sweep = Timer.periodic(const Duration(seconds: 5), (_) {
      unawaited(_tryLeave());
    });
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) unawaited(_tryLeave());
  }

  Future<void> _tryLeave() async {
    if (_left || !mounted) return;
    try {
      if (!await _sniff.canReach()) return;
    } catch (_) {
      return;
    }
    _leave();
  }

  Future<void> _retry() async {
    if (_busy || _left) return;
    setState(() => _busy = true);
    await Future<void>.delayed(const Duration(milliseconds: 520));
    try {
      if (await _sniff.canReach()) {
        _leave();
        return;
      }
    } catch (_) {}
    if (mounted && !_left) setState(() => _busy = false);
  }

  void _leave() {
    if (_left || !mounted) return;
    _left = true;
    Navigator.of(context).pushReplacement(
      MaterialPageRoute<void>(builder: widget.onRetryBuild),
    );
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _linkSub?.cancel();
    _sweep?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final Size size = MediaQuery.sizeOf(context);
    final EdgeInsets cut = MediaQuery.viewPaddingOf(context);
    final bool wide = MediaQuery.orientationOf(context) == Orientation.landscape;
    final double retryW = wide
        ? size.width * 0.35
        : (size.width * 0.72).clamp(220.0, 380.0);
    final double mark = wide ? size.shortestSide * 0.22 : size.width * 0.34;

    return Scaffold(
      body: Container(
        width: size.width,
        height: size.height,
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: <Color>[
              Color(0xFF1A1408),
              Color(0xFF3D2A0C),
              Color(0xFF24180A),
            ],
          ),
        ),
        child: Padding(
          padding: EdgeInsets.only(
            left: wide ? cut.left + 24 : 28,
            right: wide ? cut.right + 24 : 28,
            top: cut.top + 16,
            bottom: cut.bottom,
          ),
          child: Column(
            children: <Widget>[
              const Spacer(flex: 3),
              CustomPaint(
                size: Size.square(mark),
                painter: const _CutWifiMark(),
              ),
              SizedBox(height: wide ? 18 : 28),
              Text(
                'SIGNAL DROPPED',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontFamily: 'Fredoka',
                  color: Colors.white,
                  fontSize: wide ? 22 : 26,
                  fontWeight: FontWeight.w800,
                  height: 1.15,
                  letterSpacing: 0.6,
                ),
              ),
              const SizedBox(height: 10),
              Text(
                'Restore a link, then tap to continue',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontFamily: 'Nunito',
                  color: Colors.white.withValues(alpha: 0.82),
                  fontSize: wide ? 15 : 17,
                  fontWeight: FontWeight.w600,
                  height: 1.25,
                ),
              ),
              const Spacer(flex: 2),
              Center(
                child: _busy
                    ? const SizedBox(
                        width: 34,
                        height: 34,
                        child: CircularProgressIndicator(
                          strokeWidth: 3,
                          valueColor:
                              AlwaysStoppedAnimation<Color>(Color(0xFFF3C14B)),
                        ),
                      )
                    : EmberChip(
                        caption: 'Retry',
                        width: retryW,
                        onPress: _retry,
                      ),
              ),
              SizedBox(height: wide ? size.height * 0.08 : size.height * 0.07),
            ],
          ),
        ),
      ),
    );
  }
}

class _CutWifiMark extends CustomPainter {
  const _CutWifiMark();

  @override
  void paint(Canvas canvas, Size size) {
    final Offset c = Offset(size.width * 0.5, size.height * 0.62);
    final Paint arc = Paint()
      ..color = const Color(0xFFF3C14B)
      ..style = PaintingStyle.stroke
      ..strokeWidth = size.width * 0.07
      ..strokeCap = StrokeCap.round;
    final Paint dot = Paint()
      ..color = const Color(0xFFF3C14B)
      ..style = PaintingStyle.fill;

    canvas.drawCircle(c, size.width * 0.055, dot);
    for (final double r in <double>[0.22, 0.36, 0.50]) {
      canvas.drawArc(
        Rect.fromCircle(center: c, radius: size.width * r),
        -math.pi * 0.78,
        math.pi * 0.56,
        false,
        arc,
      );
    }

    final Paint slash = Paint()
      ..color = const Color(0xFFE85D04)
      ..style = PaintingStyle.stroke
      ..strokeWidth = size.width * 0.085
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(
      Offset(size.width * 0.18, size.height * 0.18),
      Offset(size.width * 0.82, size.height * 0.86),
      slash,
    );
    final Paint slashCore = Paint()
      ..color = Colors.white
      ..style = PaintingStyle.stroke
      ..strokeWidth = size.width * 0.035
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(
      Offset(size.width * 0.22, size.height * 0.22),
      Offset(size.width * 0.78, size.height * 0.82),
      slashCore,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
