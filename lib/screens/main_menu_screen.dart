import 'package:flutter/material.dart';

import '../core/assets.dart';
import '../core/audio.dart';
import '../core/catalog.dart';
import '../core/save.dart';
import '../theme/palette.dart';
import '../widgets/chrome.dart';
import 'achievements_screen.dart';
import 'chickens_screen.dart';
import 'map_screen.dart';
import 'settings_screen.dart';
import 'shop_screen.dart';
import 'tutorial_screen.dart';
import 'upgrades_screen.dart';

class MainMenuScreen extends StatelessWidget {
  const MainMenuScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: RoostStore.instance,
      builder: (context, _) {
        return NightScaffold(
          background: A.bgFarm,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(22, 8, 22, 18),
            child: Column(
              children: [
                Align(
                  alignment: Alignment.topRight,
                  child: Padding(
                    padding: const EdgeInsets.only(bottom: 4),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        CoinChip(value: RoostStore.instance.coins),
                        const SizedBox(width: 8),
                        CrystalChip(value: RoostStore.instance.crystals),
                        const SizedBox(width: 8),
                        const StarChip(),
                      ],
                    ),
                  ),
                ),
                const Spacer(flex: 2),
                Image.asset(
                  A.name,
                  height: 168,
                  filterQuality: FilterQuality.high,
                ),
                const Spacer(flex: 3),
                RfButton(
                  label: 'PLAY',
                  height: 62,
                  fontSize: 26,
                  onTap: () {
                    AudioHub.instance.open();
                    final store = RoostStore.instance;
                    Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => store.seenTutorial
                            ? const MapScreen()
                            : const TutorialScreen(thenPlay: true),
                      ),
                    );
                  },
                ),
                const SizedBox(height: 14),
                RfButton(
                  label: 'UPGRADES',
                  color: Palette.blue,
                  shadow: Palette.blueDeep,
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute(builder: (_) => const UpgradesScreen()),
                  ),
                ),
                const SizedBox(height: 14),
                RfButton(
                  label: 'CHICKENS',
                  color: Palette.purple,
                  shadow: Palette.purpleDeep,
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute(builder: (_) => const ChickensScreen()),
                  ),
                ),
                const SizedBox(height: 28),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                  children: [
                    CircleGlyph(
                      icon: Icons.settings_rounded,
                      color: const Color(0xFF4A5A86),
                      onTap: () => Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) => const SettingsScreen(),
                        ),
                      ),
                    ),
                    CircleGlyph(
                      icon: Icons.emoji_events_rounded,
                      color: Palette.goldDeep,
                      onTap: () => Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) => const AchievementsScreen(),
                        ),
                      ),
                    ),
                    CircleGlyph(
                      icon: Icons.shopping_cart_rounded,
                      color: Palette.orange,
                      onTap: () => Navigator.of(context).push(
                        MaterialPageRoute(builder: (_) => const ShopScreen()),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  'Night ${RoostStore.instance.unlockedZones} / ${Catalog.zones.length}',
                  style: const TextStyle(
                    fontFamily: 'Nunito',
                    color: Palette.muted,
                    fontWeight: FontWeight.w700,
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
