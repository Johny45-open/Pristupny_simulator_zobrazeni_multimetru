import 'dart:async';
import 'package:audioplayers/audioplayers.dart';

enum BeepMode { single, periodic }

class BeepService {
  final AudioPlayer _player = AudioPlayer();
  final AudioPlayer _changePlayer = AudioPlayer();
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

  Future<void> playChange() async {
    if (!_enabled) return;
    try {
      await _changePlayer.stop();
      await _changePlayer.setVolume(0.8);
      await _changePlayer.play(AssetSource('sounds/change.wav'));
    } catch (_) {}
  }

  void startPeriodic({required bool Function() isStillOverload}) {
    if (!_enabled || _mode != BeepMode.periodic) return;
    stopPeriodic();
    _periodicTimer = Timer.periodic(_period, (_) async {
      if (!isStillOverload()) {
        stopPeriodic();
        return;
      }
      await playOverloadSingle();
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
  }
}
