import 'dart:math' show max;

import 'package:flutter/material.dart';

import '../core/assets.dart';
import '../theme/palette.dart';
import '../widgets/win_banner.dart';
import 'road_world.dart';

/// Every proportion here was measured off the reference capture, expressed
/// against the canvas width so the scene keeps its look on any phone.
class Road {
  Road._();

  /// One traffic lane.
  static const double lane = 0.366;

  /// Manhole diameter, as a share of a lane.
  static const double hatch = 0.69;

  /// Road barrier width, as a share of a lane.
  static const double barrier = 0.81;

  /// Chicken sprite box; the bird only fills part of its own artwork.
  static const double chickBox = 0.795;
  static const double chickInk = 0.749;
  static const double chickAspect = 672 / 532;
  static const double chickEyeY = 0.5495;

  static const double carBox = 0.725;
  static const double carAspect = 1672 / 940;

  /// Screen column the camera parks the hen on.
  static const double anchor = 0.208;

  /// Height fraction of the canvas where the hatch row sits.
  static const double hatchCy = 0.626;

  /// Distance from the hatch row up to the barrier, in lane widths.
  static const double barrierGap = 0.69;

  /// Lane divider dashes.
  static const double dashOn = 0.142;
  static const double dashOff = 0.142;
  static const double dashWide = 0.024;
}

class RoadCanvas extends StatelessWidget {
  const RoadCanvas({super.key, required this.world, required this.hop});

  final RoadWorld world;
  final Animation<double> hop;

  @override
  Widget build(BuildContext context) {
    return ClipRect(
      child: LayoutBuilder(
        builder: (BuildContext context, BoxConstraints c) {
          return _Scene(
            world: world,
            hop: hop,
            size: Size(c.maxWidth, c.maxHeight),
          );
        },
      ),
    );
  }
}

class _Scene extends StatelessWidget {
  const _Scene({required this.world, required this.hop, required this.size});

  final RoadWorld world;
  final Animation<double> hop;
  final Size size;

