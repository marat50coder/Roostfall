import 'package:flutter/material.dart';

import '../theme/palette.dart';

String zeniText(double value) {
  final bool whole = (value - value.roundToDouble()).abs() < 0.005;
  final String raw = whole
      ? value.round().toString()
      : value.toStringAsFixed(value >= 100 ? 1 : 2);
  final int dot = raw.indexOf('.');
  final String head = dot < 0 ? raw : raw.substring(0, dot);
  final String tail = dot < 0 ? '' : raw.substring(dot);
  final StringBuffer buf = StringBuffer();
  for (int i = 0; i < head.length; i++) {
    final int fromEnd = head.length - i;
    if (i > 0 && fromEnd % 3 == 0) buf.write(' ');
    buf.write(head[i]);
  }
  buf.write(tail);
  return buf.toString();
}

/// The F-fan token that trails every amount.
class ZeniMark extends StatelessWidget {
  const ZeniMark({
    super.key,
    this.size = 22,
    this.face = Colors.white,
    this.glyph = const Color(0xFF262626),
  });

  final double size;
  final Color face;
  final Color glyph;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(color: face, shape: BoxShape.circle),
      alignment: Alignment.center,
      child: Text(
        'F',
        style: TextStyle(
          fontFamily: 'Fredoka',
          color: glyph,
          fontWeight: FontWeight.w800,
          fontSize: size * 0.62,
          height: 1.0,
        ),
      ),
    );
  }
}

/// Raised control inside the deck: presets, MIN / MAX, the mode picker.
class DarkChip extends StatelessWidget {
  const DarkChip({
    super.key,
    required this.child,
    this.onTap,
    this.height = 44,
    this.selected = false,
    this.face,
    this.radius = 12,
  });

  final Widget child;
  final VoidCallback? onTap;
  final double height;
  final bool selected;
  final Color? face;
  final double radius;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 120),
        height: height,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: face ?? (selected ? Palette.slotUp : Palette.slot),
          borderRadius: BorderRadius.circular(radius),
          border: selected
              ? Border.all(color: const Color(0xFF7E7E7E), width: 1.4)
              : null,
        ),
        child: child,
      ),
    );
  }
}

/// Flat action button: Play, GO, TAKE IT.
class SlabButton extends StatelessWidget {
  const SlabButton({
    super.key,
    required this.label,
    required this.color,
    this.sub,
    this.onTap,
    this.enabled = true,
    this.height = 58,
    this.darkLabel = false,
    this.labelSize,
    this.subCoin = false,
  });

  final String label;
  final String? sub;
  final Color color;
  final VoidCallback? onTap;
  final bool enabled;
  final double height;
  final bool darkLabel;
  final double? labelSize;
  final bool subCoin;

  @override
  Widget build(BuildContext context) {
    final Color ink = darkLabel ? const Color(0xFF1B1B1B) : Colors.white;
    final double size = labelSize ?? (sub == null ? height * 0.40 : height * 0.20);
    return GestureDetector(
      onTap: enabled ? onTap : null,
      behavior: HitTestBehavior.opaque,
      child: Container(
        height: height,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: color,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: <Widget>[
            Text(
              label,
              style: TextStyle(
                fontFamily: 'Fredoka',
                color: ink,
                fontWeight: FontWeight.w700,
                fontSize: size,
                height: 1.05,
                letterSpacing: 0.2,
              ),
            ),
            if (sub != null)
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: <Widget>[
                  Text(
                    sub!,
                    style: TextStyle(
                      fontFamily: 'Fredoka',
                      color: ink,
                      fontWeight: FontWeight.w700,
                      fontSize: size,
                      height: 1.25,
                    ),
                  ),
                  if (subCoin) ...<Widget>[
                    SizedBox(width: size * 0.28),
                    ZeniMark(
                      size: size * 0.92,
                      face: darkLabel ? const Color(0xFF1B1B1B) : Colors.white,
                      glyph: darkLabel ? color : const Color(0xFF262626),
                    ),
                  ],
                ],
              ),
          ],
        ),
      ),
    );
  }
}

class LoadBar extends StatelessWidget {
  const LoadBar({super.key, required this.value, this.height = 14});

  final double value;
  final double height;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: height,
      decoration: BoxDecoration(
        color: const Color(0x99000000),
        borderRadius: BorderRadius.circular(height),
        border: Border.all(color: const Color(0x66FFFFFF), width: 1),
      ),
      clipBehavior: Clip.antiAlias,
      child: LayoutBuilder(
        builder: (BuildContext context, BoxConstraints c) {
          return Align(
            alignment: Alignment.centerLeft,
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 80),
              curve: Curves.linear,
              width: c.maxWidth * value.clamp(0.0, 1.0),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(height),
                gradient: const LinearGradient(
                  colors: <Color>[Color(0xFFFFE27A), Color(0xFFFFC107)],
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}
