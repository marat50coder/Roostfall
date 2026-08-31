import 'package:flutter/material.dart';

class EmberChip extends StatelessWidget {
  const EmberChip({
    super.key,
    required this.caption,
    required this.onPress,
    this.width,
    this.tall = 54,
    this.muted = false,
  });

  final String caption;
  final VoidCallback onPress;
  final double? width;
  final double tall;
  final bool muted;

  @override
  Widget build(BuildContext context) {
    final BorderRadius radius = BorderRadius.circular(tall * 0.28);
    final List<Color> wash = muted
        ? const <Color>[Color(0xFF5A4630), Color(0xFF3A2C1C)]
        : const <Color>[Color(0xFFF3C14B), Color(0xFFC47A14)];
    return SizedBox(
      width: width,
      height: tall,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onPress,
          borderRadius: radius,
          child: Ink(
            decoration: BoxDecoration(
              borderRadius: radius,
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: wash,
              ),
              border: Border.all(
                color: Colors.white.withValues(alpha: muted ? 0.22 : 0.38),
                width: 1.5,
              ),
              boxShadow: <BoxShadow>[
                BoxShadow(
                  color: Color(muted ? 0x66000000 : 0x88C47A14),
                  blurRadius: 12,
                  offset: const Offset(0, 5),
                ),
              ],
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.center,
              children: <Widget>[
                Text(
                  caption,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontFamily: 'Fredoka',
                    color: Colors.white,
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                    height: 1.0,
                    letterSpacing: 0.4,
                    shadows: <Shadow>[
                      Shadow(color: Color(0x66000000), blurRadius: 4),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
