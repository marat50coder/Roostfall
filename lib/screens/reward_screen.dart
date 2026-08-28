import 'package:flutter/material.dart';

import '../core/assets.dart';
import '../core/audio.dart';
import '../core/catalog.dart';
import '../game/sim.dart';
import '../theme/palette.dart';
import '../widgets/chrome.dart';

class RewardScreen extends StatefulWidget {
  const RewardScreen({super.key, required this.outcome});
  final RunOutcome outcome;

  @override
  State<RewardScreen> createState() => _RewardScreenState();
}

class _RewardScreenState extends State<RewardScreen> {
  @override
  void initState() {
    super.initState();
    AudioHub.instance.reward();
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
            const TitleText('Great Run!', size: 34),
            const SizedBox(height: 12),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: List.generate(3, (i) {
                return Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                  child: Icon(
                    i < o.stars
                        ? Icons.star_rounded
                        : Icons.star_border_rounded,
                    color: Palette.gold,
                    size: 48,
                  ),
                );
              }),
            ),
            const SizedBox(height: 16),
            RfPanel(
              child: Column(
                children: [
                  _row(A.coin(0), 'Coins collected', '${o.coins}'),
                  _row(A.crystal, 'Crystals', '${o.crystals}'),
                  _row(A.egg, 'Egg value', '${o.eggValue}'),
                  if (o.chased) _row(A.chaser, 'Night Chase', 'Cleared'),
                ],
              ),
            ),
            const Spacer(),
            RfButton(label: 'CLAIM', onTap: () => Navigator.of(context).pop()),
          ],
        ),
      ),
    );
  }

  Widget _row(String asset, String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        children: [
          Image.asset(asset, width: 32, height: 32),
          const SizedBox(width: 10),
          Expanded(child: BodyText(label, align: TextAlign.left)),
          Text(
            value,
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
