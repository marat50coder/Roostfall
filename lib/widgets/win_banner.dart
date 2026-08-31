import 'package:flutter/material.dart';

import '../theme/palette.dart';
import 'panel.dart';

/// Green cash-out confirmation that drops in over the road, matched to
/// the reference slot.
class WinBanner extends StatelessWidget {
  const WinBanner({
    super.key,
    required this.width,
    required this.amount,
    required this.progress,
  });

  final double width;
  final double amount;
  final double progress;

  @override
  Widget build(BuildContext context) {
    final double boxW = width * 0.583;
    final double boxH = width * 0.144;
    final double pillW = width * 0.247;
    final double pillH = width * 0.069;
    final double eased = Curves.easeOutBack.transform(progress.clamp(0.0, 1.0));

    return IgnorePointer(
      child: Opacity(
        opacity: progress < 0.12 ? (progress / 0.12).clamp(0.0, 1.0) : 1,
        child: Transform.translate(
          offset: Offset(0, -(1 - eased) * boxH * 0.9),
          child: SizedBox(
            width: boxW,
            height: boxH + pillH / 2,
            child: Stack(
              alignment: Alignment.topCenter,
              children: <Widget>[
                Positioned(
                  top: pillH / 2,
                  child: Container(
                    width: boxW,
                    height: boxH,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: Palette.winFill,
                      borderRadius: BorderRadius.circular(boxH * 0.28),
                      border: Border.all(
                        color: Palette.winEdge,
                        width: boxH * 0.035,
                      ),
                      boxShadow: <BoxShadow>[
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.28),
                          blurRadius: boxH * 0.20,
                          offset: Offset(0, boxH * 0.06),
                        ),
                      ],
                    ),
                    child: Padding(
                      padding: EdgeInsets.only(top: pillH * 0.30),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: <Widget>[
                          Flexible(
                            child: FittedBox(
                              fit: BoxFit.scaleDown,
                              child: Text(
                                zeniText(amount),
                                maxLines: 1,
                                style: TextStyle(
                                  fontFamily: 'Fredoka',
                                  color: Colors.white,
                                  fontSize: boxH * 0.40,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ),
                          ),
                          SizedBox(width: boxH * 0.10),
                          ZeniMark(size: boxH * 0.26),
                        ],
                      ),
                    ),
                  ),
                ),
                Container(
                  width: pillW,
                  height: pillH,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: Palette.winPill,
                    borderRadius: BorderRadius.circular(pillH),
                  ),
                  child: Text(
                    'WIN!',
                    style: TextStyle(
                      fontFamily: 'Fredoka',
                      color: Palette.winPillText,
                      fontSize: pillH * 0.50,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 0.4,
                    ),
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
