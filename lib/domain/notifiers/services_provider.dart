import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../services/audio_handler.dart';
import '../services/update_service.dart';

/// O handler real é criado por AudioService.init() no main e injetado via
/// ProviderScope(overrides: ...). Nunca crie um segundo JaguarAudioHandler.
final audioHandlerProvider = Provider<JaguarAudioHandler>((ref) {
  throw UnimplementedError('audioHandlerProvider precisa ser sobrescrito no main()');
});

final updateServiceProvider = Provider<UpdateService>((ref) => UpdateService());
