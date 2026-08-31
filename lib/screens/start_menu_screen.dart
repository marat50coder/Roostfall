import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../core/assets.dart';
import '../core/audio.dart';
import '../theme/palette.dart';
import 'table_screen.dart';
import 'web_page.dart';

/// Lobby after the splash. Play opens the table; the chips open the legal
/// pages in a WebView — same layout as the reference slot.
class StartMenuScreen extends StatefulWidget {
  const StartMenuScreen({super.key});

  @override
  State<StartMenuScreen> createState() => _StartMenuScreenState();
}

class _StartMenuScreenState extends State<StartMenuScreen> {
  @override
  void initState() {
    super.initState();
    SystemChrome.setPreferredOrientations(const <DeviceOrientation>[
      DeviceOrientation.portraitUp,
      DeviceOrientation.portraitDown,
    ]);
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
    AudioHub.instance.startLoop();
  }

  void _play() {
    AudioHub.instance.tap();
    Navigator.of(context)
        .push(
          PageRouteBuilder<void>(
            transitionDuration: const Duration(milliseconds: 320),
            pageBuilder: (_, _, _) => const TableScreen(),
            transitionsBuilder: (_, animation, _, child) =>
                FadeTransition(opacity: animation, child: child),
          ),
        )
        .then((_) {
          if (mounted) AudioHub.instance.startLoop();
        });
  }

  void _open(String title, String url) {
    AudioHub.instance.tap();
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => WebPage(title: title, url: url),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final Size size = MediaQuery.sizeOf(context);
    final double w = size.width;
    final double h = size.height;
    return Scaffold(
      backgroundColor: Palette.night,
      body: Stack(
        fit: StackFit.expand,
        children: <Widget>[
          Image.asset(
            A.loadV,
            fit: BoxFit.cover,
            filterQuality: FilterQuality.medium,
          ),
          const DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: <Color>[Color(0x22000000), Color(0xD4000000)],
              ),
            ),
          ),
          SafeArea(
            child: Padding(
              padding: EdgeInsets.symmetric(horizontal: w * 0.10),
              child: Column(
                children: <Widget>[
                  const Spacer(),
                  _PlayButton(width: w * 0.68, height: w * 0.18, onTap: _play),
                  SizedBox(height: w * 0.09),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                    children: <Widget>[
                      _LinkButton(
                        width: w * 0.34,
                        icon: Icons.privacy_tip_rounded,
                        label: 'Privacy Policy',
                        onTap: () => _open(
                          'Privacy Policy',
                          'https://roostfall.com/privacy-policy.html',
                        ),
                      ),
                      _LinkButton(
                        width: w * 0.34,
                        icon: Icons.support_agent_rounded,
                        label: 'Support',
                        onTap: () => _open(
                          'Support',
                          'https://roostfall.com/support.html',
                        ),
                      ),
                    ],
                  ),
                  SizedBox(height: h * 0.04),
                  Text(
                    'Play money only. No real-money wagering.',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontFamily: 'Fredoka',
                      color: Palette.muted,
                      fontSize: w * 0.032,
                      fontWeight: FontWeight.w500,
                      shadows: const <Shadow>[
                        Shadow(color: Color(0xCC000000), blurRadius: 6),
                      ],
                    ),
                  ),
                  SizedBox(height: h * 0.02),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _PlayButton extends StatefulWidget {
  const _PlayButton({
    required this.width,
    required this.height,
    required this.onTap,
  });

  final double width;
  final double height;
  final VoidCallback onTap;

  @override
  State<_PlayButton> createState() => _PlayButtonState();
}

class _PlayButtonState extends State<_PlayButton> {
  bool _down = false;

  @override
  Widget build(BuildContext context) {
    final BorderRadius radius = BorderRadius.circular(widget.height * 0.32);
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTapDown: (_) => setState(() => _down = true),
      onTapCancel: () => setState(() => _down = false),
      onTapUp: (_) => setState(() => _down = false),
      onTap: widget.onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 90),
        width: widget.width,
        height: widget.height,
        decoration: BoxDecoration(
          borderRadius: radius,
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: _down
                ? const <Color>[Palette.goDeep, Palette.goDeep]
                : const <Color>[Color(0xFF4CDE6A), Palette.go],
          ),
          border: Border.all(
            color: Colors.white.withValues(alpha: 0.15),
            width: 1.4,
          ),
          boxShadow: _down
              ? const <BoxShadow>[]
              : const <BoxShadow>[
                  BoxShadow(
                    color: Color(0x66000000),
                    blurRadius: 14,
                    offset: Offset(0, 6),
                  ),
                ],
        ),
        child: Center(
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Icon(
                Icons.play_arrow_rounded,
                color: Colors.white,
                size: widget.height * 0.55,
              ),
              SizedBox(width: widget.height * 0.08),
              Text(
                'Play',
                style: TextStyle(
                  fontFamily: 'Fredoka',
                  color: Colors.white,
                  fontSize: widget.height * 0.42,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 1.1,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _LinkButton extends StatelessWidget {
  const _LinkButton({
    required this.width,
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final double width;
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final double h = width * 0.34;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: Container(
        width: width,
        height: h,
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.08),
          borderRadius: BorderRadius.circular(h * 0.34),
          border: Border.all(
            color: Colors.white.withValues(alpha: 0.20),
            width: 1.2,
          ),
        ),
        alignment: Alignment.center,
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: <Widget>[
            Icon(icon, color: Colors.white, size: h * 0.44),
            SizedBox(width: width * 0.04),
            Flexible(
              child: Text(
                label,
                textAlign: TextAlign.center,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontFamily: 'Fredoka',
                  color: Colors.white,
                  fontSize: width * 0.095,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
