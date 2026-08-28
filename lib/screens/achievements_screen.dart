import 'package:flutter/material.dart';

import '../core/assets.dart';
import '../core/catalog.dart';
import '../core/save.dart';
import '../theme/palette.dart';
import '../widgets/chrome.dart';

class AchievementsScreen extends StatelessWidget {
  const AchievementsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: RoostStore.instance,
      builder: (context, _) {
        final store = RoostStore.instance;
        return NightScaffold(
          background: A.bgForest,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(18, 8, 18, 16),
            child: Column(
              children: [
                const Row(
                  children: [
                    RfBack(),
                    Expanded(child: TitleText('Achievements')),
                    SizedBox(width: 44),
                  ],
                ),
                const SizedBox(height: 8),
                BodyText(
                  '${store.achievements.length} / ${Catalog.achievements.length} unlocked',
                ),
                const SizedBox(height: 12),
                Expanded(
                  child: ListView.separated(
                    itemCount: Catalog.achievements.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 10),
                    itemBuilder: (context, i) {
                      final def = Catalog.achievements[i];
                      final got = store.achievements.contains(def.id);
                      return RfPanel(
                        child: Row(
                          children: [
                            Icon(
                              got
                                  ? Icons.emoji_events_rounded
                                  : Icons.lock_rounded,
                              color: got ? Palette.gold : Palette.muted,
                              size: 34,
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    def.name,
                                    style: TextStyle(
                                      fontFamily: 'Fredoka',
                                      fontSize: 18,
                                      color: got
                                          ? Palette.cream
                                          : Palette.muted,
                                    ),
                                  ),
                                  BodyText(
                                    def.blurb,
                                    align: TextAlign.left,
                                    size: 13,
                                  ),
                                ],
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
