import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/assets.dart';
import '../ledger/roost_mark.dart';
import '../vein/ember_pipe.dart';
import '../vein/nest_box.dart';
import 'ember_chip.dart';
import 'pane_browser.dart';

class PaneNudge extends StatefulWidget {
  const PaneNudge({
    super.key,
    required this.nest,
    required this.ember,
    required this.destination,
  });

  final NestBox nest;
  final EmberPipe ember;
  final String destination;

  @override
  State<PaneNudge> createState() => _PaneNudgeState();
}

class _PaneNudgeState extends State<PaneNudge> {
  @override
  void initState() {
    super.initState();
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
  }

  Future<void> _accept() async {
    final bool granted = await widget.ember.requestPush();
    if (!granted) {
      await widget.nest.writeHushUntil(_hushAt());
    }
    if (mounted) _goHarbor();
  }

  Future<void> _skip() async {
    await widget.nest.writeHushUntil(_hushAt());
    if (mounted) _goHarbor();
  }

  int _hushAt() =>
      DateTime.now().millisecondsSinceEpoch ~/ 1000 + RoostMark.hushSeconds;

  void _goHarbor() {
    Navigator.of(context).pushReplacement(
      MaterialPageRoute<void>(
        builder: (_) => PaneBrowser(
          href: widget.destination,
          nest: widget.nest,
          ember: widget.ember,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final Size size = MediaQuery.sizeOf(context);
    final EdgeInsets cut = MediaQuery.viewPaddingOf(context);
    final bool wide = MediaQuery.orientationOf(context) == Orientation.landscape;
    final String art = wide ? A.nudgeH : A.nudgeV;
    final double chipW = wide
        ? size.width * 0.28
        : (size.width * 0.58).clamp(180.0, 320.0);
    final double chipH = wide ? 46.0 : 50.0;

    return Scaffold(
      backgroundColor: const Color(0xFF1A1408),
      body: Stack(
        fit: StackFit.expand,
        children: <Widget>[
          Image.asset(
            art,
            fit: BoxFit.cover,
            width: size.width,
            height: size.height,
            filterQuality: FilterQuality.high,
          ),
          const DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.center,
                end: Alignment.bottomCenter,
                colors: <Color>[Colors.transparent, Color(0x99000000)],
              ),
            ),
          ),
          Positioned(
            left: size.width * 0.06,
            right: size.width * 0.06,
            bottom: (wide ? size.height * 0.07 : size.height * 0.08) + cut.bottom,
            child: wide
                ? Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: <Widget>[
                      EmberChip(
                        caption: 'Accept',
                        width: chipW,
                        tall: chipH,
                        onPress: _accept,
                      ),
                      const SizedBox(width: 16),
                      EmberChip(
                        caption: 'Skip',
                        width: chipW,
                        tall: chipH,
                        muted: true,
                        onPress: _skip,
                      ),
                    ],
                  )
                : Column(
                    mainAxisSize: MainAxisSize.min,
                    children: <Widget>[
                      EmberChip(
                        caption: 'Accept',
                        width: chipW,
                        tall: chipH,
                        onPress: _accept,
                      ),
                      const SizedBox(height: 16),
                      EmberChip(
                        caption: 'Skip',
                        width: chipW,
                        tall: chipH,
                        muted: true,
                        onPress: _skip,
                      ),
                    ],
                  ),
          ),
        ],
      ),
    );
  }
}
