import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:audio_service/audio_service.dart';
import 'package:youmusics/screens/splash_screen.dart';
import 'services/audio_handler.dart';
import 'providers/providers.dart';
import 'theme/app_theme.dart'; // Import the new theme

import 'package:shared_preferences/shared_preferences.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  final prefs = await SharedPreferences.getInstance();

  final audioHandler = await AudioService.init(
    builder: () => StreamFlowAudioHandler(),
    config: const AudioServiceConfig(
      androidNotificationChannelId: 'com.youmusics.audio', // Updated channel ID
      androidNotificationChannelName: 'YouMusics Audio',
      androidNotificationOngoing: true,
      androidStopForegroundOnPause: true,
    ),
  );

  runApp(
    ProviderScope(
      overrides: [
        audioHandlerProvider.overrideWithValue(audioHandler),
        sharedPreferencesProvider.overrideWithValue(prefs),
      ],
      child: const YouMusicsApp(), // Renamed to YouMusicsApp
    ),
  );
}

class YouMusicsApp extends StatelessWidget {
  const YouMusicsApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'YouMusics',
      debugShowCheckedModeBanner: false,
      theme: appTheme, // Use the new appTheme
      home: const SplashScreen(),
    );
  }
}
