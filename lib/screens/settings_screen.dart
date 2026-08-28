import 'package:flutter/material.dart';

import '../core/assets.dart';
import '../core/catalog.dart';
import '../core/save.dart';
import '../theme/palette.dart';
import '../widgets/chrome.dart';
import 'tutorial_screen.dart';
import 'web_page.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: RoostStore.instance,
      builder: (context, _) {
        final store = RoostStore.instance;
        const qualities = ['Low', 'Medium', 'High'];
        return NightScaffold(
          background: A.bgMill,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(18, 8, 18, 16),
            child: Column(
              children: [
                const Row(
                  children: [
                    RfBack(),
                    Expanded(child: TitleText('Settings')),
                    SizedBox(width: 44),
                  ],
                ),
                const SizedBox(height: 16),
                Expanded(
                  child: ListView(
                    children: [
                      _toggle('Music', store.music, store.setMusic),
                      _toggle('Sound Effects', store.sfx, store.setSfx),
                      _toggle('Vibration', store.vibration, store.setVibration),
                      const SizedBox(height: 8),
                      _row('Language', 'English', null),
                      _row('Quality', qualities[store.quality], () {
                        store.setQuality((store.quality + 1) % 3);
                      }),
                      _row('How to Play', '', () {
                        Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) => const TutorialScreen(),
                          ),
                        );
                      }),
                      _row('Privacy Policy', '', () {
                        Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) => const WebPage(
                              title: 'Privacy Policy',
                              url: Catalog.privacyUrl,
                            ),
                          ),
                        );
                      }),
                      _row('Support', '', () {
                        Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) => const WebPage(
                              title: 'Support',
                              url: Catalog.supportUrl,
                            ),
                          ),
                        );
                      }),
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _toggle(
    String label,
    bool value,
    Future<void> Function(bool) onChanged,
  ) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: RfPanel(
        child: Row(
          children: [
            Expanded(
              child: Text(
                label,
                style: const TextStyle(
                  fontFamily: 'Fredoka',
                  fontSize: 18,
                  color: Palette.cream,
                ),
              ),
            ),
            Switch(
              value: value,
              thumbColor: const WidgetStatePropertyAll(Palette.gold),
              trackColor: WidgetStateProperty.resolveWith(
                (states) => states.contains(WidgetState.selected)
                    ? Palette.gold.withValues(alpha: 0.45)
                    : const Color(0xFF1B2448),
              ),
              onChanged: (v) {
                onChanged(v);
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _row(String label, String value, VoidCallback? onTap) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: GestureDetector(
        onTap: onTap,
        child: RfPanel(
          child: Row(
            children: [
              Expanded(
                child: Text(
                  label,
                  style: const TextStyle(
                    fontFamily: 'Fredoka',
                    fontSize: 18,
                    color: Palette.cream,
                  ),
                ),
              ),
              if (value.isNotEmpty)
                Text(
                  value,
                  style: const TextStyle(
                    fontFamily: 'Nunito',
                    fontWeight: FontWeight.w800,
                    color: Palette.gold,
                  ),
                )
              else
                const Icon(Icons.chevron_right_rounded, color: Palette.muted),
            ],
          ),
        ),
      ),
    );
  }
}
