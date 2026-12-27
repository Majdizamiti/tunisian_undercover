import 'dart:async';
import 'dart:io';

import 'package:flutter/widgets.dart';

import 'services/game_audio.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const ProbeApp());
}

class ProbeApp extends StatefulWidget {
  const ProbeApp({super.key});

  @override
  State<ProbeApp> createState() => _ProbeAppState();
}

class _ProbeAppState extends State<ProbeApp> {
  final List<String> _log = [];

  @override
  void initState() {
    super.initState();
    unawaited(_run());
  }

  Future<void> _run() async {
    try {
      await GameAudio.instance.warmUp();
      _log.add('warmUp done enabled=${GameAudio.instance.enabled}');
      for (final sfx in [
        GameSfx.tap,
        GameSfx.select,
        GameSfx.cardFlip,
        GameSfx.reveal,
        GameSfx.victory,
      ]) {
        await GameAudio.instance.play(sfx);
        _log.add('play ${sfx.name} returned');
      }
      await Future<void>.delayed(const Duration(seconds: 3));
      await GameAudio.instance.play(GameSfx.sparkle);
      _log.add('second play sparkle returned');
      await Future<void>.delayed(const Duration(seconds: 2));
    } catch (e, st) {
      _log.add('ERROR: $e\n$st');
    }
    // ignore: avoid_print
    print('AUDIO_PROBE\n${_log.join('\n')}');
    exit(0);
  }

  @override
  Widget build(BuildContext context) => const SizedBox.shrink();
}
