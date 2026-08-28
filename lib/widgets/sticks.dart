import 'dart:math';

import 'package:flutter/material.dart';

class TwinSticks extends StatelessWidget {
  const TwinSticks({
    super.key,
    required this.onMove,
    required this.onLight,
    this.enabled = true,
  });

  final void Function(Offset dir, bool active) onMove;
  final void Function(Offset dir, bool active) onLight;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      ignoring: !enabled,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(18, 0, 18, 10),
        child: Row(
          children: [
            FixedStick(
              color: const Color(0xFF3B8CFF),
              glow: const Color(0xFF7EB6FF),
              onChange: onMove,
            ),
            const Spacer(),
            FixedStick(
              color: const Color(0xFFFF5CA8),
              glow: const Color(0xFFFF9AD0),
              onChange: onLight,
            ),
          ],
        ),
      ),
    );
  }
}

class FixedStick extends StatefulWidget {
  const FixedStick({
    super.key,
    required this.color,
    required this.glow,
    required this.onChange,
    this.size = 118,
  });

  final Color color;
  final Color glow;
  final void Function(Offset dir, bool active) onChange;
  final double size;

  @override
  State<FixedStick> createState() => _FixedStickState();
}

class _FixedStickState extends State<FixedStick> {
  Offset _knob = Offset.zero;

  double get _reach => widget.size * 0.40;

  void _update(Offset local) {
    final c = Offset(widget.size / 2, widget.size / 2);
    var d = local - c;
    final mag = d.distance;
    if (mag > _reach) d = d * (_reach / mag);
    setState(() => _knob = d);
    final n = Offset(d.dx / _reach, d.dy / _reach) * 0.82;
    widget.onChange(n, n.distance > 0.16);
  }

  void _end() {
    setState(() => _knob = Offset.zero);
    widget.onChange(Offset.zero, false);
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: widget.size,
      height: widget.size,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onPanStart: (e) => _update(e.localPosition),
        onPanUpdate: (e) => _update(e.localPosition),
        onPanEnd: (_) => _end(),
        onPanCancel: _end,
        child: CustomPaint(
          painter: _StickPainter(
            color: widget.color,
            glow: widget.glow,
            knob: _knob,
            reach: _reach,
          ),
        ),
      ),
    );
  }
}

class _StickPainter extends CustomPainter {
  _StickPainter({
    required this.color,
    required this.glow,
    required this.knob,
    required this.reach,
  });

  final Color color;
  final Color glow;
  final Offset knob;
  final double reach;

  @override
  void paint(Canvas canvas, Size size) {
    final c = Offset(size.width / 2, size.height / 2);
    final r = size.width * 0.46;
    canvas.drawCircle(
      c,
      r,
      Paint()
        ..color = color.withValues(alpha: 0.22)
        ..style = PaintingStyle.fill,
    );
    canvas.drawCircle(
      c,
      r,
      Paint()
        ..color = glow.withValues(alpha: 0.55)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3,
    );
    canvas.drawCircle(
      c,
      r * 0.62,
      Paint()
        ..color = color.withValues(alpha: 0.12)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.4,
    );
    final knobC = c + knob;
    canvas.drawCircle(
      knobC,
      size.width * 0.16,
      Paint()
        ..shader = RadialGradient(
          colors: [Color.lerp(color, Colors.white, 0.35)!, color],
        ).createShader(Rect.fromCircle(center: knobC, radius: size.width * 0.16)),
    );
    canvas.drawCircle(
      knobC,
      size.width * 0.16,
      Paint()
        ..color = Colors.white.withValues(alpha: 0.35)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.6,
    );
  }

  @override
  bool shouldRepaint(_StickPainter old) =>
      old.knob != knob || old.color != color;
}

double stickHeading(Offset dir) {
  if (dir.distance < 0.001) return 0;
  return atan2(dir.dx, -dir.dy);
}
