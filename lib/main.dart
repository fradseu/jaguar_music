import 'package:audio_service/audio_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:home_widget/home_widget.dart';

import 'app.dart';
import 'domain/notifiers/services_provider.dart';
import 'domain/services/audio_handler.dart';
import 'home_widget_callback.dart' as widget_cb;

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Hive.initFlutter();

  SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
  SystemChrome.setSystemUIOverlayStyle(const SystemUiOverlayStyle(
    statusBarColor: Colors.transparent,
    systemNavigationBarColor: Colors.transparent,
    statusBarIconBrightness: Brightness.light,
  ));

  // Handler único: o mesmo objeto controla a notificação e a UI.
  final handler = await AudioService.init<JaguarAudioHandler>(
    builder: JaguarAudioHandler.new,
    config: const AudioServiceConfig(
      androidNotificationChannelId: 'com.jaguar_music.channel',
      androidNotificationChannelName: 'Jaguar Music',
      androidNotificationOngoing: true,
      androidStopForegroundOnPause: true,
      androidNotificationIcon: 'drawable/ic_music_note',
    ),
  );

  HomeWidget.registerInteractivityCallback(widget_cb.jaguarWidgetCallback);

  runApp(ProviderScope(
    overrides: [audioHandlerProvider.overrideWithValue(handler)],
    child: const JaguarMusicApp(),
  ));
}
