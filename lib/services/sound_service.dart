import 'package:flutter/services.dart';
import 'package:audioplayers/audioplayers.dart';

class SoundService {
  static final SoundService _instance = SoundService._internal();
  factory SoundService() => _instance;
  SoundService._internal();

  final AudioPlayer _player = AudioPlayer();
  bool _enabled = true;

  void setEnabled(bool enabled) {
    _enabled = enabled;
  }

  Future<void> playLikeSound() async {
    if (!_enabled) return;
    
    try {
      // Try to play custom sound if exists
      await _player.play(AssetSource('sounds/like.mp3'), volume: 0.5);
    } catch (e) {
      // Fallback to system sound
      try {
        await SystemSound.play(SystemSoundType.click);
      } catch (_) {}
    }
  }

  Future<void> playUnlikeSound() async {
    if (!_enabled) return;
    
    try {
      // Use lighter click for unlike
      await SystemSound.play(SystemSoundType.click);
    } catch (_) {}
  }

  void dispose() {
    _player.dispose();
  }
}
