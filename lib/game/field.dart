import 'dart:math';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import '../core/assets.dart';
import '../core/catalog.dart';
import '../core/save.dart';
import '../theme/palette.dart';
import 'sim.dart';

class NightField extends StatelessWidget {
  const NightField({super.key, required this.sim});
  final RunSim sim;

  static double sx(double x, Size size) =>
      size.width * (0.5 + x * World.xSpan);

  static double sy(double y, double distance, Size size) {
    final ahead = y - distance;
    return size.height * World.chickenScreenY - ahead * size.height * World.ySpan;
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.sizeOf(context);
    final zone = Catalog.zones[sim.zoneIndex];
    final chicken = A.chicken(RoostStore.instance.chicken.spriteIndex);
    final cx = sx(sim.chickenX, size);
    final cy = sy(sim.distance, sim.distance, size);
    final visible = sim.props.where((p) {
      if (p.dead && p.kind != Kind.chaser) return false;
      if (p.kind == Kind.chaser &&
          !sim.chasing &&
          sim.distance < sim.chaseAt - 0.04) {
        return false;
      }
      final y = sy(p.y, sim.distance, size);
      return y > -90 && y < size.height + 90;
    }).toList()..sort((a, b) => a.y.compareTo(b.y));

    final scroll = (sim.distance * World.ySpan) % 1.0;
    return Stack(
      fit: StackFit.expand,
      children: [
        Positioned(
          top: scroll * size.height,
          left: 0,
          right: 0,
          height: size.height,
          child: Image.asset(
            zone.background,
            fit: BoxFit.cover,
            filterQuality: FilterQuality.high,
          ),
        ),
        Positioned(
          top: scroll * size.height - size.height,
          left: 0,
          right: 0,
          height: size.height,
          child: Image.asset(
            zone.background,
            fit: BoxFit.cover,
            filterQuality: FilterQuality.high,
          ),
        ),
        CustomPaint(
          size: size,
          painter: DriftPainter(
            t: sim.distance * 90 + sim.time * 18,
            quality: RoostStore.instance.quality,
          ),
        ),
        for (final p in visible)
          _sprite(
            sim,
            p,
            Offset(sx(p.x, size), sy(p.y, sim.distance, size)),
            size,
          ),
        CustomPaint(
          painter: LightPainter(
            origin: Offset(cx, cy - 26),
            angle: sim.lightAngle,
            range: sim.reach * size.height * World.ySpan,
            half: sim.halfCone,
            color:
                Palette.lightTints[RoostStore.instance.tintIndex.clamp(0, 2)],
            dim: RoostStore.instance.quality == 0,
          ),
          size: size,
        ),
        Positioned(
          left: cx - 42,
          top: cy - 58 + sin(sim.time * (sim.delivering ? 6 : 11)) * 4
              - (sim.delivering && sim.deliverT > 0.55
                  ? sin((sim.deliverT - 0.55) * pi * 3) * 10
                  : 0),
          width: 84,
          height: 84,
          child: Opacity(
            opacity: sim.hitCool > 0 && (sim.time * 16).floor().isOdd
                ? 0.45
                : 1,
            child: Transform.rotate(
              angle: pi + (sim.chickenX - sim.aimX) * 0.28,
              child: Image.asset(chicken, filterQuality: FilterQuality.high),
            ),
          ),
        ),
        if (sim.deliverT < 0.22)
          Positioned(
            left: cx - 16,
            top: cy + 10,
            width: 32,
            height: 40,
            child: Image.asset(A.egg, filterQuality: FilterQuality.high),
          ),
        if (sim.delivering) _deliveryEgg(sim, size, Offset(cx, cy)),
        for (final s in sim.sparks)
          Positioned(
            left: sx(s.x, size) - 4,
            top: sy(s.y, sim.distance, size) - 4,
            child: Container(
              width: 8 * (s.life / s.maxLife),
              height: 8 * (s.life / s.maxLife),
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: s.gold ? Palette.gold : Palette.cyan,
                boxShadow: [
                  BoxShadow(
                    color: (s.gold ? Palette.gold : Palette.cyan).withValues(
                      alpha: 0.7,
                    ),
                    blurRadius: 8,
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }

  Widget _deliveryEgg(RunSim sim, Size size, Offset hen) {
    final nest = sim.props.where((p) => p.kind == Kind.nest);
    final nestPos = nest.isEmpty
        ? Offset(sx(0, size), sy(World.trackLen - 0.02, sim.distance, size))
        : Offset(sx(nest.first.x, size), sy(nest.first.y, sim.distance, size));
    final t = ((sim.deliverT - 0.18) / 0.42).clamp(0.0, 1.0);
    final lift = sin(t * pi) * 56;
    final pos = Offset(
      hen.dx + (nestPos.dx - hen.dx) * t,
      hen.dy + (nestPos.dy - hen.dy) * t - lift,
    );
    final glow = 0.35 + 0.65 * sim.deliverT;
    return Positioned(
      left: pos.dx - 22,
      top: pos.dy - 26,
      width: 44,
      height: 52,
      child: IgnorePointer(
        child: Stack(
          alignment: Alignment.center,
          children: [
            Container(
              width: 48 + 20 * glow,
              height: 48 + 20 * glow,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                boxShadow: [
                  BoxShadow(
                    color: const Color(0xFF3DCC6F).withValues(alpha: 0.55 * glow),
                    blurRadius: 22,
                  ),
                ],
              ),
            ),
            Image.asset(A.egg, filterQuality: FilterQuality.high),
          ],
        ),
      ),
    );
  }

  Widget _sprite(RunSim sim, Prop p, Offset pos, Size size) {
    final burning = p.kind == Kind.shadow || p.kind == Kind.chaser;
    final hazard = RunSim.isHazard(p.kind) || burning;
    final pickup = RunSim.isPickup(p.kind);
    final goal = RunSim.isGoal(p.kind);
    final enemy = burning;
    final hidden = hazard && p.seen < 0.05 && !sim.delivering;
    if (hidden) return const SizedBox.shrink();
    final s = 64 * RunSim.scale(p.kind) * (burning ? (1 - p.burn * 0.28) : 1);
    final dim = (burning && p.burn > 0 ? (1 - p.burn * 0.45) : 1.0) *
        (goal || sim.delivering ? 1.0 : (hazard ? p.seen : max(p.seen, 0.2)));
    final ring = s * (hazard ? 1.22 : goal ? 1.35 : 1.08);
    final pulse = 0.55 + 0.45 * (0.5 + 0.5 * sin(sim.time * 5 + p.y * 8));
    final grounded = RunSim.isDecor(p.kind);
    final originY = grounded ? pos.dy - ring + 10 : pos.dy - ring / 2;
    return Positioned(
      left: pos.dx - ring / 2,
      top: originY,
      width: ring,
      height: ring,
      child: Stack(
        alignment: Alignment.center,
        clipBehavior: Clip.none,
        children: [
          if (goal)
            Container(
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: const Color(0x553DCC6F).withValues(alpha: 0.22 + 0.2 * pulse),
                border: Border.all(
                  color: Color.lerp(
                    const Color(0x883DCC6F),
                    const Color(0xFF7DFFA8),
                    pulse,
                  )!,
                  width: 3,
                ),
                boxShadow: [
                  BoxShadow(
                    color: const Color(0xAA3DCC6F).withValues(alpha: 0.45 * pulse),
                    blurRadius: 18,
                    spreadRadius: 4,
                  ),
                ],
              ),
            ),
          if (hazard && p.seen > 0.2)
            Container(
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: (enemy ? const Color(0x668B5CFF) : const Color(0x44FF3B4A))
                    .withValues(alpha: 0.16 * pulse),
                border: Border.all(
                  color: Color.lerp(
                    enemy ? const Color(0x668B5CFF) : const Color(0x00FF3B4A),
                    enemy ? const Color(0xE6B08CFF) : const Color(0xE6FF3B4A),
                    pulse,
                  )!,
                  width: 2.4,
                ),
                boxShadow: [
                  BoxShadow(
                    color: (enemy ? const Color(0x998B5CFF) : const Color(0x99FF3B4A))
                        .withValues(alpha: 0.35 * pulse),
                    blurRadius: 10,
                  ),
                ],
              ),
            ),
          if (pickup)
            Container(
              width: s * 1.05,
              height: s * 1.05,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                boxShadow: [
                  BoxShadow(
                    color: (p.kind == Kind.crystal
                            ? Palette.cyan
                            : Palette.gold)
                        .withValues(alpha: 0.28),
                    blurRadius: 10,
                  ),
                ],
              ),
            ),
          SizedBox(
            width: s,
            height: s,
            child: Opacity(
              opacity: dim,
              child: Transform.rotate(
                angle: p.kind == Kind.signpost ? p.phase * 1.8 : 0,
                child: burning && p.burn > 0.12
                    ? ColorFiltered(
                        colorFilter: ColorFilter.mode(
                          Color.lerp(Colors.white, Palette.gold, p.burn)!,
                          BlendMode.modulate,
                        ),
                        child: Image.asset(
                          RunSim.sprite(p),
                          filterQuality: FilterQuality.high,
                        ),
                      )
                    : Image.asset(
                        RunSim.sprite(p),
                        filterQuality: FilterQuality.high,
                      ),
              ),
            ),
          ),
          if (hazard && p.seen > 0.35)
            Positioned(
              top: 0,
              child: Icon(
                Icons.warning_rounded,
                size: 14,
                color: Color.lerp(
                  const Color(0xFFFFC93E),
                  const Color(0xFFFF3B4A),
                  pulse,
                ),
              ),
            ),
          if (goal && p.kind == Kind.nest)
            Positioned(
              top: -18,
              child: Text(
                'NEST',
                style: TextStyle(
                  fontFamily: 'Fredoka',
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: Color.lerp(
                    const Color(0xFF7DFFA8),
                    Colors.white,
                    pulse,
                  ),
                  shadows: const [
                    Shadow(color: Color(0xCC000000), blurRadius: 6),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class DriftPainter extends CustomPainter {
  DriftPainter({required this.t, required this.quality});
  final double t;
  final int quality;

  @override
  void paint(Canvas canvas, Size size) {
    final n = quality == 0 ? 12 : 26;
    for (var i = 0; i < n; i++) {
      final seed = i * 37.17;
      final x = ((seed * 13.7) % 1.0) * size.width;
      final speed = 55 + (i % 8) * 22;
      final travel = (t * speed * 0.12 + seed * 19) % (size.height + 50);
      final y = travel - 25;
      final len = 8.0 + (i % 5) * 7;
      final dust = Paint()
        ..color = Color(i.isEven ? 0x38FFE08A : 0x2AFFFFFF)
        ..strokeWidth = i.isEven ? 1.3 : 1.0
        ..strokeCap = StrokeCap.round;
      canvas.drawLine(Offset(x, y), Offset(x, y + len), dust);
      canvas.drawCircle(
        Offset((x + 40) % size.width, (y * 0.7 + 30) % size.height),
        1.4 + (i % 3) * 0.6,
        Paint()..color = const Color(0x22FFF6D0),
      );
    }
  }

  @override
  bool shouldRepaint(DriftPainter old) => old.t != t;
}

class LightPainter extends CustomPainter {
  LightPainter({
    required this.origin,
    required this.angle,
    required this.range,
    required this.half,
    required this.color,
    required this.dim,
  });

  final Offset origin;
  final double angle;
  final double range;
  final double half;
  final Color color;
  final bool dim;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final start = -pi / 2 + angle - half;
    final cone = Path()
      ..moveTo(origin.dx, origin.dy)
      ..arcTo(
        Rect.fromCircle(center: origin, radius: range),
        start,
        half * 2,
        false,
      )
      ..close();

    canvas.saveLayer(rect, Paint());
    canvas.drawRect(
      rect,
      Paint()..color = Color(dim ? 0xD6050818 : 0xEE050818),
    );
    canvas.drawPath(
      cone,
      Paint()
        ..blendMode = BlendMode.dstOut
        ..shader = ui.Gradient.radial(
          origin,
          range,
          const [Color(0xFFFFFFFF), Color(0xCCFFFFFF), Color(0x00FFFFFF)],
          const [0.0, 0.55, 1.0],
        ),
    );
    canvas.restore();

    canvas.drawPath(
      cone,
      Paint()
        ..shader = ui.Gradient.radial(
          origin,
          range,
          [
            color.withValues(alpha: 0.42),
            color.withValues(alpha: 0.12),
            color.withValues(alpha: 0.0),
          ],
          const [0.0, 0.5, 1.0],
        ),
    );
    canvas.drawCircle(
      origin,
      28,
      Paint()
        ..shader = ui.Gradient.radial(origin, 28, [
          color.withValues(alpha: 0.55),
          color.withValues(alpha: 0.0),
        ]),
    );
  }

  @override
  bool shouldRepaint(LightPainter old) =>
      old.origin != origin ||
      old.angle != angle ||
      old.range != range ||
      old.half != half ||
      old.color != color;
}
