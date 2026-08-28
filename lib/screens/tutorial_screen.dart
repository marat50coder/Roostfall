import 'package:flutter/material.dart';

import '../core/assets.dart';
import '../core/audio.dart';
import '../core/save.dart';
import '../theme/palette.dart';
import '../widgets/chrome.dart';
import 'map_screen.dart';

class TutorialScreen extends StatelessWidget {
  const TutorialScreen({super.key, this.thenPlay = false});
  final bool thenPlay;

  @override
  Widget build(BuildContext context) {
    return NightScaffold(
      background: A.bgFarm,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 18),
        child: Column(
          children: [
            Row(
              children: [
                RfBack(
                  onTap: () {
                    AudioHub.instance.close();
                    Navigator.of(context).pop();
                  },
                ),
                const Expanded(child: TitleText('How to Play')),
                const SizedBox(width: 44),
              ],
            ),
            const Spacer(),
            RfPanel(
              child: Column(
                children: [
                  SizedBox(
                    height: 220,
                    child: Stack(
                      alignment: Alignment.center,
                      children: [
                        Container(
                          width: 210,
                          height: 210,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            gradient: RadialGradient(
                              colors: [
                                Palette.gold.withValues(alpha: 0.45),
                                Palette.gold.withValues(alpha: 0.08),
                                Colors.transparent,
                              ],
                            ),
                          ),
                        ),
                        Image.asset(
                          A.chicken(RoostStore.instance.chicken.spriteIndex),
                          height: 150,
                        ),
                        const Positioned(
                          left: 4,
                          child: Icon(
                            Icons.gamepad_rounded,
                            color: Color(0xFF3B8CFF),
                            size: 36,
                          ),
                        ),
                        const Positioned(
                          right: 4,
                          child: Icon(
                            Icons.gamepad_rounded,
                            color: Color(0xFFFF5CA8),
                            size: 36,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 8),
                  const TitleText('Two sticks, one night run', size: 20),
                  const SizedBox(height: 8),
                  const BodyText(
                    'The hen always runs forward. The blue stick steers left and right — the sides of the road are safe. The pink stick aims the lantern; it stays where you point it. Red rings mark danger. Coins and bushes are safe. Dodge hazards and deliver the glowing egg.',
                  ),
                ],
              ),
            ),
            const Spacer(),
            RfButton(
              label: 'GOT IT',
              onTap: () async {
                await RoostStore.instance.markTutorial();
                if (!context.mounted) return;
                if (thenPlay) {
                  Navigator.of(context).pushReplacement(
                    MaterialPageRoute(builder: (_) => const MapScreen()),
                  );
                } else {
                  Navigator.of(context).pop();
                }
              },
            ),
          ],
        ),
      ),
    );
  }
}