  @override
  Widget build(BuildContext context) {
    final double w = size.width;
    final double h = size.height;
    final double laneW = w * Road.lane;
    final double hatchD = laneW * Road.hatch;
    final double hatchCy = h * Road.hatchCy;

    // The hen leads, the camera trails. After a crash [step] already names
    // the hit cell, so the bird stays put instead of snapping back.
    final double raw = world.phase == RoundPhase.hopping ? hop.value : 0.0;
    final double leadT = Curves.easeOutQuad.transform((raw / 0.62).clamp(0, 1));
    final double camT = Curves.easeInOutCubic.transform(raw);
    final double from = world.step.toDouble();
    final double henPos = from + leadT;
    final double camPos = from + camT;

    // Lane -1 is the pavement, lane i sits at (i + 1.5) lane widths.
    double worldX(double pos) => laneW * (pos + 1.5);

    final double origin = (w * Road.anchor - worldX(camPos)).clamp(-1e6, 0.0);
    final double roadX = origin + laneW;
    final double roadW = laneW * world.spec.steps;

    final double arc = world.phase == RoundPhase.hopping
        ? 4 * leadT * (1 - leadT)
        : 0.0;

    final List<Widget> kids = <Widget>[
      Positioned.fill(
        child: CustomPaint(
          painter: _Asphalt(
            left: roadX,
            width: roadW,
            laneW: laneW,
            lanes: world.spec.steps,
          ),
        ),
      ),
    ];

    // Pavement block: the artwork carries a sliver of road on its right edge,
    // so it is pushed slightly past the kerb to hide the seam.
    final double kerbW = laneW * 1.18;
    kids.add(
      Positioned(
        left: roadX + laneW * 0.18 - kerbW,
        top: 0,
        width: kerbW,
        height: h,
        child: const ColorFiltered(
          // The pavement art ships a touch brighter than the asphalt it meets;
          // this multiply lines both up, seam included.
          colorFilter: ColorFilter.mode(Color(0xFFE3E3E3), BlendMode.modulate),
          child: Image(
            image: AssetImage(A.bgStart),
            fit: BoxFit.cover,
            alignment: Alignment.centerRight,
            gaplessPlayback: true,
            filterQuality: FilterQuality.medium,
          ),
        ),
      ),
    );

    final double finishX = roadX + roadW;
    if (finishX < w) {
      kids.add(
        Positioned(
          left: finishX - laneW * 0.18,
          top: 0,
          width: kerbW,
          height: h,
          child: Image.asset(
            A.bgEnd,
            fit: BoxFit.cover,
            alignment: Alignment.centerLeft,
            gaplessPlayback: true,
            filterQuality: FilterQuality.medium,
          ),
        ),
      );
    }

    for (int i = 0; i < world.spec.steps; i++) {
      final double cx = origin + worldX(i.toDouble());
      if (cx < -hatchD || cx > w + hatchD) continue;
      final bool hidden = i == world.step && world.phase != RoundPhase.hopping;
      if (hidden) continue;
      kids.add(
        Positioned(
          left: cx - hatchD / 2,
          top: hatchCy - hatchD / 2,
          width: hatchD,
          height: hatchD,
          child: _Hatch(
            value: world.spec.at(i),
            gold: i == world.spec.steps - 1,
            side: hatchD,
          ),
        ),
      );
    }

    final double bw = laneW * Road.barrier;
    final double bh = bw * 875 / 1797;
    for (final LaneGate gate in world.gates) {
      final double cx = origin + worldX(gate.lane.toDouble());
      if (cx < -bw || cx > w + bw) continue;
      final double drop = Curves.easeOutBack.transform(gate.t.clamp(0.0, 1.0));
      final double scale = 0.22 + 0.78 * drop;
      final double lift = (1 - drop) * laneW * 0.42;
      kids.add(
        Positioned(
          left: cx - bw / 2,
          top: hatchCy - laneW * Road.barrierGap - bh / 2 - lift,
          width: bw,
          height: bh,
          child: Opacity(
            opacity: drop.clamp(0.0, 1.0),
            child: Transform.scale(
              scale: scale,
              alignment: Alignment.bottomCenter,
              child: Image.asset(A.barrier, fit: BoxFit.contain),
            ),
          ),
        ),
      );
    }

    void placeCar(CarGhost car) {
      final double cw = laneW * Road.carBox;
      final double ch = cw * Road.carAspect;
      final double cx = origin + worldX(car.lane.toDouble());
      if (cx < -cw || cx > w + cw) return;
      kids.add(
        Positioned(
          left: cx - cw / 2,
          top: h * car.y - ch / 2,
          width: cw,
          height: ch,
          child: Image.asset(car.art, fit: BoxFit.contain),
        ),
      );
    }

    for (final CarGhost car in world.cars) {
      if (!car.killer) placeCar(car);
    }

    final double boxW = laneW * Road.chickBox;
    final double boxH = boxW * Road.chickAspect;
    final double henX = w * Road.anchor + (worldX(henPos) - worldX(camPos));
    final double winBounce = world.celebrating
        ? _winHop(world.winT) * h * 0.09
        : 0.0;
    final double henCy = hatchCy - arc * h * 0.13 - winBounce;
    final bool dead = world.phase == RoundPhase.smashed;

    if (!dead) {
      kids.add(
        Positioned(
          left: henX - boxW / 2,
          top: henCy - boxH * Road.chickEyeY,
          width: boxW,
          height: boxH,
          child: Transform.rotate(
            angle: arc * 0.10,
            child: Image.asset(
              A.chicken,
              fit: BoxFit.contain,
              filterQuality: FilterQuality.medium,
            ),
          ),
        ),
      );
    }

    for (final CarGhost car in world.cars) {
      if (car.killer) placeCar(car);
    }

    if (dead) {
      final double deadW = laneW * 0.92;
      kids.add(
        Positioned(
          left: henX - deadW / 2,
          top: hatchCy - deadW * 0.4975,
          width: deadW,
          height: deadW,
          child: Image.asset(A.chickenDead, fit: BoxFit.contain),
        ),
      );
    }

    final double fluff = laneW * 0.075;
    for (final FeatherBit f in world.feathers) {
      final double side = fluff * f.scale;
      kids.add(
        Positioned(
          left: henX + f.x * h - side / 2,
          top: hatchCy + f.y * h - side / 2,
          width: side,
          height: side,
          child: IgnorePointer(
            child: Opacity(
              opacity: f.opacity,
              child: Transform.rotate(
                angle: f.angle,
                child: _FeatherChip(part: f.part, size: side),
              ),
            ),
          ),
        ),
      );
    }

    if (!dead &&
        world.step >= 0 &&
        world.phase != RoundPhase.hopping &&
        world.phase != RoundPhase.dying) {
      final double tagW = laneW * 0.62;
      kids.add(
        Positioned(
          left: henX - tagW / 2,
          top: hatchCy + hatchD * 0.58,
          width: tagW,
          height: hatchD * 0.42,
          child: _MultTag('${world.mult.toStringAsFixed(2)}x'),
        ),
      );
    }

    if (world.celebrating) {
      kids.add(
        Align(
          alignment: const Alignment(0, -0.08),
          child: WinBanner(
            width: w,
            amount: world.lastPayout,
            progress: (world.winT / 0.24).clamp(0.0, 1.0),
          ),
        ),
      );
    }

    return Stack(clipBehavior: Clip.hardEdge, children: kids);
  }
}

/// Three decaying hops, same cadence as the original cash-out bounce.
double _winHop(double t) {
  final double cycle = (t * 3.0) % 1.0;
  return 4 * cycle * (1 - cycle) * (1 - t * 0.45);
}

/// One scrap cut out of [A.feathers], same crops as the original burst.
class _FeatherChip extends StatelessWidget {
  const _FeatherChip({required this.part, required this.size});

  final int part;
  final double size;

