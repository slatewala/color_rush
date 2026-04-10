import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'package:color_rush/services/sound_service.dart';
import 'package:color_rush/ui/game_screen.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await SystemChrome.setPreferredOrientations([
    DeviceOrientation.portraitUp,
  ]);
  await SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
  await SoundService.instance.init();
  runApp(const ColorRushApp());
}

class ColorRushApp extends StatelessWidget {
  const ColorRushApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Color Rush',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        brightness: Brightness.dark,
        scaffoldBackgroundColor: const Color(0xFF0D0D2B),
      ),
      home: const GameScreen(),
    );
  }
}
