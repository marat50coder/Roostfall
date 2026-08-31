import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../core/assets.dart';
import '../core/audio.dart';
import '../core/odds.dart';
import '../core/save.dart';
import '../game/road_canvas.dart';
import '../game/road_world.dart';
import '../theme/palette.dart';
import '../widgets/panel.dart';
import 'web_page.dart';

/// Vertical share of the usable screen taken by each band, measured off the
/// reference capture (1018 usable px: 60 / 545 / 21 / 361 / 31).
class _Band {
  static const double header = 0.059;
  static const double gap = 0.021;
  static const double deck = 0.355;
  static const double foot = 0.030;
}

/// Vertical share of the deck taken by each row.
class _Deck {
  static const double padTop = 0.066;
  static const double stake = 0.177;
  static const double gap1 = 0.047;
  static const double presets = 0.163;
  static const double gapIdle = 0.053;
  static const double picker = 0.175;
  static const double gapPlay = 0.044;
  static const double play = 0.224;
  static const double gapLive = 0.111;
  static const double action = 0.357;
}

class TableScreen extends StatefulWidget {
  const TableScreen({super.key});

  @override
  State<TableScreen> createState() => _TableScreenState();
}

class _TableScreenState extends State<TableScreen>
    with TickerProviderStateMixin {
  final RoadWorld _world = RoadWorld();

  late final AnimationController _hop;
  late final Animation<double> _hopCurve;

  Timer? _frame;
  double _stake = 3;
  bool _busy = false;
  bool _picker = false;
  bool _awaitingReset = false;

  static const List<double> _presets = <double>[2, 3, 8, 20];
  static const double _minBet = 1;
  static const double _maxBet = 100;

  RoostStore get _store => RoostStore.instance;
  ModeSpec get _spec => Odds.of(_store.mode);

  @override
  void initState() {
    super.initState();
    SystemChrome.setPreferredOrientations(const <DeviceOrientation>[
      DeviceOrientation.portraitUp,
      DeviceOrientation.portraitDown,
    ]);
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
    _hop = AnimationController(vsync: this);
    _hopCurve = CurvedAnimation(parent: _hop, curve: Curves.linear);
    _hop.addStatusListener((AnimationStatus s) {
      if (s == AnimationStatus.completed) _onHopDone();
    });
    _world.spec = _spec;
    _frame = Timer.periodic(const Duration(milliseconds: 16), _onFrame);
    AudioHub.instance.startLoop();
    _store.addListener(_onStore);
  }

  void _onFrame(Timer _) {
    if (!mounted) return;
    const double dt = 0.016;
    final bool moving =
        _world.cars.isNotEmpty ||
        _world.feathers.isNotEmpty ||
        _world.gates.any((LaneGate g) => !g.ready) ||
        _world.celebrating ||
        _world.phase == RoundPhase.hopping ||
        _world.phase == RoundPhase.dying ||
        _world.phase == RoundPhase.smashed;
    _world.tick(dt);
    if (_world.justSmashed) _onSmashed();
    if (moving || _world.cars.isNotEmpty) setState(() {});
  }

  void _onStore() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    _store.removeListener(_onStore);
    _frame?.cancel();
    _hop.dispose();
    AudioHub.instance.hushLoop();
    super.dispose();
  }

  // --- round flow ------------------------------------------------------

  Future<void> _play() async {
    if (_busy || _world.phase != RoundPhase.idle) return;
    if (_store.zeni < _stake) {
      AudioHub.instance.fail();
      _toast('Not enough F fan');
      return;
    }
    AudioHub.instance.tap();
    await _store.addZeni(-_stake);
    if (!mounted) return;
    setState(() {
      _picker = false;
      _awaitingReset = false;
      _world.beginRound(_spec, _stake);
    });
    await _hopOnce();
  }

  Future<void> _go() async {
    if (_busy || _world.phase != RoundPhase.landed) return;
    if (_world.lastLane) {
      await _cash();
      return;
    }
    await _hopOnce();
  }

  Future<void> _hopOnce() async {
    _busy = true;
    AudioHub.instance.pick();
    HapticFeedback.lightImpact();
    _world.commitHop();
    _hop.duration = Duration(milliseconds: _world.spec.hopMs);
    setState(() {});
    await _hop.forward(from: 0);
  }

  void _onHopDone() {
    _world.finishHop();
    _busy = false;
    if (_world.justSmashed) {
      _onSmashed();
    } else if (_world.phase == RoundPhase.cashed) {
      unawaited(_payOut());
    }
    setState(() {});
  }

  void _onSmashed() {
    if (_awaitingReset) return;
    _awaitingReset = true;
    AudioHub.instance.smash();
    HapticFeedback.heavyImpact();
    Future<void>.delayed(const Duration(milliseconds: 1050), () {
      if (!mounted) return;
      setState(() {
        _world.resetIdle();
        _awaitingReset = false;
      });
    });
  }

  Future<void> _cash() async {
    if (_busy || _world.phase != RoundPhase.landed || _world.step < 0) return;
    _busy = true;
    _world.cashNow();
    await _payOut();
    _busy = false;
  }

  Future<void> _payOut() async {
    await _store.addZeni(_world.lastPayout);
    AudioHub.instance.cash();
    AudioHub.instance.win();
    if (!mounted) return;
    setState(() {});
    await Future<void>.delayed(const Duration(milliseconds: 1600));
    if (mounted) setState(_world.resetIdle);
  }

  void _toast(String text) {
    ScaffoldMessenger.of(context)
      ..clearSnackBars()
      ..showSnackBar(
        SnackBar(
          behavior: SnackBarBehavior.floating,
          backgroundColor: Palette.deck,
          duration: const Duration(milliseconds: 1400),
          content: Text(
            text,
            style: const TextStyle(fontFamily: 'Fredoka', color: Colors.white),
          ),
        ),
      );
  }

  void _setStake(double v) {
    AudioHub.instance.tap();
    final double cap = min(_maxBet, max(_minBet, _store.zeni));
    setState(() => _stake = v.clamp(_minBet, cap));
  }

  // --- layout ----------------------------------------------------------

  @override
  Widget build(BuildContext context) {
    final EdgeInsets pad = MediaQuery.paddingOf(context);
    final Size screen = MediaQuery.sizeOf(context);
    final double usable = screen.height - pad.top - pad.bottom;
    final double w = screen.width;

    final double headerH = max(usable * _Band.header, 46);
    final double deckH = usable * _Band.deck;
    final double gapH = usable * _Band.gap;
    final double footH = usable * _Band.foot;
    final bool idle = _world.phase == RoundPhase.idle;

    final double pickerTop =
        deckH *
        (_Deck.padTop +
            _Deck.stake +
            _Deck.gap1 +
            _Deck.presets +
            _Deck.gapIdle);

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (bool didPop, _) {
        if (didPop) return;
        _exitToMenu();
      },
      child: Scaffold(
        backgroundColor: Palette.page,
        body: Stack(
          children: <Widget>[
            Column(
              children: <Widget>[
                SizedBox(height: pad.top),
                SizedBox(
                  height: headerH,
                  child: ColoredBox(
                    color: Palette.bar,
                    child: _header(w, headerH),
                  ),
                ),
                Expanded(
                  child: Stack(
                    fit: StackFit.expand,
                    children: <Widget>[
                      AnimatedBuilder(
                        animation: _hop,
                        builder: (_, _) =>
                            RoadCanvas(world: _world, hop: _hopCurve),
                      ),
                    ],
                  ),
                ),
                SizedBox(height: gapH),
                SizedBox(height: deckH, child: _deck(w, deckH, idle)),
                SizedBox(height: footH + pad.bottom),
              ],
            ),
            if (_picker)
              Positioned.fill(
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () => setState(() => _picker = false),
                ),
              ),
            if (_picker)
              Positioned(
                left: w * 0.038 + w * 0.033,
                right: w * 0.038 + w * 0.033,
                bottom: footH + pad.bottom + deckH - pickerTop,
                child: _pickerList(deckH),
              ),
          ],
        ),
      ),
    );
  }

  Widget _header(double w, double h) {
    final double pillH = h * 0.77;
    return Padding(
      padding: EdgeInsets.only(left: w * 0.030, right: w * 0.030),
      child: Row(
        children: <Widget>[
          SizedBox(
            width: w * 0.375,
            height: h,
            child: Image.asset(
              A.nameWide,
              fit: BoxFit.cover,
              alignment: Alignment.center,
              filterQuality: FilterQuality.medium,
            ),
          ),
          const Spacer(),
          Container(
            width: w * 0.448,
            height: pillH,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: Palette.slot,
              borderRadius: BorderRadius.circular(pillH),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                Text(
                  zeniText(_store.zeni),
                  style: TextStyle(
                    fontFamily: 'Fredoka',
                    color: Colors.white,
                    fontWeight: FontWeight.w500,
                    fontSize: h * 0.40,
                    height: 1.0,
                  ),
                ),
                SizedBox(width: w * 0.026),
                ZeniMark(size: pillH * 0.68),
              ],
            ),
          ),
          SizedBox(width: w * 0.026),
          GestureDetector(
            onTap: _openMenu,
            behavior: HitTestBehavior.opaque,
            child: SizedBox(
              width: w * 0.058,
              height: h,
              child: Icon(
                Icons.menu_rounded,
                color: Colors.white,
                size: h * 0.52,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _deck(double w, double h, bool idle) {
    final double inset = w * 0.033;
    final bool dim =
        _world.phase == RoundPhase.smashed || _world.phase == RoundPhase.dying;

    return Container(
      margin: EdgeInsets.symmetric(horizontal: w * 0.038),
      decoration: BoxDecoration(
        color: Palette.deck,
        borderRadius: BorderRadius.circular(w * 0.035),
      ),
      child: AnimatedOpacity(
        duration: const Duration(milliseconds: 140),
        opacity: dim ? 0.55 : 1.0,
        child: Padding(
          padding: EdgeInsets.symmetric(horizontal: inset),
          child: Column(
            children: <Widget>[
              SizedBox(height: h * _Deck.padTop),
              SizedBox(height: h * _Deck.stake, child: _stakeRow(w, h)),
              SizedBox(height: h * _Deck.gap1),
              SizedBox(height: h * _Deck.presets, child: _presetRow(w, h)),
              if (idle) ...<Widget>[
                SizedBox(height: h * _Deck.gapIdle),
                SizedBox(height: h * _Deck.picker, child: _pickerRow(w, h)),
                SizedBox(height: h * _Deck.gapPlay),
                SlabButton(
                  label: 'Play',
                  color: Palette.go,
                  height: h * _Deck.play,
                  onTap: _play,
                ),
              ] else ...<Widget>[
                SizedBox(height: h * _Deck.gapLive),
                SizedBox(height: h * _Deck.action, child: _actionRow(w, h)),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _stakeRow(double w, double h) {
    final bool idle = _world.phase == RoundPhase.idle;
    final double rowH = h * _Deck.stake;
    return Container(
      decoration: BoxDecoration(
        color: Palette.slot,
        borderRadius: BorderRadius.circular(w * 0.026),
      ),
      padding: EdgeInsets.symmetric(
        horizontal: w * 0.021,
        vertical: rowH * 0.18,
      ),
      child: Row(
        children: <Widget>[
          _edgeChip('MIN', idle ? () => _setStake(_minBet) : null, w, rowH),
          Expanded(
            child: Text(
              zeniText(_stake),
              textAlign: TextAlign.center,
              style: TextStyle(
                fontFamily: 'Fredoka',
                color: Colors.white,
                fontSize: rowH * 0.38,
                fontWeight: FontWeight.w600,
                height: 1.0,
              ),
            ),
          ),
          _edgeChip('MAX', idle ? () => _setStake(_maxBet) : null, w, rowH),
        ],
      ),
    );
  }

  Widget _edgeChip(String label, VoidCallback? onTap, double w, double rowH) {
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: Container(
        width: w * 0.115,
        height: rowH * 0.64,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: Palette.slotUp,
          borderRadius: BorderRadius.circular(w * 0.018),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontFamily: 'Fredoka',
            color: const Color(0xFFBFBFBF),
            fontWeight: FontWeight.w600,
            fontSize: rowH * 0.27,
            height: 1.0,
          ),
        ),
      ),
    );
  }

  Widget _presetRow(double w, double h) {
    final bool idle = _world.phase == RoundPhase.idle;
    final double rowH = h * _Deck.presets;
    return Row(
      children: <Widget>[
        for (int i = 0; i < _presets.length; i++) ...<Widget>[
          if (i > 0) SizedBox(width: w * 0.018),
          Expanded(
            child: DarkChip(
              height: rowH,
              radius: w * 0.020,
              selected: (_stake - _presets[i]).abs() < 0.01,
              onTap: idle ? () => _setStake(_presets[i]) : null,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: <Widget>[
                  Text(
                    '${_presets[i].round()}',
                    style: TextStyle(
                      fontFamily: 'Fredoka',
                      color: Colors.white,
                      fontWeight: FontWeight.w600,
                      fontSize: rowH * 0.34,
                      height: 1.0,
                    ),
                  ),
                  SizedBox(width: w * 0.014),
                  ZeniMark(size: rowH * 0.42),
                ],
              ),
            ),
          ),
        ],
      ],
    );
  }

  Widget _pickerRow(double w, double h) {
    final double rowH = h * _Deck.picker;
    return DarkChip(
      height: rowH,
      radius: w * 0.022,
      onTap: () {
        AudioHub.instance.tap();
        setState(() => _picker = !_picker);
      },
      child: Padding(
        padding: EdgeInsets.symmetric(horizontal: w * 0.030),
        child: Row(
          children: <Widget>[
            Expanded(
              child: Text(
                _spec.label,
                style: TextStyle(
                  fontFamily: 'Fredoka',
                  color: Colors.white,
                  fontWeight: FontWeight.w500,
                  fontSize: rowH * 0.32,
                  height: 1.0,
                ),
              ),
            ),
            Icon(
              _picker ? Icons.keyboard_arrow_up : Icons.keyboard_arrow_down,
              color: Colors.white,
              size: rowH * 0.42,
            ),
          ],
        ),
      ),
    );
  }

  Widget _pickerList(double deckH) {
    final double rowH = deckH * _Deck.picker;
    return Material(
      color: Colors.transparent,
      child: Container(
        decoration: BoxDecoration(
          color: const Color(0xFF454545),
          borderRadius: BorderRadius.circular(rowH * 0.22),
        ),
        clipBehavior: Clip.antiAlias,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: RoadMode.values.map((RoadMode m) {
            final bool on = m == _store.mode;
            return InkWell(
              onTap: () async {
                AudioHub.instance.tap();
                setState(() => _picker = false);
                await _store.setMode(m);
                if (mounted) setState(() => _world.spec = _spec);
              },
              child: SizedBox(
                height: rowH * 0.82,
                child: Padding(
                  padding: EdgeInsets.symmetric(horizontal: rowH * 0.30),
                  child: Row(
                    children: <Widget>[
                      Expanded(
                        child: Text(
                          Odds.of(m).label,
                          style: TextStyle(
                            fontFamily: 'Fredoka',
                            color: Colors.white,
                            fontWeight: FontWeight.w500,
                            fontSize: rowH * 0.30,
                            height: 1.0,
                          ),
                        ),
                      ),
                      if (on)
                        Icon(
                          Icons.check,
                          color: Palette.cash,
                          size: rowH * 0.34,
                        ),
                    ],
                  ),
                ),
              ),
            );
          }).toList(),
        ),
      ),
    );
  }

  Widget _actionRow(double w, double h) {
    final double rowH = h * _Deck.action;
    final bool live = _world.phase == RoundPhase.landed && !_busy;
    return Row(
      children: <Widget>[
        Expanded(
          child: SlabButton(
            label: 'TAKE IT',
            sub: zeniText(_world.cashValue),
            subCoin: true,
            color: Palette.cash,
            darkLabel: true,
            height: rowH,
            labelSize: rowH * 0.185,
            enabled: live && _world.step >= 0,
            onTap: _cash,
          ),
        ),
        SizedBox(width: w * 0.024),
        Expanded(
          child: SlabButton(
            label: 'GO',
            color: Palette.go,
            height: rowH,
            labelSize: rowH * 0.22,
            enabled: live,
            onTap: _go,
          ),
        ),
      ],
    );
  }

  // --- menu ------------------------------------------------------------

  void _openMenu() {
    AudioHub.instance.tap();
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Palette.deck,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(18)),
      ),
      builder: (BuildContext sheet) {
        return SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              SwitchListTile(
                value: _store.soundOn,
                activeThumbColor: Palette.go,
                title: const Text(
                  'Sound',
                  style: TextStyle(color: Colors.white, fontFamily: 'Fredoka'),
                ),
                onChanged: (bool v) async {
                  await _store.setSound(v);
                  if (v) {
                    AudioHub.instance.startLoop();
                  } else {
                    AudioHub.instance.hushLoop();
                  }
                },
              ),
              _sheetTile('How to play', () {
                Navigator.pop(sheet);
                _howTo();
              }),
              _sheetTile('Privacy Policy', () {
                Navigator.pop(sheet);
                Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => const WebPage(
                      title: 'Privacy Policy',
                      url: 'https://roostfall.com/privacy-policy.html',
                    ),
                  ),
                );
              }),
              _sheetTile('Support', () {
                Navigator.pop(sheet);
                Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => const WebPage(
                      title: 'Support',
                      url: 'https://roostfall.com/support.html',
                    ),
                  ),
                );
              }),
              _sheetTile('Back to menu', () {
                Navigator.pop(sheet);
                _exitToMenu();
              }),
            ],
          ),
        );
      },
    );
  }

  Future<void> _exitToMenu() async {
    if (_world.inRound || _world.celebrating) {
      final bool? leave = await showDialog<bool>(
        context: context,
        builder: (BuildContext box) {
          return AlertDialog(
            backgroundColor: Palette.deck,
            title: const Text(
              'Return to menu?',
              style: TextStyle(fontFamily: 'Fredoka', color: Colors.white),
            ),
            content: const Text(
              'The current round will be forfeited and the stake is lost.',
              style: TextStyle(color: Colors.white70, fontFamily: 'Nunito'),
            ),
            actions: <Widget>[
              TextButton(
                onPressed: () => Navigator.pop(box, false),
                child: const Text(
                  'Cancel',
                  style: TextStyle(color: Colors.white70),
                ),
              ),
              TextButton(
                onPressed: () => Navigator.pop(box, true),
                child: const Text('Exit', style: TextStyle(color: Palette.go)),
              ),
            ],
          );
        },
      );
      if (leave != true || !mounted) return;
    }
    if (!mounted) return;
    Navigator.of(context).pop();
  }

  Widget _sheetTile(String label, VoidCallback onTap) {
    return ListTile(
      title: Text(
        label,
        style: const TextStyle(color: Colors.white, fontFamily: 'Fredoka'),
      ),
      onTap: onTap,
    );
  }

  void _howTo() {
    showDialog<void>(
      context: context,
      builder: (BuildContext box) {
        return AlertDialog(
          backgroundColor: Palette.deck,
          title: const Text(
            'How to play',
            style: TextStyle(fontFamily: 'Fredoka', color: Colors.white),
          ),
          content: const Text(
            'Pick a stake and a road (Easy to Hardcore). Play sends the hen '
            'onto the first hatch. Tap GO to hop one lane further, TAKE IT to '
            'bank the multiplier under the hen. Traffic ends the run and the '
            'stake with it. Steeper roads pay more and crash sooner. Currency '
            'is F fan — a play token, never real money.',
            style: TextStyle(color: Colors.white70, fontFamily: 'Nunito'),
          ),
          actions: <Widget>[
            TextButton(
              onPressed: () => Navigator.pop(box),
              child: const Text('OK', style: TextStyle(color: Palette.go)),
            ),
          ],
        );
      },
    );
  }
}
