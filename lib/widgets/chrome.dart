import 'package:flutter/material.dart';

import '../core/assets.dart';
import '../core/audio.dart';
import '../core/save.dart';
import '../theme/palette.dart';

class RfButton extends StatelessWidget {
  const RfButton({
    super.key,
    required this.label,
    required this.onTap,
    this.color = Palette.green,
    this.shadow = Palette.greenDeep,
    this.icon,
    this.height = 56,
    this.fontSize = 22,
  });

  final String label;
  final VoidCallback onTap;
  final Color color;
  final Color shadow;
  final IconData? icon;
  final double height;
  final double fontSize;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () {
        AudioHub.instance.tap();
        AudioHub.instance.buzz();
        onTap();
      },
      child: Container(
        height: height,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color.lerp(color, Colors.white, 0.18)!, color],
          ),
          borderRadius: BorderRadius.circular(18),
          boxShadow: [
            BoxShadow(
              color: shadow.withValues(alpha: 0.7),
              offset: const Offset(0, 5),
              blurRadius: 0,
            ),
          ],
          border: Border.all(
            color: Colors.white.withValues(alpha: 0.22),
            width: 1.4,
          ),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            if (icon != null) ...[
              Icon(icon, color: Colors.white, size: fontSize + 2),
              const SizedBox(width: 8),
            ],
            Text(
              label,
              style: TextStyle(
                fontFamily: 'Fredoka',
                fontSize: fontSize,
                fontWeight: FontWeight.w700,
                color: Colors.white,
                letterSpacing: 0.6,
                shadows: const [
                  Shadow(
                    color: Colors.black54,
                    blurRadius: 4,
                    offset: Offset(0, 1),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class RfPanel extends StatelessWidget {
  const RfPanel({
    super.key,
    required this.child,
    this.padding,
    this.radius = 22,
  });
  final Widget child;
  final EdgeInsets? padding;
  final double radius;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: padding ?? const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Palette.panel,
        borderRadius: BorderRadius.circular(radius),
        border: Border.all(color: Palette.stroke, width: 1.5),
        boxShadow: const [
          BoxShadow(
            color: Color(0x66000000),
            blurRadius: 16,
            offset: Offset(0, 8),
          ),
        ],
      ),
      child: child,
    );
  }
}

class RfBack extends StatelessWidget {
  const RfBack({super.key, this.onTap});
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () {
        AudioHub.instance.close();
        (onTap ?? () => Navigator.of(context).maybePop())();
      },
      child: Container(
        width: 44,
        height: 44,
        decoration: BoxDecoration(
          color: Palette.panel,
          shape: BoxShape.circle,
          border: Border.all(color: Palette.stroke),
        ),
        child: const Icon(Icons.arrow_back_rounded, color: Palette.cream),
      ),
    );
  }
}

class CircleGlyph extends StatelessWidget {
  const CircleGlyph({
    super.key,
    required this.icon,
    required this.onTap,
    this.color = Palette.blue,
    this.size = 58,
  });
  final IconData icon;
  final VoidCallback onTap;
  final Color color;
  final double size;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () {
        AudioHub.instance.tap();
        AudioHub.instance.buzz();
        onTap();
      },
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color.lerp(color, Colors.white, 0.2)!, color],
          ),
          shape: BoxShape.circle,
          border: Border.all(color: Colors.white.withValues(alpha: 0.28)),
          boxShadow: [
            BoxShadow(
              color: color.withValues(alpha: 0.45),
              blurRadius: 10,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Icon(icon, color: Colors.white, size: size * 0.46),
      ),
    );
  }
}

class CoinChip extends StatelessWidget {
  const CoinChip({super.key, this.value});
  final int? value;

  @override
  Widget build(BuildContext context) {
    if (value != null) {
      return _pill(A.coin(0), '${value!}', const Color(0xFFFFE08A));
    }
    return ListenableBuilder(
      listenable: RoostStore.instance,
      builder: (_, _) => _pill(
        A.coin(0),
        '${RoostStore.instance.coins}',
        const Color(0xFFFFE08A),
      ),
    );
  }
}

class CrystalChip extends StatelessWidget {
  const CrystalChip({super.key, this.value});
  final int? value;

  @override
  Widget build(BuildContext context) {
    if (value != null) {
      return _pill(A.crystal, '${value!}', Palette.cyan);
    }
    return ListenableBuilder(
      listenable: RoostStore.instance,
      builder: (_, _) =>
          _pill(A.crystal, '${RoostStore.instance.crystals}', Palette.cyan),
    );
  }
}

