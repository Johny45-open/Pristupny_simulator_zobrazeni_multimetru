import 'dart:async';
import 'package:audioplayers/audioplayers.dart';

enum BeepMode { single, periodic }

class BeepService {
  final AudioPlayer _player = AudioPlayer();
  final AudioPlayer _changePlayer = AudioPlayer();
  final AudioPlayer _tonePlayer = AudioPlayer();
  Timer? _periodicTimer;
  bool _enabled = true;
  BeepMode _mode = BeepMode.periodic;
  Duration _period = const Duration(seconds: 2);

  bool get enabled => _enabled;
  BeepMode get mode => _mode;
  Duration get period => _period;

  void configure({required bool enabled, required BeepMode mode, required Duration period}) {
    _enabled = enabled;
    _mode = mode;
    _period = period;
    if (!_enabled) stopPeriodic();
    if (_mode == BeepMode.single) stopPeriodic();
  }

  Future<void> playOverloadSingle() async {
    if (!_enabled) return;
    try {
      await _player.stop();
      await _player.setVolume(1.0);
      await _player.play(AssetSource('sounds/overload.wav'));
    } catch (_) {}
  }

  Future<void> playContinuity() async {
    if (!_enabled) return;
    try {
      await _player.stop();
      await _player.setVolume(1.0);
      await _player.play(AssetSource('sounds/continuity.wav'));
    } catch (_) {}
  }

  Future<void> playChange() async {
    if (!_enabled) return;
    try {
      await _changePlayer.stop();
      await _changePlayer.setVolume(0.8);
      await _changePlayer.play(AssetSource('sounds/change.wav'));
    } catch (_) {}
  }

  /// Sonifikace bargrafu: přehraje tón s výškou 200 + fraction*800 Hz.
  /// Použije change.wav s posunem rychlosti přehrávání jako aproximace výšky
  /// (bez generování sinusu – zachovává existující asset).
  /// Odděleno od [_enabled] (OL pípání) – volající kontroluje RealisticConfig.
  Future<void> playBargraphTone(double fraction) async {
    final f = fraction.clamp(0.0, 1.0);
    // playbackRate 0.5 .. 2.0 mapuje ~200-800 Hz při base ~400 Hz
    final rate = 0.5 + f * 1.5;
    try {
      await _tonePlayer.stop();
      await _tonePlayer.setVolume(0.7);
      // setSource před setPlaybackRate pro spolehlivost na Androidu
      try {
        await _tonePlayer.setSource(AssetSource('sounds/change.wav'));
        await _tonePlayer.setPlaybackRate(rate);
        await _tonePlayer.resume();
      } catch (_) {
        await _tonePlayer.setPlaybackRate(rate);
        await _tonePlayer.play(AssetSource('sounds/change.wav'));
      }
      // krátký tón – zastav po 180ms aby nebyl táhlý při dragu/auto
      Future.delayed(const Duration(milliseconds: 180), () {
        try { _tonePlayer.stop(); } catch (_) {}
      });
    } catch (_) {}
  }

  void startPeriodic({
    required bool Function() isStillActive,
    required Future<void> Function() play,
  }) {
    if (!_enabled || _mode != BeepMode.periodic) return;
    stopPeriodic();
    _periodicTimer = Timer.periodic(_period, (_) async {
      if (!isStillActive()) {
        stopPeriodic();
        return;
      }
      await play();
    });
  }

  void stopPeriodic() {
    _periodicTimer?.cancel();
    _periodicTimer = null;
  }

  void dispose() {
    stopPeriodic();
    _player.dispose();
    _changePlayer.dispose();
    _tonePlayer.dispose();
  }
}
