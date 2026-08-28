import 'package:flutter/material.dart';

import '../core/audio.dart';
import '../core/catalog.dart';
import '../core/save.dart';
import '../theme/palette.dart';
import '../widgets/chrome.dart';
import 'game_screen.dart';

class MapScreen extends StatelessWidget {
  const MapScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: RoostStore.instance,
      builder: (context, _) {
        final store = RoostStore.instance;
        return NightScaffold(
          background: Catalog
              .zones[(store.unlockedZones - 1).clamp(
                0,
                Catalog.zones.length - 1,
              )]
              .background,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(18, 8, 18, 16),
            child: Column(
              children: [
                Row(
                  children: [
                    const RfBack(),
                    const Expanded(child: TitleText('Night Zones')),
                    const CoinChip(),
                  ],
                ),
                const SizedBox(height: 8),
                const BodyText(
                  'Follow the moonlit path. Clear a night to open the next.',
                ),
                const SizedBox(height: 12),
                Expanded(
                  child: ListView.separated(
                    itemCount: Catalog.zones.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 10),
                    itemBuilder: (context, i) {
                      final zone = Catalog.zones[i];
                      final locked = i >= store.unlockedZones;
                      final stars = store.bestStars[i];
                      return GestureDetector(
                        onTap: locked
                            ? null
                            : () {
                                AudioHub.instance.open();
                                Navigator.of(context).push(
                                  MaterialPageRoute(
                                    builder: (_) => GameScreen(zoneIndex: i),
                                  ),
                                );
                              },
                        child: RfPanel(
                          padding: const EdgeInsets.all(12),
                          child: Row(
                            children: [
                              ClipRRect(
                                borderRadius: BorderRadius.circular(14),
                                child: SizedBox(
                                  width: 74,
                                  height: 74,
                                  child: Image.asset(
                                    zone.background,
                                    fit: BoxFit.cover,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      '${i + 1}. ${zone.name}',
                                      style: const TextStyle(
                                        fontFamily: 'Fredoka',
                                        fontSize: 18,
                                        color: Palette.cream,
                                      ),
                                    ),
                                    const SizedBox(height: 4),
                                    BodyText(
                                      zone.blurb,
                                      align: TextAlign.left,
                                      size: 13,
                                    ),
                                    const SizedBox(height: 6),
                                    Row(
                                      children: List.generate(3, (s) {
                                        return Icon(
                                          s < stars
                                              ? Icons.star_rounded
                                              : Icons.star_border_rounded,
                                          size: 18,
                                          color: Palette.gold,
                                        );
                                      }),
                                    ),
                                  ],
                                ),
                              ),
                              Icon(
                                locked
                                    ? Icons.lock_rounded
                                    : Icons.play_circle_fill_rounded,
                                color: locked ? Palette.muted : Palette.green,
                                size: 32,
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
