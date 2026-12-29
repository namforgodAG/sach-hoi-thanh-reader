import 'dart:math' as math;
import 'dart:typed_data';

import 'package:audioplayers/audioplayers.dart';
import 'package:church_reading_app/models/audio_models.dart';

/// Trình trộn âm thanh nền thư giãn kiểu LaziBook (Mưa, Suối chảy, Lửa trại, Đêm tĩnh, Nhạc nhẹ)
/// + chuông chuyển chương êm dịu. Tạo sóng WAV 16-bit mượt mà hoàn toàn ngoại tuyến.
class AmbientSoundService {
  AmbientSoundService({AudioPlayer? ambientPlayer, AudioPlayer? fxPlayer})
      : _ambientPlayer = ambientPlayer,
        _fxPlayer = fxPlayer;

  AudioPlayer? _ambientPlayer;
  AudioPlayer? _fxPlayer;
  AmbientSoundType _currentType = AmbientSoundType.none;
  double _volume = 0.28;
  bool _isPlaying = false;

  final Map<AmbientSoundType, Uint8List> _cachedLoops = {};
  Uint8List? _cachedChime;

  AmbientSoundType get currentType => _currentType;
  double get volume => _volume;
  bool get isPlaying => _isPlaying;

  AudioPlayer _ensureAmbientPlayer() {
    return _ambientPlayer ??= AudioPlayer(playerId: 'lazibook_ambient');
  }

  AudioPlayer _ensureFxPlayer() {
    return _fxPlayer ??= AudioPlayer(playerId: 'lazibook_fx');
  }

  Future<void> setAmbient({
    required AmbientSoundType type,
    required double volume,
    required bool shouldPlay,
  }) async {
    _volume = volume.clamp(0.0, 1.0);
    if (type == AmbientSoundType.none || !shouldPlay) {
      _currentType = type;
      await pause();
      return;
    }

    try {
      final player = _ensureAmbientPlayer();
      if (_currentType != type || !_isPlaying) {
        _currentType = type;
        final bytes = _cachedLoops.putIfAbsent(type, () => generateLoopWav(type));
        await player.setReleaseMode(ReleaseMode.loop);
        await player.setVolume(_volume);
        await player.play(BytesSource(bytes, mimeType: 'audio/wav'));
        _isPlaying = true;
      } else {
        await player.setVolume(_volume);
      }
    } catch (_) {
      // Safe fallback in headless/test environments without audio backend
      _isPlaying = false;
    }
  }

  Future<void> setVolume(double volume) async {
    _volume = volume.clamp(0.0, 1.0);
    try {
      if (_ambientPlayer != null) {
        await _ambientPlayer!.setVolume(_volume);
      }
    } catch (_) {}
  }

  Future<void> pause() async {
    _isPlaying = false;
    try {
      await _ambientPlayer?.pause();
    } catch (_) {}
  }

  Future<void> stop() async {
    _isPlaying = false;
    try {
      await _ambientPlayer?.stop();
    } catch (_) {}
  }

  Future<void> playChapterChime() async {
    try {
      final player = _ensureFxPlayer();
      _cachedChime ??= generateChimeWav();
      await player.setReleaseMode(ReleaseMode.stop);
      await player.setVolume(0.32);
      await player.play(BytesSource(_cachedChime!, mimeType: 'audio/wav'));
    } catch (_) {}
  }

  Future<void> dispose() async {
    try {
      await _ambientPlayer?.dispose();
      await _fxPlayer?.dispose();
    } catch (_) {}
  }