class StarChip extends StatelessWidget {
  const StarChip({super.key});

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: RoostStore.instance,
      builder: (_, _) {
        return Container(
          padding: const EdgeInsets.fromLTRB(8, 6, 14, 6),
          decoration: BoxDecoration(
            color: const Color(0xCC0A1028),
            borderRadius: BorderRadius.circular(22),
            border: Border.all(color: Palette.gold.withValues(alpha: 0.45)),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.star_rounded, color: Palette.gold, size: 22),
              const SizedBox(width: 6),
              Text(
                '${RoostStore.instance.totalStars}',
                style: const TextStyle(
                  fontFamily: 'Fredoka',
                  fontSize: 18,
                  color: Palette.cream,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

Widget _pill(String asset, String text, Color glow) {
  return Container(
    padding: const EdgeInsets.fromLTRB(8, 6, 14, 6),
    decoration: BoxDecoration(
      color: const Color(0xCC0A1028),
      borderRadius: BorderRadius.circular(22),
      border: Border.all(color: glow.withValues(alpha: 0.45)),
    ),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Image.asset(
          asset,
          width: 26,
          height: 26,
          filterQuality: FilterQuality.high,
        ),
        const SizedBox(width: 6),
        Text(
          text,
          style: const TextStyle(
            fontFamily: 'Fredoka',
            fontSize: 18,
            color: Palette.cream,
            fontWeight: FontWeight.w700,
          ),
        ),
      ],
    ),
  );
}

class SegmentMeter extends StatelessWidget {
  const SegmentMeter({
    super.key,
    required this.filled,
    this.total = 5,
    this.color = Palette.cyan,
  });
  final int filled;
  final int total;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: List.generate(total, (i) {
        final on = i < filled;
        return Expanded(
          child: Container(
            height: 10,
            margin: EdgeInsets.only(right: i == total - 1 ? 0 : 4),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(6),
              color: on ? color : const Color(0xFF1B2448),
              boxShadow: on
                  ? [
                      BoxShadow(
                        color: color.withValues(alpha: 0.55),
                        blurRadius: 6,
                      ),
                    ]
                  : null,
            ),
          ),
        );
      }),
    );
  }
}

class EnergyPips extends StatelessWidget {
  const EnergyPips({super.key, required this.t, this.count = 6});
  final double t;
  final int count;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: List.generate(count, (i) {
        final on = t > (i / count) + 0.02;
        return Container(
          width: 18,
          height: 22,
          margin: const EdgeInsets.only(right: 4),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(5),
            gradient: on
                ? const LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [Color(0xFFFFF1A3), Color(0xFFF5B21A)],
                  )
                : null,
            color: on ? null : const Color(0xFF1B2448),
            border: Border.all(color: const Color(0x66F6D26A)),
          ),
        );
      }),
    );
  }
}

class LoadBar extends StatelessWidget {
  const LoadBar({super.key, required this.value, this.height = 14});
  final double value;
  final double height;

  @override
  Widget build(BuildContext context) {
    final t = value.clamp(0.0, 1.0);
    final radius = BorderRadius.circular(height);
    return Container(
      height: height,
      decoration: BoxDecoration(
        color: const Color(0x99000000),
        borderRadius: radius,
        border: Border.all(
          color: const Color(0xA6FFFFFF),
          width: height * 0.08,
        ),
      ),
      padding: EdgeInsets.all(height * 0.16),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(height),
        child: LayoutBuilder(
          builder: (context, box) {
            return Stack(
              children: [
                const ColoredBox(color: Color(0x33000000)),
                Align(
                  alignment: Alignment.centerLeft,
                  child: Container(
                    width: box.maxWidth * t,
                    height: box.maxHeight,
                    decoration: const BoxDecoration(
                      gradient: LinearGradient(
                        colors: [
                          Color(0xFFFFF6B0),
                          Color(0xFFFFE14A),
                          Color(0xFFF5B800),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class NightScaffold extends StatelessWidget {
  const NightScaffold({super.key, required this.child, this.background});
  final Widget child;
  final String? background;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Palette.night,
      body: Stack(
        fit: StackFit.expand,
        children: [
          if (background != null)
            Image.asset(
              background!,
              fit: BoxFit.cover,
              filterQuality: FilterQuality.high,
            )
          else
            const DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [Color(0xFF10204A), Color(0xFF07122A)],
                ),
              ),
            ),
          const DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [Color(0x6607122A), Color(0xCC07122A)],
              ),
            ),
          ),
          SafeArea(child: child),
        ],
      ),
    );
  }
}

class TitleText extends StatelessWidget {
  const TitleText(this.text, {super.key, this.size = 28});
  final String text;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      textAlign: TextAlign.center,
      style: TextStyle(
        fontFamily: 'Fredoka',
        fontSize: size,
        fontWeight: FontWeight.w700,
        color: Palette.cream,
        letterSpacing: 0.4,
        shadows: const [
          Shadow(color: Colors.black54, blurRadius: 8, offset: Offset(0, 2)),
        ],
      ),
    );
  }
}

class BodyText extends StatelessWidget {
  const BodyText(
    this.text, {
    super.key,
    this.align = TextAlign.center,
    this.size = 15,
  });
  final String text;
  final TextAlign align;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      textAlign: align,
      style: TextStyle(
        fontFamily: 'Nunito',
        fontSize: size,
        height: 1.3,
        color: Palette.muted,
        fontWeight: FontWeight.w600,
      ),
    );
  }
}
