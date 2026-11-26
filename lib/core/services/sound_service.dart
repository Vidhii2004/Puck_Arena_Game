import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart';
import 'package:puckarena/features/settings/screens/settings_screen.dart';

class SoundService {
  SoundService._();

  static final SoundService instance = SoundService._();

  final AudioPlayer _bgmPlayer = AudioPlayer();
  final AudioPlayer _sfxPlayer = AudioPlayer();

  bool _isInitialized = false;

  Future<void> init() async {
    if (_isInitialized) return;
    _isInitialized = true;

    await _bgmPlayer.setReleaseMode(ReleaseMode.loop);
    await _bgmPlayer.setVolume(0.5);

    await _sfxPlayer.setReleaseMode(ReleaseMode.stop);
    await _sfxPlayer.setVolume(0.85);

    GameSettings.musicEnabled.addListener(_onMusicSettingChanged);
    GameSettings.soundEnabled.addListener(_onSoundSettingChanged);

    if (GameSettings.musicEnabled.value) {
      playBgm();
    }
  }

  void _onMusicSettingChanged() {
    if (GameSettings.musicEnabled.value) {
      playBgm();
    } else {
      pauseBgm();
    }
  }

  void _onSoundSettingChanged() {
    if (!GameSettings.soundEnabled.value) {
      _sfxPlayer.stop();
    }
  }

  Future<void> playBgm() async {
    try {
      if (!GameSettings.musicEnabled.value) return;
      await _bgmPlayer.stop();
      await _bgmPlayer.play(AssetSource('audio/bgm.wav'));
    } catch (e) {
      debugPrint('[SoundService] playBgm error: $e');
    }
  }

  Future<void> pauseBgm() async {
    try {
      await _bgmPlayer.pause();
    } catch (e) {
      debugPrint('[SoundService] pauseBgm error: $e');
    }
  }

  Future<void> stopBgm() async {
    try {
      await _bgmPlayer.stop();
    } catch (e) {
      debugPrint('[SoundService] stopBgm error: $e');
    }
  }

  Future<void> _playSfx(String assetPath) async {
    if (!GameSettings.soundEnabled.value) return;
    try {
      await _sfxPlayer.stop();
      await _sfxPlayer.play(AssetSource(assetPath));
    } catch (e) {
      debugPrint('[SoundService] _playSfx ($assetPath) error: $e');
    }
  }

  Future<void> playClick() => _playSfx('audio/click.wav');
  Future<void> playPuckHit() => _playSfx('audio/puck_hit.wav');
  Future<void> playBounce() => _playSfx('audio/bounce.wav');
  Future<void> playGoal() => _playSfx('audio/goal.wav');
  Future<void> playWin() => _playSfx('audio/win.wav');
  Future<void> playLose() => _playSfx('audio/lose.wav');
  Future<void> playSpin() => _playSfx('audio/spin.wav');

  void dispose() {
    GameSettings.musicEnabled.removeListener(_onMusicSettingChanged);
    GameSettings.soundEnabled.removeListener(_onSoundSettingChanged);
    _bgmPlayer.dispose();
    _sfxPlayer.dispose();
  }
}