  /// Tạo tệp WAV 16-bit mono lặp mượt (crossfade đầu-cuối) cho từng khung cảnh âm nền.
  static Uint8List generateLoopWav(
    AmbientSoundType type, {
    int sampleRate = 16000,
    double durationSeconds = 4.0,
  }) {
    final totalSamples = (sampleRate * durationSeconds).round();
    final samples = Float64List(totalSamples);
    final rng = math.Random(type.index * 997 + 42);

    var lp1 = 0.0;
    var lp2 = 0.0;

    for (var i = 0; i < totalSamples; i++) {
      final t = i / sampleRate;
      final white = rng.nextDouble() * 2.0 - 1.0;

      double val = 0.0;
      switch (type) {
        case AmbientSoundType.none:
          val = 0.0;
          break;
        case AmbientSoundType.gentleRain:
          // Filtered pink-like soft rain with gentle modulation
          lp1 = lp1 * 0.86 + white * 0.14;
          lp2 = lp2 * 0.72 + lp1 * 0.28;
          final gust = 0.82 + 0.18 * math.sin(2 * math.pi * t / durationSeconds);
          val = lp2 * 0.42 * gust;
          break;
        case AmbientSoundType.mountainStream:
          // Bubbling stream: warmer low-passed noise + gentle harmonic ripple
          lp1 = lp1 * 0.91 + white * 0.09;
          final ripple =
              0.7 + 0.3 * math.sin(2 * math.pi * 2.0 * t / durationSeconds);
          final shimmer =
              0.04 * math.sin(2 * math.pi * 280 * t) * math.sin(2 * math.pi * 1.5 * t);
          val = lp1 * 0.55 * ripple + shimmer;
          break;
        case AmbientSoundType.warmCampfire:
          // Warm low rumble + occasional gentle wooden crackles
          lp1 = lp1 * 0.96 + white * 0.04;
          final crackle = rng.nextDouble() > 0.9985 ? white * 0.55 : 0.0;
          val = lp1 * 0.65 + crackle;
          break;
        case AmbientSoundType.quietNight:
          // Ultra-soft night breeze
          lp1 = lp1 * 0.975 + white * 0.025;
          final sway = 0.6 + 0.4 * math.sin(2 * math.pi * t / durationSeconds);
          val = lp1 * 0.50 * sway;
          break;
        case AmbientSoundType.softPianoPad:
          // Serene warm major-9th harmonic pad (C3 + G3 + D4 + E4)
          final env = 0.75 + 0.25 * math.sin(2 * math.pi * t / durationSeconds);
          val = (math.sin(2 * math.pi * 130.81 * t) * 0.22 +
                  math.sin(2 * math.pi * 196.00 * t) * 0.16 +
                  math.sin(2 * math.pi * 293.66 * t) * 0.11 +
                  math.sin(2 * math.pi * 329.63 * t) * 0.08) *
              env *
              0.42;
          break;
      }
      samples[i] = val.clamp(-0.95, 0.95);
    }

    // Crossfade edge 200ms for seamless loop
    final fadeLen = (sampleRate * 0.2).round().clamp(1, totalSamples ~/ 4);
    for (var i = 0; i < fadeLen; i++) {
      final w = i / fadeLen;
      samples[i] = samples[i] * w + samples[totalSamples - fadeLen + i] * (1 - w);
    }

    return _encodePcm16Wav(samples, sampleRate);
  }

  /// Chuông chuyển chương dịu nhẹ (2 nốt hòa âm thanh thoát).
  static Uint8List generateChimeWav({int sampleRate = 16000}) {
    const duration = 1.1;
    final total = (sampleRate * duration).round();
    final samples = Float64List(total);
    for (var i = 0; i < total; i++) {
      final t = i / sampleRate;
      final env1 = math.exp(-t * 4.5);
      final env2 = t > 0.18 ? math.exp(-(t - 0.18) * 4.0) : 0.0;
      final n1 = math.sin(2 * math.pi * 523.25 * t) * env1 * 0.28;
      final n2 = math.sin(2 * math.pi * 659.25 * t) * env2 * 0.24;
      samples[i] = (n1 + n2).clamp(-0.9, 0.9);
    }
    return _encodePcm16Wav(samples, sampleRate);
  }

  static Uint8List _encodePcm16Wav(Float64List samples, int sampleRate) {
    final dataBytes = samples.length * 2;
    final buffer = ByteData(44 + dataBytes);

    void writeAscii(int offset, String value) {
      for (var i = 0; i < value.length; i++) {
        buffer.setUint8(offset + i, value.codeUnitAt(i));
      }
    }

    writeAscii(0, 'RIFF');
    buffer.setUint32(4, 36 + dataBytes, Endian.little);
    writeAscii(8, 'WAVE');
    writeAscii(12, 'fmt ');
    buffer.setUint32(16, 16, Endian.little); // PCM header size
    buffer.setUint16(20, 1, Endian.little); // PCM format
    buffer.setUint16(22, 1, Endian.little); // Mono
    buffer.setUint32(24, sampleRate, Endian.little);
    buffer.setUint32(28, sampleRate * 2, Endian.little);
    buffer.setUint16(32, 2, Endian.little);
    buffer.setUint16(34, 16, Endian.little);
    writeAscii(36, 'data');
    buffer.setUint32(40, dataBytes, Endian.little);

    for (var i = 0; i < samples.length; i++) {
      final intSample = (samples[i] * 32767.0).round().clamp(-32768, 32767);
      buffer.setInt16(44 + i * 2, intSample, Endian.little);
    }
    return buffer.buffer.asUint8List();
  }
}
