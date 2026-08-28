import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';
import '../core/assets.dart';
import '../core/audio.dart';
import '../core/catalog.dart';
import '../theme/palette.dart';
import '../widgets/chrome.dart';
import '../widgets/sticks.dart';
import '../game/field.dart';
import '../game/sim.dart';
import 'defeat_screen.dart';
import 'settings_screen.dart';
import 'victory_screen.dart';

class GameScreen extends StatefulWidget {
  const GameScreen({super.key, required this.zoneIndex});
  final int zoneIndex;

  @override
  State<GameScreen> createState() => _GameScreenState();
}

class _GameScreenState extends State<GameScreen>
    with SingleTickerProviderStateMixin {
  late final RunSim sim;
  late final Ticker _ticker;
  Duration _last = Duration.zero;
  bool _closing = false;

  @override
  void initState() {
    super.initState();
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
    sim = RunSim(widget.zoneIndex);
    _ticker = createTicker(_onTick)..start();
  }

  void _onTick(Duration elapsed) {
    final dt = _last == Duration.zero
        ? 0.016
        : (elapsed - _last).inMicroseconds / 1e6;
    _last = elapsed;
    sim.tick(dt.clamp(0.0, 0.033));
    _drainCues();
    if (sim.ended && !_closing) {
      _closing = true;
      _ticker.stop();
      _openResult();
    }
    if (mounted) setState(() {});
  }

  void _drainCues() {
    for (final c in sim.cues) {
      switch (c) {
        case 'coin':
          AudioHub.instance.coin();
        case 'crystal':
          AudioHub.instance.crystal();
        case 'lamp':
          AudioHub.instance.lantern();
        case 'repel':
          AudioHub.instance.repel();
        case 'hit':
          AudioHub.instance.eggBreak();
          AudioHub.instance.buzzHeavy();
        case 'chase':
          AudioHub.instance.chase();
        case 'win':
          AudioHub.instance.deliver();
        case 'lose':
          AudioHub.instance.defeat();
      }
    }
    sim.cues.clear();
  }

  Future<void> _openResult() async {
    await Future<void>.delayed(const Duration(milliseconds: 420));
    if (!mounted) return;
    final out = sim.outcome();
    Navigator.of(context).pushReplacement(
      PageRouteBuilder(
        transitionDuration: const Duration(milliseconds: 380),
        pageBuilder: (_, _, _) =>
            out.won ? VictoryScreen(outcome: out) : DefeatScreen(outcome: out),
        transitionsBuilder: (_, a, _, child) =>
            FadeTransition(opacity: a, child: child),
      ),
    );
  }

  @override
  void dispose() {
    _ticker.dispose();
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
    super.dispose();
  }

  void _pause() {
    setState(() => sim.paused = true);
    AudioHub.instance.open();
  }

  void _onMoveStick(Offset dir, bool active) {
    if (sim.paused || sim.ended) return;
    if (active) {
      sim.steerStick(dir.dx);
    }
  }

  void _onLightStick(Offset dir, bool active) {
    if (sim.paused || sim.ended) return;
    if (active) {
      sim.aimLight(stickHeading(dir));
    } else {
      sim.releaseLight();
    }
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (did, _) {
        if (!did) _pause();
      },
      child: Scaffold(
        backgroundColor: Palette.night,
        body: Stack(
          fit: StackFit.expand,
          children: [
            NightField(sim: sim),
            SafeArea(child: _hud()),
            if (sim.time < 5.2 && !sim.paused && !sim.ended)
              const Align(
                alignment: Alignment.topCenter,
                child: Padding(
                  padding: EdgeInsets.only(top: 86),
                  child: TitleText(
                    'Blue stick to move  ·  Pink stick to aim light',
                    size: 15,
                  ),
                ),
              ),
            if (sim.delivering && !sim.ended)
              const Align(
                alignment: Alignment.topCenter,
                child: Padding(
                  padding: EdgeInsets.only(top: 86),
                  child: TitleText('Delivering the egg', size: 24),
                ),
              ),
            if (sim.chasing && !sim.paused && !sim.delivering)
              const Align(
                alignment: Alignment.topCenter,
                child: Padding(
                  padding: EdgeInsets.only(top: 86),
                  child: TitleText('NIGHT CHASE', size: 26),
                ),
              ),
            if (sim.paused) _pauseSheet(),
          ],
        ),
      ),
    );
  }

  Widget _hud() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 6, 12, 10),
      child: Column(
        children: [
          Row(
            children: [
              CoinChip(value: sim.coins),
              const SizedBox(width: 8),
              CrystalChip(value: sim.crystals),
              const Spacer(),
              CircleGlyph(
                icon: Icons.pause_rounded,
                size: 46,
                color: const Color(0xFF4A5A86),
                onTap: _pause,
              ),
            ],
          ),
          const Expanded(child: IgnorePointer(child: SizedBox.expand())),
          Row(
            children: [
              RfPanel(
                padding: const EdgeInsets.fromLTRB(10, 8, 12, 8),
                child: EnergyPips(
                  t: sim.maxEnergy == 0 ? 0 : sim.energy / sim.maxEnergy,
                ),
              ),
              const Spacer(),
              RfPanel(
                padding: const EdgeInsets.fromLTRB(10, 6, 14, 6),
                child: Row(
                  children: [
                    Image.asset(A.egg, width: 28, height: 28),
                    const SizedBox(width: 6),
                    Text(
                      '${sim.egg.round()}',
                      style: const TextStyle(
                        fontFamily: 'Fredoka',
                        fontSize: 18,
                        color: Palette.cream,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          TwinSticks(
            enabled: !sim.paused && !sim.ended && !sim.delivering,
            onMove: _onMoveStick,
            onLight: _onLightStick,
          ),
        ],
      ),
    );
  }

  Widget _pauseSheet() {
    return ColoredBox(
      color: const Color(0x99000000),
      child: Center(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 28),
          child: RfPanel(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const TitleText('Paused'),
                const SizedBox(height: 6),
                BodyText(Catalog.zones[widget.zoneIndex].name),
                const SizedBox(height: 16),
                RfButton(
                  label: 'RESUME',
                  onTap: () => setState(() => sim.paused = false),
                ),
                const SizedBox(height: 10),
                RfButton(
                  label: 'SETTINGS',
                  color: Palette.blue,
                  shadow: Palette.blueDeep,
                  onTap: () async {
                    await Navigator.of(context).push(
                      MaterialPageRoute(builder: (_) => const SettingsScreen()),
                    );
                    if (!mounted) return;
                    SystemChrome.setEnabledSystemUIMode(
                      SystemUiMode.immersiveSticky,
                    );
                  },
                ),
                const SizedBox(height: 10),
                RfButton(
                  label: 'MAIN MENU',
                  color: Palette.orange,
                  shadow: Palette.orangeDeep,
                  onTap: () {
                    AudioHub.instance.close();
                    Navigator.of(context).popUntil((r) => r.isFirst);
                  },
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
