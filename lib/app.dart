import 'package:flutter/material.dart';
import 'core/theme/app_theme.dart';
import 'presentation/screens/home_screen.dart';
import 'presentation/screens/now_playing_screen.dart';

class JaguarMusicApp extends StatelessWidget {
  const JaguarMusicApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Jaguar Music',
      theme: AppTheme.darkTheme,
      debugShowCheckedModeBanner: false,
      home: const HomeScreen(),
      routes: {
        '/now-playing': (_) => const NowPlayingScreen(),
      },
    );
  }
}
