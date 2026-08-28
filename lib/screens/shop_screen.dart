import 'package:flutter/material.dart';

import '../core/assets.dart';
import '../core/audio.dart';
import '../core/catalog.dart';
import '../core/save.dart';
import '../theme/palette.dart';
import '../widgets/chrome.dart';

class ShopScreen extends StatelessWidget {
  const ShopScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: RoostStore.instance,
      builder: (context, _) {
        final store = RoostStore.instance;
        return NightScaffold(
          background: A.bgCorn,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(18, 8, 18, 16),
            child: Column(
              children: [
                const Row(
                  children: [
                    RfBack(),
                    Expanded(child: TitleText('Shop')),
                    CoinChip(),
                  ],
                ),
                const SizedBox(height: 8),
                const BodyText(
                  'Lantern tints are cosmetic. The beam still scares the same shadows.',
                ),
                const SizedBox(height: 12),
                Expanded(
                  child: ListView.separated(
                    itemCount: Catalog.tints.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 10),
                    itemBuilder: (context, i) {
                      final def = Catalog.tints[i];
                      final owned = store.tints.contains(def.id);
                      final selected = store.tintIndex == i;
                      return RfPanel(
                        child: Row(
                          children: [
                            Container(
                              width: 46,
                              height: 46,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: Palette.lightTints[i],
                                boxShadow: [
                                  BoxShadow(
                                    color: Palette.lightTints[i].withValues(
                                      alpha: 0.6,
                                    ),
                                    blurRadius: 12,
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    def.name,
                                    style: const TextStyle(
                                      fontFamily: 'Fredoka',
                                      fontSize: 18,
                                      color: Palette.cream,
                                    ),
                                  ),
                                  BodyText(
                                    selected
                                        ? 'Equipped'
                                        : owned
                                        ? 'Owned'
                                        : 'Unlock for ${def.cost} coins',
                                    align: TextAlign.left,
                                    size: 13,
                                  ),
                                ],
                              ),
                            ),
                            SizedBox(
                              width: 110,
                              child: RfButton(
                                label: selected
                                    ? 'ON'
                                    : owned
                                    ? 'USE'
                                    : '${def.cost}',
                                height: 42,
                                fontSize: 16,
                                color: selected ? Palette.green : Palette.blue,
                                shadow: selected
                                    ? Palette.greenDeep
                                    : Palette.blueDeep,
                                onTap: () async {
                                  final ok = await store.buyTint(i);
                                  if (ok) {
                                    AudioHub.instance.lantern();
                                  } else {
                                    AudioHub.instance.close();
                                  }
                                },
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
