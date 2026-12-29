import 'package:flutter/foundation.dart';

/// Cầu nối siêu dữ liệu phát nền & màn hình khóa (Lock-Screen Now Playing)
/// trên Android & iOS (Phát/Tạm dừng, Tới/Lùi câu).
class NowPlayingMetadata {
  const NowPlayingMetadata({
    required this.bookTitle,
    required this.chapterTitle,
    required this.voiceName,
    required this.isPlaying,
    required this.speed,
    required this.sentenceIndex,
    required this.totalSentences,
  });

  final String bookTitle;
  final String chapterTitle;
  final String voiceName;
  final bool isPlaying;
  final double speed;
  final int sentenceIndex;
  final int totalSentences;
}

class BackgroundAudioBridge extends ChangeNotifier {
  NowPlayingMetadata? _metadata;
  NowPlayingMetadata? get metadata => _metadata;

  void updateNowPlaying(NowPlayingMetadata? next) {
    _metadata = next;
    notifyListeners();
  }
}
