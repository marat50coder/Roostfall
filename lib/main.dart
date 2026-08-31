import 'package:firebase_app_check/firebase_app_check.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'perch/helm.dart';
import 'perch/vein/cloak_tag.dart';
import 'perch/vein/ember_pipe.dart';
import 'perch/vein/nest_box.dart';
import 'perch/vein/ruling_post.dart';
import 'perch/vein/tide_sniff.dart';
import 'perch/vein/trail_hook.dart';
import 'ignite/ignite_lane.dart';
import 'theme/palette.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  try {
    await Firebase.initializeApp();
    FirebaseMessaging.onBackgroundMessage(emberBgHandler);
    await FirebaseAppCheck.instance.activate(
      androidProvider: kDebugMode
          ? AndroidProvider.debug
          : AndroidProvider.playIntegrity,
    );
  } catch (_) {}

  await SystemChrome.setPreferredOrientations(DeviceOrientation.values);
  SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.light,
      systemNavigationBarColor: Colors.transparent,
      systemNavigationBarIconBrightness: Brightness.light,
    ),
  );

  await CloakTag.warm();

  final NestBox nest = NestBox();
  await nest.warm();

  final TideSniff sniff = TideSniff();
  final TrailHook trail = TrailHook();
  final RulingPost ruling = RulingPost(nest);
  final EmberPipe ember = EmberPipe(nest);

  final HarborHelm helm = HarborHelm(
    nest: nest,
    sniff: sniff,
    trail: trail,
    ruling: ruling,
    ember: ember,
  );

  try {
    await ember.light();
  } catch (_) {}

  runApp(RoostfallApp(
    helm: helm,
    nest: nest,
    ember: ember,
  ));
}

class RoostfallApp extends StatelessWidget {
  const RoostfallApp({
    super.key,
    required this.helm,
    required this.nest,
    required this.ember,
  });

  final HarborHelm helm;
  final NestBox nest;
  final EmberPipe ember;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Roostfall',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        brightness: Brightness.dark,
        scaffoldBackgroundColor: Palette.night,
        colorScheme: const ColorScheme.dark(
          primary: Palette.cash,
          secondary: Palette.go,
          surface: Palette.panel,
        ),
        fontFamily: 'Nunito',
        useMaterial3: true,
      ),
      home: IgniteLane(helm: helm, nest: nest, ember: ember),
    );
  }
}
