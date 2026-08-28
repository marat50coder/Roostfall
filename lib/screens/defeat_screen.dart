import 'package:flutter/material.dart';

import '../core/assets.dart';
import '../core/audio.dart';
import '../core/catalog.dart';
import '../core/save.dart';
import '../game/sim.dart';
import '../theme/palette.dart';
import '../widgets/chrome.dart';
import 'game_screen.dart';

class DefeatScreen extends StatefulWidget {
  const DefeatScreen({super.key, required this.outcome});
  final RunOutcome outcome;

  @override
  State<DefeatScreen> createState() => _DefeatScreenState();
}

class _DefeatScreenState extends State<DefeatScreen> {
  @override
  void initState() {
    super.initState();
    AudioHub.instance.defeat();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final o = widget.outcome;
      RoostStore.instance.applyRun(
        zoneIndex: o.zoneIndex,
        coinsGained: o.coins,
        crystalsGained: o.crystals,
        stars: 0,
        won: false,
        newAchievements: o.achievements,
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    final o = widget.outcome;
    return NightScaffold(
      background: Catalog.zones[o.zoneIndex].background,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(22, 12, 22, 18),
        child: Column(
          children: [
            const Spacer(),
            const TitleText('Oh No!', size: 34),
            const SizedBox(height: 12),
            RfPanel(
              child: Column(
                children: [
                  SizedBox(
                    height: 200,
                    child: Stack(
                      alignment: Alignment.center,
                      children: [
                        Image.asset(A.eggBroken, height: 150),
                        Positioned(
                          left: 8,
                          bottom: 10,
                          child: Image.asset(A.shadow, height: 70),
                        ),
                        Positioned(
                          right: 8,
                          top: 12,
                          child: Image.asset(A.shadow, height: 64),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    '-${o.penalty} coins',
                    style: const TextStyle(
                      fontFamily: 'Fredoka',
                      fontSize: 22,
                      color: Palette.danger,
                    ),
                  ),
                  const BodyText(
                    'The glowing egg lost its charge in the dark.',
                  ),
                ],
              ),
            ),
            const Spacer(),
            RfButton(
              label: 'RETRY',
              color: Palette.orange,
              shadow: Palette.orangeDeep,
              onTap: () {
                Navigator.of(context).pushReplacement(
                  MaterialPageRoute(
                    builder: (_) => GameScreen(zoneIndex: o.zoneIndex),
                  ),
                );
              },
            ),
            const SizedBox(height: 12),
            RfButton(
              label: 'MAIN MENU',
              color: Palette.blue,
              shadow: Palette.blueDeep,
              onTap: () => Navigator.of(context).popUntil((r) => r.isFirst),
            ),
          ],
        ),
      ),
    );
  }
}
