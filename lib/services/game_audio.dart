import 'dart:async';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// Catalog of original synthesized sound effects bundled in `assets/sounds/`.
enum GameSfx {
  tap,
  select,
  whoosh,
  cardFlip,
  reveal,
  sparkle,
  peek,
  vote,
  eliminate,
  sting,
  tick,
  timeUp,
  victory,
  defeat,
  start,
  deal,
}

/// Lightweight pooled audio engine for game sound effects.
///
/// Playback is strictly best-effort: unsupported platforms (headless tests,
/// missing audio devices, muted system) never throw or interrupt gameplay.
class GameAudio {
  GameAudio._();

  static final GameAudio instance = GameAudio._();

  static const Map<GameSfx, String> _assets = {
    GameSfx.tap: 'sounds/tap.wav',
    GameSfx.select: 'sounds/select.wav',
    GameSfx.whoosh: 'sounds/whoosh.wav',
    GameSfx.cardFlip: 'sounds/card_flip.wav',
    GameSfx.reveal: 'sounds/reveal.wav',
    GameSfx.sparkle: 'sounds/sparkle.wav',
    GameSfx.peek: 'sounds/peek.wav',
    GameSfx.vote: 'sounds/vote.wav',
    GameSfx.eliminate: 'sounds/eliminate.wav',
    GameSfx.sting: 'sounds/sting.wav',
    GameSfx.tick: 'sounds/tick.wav',
    GameSfx.timeUp: 'sounds/time_up.wav',
    GameSfx.victory: 'sounds/victory.wav',
    GameSfx.defeat: 'sounds/defeat.wav',
    GameSfx.start: 'sounds/start.wav',
    GameSfx.deal: 'sounds/deal.wav',
  };

  static const Map<GameSfx, double> _volumes = {
    GameSfx.tap: 0.55,
    GameSfx.select: 0.65,
    GameSfx.whoosh: 0.62,
    GameSfx.cardFlip: 0.82,
    GameSfx.reveal: 0.92,
    GameSfx.sparkle: 0.78,
    GameSfx.peek: 0.72,
    GameSfx.vote: 0.78,
    GameSfx.eliminate: 0.95,
    GameSfx.sting: 0.9,
    GameSfx.tick: 0.7,
    GameSfx.timeUp: 0.92,
    GameSfx.victory: 1.0,
    GameSfx.defeat: 0.95,
    GameSfx.start: 0.88,
    GameSfx.deal: 0.95,
  };

  /// Mixes effects with each other and with background media instead of
  /// grabbing exclusive audio focus (which can silence rapid successive SFX).
  static final AudioContext _gameAudioContext = AudioContextConfig(
    focus: AudioContextConfigFocus.mixWithOthers,
    respectSilence: false,
    stayAwake: false,
  ).build();

  static const int _poolSize = 4;

  final List<AudioPlayer?> _pool = List<AudioPlayer?>.filled(_poolSize, null);
  int _cursor = 0;
  bool _enabled = true;
  Future<void>? _warmFuture;

  bool get enabled => _enabled;

  /// Enables or mutes all game sound effects.
  void setEnabled(bool value) {
    if (_enabled == value) return;
    _enabled = value;
    if (!value) {
      unawaited(stopAll());
    }
  }

  /// Pre-creates the audio pool so the first effect has no startup latency.
  Future<void> warmUp() {
    return _warmFuture ??= _warmUp();
  }

  Future<void> _warmUp() async {
    for (var i = 0; i < _poolSize; i++) {
      try {
        await _ensurePlayer(i);
      } catch (e) {
        // Retry lazily on the next play() call instead of disabling audio.
        if (kDebugMode) {
          debugPrint('GameAudio warmUp[$i] failed: $e');
        }
      }
    }
  }

  Future<AudioPlayer> _ensurePlayer(int index) async {
    final existing = _pool[index];
    if (existing != null) return existing;

    // Let audioplayers generate a unique playerId per instance so hot restarts
    // never collide with stale native players.
    final player = AudioPlayer();
    _pool[index] = player;
    try {
      await player.setAudioContext(_gameAudioContext);
    } catch (e) {
      if (kDebugMode) {
        debugPrint('GameAudio setAudioContext[$index] failed: $e');
      }
    }
    try {
      await player.setReleaseMode(ReleaseMode.stop);
    } catch (e) {
      if (kDebugMode) {
        debugPrint('GameAudio setReleaseMode[$index] failed: $e');
      }
    }
    return player;
  }

  /// Plays [sfx] without waiting for completion. Never throws.
  Future<void> play(GameSfx sfx, {double volumeScale = 1.0}) async {
    if (!_enabled) return;
    final asset = _assets[sfx];
    if (asset == null) return;

    final index = _cursor;
    _cursor = (_cursor + 1) % _poolSize;
    final volume = ((_volumes[sfx] ?? 0.75) * volumeScale).clamp(0.0, 1.0);

    try {
      final player = await _ensurePlayer(index);
      await player.play(
        AssetSource(asset),
        volume: volume,
        ctx: _gameAudioContext,
      );
    } catch (e) {
      if (kDebugMode) {
        debugPrint('GameAudio play(${sfx.name}) failed: $e');
      }
      // Recreate this pool slot on the next attempt.
      final broken = _pool[index];
      _pool[index] = null;
      if (broken != null) {
        unawaited(broken.dispose().catchError((Object _) {}));
      }
    }
  }

  Future<void> stopAll() async {
    for (final player in _pool) {
      if (player == null) continue;
      try {
        await player.stop();
      } catch (_) {
        // Ignore platform errors while muting.
      }
    }
  }

  Future<void> dispose() async {
    for (var i = 0; i < _pool.length; i++) {
      final player = _pool[i];
      _pool[i] = null;
      if (player == null) continue;
      try {
        await player.dispose();
      } catch (_) {
        // Ignore.
      }
    }
  }
}

/// Short tactile + soft click used for generic UI taps.
void playUiTap() {
  HapticFeedback.selectionClick();
  unawaited(GameAudio.instance.play(GameSfx.tap));
}