  static const Size _sheet = Size(768, 1376);
  static const List<Rect> _parts = <Rect>[
    Rect.fromLTWH(333, 76, 383, 401),
    Rect.fromLTWH(145, 952, 251, 347),
    Rect.fromLTWH(391, 750, 298, 211),
    Rect.fromLTWH(72, 210, 218, 270),
    Rect.fromLTWH(107, 616, 271, 81),
  ];

  @override
  Widget build(BuildContext context) {
    final Rect src = _parts[part % _parts.length];
    final double scale = size / max(src.width, src.height);
    return ClipRect(
      child: SizedBox(
        width: size,
        height: size,
        child: OverflowBox(
          alignment: Alignment.topLeft,
          minWidth: _sheet.width * scale,
          maxWidth: _sheet.width * scale,
          minHeight: _sheet.height * scale,
          maxHeight: _sheet.height * scale,
          child: Transform.translate(
            offset: Offset(-src.left * scale, -src.top * scale),
            child: Image.asset(
              A.feathers,
              width: _sheet.width * scale,
              height: _sheet.height * scale,
              fit: BoxFit.fill,
              filterQuality: FilterQuality.medium,
              gaplessPlayback: true,
            ),
          ),
        ),
      ),
    );
  }
}

class _Asphalt extends CustomPainter {
  _Asphalt({
    required this.left,
    required this.width,
    required this.laneW,
    required this.lanes,
  });

  final double left;
  final double width;
  final double laneW;
  final int lanes;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRect(
      Offset.zero & size,
      Paint()..color = const Color(0xFF3B3835),
    );
    canvas.drawRect(
      Rect.fromLTWH(left, 0, width, size.height),
      Paint()..color = Palette.asphalt,
    );

    final double on = laneW * Road.dashOn;
    final double off = laneW * Road.dashOff;
    final Paint chalk = Paint()
      ..color = const Color(0xFFEFEFEF)
      ..strokeWidth = laneW * Road.dashWide
      ..strokeCap = StrokeCap.butt;

    for (int i = 1; i < lanes; i++) {
      final double x = left + laneW * i;
      if (x < -2 || x > size.width + 2) continue;
      double y = -off * 0.3;
      while (y < size.height) {
        final double end = (y + on).clamp(0.0, size.height);
        if (end > 0) {
          canvas.drawLine(
            Offset(x, y.clamp(0.0, size.height)),
            Offset(x, end),
            chalk,
          );
        }
        y += on + off;
      }
    }
  }

  @override
  bool shouldRepaint(covariant _Asphalt old) =>
      old.left != left || old.width != width || old.laneW != laneW;
}

class _Hatch extends StatelessWidget {
  const _Hatch({required this.value, required this.gold, required this.side});

  final double value;
  final bool gold;
  final double side;

  @override
  Widget build(BuildContext context) {
    return Stack(
      alignment: Alignment.center,
      children: <Widget>[
        Image.asset(
          gold ? A.hatchGold : A.hatchGray,
          fit: BoxFit.contain,
          filterQuality: FilterQuality.medium,
        ),
        Text(
          '${value.toStringAsFixed(2)}x',
          style: TextStyle(
            fontFamily: 'Fredoka',
            color: gold ? Colors.white : Palette.ink,
            fontWeight: FontWeight.w700,
            fontSize: side * 0.225,
            height: 1.0,
            shadows: const <Shadow>[
              Shadow(
                color: Color(0x99000000),
                blurRadius: 4,
                offset: Offset(0, 1),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _MultTag extends StatelessWidget {
  const _MultTag(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      painter: _TagPainter(),
      child: LayoutBuilder(
        builder: (BuildContext context, BoxConstraints c) {
          return Padding(
            padding: EdgeInsets.only(top: c.maxHeight * 0.20),
            child: Center(
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  text,
                  style: TextStyle(
                    fontFamily: 'Fredoka',
                    color: Colors.white,
                    fontWeight: FontWeight.w700,
                    fontSize: c.maxHeight * 0.46,
                    height: 1.0,
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

class _TagPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final double nose = size.height * 0.20;
    final double r = size.height * 0.22;
    final Rect body = Rect.fromLTWH(0, nose, size.width, size.height - nose);
    final Path path = Path()
      ..addRRect(RRect.fromRectAndRadius(body, Radius.circular(r)))
      ..addPolygon(<Offset>[
        Offset(size.width * 0.5 - nose, nose + 1),
        Offset(size.width * 0.5, 0),
        Offset(size.width * 0.5 + nose, nose + 1),
      ], true);

    canvas.drawPath(
      path.shift(Offset(0, size.height * 0.06)),
      Paint()..color = const Color(0x55000000),
    );
    canvas.drawPath(path, Paint()..color = Palette.tagEdge);
    canvas.save();
    canvas.translate(size.width * 0.5, size.height * 0.5 + nose * 0.24);
    canvas.scale(1 - 3.4 / size.width, 1 - 3.4 / (size.height - nose));
    canvas.translate(-size.width * 0.5, -size.height * 0.5 - nose * 0.24);
    canvas.drawPath(path, Paint()..color = Palette.tag);
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
