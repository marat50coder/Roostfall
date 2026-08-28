import 'package:flutter/material.dart';

import '../core/assets.dart';
import '../core/audio.dart';
import '../core/catalog.dart';
import '../core/save.dart';
import '../game/sim.dart';
import '../theme/palette.dart';
import '../widgets/chrome.dart';
import 'reward_screen.dart';

class VictoryScreen extends StatefulWidget {
  const VictoryScreen({super.key, required this.outcome});
  final RunOutcome outcome;

  @override
  State<VictoryScreen> createState() => _VictoryScreenState();
}

class _VictoryScreenState extends State<VictoryScreen> {
  @override
  void initState() {
    super.initState();
    AudioHub.instance.victory();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final o = widget.outcome;
      RoostStore.instance.applyRun(
        zoneIndex: o.zoneIndex,
        coinsGained: o.coins,
        crystalsGained: o.crystals,
        stars: o.stars,
        won: true,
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
            const TitleText('Egg Delivered!', size: 34),
            const SizedBox(height: 16),
            RfPanel(
              child: Column(
                children: [
                  SizedBox(
                    height: 180,
                    child: Stack(
                      alignment: Alignment.center,
                      children: [
                        Image.asset(A.nest, height: 160),
                        Image.asset(A.egg, height: 78),
                        Positioned(
                          left: 12,
                          bottom: 8,
                          child: Image.asset(
                            A.chicken(RoostStore.instance.chicken.spriteIndex),
                            height: 92,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 8),
                  _line('Coins this night', '${o.coins}'),
                  _line('Crystals', '${o.crystals}'),
                  _line('Egg value', '${o.eggValue}'),
                ],
              ),
            ),
            const Spacer(),
            RfButton(
              label: 'CONTINUE',
              onTap: () {
                Navigator.of(context).pushReplacement(
                  MaterialPageRoute(builder: (_) => RewardScreen(outcome: o)),
                );
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _line(String k, String v) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Expanded(child: BodyText(k, align: TextAlign.left)),
          Text(
            v,
            style: const TextStyle(
              fontFamily: 'Fredoka',
              fontSize: 18,
              color: Palette.gold,
            ),
          ),
        ],
      ),
    );
  }
}
