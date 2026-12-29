import 'dart:convert';

import 'package:church_reading_app/services/vieneu_onnx_bridge.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// Cầu nối siêu dữ liệu phát nền, màn hình khóa & Dynamic Island (Lock-Screen Now Playing)
/// trên iOS (AVAudioSession + MPNowPlayingInfoCenter + Dynamic Island),
/// Android (Foreground MediaStyle Service) và Web (HTML5 Media Session API).
class NowPlayingMetadata {
  const NowPlayingMetadata({
    required this.bookTitle,
    required this.chapterTitle,
    required this.voiceName,
    required this.isPlaying,
    required this.speed,
    required this.sentenceIndex,
    required this.totalSentences,
    this.artworkPath,
  });

  final String bookTitle;
  final String chapterTitle;
  final String voiceName;
  final bool isPlaying;
  final double speed;
  final int sentenceIndex;
  final int totalSentences;
  final String? artworkPath;

  Map<String, dynamic> toJson() => {
        'bookTitle': bookTitle,
        'chapterTitle': chapterTitle,
        'voiceName': voiceName,
        'isPlaying': isPlaying,
        'speed': speed,
        'sentenceIndex': sentenceIndex,
        'totalSentences': totalSentences,
        if (artworkPath != null) 'artworkPath': artworkPath,
      };
}

class BackgroundAudioBridge extends ChangeNotifier {
  static const MethodChannel _channel = MethodChannel(
    'com.hoithanh.church_reading_app/background_audio',
  );

  NowPlayingMetadata? _metadata;
  void Function(String action)? _onRemoteAction;
  bool _platformChannelEnabled = false;

  NowPlayingMetadata? get metadata => _metadata;

  /// Kết nối nhận lệnh điều khiển từ màn hình khóa, Dynamic Island & tai nghe
  /// (`play`, `pause`, `toggle`, `next`, `previous`, `stop`).
  void init({
    required void Function(String action) onRemoteAction,
    bool enablePlatformChannel = true,
  }) {
    _onRemoteAction = onRemoteAction;
    _platformChannelEnabled = enablePlatformChannel;

    if (!enablePlatformChannel) return;

    if (kIsWeb) {
      VieNeuOnnxBridge.setMediaActionListener(dispatchRemoteAction);
    } else {
      try {
        _channel.setMethodCallHandler((call) async {
          if (call.method == 'remoteAction') {
            final action = call.arguments as String?;
            if (action != null && action.isNotEmpty) {
              dispatchRemoteAction(action);
            }
          }
        });
      } catch (_) {}
    }
  }

  /// Chuyển tiếp lệnh từ màn hình khóa / Dynamic Island (hoặc unit test) tới trình phát.
  void dispatchRemoteAction(String action) {
    _onRemoteAction?.call(action);
  }

  void updateNowPlaying(NowPlayingMetadata? next) {
    _metadata = next;
    notifyListeners();

    if (!_platformChannelEnabled) return;

    if (kIsWeb) {
      VieNeuOnnxBridge.updateMediaSession(
        next == null ? '' : jsonEncode(next.toJson()),
      );
    } else {
      _syncNativeNowPlaying(next);
    }
  }

  Future<void> _syncNativeNowPlaying(NowPlayingMetadata? next) async {
    try {
      if (next == null) {
        await _channel.invokeMethod<void>('clearNowPlaying');
      } else {
        await _channel.invokeMethod<void>('updateNowPlaying', next.toJson());
      }
    } catch (_) {
      // Bỏ qua an toàn trên nền tảng không hỗ trợ (ví dụ môi trường test)
    }
  }
}
