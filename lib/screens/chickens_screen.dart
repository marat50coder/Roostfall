import 'package:flutter/material.dart';

import '../core/assets.dart';
import '../core/audio.dart';
import '../core/catalog.dart';
import '../core/save.dart';
import '../theme/palette.dart';
import '../widgets/chrome.dart';

class ChickensScreen extends StatelessWidget {
  const ChickensScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: RoostStore.instance,
      builder: (context, _) {
        final store = RoostStore.instance;
        return NightScaffold(
          background: A.bgValley,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(18, 8, 18, 16),
            child: Column(
              children: [
                const Row(
                  children: [
                    RfBack(),
                    Expanded(child: TitleText('Chickens')),
                    CoinChip(),
                  ],
                ),
                const SizedBox(height: 8),
                const BodyText(
                  'Looks only — every hen carries the egg the same way.',
                ),
                const SizedBox(height: 12),
                Expanded(
                  child: GridView.builder(
                    gridDelegate:
                        const SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: 2,
                          mainAxisSpacing: 12,
                          crossAxisSpacing: 12,
                          childAspectRatio: 0.78,
                        ),
                    itemCount: Catalog.chickens.length,
                    itemBuilder: (context, i) {
                      final def = Catalog.chickens[i];
                      final owned = store.chickens.contains(def.id);
                      final selected = store.selectedChicken == def.id;
                      return GestureDetector(
                        onTap: () async {
                          if (owned) {
                            await store.selectChicken(def.id);
                            AudioHub.instance.tap();
                          } else {
                            final ok = await store.buyChicken(def);
                            if (ok) {
                              AudioHub.instance.reward();
                            } else {
                              AudioHub.instance.close();
                            }
                          }
                        },
                        child: RfPanel(
                          padding: const EdgeInsets.all(10),
                          child: Column(
                            children: [
                              Expanded(
                                child: Image.asset(
                                  A.chicken(def.spriteIndex),
                                  filterQuality: FilterQuality.high,
                                ),
                              ),
                              Text(
                                def.name,
                                style: const TextStyle(
                                  fontFamily: 'Fredoka',
                                  fontSize: 16,
                                  color: Palette.cream,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                selected
                                    ? 'Selected'
                                    : owned
                                    ? 'Owned'
                                    : '${def.cost}',
                                style: TextStyle(
                                  fontFamily: 'Nunito',
                                  fontWeight: FontWeight.w800,
                                  color: selected
                                      ? Palette.green
                                      : Palette.gold,
                                ),
                              ),
                            ],
                          ),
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
