import 'package:flutter/material.dart';

import '../core/assets.dart';
import '../core/audio.dart';
import '../core/catalog.dart';
import '../core/save.dart';
import '../theme/palette.dart';
import '../widgets/chrome.dart';

class UpgradesScreen extends StatelessWidget {
  const UpgradesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: RoostStore.instance,
      builder: (context, _) {
        final store = RoostStore.instance;
        return NightScaffold(
          background: A.bgBarn,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(18, 8, 18, 16),
            child: Column(
              children: [
                const Row(
                  children: [
                    RfBack(),
                    Expanded(child: TitleText('Upgrades')),
                    CoinChip(),
                  ],
                ),
                const SizedBox(height: 8),
                const BodyText(
                  'Spend coins to keep the lantern strong through longer nights.',
                ),
                const SizedBox(height: 12),
                Expanded(
                  child: ListView.separated(
                    itemCount: Catalog.upgrades.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 10),
                    itemBuilder: (context, i) {
                      final def = Catalog.upgrades[i];
                      final lvl = store.upgrades[i];
                      final maxed = lvl >= def.maxLevel;
                      final cost = maxed ? 0 : def.costs[lvl];
                      return RfPanel(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    def.name,
                                    style: const TextStyle(
                                      fontFamily: 'Fredoka',
                                      fontSize: 18,
                                      color: Palette.cream,
                                    ),
                                  ),
                                ),
                                Text(
                                  maxed ? 'MAX' : 'Lv ${lvl + 1}',
                                  style: const TextStyle(
                                    fontFamily: 'Nunito',
                                    color: Palette.gold,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 4),
                            BodyText(
                              def.blurb,
                              align: TextAlign.left,
                              size: 13,
                            ),
                            const SizedBox(height: 8),
                            SegmentMeter(filled: lvl, color: Palette.cyan),
                            const SizedBox(height: 10),
                            Align(
                              alignment: Alignment.centerRight,
                              child: SizedBox(
                                width: 132,
                                child: RfButton(
                                  label: maxed ? 'MAX' : '$cost',
                                  height: 42,
                                  fontSize: 16,
                                  color: maxed
                                      ? const Color(0xFF4A5A86)
                                      : Palette.green,
                                  shadow: maxed
                                      ? const Color(0xFF2A3458)
                                      : Palette.greenDeep,
                                  icon: maxed ? Icons.check_rounded : null,
                                  onTap: maxed
                                      ? () {}
                                      : () async {
                                          final ok = await store.buyUpgrade(i);
                                          if (!ok) {
                                            AudioHub.instance.close();
                                          } else {
                                            AudioHub.instance.lantern();
                                          }
                                        },
                                ),
                              ),
                            ),
                          ],
                        ),
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
