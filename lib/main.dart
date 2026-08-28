import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'screens/loading_screen.dart';
import 'theme/palette.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.light,
      systemNavigationBarColor: Palette.night,
      systemNavigationBarIconBrightness: Brightness.light,
    ),
  );
  runApp(const RoostfallApp());
}

class RoostfallApp extends StatelessWidget {
  const RoostfallApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Roostfall',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        brightness: Brightness.dark,
        scaffoldBackgroundColor: Palette.night,
        colorScheme: const ColorScheme.dark(
          primary: Palette.gold,
          secondary: Palette.cyan,
          surface: Palette.panelSolid,
        ),
        fontFamily: 'Nunito',
        useMaterial3: true,
      ),
      home: const LoadingScreen(),
    );
  }
}
