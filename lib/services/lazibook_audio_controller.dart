import 'dart:async';
import 'dart:convert';

import 'package:audioplayers/audioplayers.dart';
import 'package:church_reading_app/core/utils/text_utils.dart';
import 'package:church_reading_app/models/audio_models.dart';
import 'package:church_reading_app/models/book.dart';
import 'package:church_reading_app/services/ambient_sound_service.dart';
import 'package:church_reading_app/services/background_audio_bridge.dart';
import 'package:church_reading_app/services/local_storage_service.dart';
import 'package:church_reading_app/services/vieneu_onnx_bridge.dart';
import 'package:church_reading_app/services/vieneu_tts_client.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_tts/flutter_tts.dart';

enum SleepTimerMode {
  off,
  minutes,
  endOfChapter,
}

class _PreparedAudio {
  const _PreparedAudio({
    this.base64Wav,
    this.wavBytes,
  });

  final String? base64Wav;
  final Uint8List? wavBytes;

  bool get hasOnnxWav => base64Wav != null && base64Wav!.isNotEmpty;
  bool get hasServerWav => wavBytes != null && wavBytes!.isNotEmpty;
}

/// Bộ điều khiển Audio chuẩn LaziBook tích hợp 100% VieNeu-TTS v3 Nano (.onnx) độc lập thiết bị:
/// - Giọng miền Nam (Nữ: Thục Đoan, Ái Hân; Nam: Adam, Đức Trí) chạy trực tiếp qua ONNX Runtime
/// - Bộ đệm tổng hợp trước (Lookahead Pre-Synthesis 2 câu) + Double-Buffer Audio giúp chuyển câu & chuyển đoạn liền mạch không đứt quãng
/// - Hỗ trợ tải sẵn trọn chương âm thanh offline (0% CPU AI khi phát lại, tiết kiệm pin tối đa)
/// - Tô sáng câu & từ đang đọc theo thời gian thực + Tự động lật trang theo giọng
/// - Nhấn đúp câu bất kỳ để "Nghe từ đây" + Đổi giọng riêng cho lời thoại trong ngoặc kép
/// - Trộn âm thanh nền thư giãn (Mưa, Suối, Lửa trại, Đêm tĩnh, Nhạc thiền) + Hẹn giờ ngủ
class LaziBookAudioController extends ChangeNotifier {
  LaziBookAudioController({
    required LocalStorageService storage,
    AmbientSoundService? ambientService,
    VieNeuTtsClient? vieNeuClient,
    BackgroundAudioBridge? backgroundBridge,
    this.onListeningSecondsRecorded,
    this.onActivePositionChanged,
    bool enablePlatformPlugins = true,
  })  : _storage = storage,
        _ambientService = ambientService ?? AmbientSoundService(),
        _vieNeuClient = vieNeuClient ?? VieNeuTtsClient(),
        _backgroundBridge = backgroundBridge ?? BackgroundAudioBridge(),
        _enablePlatformPlugins = enablePlatformPlugins;

  final LocalStorageService _storage;
  final AmbientSoundService _ambientService;
  final VieNeuTtsClient _vieNeuClient;
  final BackgroundAudioBridge _backgroundBridge;
  final void Function(int seconds)? onListeningSecondsRecorded;
  final void Function(Book book, int chapterIndex, int blockIndex, int sentenceIndex)?
      onActivePositionChanged;
  final bool _enablePlatformPlugins;

  FlutterTts? _flutterTts;
  AudioPlayer? _speechPlayerA;
  AudioPlayer? _speechPlayerB;
  AudioPlayer? _activeSpeechPlayer;
  AudioPlayer? _preloadedServerPlayer;
  String? _preloadedServerKey;

  // Bộ đệm vòng siêu nhẹ lưu sẵn âm thanh của 2 câu kế tiếp (kể cả sang đoạn/chương mới)
  static const int _lookaheadCount = 2;
  static const int _maxCacheEntries = 8;
  static const String _offlineChapterIndexKey = 'v1_ch_audio_index';
  final Map<String, _PreparedAudio> _audioCache = {};
  final Map<String, Future<_PreparedAudio?>> _inFlightSynth = {};
  Future<void> _synthChain = Future<void>.value();
  int _prefetchGeneration = 0;

  // Bộ đệm bền vững theo chương (tải sẵn trọn chương offline để nghe 0% CPU AI)
  final Set<String> _offlineChapterKeys = {};
  Map<String, String> _loadedOfflineChapterMap = {};
  String? _loadedOfflineChapterKey;
  bool _isDownloadingChapter = false;
  double _chapterDownloadProgress = 0.0;
  String? _chapterDownloadStatus;
  bool _cancelDownloadRequested = false;

  AudioSettings _settings = const AudioSettings();
  Book? _book;
  int _chapterIndex = 0;
  List<SpokenSentence> _chapterQueue = [];
  int _queueIndex = 0;

  bool _isPlaying = false;
  bool _isPaused = false;
  bool _isSynthesizing = false;
  String? _statusBanner;

  VieNeuOnnxProgress _onnxProgress = const VieNeuOnnxProgress(
    status: 'not_installed',
    progress: 0.0,
    message: 'Gói VieNeu-TTS ONNX (157 MB) sẵn sàng cài vào ứng dụng',
  );

  int _activeWordStart = -1;
  int _activeWordEnd = -1;

  SleepTimerMode _sleepTimerMode = SleepTimerMode.off;
  int _sleepRemainingSeconds = 0;
  Timer? _sleepTicker;
  Timer? _wordTicker;
  Timer? _listeningStatsTicker;

  int _playbackToken = 0;

  AudioSettings get settings => _settings;
  Book? get activeBook => _book;
  int get activeChapterIndex => _chapterIndex;
  List<SpokenSentence> get chapterQueue => List.unmodifiable(_chapterQueue);
  int get queueIndex => _queueIndex;
  bool get isPlaying => _isPlaying;
  bool get isPaused => _isPaused;
  bool get hasActiveSession => _book != null && _chapterQueue.isNotEmpty;
  bool get isSynthesizing => _isSynthesizing;
  String? get statusBanner => _statusBanner;
  VieNeuOnnxProgress get onnxProgress => _onnxProgress;
  int get activeWordStart => _activeWordStart;
  int get activeWordEnd => _activeWordEnd;
  SleepTimerMode get sleepTimerMode => _sleepTimerMode;
  int get sleepRemainingSeconds => _sleepRemainingSeconds;
  BackgroundAudioBridge get backgroundBridge => _backgroundBridge;
  int get cachedLookaheadCount => _audioCache.length;
  bool get isDownloadingChapter => _isDownloadingChapter;
  double get chapterDownloadProgress => _chapterDownloadProgress;
  String? get chapterDownloadStatus => _chapterDownloadStatus;
  int get cachedOfflineChapterCount => _offlineChapterKeys.length;

  SpokenSentence? get currentSentence =>
      (_queueIndex >= 0 && _queueIndex < _chapterQueue.length)
          ? _chapterQueue[_queueIndex]
          : null;

  double get currentSpeed =>
      _book == null ? _settings.defaultSpeed : _settings.speedForBook(_book!.id);

  VoiceProfile get primaryVoice => VoiceProfile.byId(_settings.primaryVoiceId);
  VoiceProfile get dialogueVoice =>
      VoiceProfile.byId(_settings.dialogueVoiceId);

  String _offlineChapterStorageKey(
    String bookId,
    int chapterIndex,
    String voiceId,
    double speed,
  ) {
    final safeBookId = bookId.replaceAll(RegExp(r'[^a-zA-Z0-9_-]'), '_');
    final safeVoiceId = voiceId.replaceAll(RegExp(r'[^a-zA-Z0-9_-]'), '_');
    final speedTag = speed.toStringAsFixed(2).replaceAll('.', '_');
    return 'v1_ch_audio_${safeBookId}_${chapterIndex}_${safeVoiceId}_$speedTag';
  }

  /// Kiểm tra chương hiện tại (theo giọng & tốc độ đang chọn cho cuốn sách) đã tải sẵn offline chưa.
  bool isChapterCachedOffline(String bookId, int chapterIndex) {
    final speed = _settings.speedForBook(bookId);
    final key = _offlineChapterStorageKey(
      bookId,
      chapterIndex,
      primaryVoice.id,
      speed,
    );
    return _offlineChapterKeys.contains(key);
  }

  VoiceProfile _voiceForSentence(SpokenSentence sentence) {
    if (sentence.isDialogue && _settings.enableDialogueVoice) {
      return dialogueVoice;
    }
    return primaryVoice;
  }

  VoiceProfile get currentSpeakingVoice {
    final s = currentSentence;
    if (s != null) return _voiceForSentence(s);
    return primaryVoice;
  }

  double get chapterAudioProgress => _chapterQueue.isEmpty
      ? 0.0
      : ((_queueIndex + 1) / _chapterQueue.length).clamp(0.0, 1.0);

  String get sleepTimerBadgeLabel {
    switch (_sleepTimerMode) {
      case SleepTimerMode.off:
        return 'Tắt';
      case SleepTimerMode.endOfChapter:
        return 'Hết chương';
      case SleepTimerMode.minutes:
        final m = (_sleepRemainingSeconds ~/ 60).toString().padLeft(2, '0');
        final s = (_sleepRemainingSeconds % 60).toString().padLeft(2, '0');
        return '$m:$s';
    }
  }

  Future<void> init() async {
    _settings = await _storage.loadAudioSettings();
    await _loadOfflineChapterIndex();
    _backgroundBridge.init(
      onRemoteAction: (action) {
        unawaited(handleRemoteAction(action));
      },
      enablePlatformChannel: _enablePlatformPlugins,
    );
    if (_enablePlatformPlugins) {
      VieNeuOnnxBridge.setProgressListener((p) {
        _onnxProgress = p;
        notifyListeners();
      });
      _onnxProgress = VieNeuOnnxBridge.getStatus();
      await _initTtsPlugin();
    }
    notifyListeners();
  }

  Future<void> _loadOfflineChapterIndex() async {
    try {
      final raw = await VieNeuOnnxBridge.readLargeString(_offlineChapterIndexKey);
      if (raw.isEmpty) return;
      final list = jsonDecode(raw) as List<dynamic>;
      _offlineChapterKeys
        ..clear()
        ..addAll(list.whereType<String>());
    } catch (_) {}
  }

  Future<void> _persistOfflineChapterIndex() async {
    try {
      await VieNeuOnnxBridge.writeLargeString(
        _offlineChapterIndexKey,
        jsonEncode(_offlineChapterKeys.toList()),
      );
    } catch (_) {}
  }

  Future<void> _ensureOfflineChapterLoaded(String bookId, int chapterIndex) async {
    final speed = _settings.speedForBook(bookId);
    final key = _offlineChapterStorageKey(
      bookId,
      chapterIndex,
      primaryVoice.id,
      speed,
    );
    if (_loadedOfflineChapterKey == key) return;
    _loadedOfflineChapterKey = key;
    _loadedOfflineChapterMap = {};
    if (!_offlineChapterKeys.contains(key)) return;
    try {
      final raw = await VieNeuOnnxBridge.readLargeString(key);
      if (raw.isEmpty) return;
      final decoded = jsonDecode(raw) as Map<String, dynamic>;
      _loadedOfflineChapterMap = decoded.map(
        (k, v) => MapEntry(k, v.toString()),
      );
    } catch (_) {
      _loadedOfflineChapterMap = {};
    }
  }

  /// Xử lý nút bấm từ Màn hình khóa, Dynamic Island, Trung tâm điều khiển & tai nghe Bluetooth.
  Future<void> handleRemoteAction(String action) async {
    switch (action) {
      case 'play':
        if (!_isPlaying && hasActiveSession) {
          await togglePlayPause();
        }
        break;
      case 'pause':
        if (_isPlaying) {
          await pause();
        }
        break;
      case 'toggle':
        await togglePlayPause();
        break;
      case 'next':
        await nextSentence();
        break;
      case 'previous':
        await previousSentence();
        break;
      case 'stop':
        await stop();
        break;
    }
  }

  /// Tải & nạp trọn gói 4 mô hình `.onnx` VieNeu-TTS v3 Nano (Nam & Nữ miền Nam) vào ứng dụng.
  Future<bool> installOnnxModels() async {
    if (!_enablePlatformPlugins) return true;
    VieNeuOnnxBridge.unlockAudio();
    _statusBanner = 'Đang cài gói VieNeu-TTS .onnx (tải 1 lần dùng mãi)...';
    notifyListeners();
    final ok = await VieNeuOnnxBridge.installAndLoadOnnx();
    _onnxProgress = VieNeuOnnxBridge.getStatus();
    if (ok) {
      _statusBanner = 'Đã sẵn sàng giọng miền Nam VieNeu ONNX 100% trên máy!';
    }
    notifyListeners();
    return ok;
  }

  Future<void> _initTtsPlugin() async {
    try {
      final tts = FlutterTts();
      _flutterTts = tts;
      await tts.setLanguage('vi-VN');
      await tts.awaitSpeakCompletion(false);
      tts.setProgressHandler((text, start, end, word) {
        if (!_isPlaying) return;
        _activeWordStart = start;
        _activeWordEnd = end;
        notifyListeners();
      });
      tts.setCompletionHandler(() {
        if (_isPlaying) {
          _onCurrentSentenceCompleted(_playbackToken);
        }
      });
      tts.setErrorHandler((msg) {
        if (_isPlaying) {
          _simulateSentencePlayback(_playbackToken);
        }
      });
    } catch (_) {
      _flutterTts = null;
    }
  }

  List<SpokenSentence> buildChapterQueue(Book book, int chapterIndex) {
    if (chapterIndex < 0 || chapterIndex >= book.chapters.length) return [];
    final chapter = book.chapters[chapterIndex];
    final queue = <SpokenSentence>[];
    for (var bIdx = 0; bIdx < chapter.blocks.length; bIdx++) {
      final block = chapter.blocks[bIdx];
      if (block.type == ContentBlockType.image ||
          block.type == ContentBlockType.divider ||
          block.text.trim().isEmpty) {
        continue;
      }
      queue.addAll(
        TextUtils.splitBlockIntoSentences(
          text: block.text,
          chapterIndex: chapterIndex,
          blockIndex: bIdx,
        ),
      );
    }
    return queue;
  }

  Future<void> playFromPosition({
    required Book book,
    required int chapterIndex,
    int blockIndex = 0,
    int sentenceIndexInBlock = 0,
  }) async {
    if (_enablePlatformPlugins) {
      VieNeuOnnxBridge.unlockAudio();
    }
    if (_book?.id != book.id) {
      _clearSynthesisCache();
    }
    _book = book;
    _chapterIndex = chapterIndex.clamp(0, book.chapters.length - 1);
    _chapterQueue = buildChapterQueue(book, _chapterIndex);
    if (_chapterQueue.isEmpty) {
      _statusBanner = 'Chương này chưa có nội dung chữ để đọc.';
      notifyListeners();
      return;
    }

    await _ensureOfflineChapterLoaded(book.id, _chapterIndex);

    var targetIdx = _chapterQueue.indexWhere(
      (s) =>
          s.blockIndex == blockIndex &&
          s.sentenceIndexInBlock >= sentenceIndexInBlock,
    );
    if (targetIdx < 0) {
      targetIdx = _chapterQueue.indexWhere((s) => s.blockIndex >= blockIndex);
    }
    _queueIndex = targetIdx < 0 ? 0 : targetIdx;

    _isPlaying = true;
    _isPaused = false;
    _statusBanner = null;
    _startListeningStatsTimer();
    await _syncAmbientSound();
    notifyListeners();
    await _speakCurrentSentence();
  }

  Future<void> togglePlayPause({Book? fallbackBook, int fallbackChapter = 0}) async {
    if (_enablePlatformPlugins) {
      VieNeuOnnxBridge.unlockAudio();
    }
    if (_isPlaying) {
      await pause();
      return;
    }
    if (_book != null && _chapterQueue.isNotEmpty) {
      _isPlaying = true;
      _isPaused = false;
      _startListeningStatsTimer();
      await _syncAmbientSound();
      notifyListeners();
      await _speakCurrentSentence();
    } else if (fallbackBook != null) {
      await playFromPosition(book: fallbackBook, chapterIndex: fallbackChapter);
    }
  }

  Future<void> pause() async {
    _playbackToken++;
    _isPlaying = false;
    _isPaused = true;
    _isSynthesizing = false;
    _wordTicker?.cancel();
    _listeningStatsTicker?.cancel();
    await _stopRawEngines();
    await _ambientService.pause();
    _updateNowPlaying();
    notifyListeners();
  }

  Future<void> stop() async {
    _playbackToken++;
    _clearSynthesisCache();
    _isPlaying = false;
    _isPaused = false;
    _isSynthesizing = false;
    _activeWordStart = -1;
    _activeWordEnd = -1;
    _wordTicker?.cancel();
    _listeningStatsTicker?.cancel();
    cancelSleepTimer();
    await _stopRawEngines();
    await _ambientService.stop();
    _backgroundBridge.updateNowPlaying(null);
    notifyListeners();
  }

  Future<void> nextSentence() async {
    if (_book == null || _chapterQueue.isEmpty) return;
    if (_queueIndex + 1 < _chapterQueue.length) {
      _queueIndex++;
      await _restartCurrentIfPlaying();
    } else {
      await nextChapter();
    }
  }

  Future<void> previousSentence() async {
    if (_book == null || _chapterQueue.isEmpty) return;
    if (_queueIndex > 0) {
      _queueIndex--;
      await _restartCurrentIfPlaying();
    } else if (_chapterIndex > 0) {
      await _jumpToChapter(_chapterIndex - 1);
    }
  }

  Future<void> nextChapter() async {
    if (_book == null) return;
    if (_chapterIndex + 1 < _book!.chapters.length) {
      if (_settings.chapterTransitionChime && _enablePlatformPlugins) {
        await _ambientService.playChapterChime();
      }
      await _jumpToChapter(_chapterIndex + 1);
    } else {
      _statusBanner = 'Bạn đã nghe hết cuốn sách này.';
      await pause();
    }
  }

  Future<void> previousChapter() async {
    if (_book == null) return;
    if (_chapterIndex > 0) {
      await _jumpToChapter(_chapterIndex - 1);
    } else {
      _queueIndex = 0;
      await _restartCurrentIfPlaying();
    }
  }

  Future<void> _jumpToChapter(int newChapterIndex) async {
    if (_book == null) return;
    _chapterIndex = newChapterIndex.clamp(0, _book!.chapters.length - 1);
    _chapterQueue = buildChapterQueue(_book!, _chapterIndex);
    _queueIndex = 0;
    await _ensureOfflineChapterLoaded(_book!.id, _chapterIndex);
    await _restartCurrentIfPlaying();
  }

  Future<void> _restartCurrentIfPlaying() async {
    _activeWordStart = -1;
    _activeWordEnd = -1;
    final sentence = currentSentence;
    if (_book != null && sentence != null) {
      onActivePositionChanged?.call(
        _book!,
        _chapterIndex,
        sentence.blockIndex,
        sentence.sentenceIndexInBlock,
      );
    }
    notifyListeners();
    if (_isPlaying) {
      await _speakCurrentSentence();
    }
  }

  String _cacheKeyFor(SpokenSentence sentence, VoiceProfile voice, double speed) {
    final bookId = _book?.id ?? '';
    return '$bookId|${sentence.id}|${voice.id}|${speed.toStringAsFixed(2)}';
  }

  void _clearSynthesisCache() {
    _prefetchGeneration++;
    _audioCache.clear();
    _inFlightSynth.clear();
    _preloadedServerPlayer = null;
    _preloadedServerKey = null;
  }

  void _evictCacheOverflow() {
    while (_audioCache.length > _maxCacheEntries) {
      _audioCache.remove(_audioCache.keys.first);
    }
  }

  Future<_PreparedAudio?> _getOrSynthesizeSentence({
    required SpokenSentence sentence,
    required VoiceProfile voice,
    required double speed,
    required int generation,
  }) {
    // Ưu tiên tuyệt đối: nếu chương này đã được tải sẵn offline -> phát ngay 0ms, 0% CPU AI!
    if (_book != null &&
        sentence.chapterIndex == _chapterIndex &&
        voice.id == primaryVoice.id &&
        (speed - currentSpeed).abs() < 0.01) {
      final offlineWav = _loadedOfflineChapterMap[sentence.id];
      if (offlineWav != null && offlineWav.isNotEmpty) {
        return Future.value(_PreparedAudio(base64Wav: offlineWav));
      }
    }

    final key = _cacheKeyFor(sentence, voice, speed);
    final cached = _audioCache[key];
    if (cached != null) return Future.value(cached);

    final existing = _inFlightSynth[key];
    if (existing != null) return existing;

    final completer = Completer<_PreparedAudio?>();
    _inFlightSynth[key] = completer.future;

    // Xếp tuần tự vào _synthChain để ONNX không tranh chấp tài nguyên,
    // nhưng luôn chạy song song với luồng phát âm thanh của câu đang đọc!
    _synthChain = _synthChain.catchError((_) {}).then((_) async {
      try {
        if (generation != _prefetchGeneration) {
          if (!completer.isCompleted) completer.complete(null);
          return;
        }
        final prepared = await _runSynthesisOnce(
          sentence: sentence,
          voice: voice,
          speed: speed,
        );
        if (prepared != null && generation == _prefetchGeneration) {
          _audioCache[key] = prepared;
          _evictCacheOverflow();
        }
        if (!completer.isCompleted) completer.complete(prepared);
      } catch (_) {
        if (!completer.isCompleted) completer.complete(null);
      } finally {
        _inFlightSynth.remove(key);
      }
    });

    return completer.future;
  }

  Future<_PreparedAudio?> _runSynthesisOnce({
    required SpokenSentence sentence,
    required VoiceProfile voice,
    required double speed,
  }) async {
    if (!_enablePlatformPlugins) return null;
    final spokenText = TextUtils.normalizeForTts(sentence.text);
    if (spokenText.isEmpty) return null;

    if (voice.engine == VoiceEngineType.onnxOffline) {
      final b64Wav = await VieNeuOnnxBridge.synthesizeBase64Wav(
        text: spokenText,
        voiceKey: voice.onnxVoiceKey ?? 'thuc_doan',
        speed: speed,
      );
      _onnxProgress = VieNeuOnnxBridge.getStatus();
      if (b64Wav.isNotEmpty) {
        return _PreparedAudio(base64Wav: b64Wav);
      }
      return null;
    }

    if (voice.engine == VoiceEngineType.vieNeuServer) {
      final wavBytes = await _vieNeuClient.synthesize(
        baseUrl: _settings.vieNeuServerUrl,
        text: spokenText,
        voiceKey: voice.serverVoiceKey ?? 'minh_triet',
        speed: speed,
      );
      if (wavBytes != null && wavBytes.isNotEmpty) {
        return _PreparedAudio(wavBytes: wavBytes);
      }
      if (voice.onnxVoiceKey != null) {
        final b64Wav = await VieNeuOnnxBridge.synthesizeBase64Wav(
          text: spokenText,
          voiceKey: voice.onnxVoiceKey!,
          speed: speed,
        );
        _onnxProgress = VieNeuOnnxBridge.getStatus();
        if (b64Wav.isNotEmpty) {
          return _PreparedAudio(base64Wav: b64Wav);
        }
      }
    }

    return null;
  }

  /// Tổng hợp trước 2 câu kế tiếp (vượt cả ranh giới đoạn văn & sang câu đầu chương sau)
  /// ngay trong lúc câu hiện tại đang phát để chuyển câu/đoạn liền mạch 0ms chờ.
  void _scheduleLookaheadPrefetch(int token) {
    if (!_enablePlatformPlugins || !_isPlaying || _book == null) return;
    final generation = _prefetchGeneration;
    final speed = currentSpeed;
    final upcoming = <SpokenSentence>[];

    for (var offset = 1; offset <= _lookaheadCount; offset++) {
      final idx = _queueIndex + offset;
      if (idx < _chapterQueue.length) {
        upcoming.add(_chapterQueue[idx]);
      } else if (offset == 1 && _chapterIndex + 1 < _book!.chapters.length) {
        // Sắp hết chương -> tổng hợp trước câu mở đầu chương tiếp theo
        final nextQueue = buildChapterQueue(_book!, _chapterIndex + 1);
        if (nextQueue.isNotEmpty) {
          upcoming.add(nextQueue.first);
        }
      }
    }

    for (var i = 0; i < upcoming.length; i++) {
      final nextItem = upcoming[i];
      final nextVoice = _voiceForSentence(nextItem);
      if (nextVoice.engine == VoiceEngineType.deviceOffline) continue;
      final isImmediateNext = i == 0;
      unawaited(
        _getOrSynthesizeSentence(
          sentence: nextItem,
          voice: nextVoice,
          speed: speed,
          generation: generation,
        ).then((prepared) {
          if (prepared == null ||
              token != _playbackToken ||
              !_isPlaying ||
              generation != _prefetchGeneration) {
            return;
          }
          if (isImmediateNext) {
            if (prepared.hasOnnxWav) {
              unawaited(VieNeuOnnxBridge.preloadBase64Wav(prepared.base64Wav!));
            } else if (prepared.hasServerWav) {
              final nextKey = _cacheKeyFor(nextItem, nextVoice, speed);
              unawaited(_preloadServerWavBytes(prepared.wavBytes!, nextKey));
            }
          }
        }),
      );
    }
  }

  AudioPlayer _getSpeechPlayerA() =>
      _speechPlayerA ??= AudioPlayer(playerId: 'lazibook_speech_a');

  AudioPlayer _getSpeechPlayerB() =>
      _speechPlayerB ??= AudioPlayer(playerId: 'lazibook_speech_b');

  AudioPlayer _pickStandbySpeechPlayer() {
    final a = _getSpeechPlayerA();
    final b = _getSpeechPlayerB();
    return identical(_activeSpeechPlayer, a) ? b : a;
  }

  Future<void> _preloadServerWavBytes(Uint8List wavBytes, String key) async {
    if (_preloadedServerKey == key && _preloadedServerPlayer != null) return;
    try {
      final standby = _pickStandbySpeechPlayer();
      await standby.setReleaseMode(ReleaseMode.stop);
      await standby.setSource(BytesSource(wavBytes, mimeType: 'audio/wav'));
      _preloadedServerPlayer = standby;
      _preloadedServerKey = key;
    } catch (_) {
      _preloadedServerPlayer = null;
      _preloadedServerKey = null;
    }
  }

  Future<void> _speakCurrentSentence({
    bool interruptPrevious = true,
    int desiredLeadPauseMs = 0,
  }) async {
    final token = ++_playbackToken;
    _wordTicker?.cancel();
    if (interruptPrevious) {
      await _stopRawEngines();
    }

    final sentence = currentSentence;
    if (_book == null || sentence == null) {
      await pause();
      return;
    }

    _activeWordStart = 0;
    _activeWordEnd = 0;
    onActivePositionChanged?.call(
      _book!,
      _chapterIndex,
      sentence.blockIndex,
      sentence.sentenceIndexInBlock,
    );
    _updateNowPlaying();
    notifyListeners();

    final voice = currentSpeakingVoice;
    final spokenText = TextUtils.normalizeForTts(sentence.text);
    final speed = currentSpeed;

    if (spokenText.isEmpty) {
      _onCurrentSentenceCompleted(token);
      return;
    }

    // 1 & 2. VieNeu-TTS ONNX (.onnx) trên thiết bị hoặc VieNeu-TTS Server 48kHz
    // Có bộ đệm tổng hợp trước (Lookahead) để chuyển câu/đoạn gần như 0ms chờ!
    if ((voice.engine == VoiceEngineType.onnxOffline ||
            voice.engine == VoiceEngineType.vieNeuServer) &&
        _enablePlatformPlugins) {
      final key = _cacheKeyFor(sentence, voice, speed);
      final cachedHit = _audioCache.remove(key);
      final sw = Stopwatch()..start();

      _PreparedAudio? prepared = cachedHit;
      if (prepared == null) {
        _isSynthesizing = true;
        notifyListeners();
        prepared = await _getOrSynthesizeSentence(
          sentence: sentence,
          voice: voice,
          speed: speed,
          generation: _prefetchGeneration,
        );
        // Xóa khỏi cache vì chuẩn bị phát ngay, giữ RAM nhẹ
        _audioCache.remove(key);
      }

      if (token != _playbackToken || !_isPlaying) return;
      _isSynthesizing = false;
      _onnxProgress = VieNeuOnnxBridge.getStatus();

      if (prepared != null && (prepared.hasOnnxWav || prepared.hasServerWav)) {
        // Kích hoạt tổng hợp trước 2 câu tiếp theo NGAY TRƯỚC KHI phát câu hiện tại
        _scheduleLookaheadPrefetch(token);

        // Chỉ nghỉ đúng phần nhịp thở còn lại (nếu đã phải chờ tổng hợp thì phát ngay!)
        final remainingPause = desiredLeadPauseMs - sw.elapsedMilliseconds;
        if (remainingPause > 15) {
          await Future<void>.delayed(Duration(milliseconds: remainingPause));
          if (token != _playbackToken || !_isPlaying) return;
        }

        _statusBanner = null;
        notifyListeners();

        if (prepared.hasOnnxWav) {
          _startFallbackWordTicker(
            sentence.text,
            speed,
            token,
            autoComplete: false,
          );
          final played =
              await VieNeuOnnxBridge.playBase64Wav(prepared.base64Wav!);
          if (token == _playbackToken && _isPlaying && played) {
            _onCurrentSentenceCompleted(token);
          }
          return;
        }

        if (prepared.hasServerWav) {
          await _playWavBytesWithWordSync(
            prepared.wavBytes!,
            sentence.text,
            speed,
            token,
            cacheKey: key,
          );
          return;
        }
      } else if (_onnxProgress.status == 'error') {
        _statusBanner = _onnxProgress.message;
        notifyListeners();
      }
    }

    // 3. Giọng dự phòng hệ điều hành (flutter_tts)
    if (_flutterTts != null && _enablePlatformPlugins) {
      if (desiredLeadPauseMs > 15) {
        await Future<void>.delayed(Duration(milliseconds: desiredLeadPauseMs));
        if (token != _playbackToken || !_isPlaying) return;
      }
      try {
        await _flutterTts!.setLanguage(voice.locale);
        await _flutterTts!.setPitch(voice.pitch);
        await _flutterTts!.setSpeechRate((speed * 0.5).clamp(0.25, 1.0));
        final result = await _flutterTts!.speak(spokenText);
        if (result == 1) {
          _startFallbackWordTicker(
            sentence.text,
            speed,
            token,
            autoComplete: false,
          );
          return;
        }
      } catch (_) {}
    }

    // 4. Fallback timer cho môi trường kiểm thử không có loa
    _simulateSentencePlayback(token);
  }

  Future<void> _playWavBytesWithWordSync(
    Uint8List wavBytes,
    String sentenceText,
    double speed,
    int token, {
    required String cacheKey,
  }) async {
    try {
      final usePreloaded =
          _preloadedServerPlayer != null && _preloadedServerKey == cacheKey;
      final AudioPlayer player;
      if (usePreloaded) {
        player = _preloadedServerPlayer!;
        _preloadedServerPlayer = null;
        _preloadedServerKey = null;
      } else {
        player = _pickStandbySpeechPlayer();
        await player.setReleaseMode(ReleaseMode.stop);
      }

      final prev = _activeSpeechPlayer;
      _activeSpeechPlayer = player;
      if (prev != null && !identical(prev, player)) {
        try {
          await prev.stop();
        } catch (_) {}
      }

      _startFallbackWordTicker(sentenceText, speed, token, autoComplete: false);

      StreamSubscription<void>? completeSub;
      completeSub = player.onPlayerComplete.listen((_) {
        completeSub?.cancel();
        if (token == _playbackToken && _isPlaying) {
          _onCurrentSentenceCompleted(token);
        }
      });

      if (usePreloaded) {
        await player.resume();
      } else {
        await player.play(BytesSource(wavBytes, mimeType: 'audio/wav'));
      }
    } catch (_) {
      _simulateSentencePlayback(token);
    }
  }

  void _simulateSentencePlayback(int token) {
    final sentence = currentSentence;
    if (sentence == null) return;
    _startFallbackWordTicker(
      sentence.text,
      currentSpeed,
      token,
      autoComplete: true,
    );
  }

  void _startFallbackWordTicker(
    String text,
    double speed,
    int token, {
    required bool autoComplete,
  }) {
    _wordTicker?.cancel();
    final wordMatches = RegExp(r'\S+').allMatches(text).toList();
    if (wordMatches.isEmpty) {
      if (autoComplete) _onCurrentSentenceCompleted(token);
      return;
    }
    var idx = 0;
    final msPerWord = (275 / speed).round().clamp(110, 620);
    _wordTicker = Timer.periodic(Duration(milliseconds: msPerWord), (timer) {
      if (token != _playbackToken || !_isPlaying) {
        timer.cancel();
        return;
      }
      if (idx < wordMatches.length) {
        _activeWordStart = wordMatches[idx].start;
        _activeWordEnd = wordMatches[idx].end;
        idx++;
        notifyListeners();
      } else {
        timer.cancel();
        if (autoComplete) {
          _onCurrentSentenceCompleted(token);
        }
      }
    });
  }

  Future<void> _onCurrentSentenceCompleted(int token) async {
    if (token != _playbackToken || !_isPlaying) return;
    _wordTicker?.cancel();

    final prevSentence = currentSentence;
    final isEndOfChapter = _queueIndex + 1 >= _chapterQueue.length;

    if (isEndOfChapter) {
      if (_sleepTimerMode == SleepTimerMode.endOfChapter) {
        cancelSleepTimer();
        _statusBanner = 'Đã dừng theo hẹn giờ hết chương.';
        await pause();
        return;
      }
      await Future<void>.delayed(
        Duration(milliseconds: _settings.paragraphPauseMs.clamp(80, 1000)),
      );
      if (token != _playbackToken || !_isPlaying) return;
      await nextChapter();
      return;
    }

    final nextSentenceItem = _chapterQueue[_queueIndex + 1];
    final isNewParagraph = prevSentence != null &&
        nextSentenceItem.blockIndex != prevSentence.blockIndex;
    final pauseMs =
        isNewParagraph ? _settings.paragraphPauseMs : _settings.sentencePauseMs;

    _queueIndex++;
    // Chuyển câu tự nhiên: KHÔNG gọi _stopRawEngines() cưỡng bức và truyền nhịp nghỉ thích ứng
    // để nếu câu tiếp theo đã tổng hợp sẵn thì nối liền mạch không bị khựng/đứt quãng!
    await _speakCurrentSentence(
      interruptPrevious: false,
      desiredLeadPauseMs: pauseMs,
    );
  }

  Future<void> _stopRawEngines() async {
    if (_enablePlatformPlugins) {
      VieNeuOnnxBridge.stopPlayback();
    }
    _preloadedServerPlayer = null;
    _preloadedServerKey = null;
    try {
      await _flutterTts?.stop();
    } catch (_) {}
    try {
      await _speechPlayerA?.stop();
    } catch (_) {}
    try {
      await _speechPlayerB?.stop();
    } catch (_) {}
  }

  // --- Settings & LaziBook Controls ---

  Future<void> updateSettings(AudioSettings next) async {
    _settings = next;
    await _storage.saveAudioSettings(_settings);
    await _syncAmbientSound();
    _updateNowPlaying();
    notifyListeners();
  }

  Future<void> setSpeedForActiveBook(double speed) async {
    final clamped = speed.clamp(0.5, 2.0);
    _clearSynthesisCache();
    if (_book != null) {
      final updatedMap = Map<String, double>.from(_settings.perBookSpeeds)
        ..[_book!.id] = clamped;
      await updateSettings(
        _settings.copyWith(perBookSpeeds: updatedMap, defaultSpeed: clamped),
      );
      await _ensureOfflineChapterLoaded(_book!.id, _chapterIndex);
    } else {
      await updateSettings(_settings.copyWith(defaultSpeed: clamped));
    }
    if (_isPlaying) {
      await _speakCurrentSentence();
    }
  }

  Future<void> selectPrimaryVoice(String voiceId) async {
    _clearSynthesisCache();
    await updateSettings(_settings.copyWith(primaryVoiceId: voiceId));
    if (_book != null) {
      await _ensureOfflineChapterLoaded(_book!.id, _chapterIndex);
    }
    if (_isPlaying) {
      await _speakCurrentSentence();
    }
  }

  /// Tải sẵn trọn bộ âm thanh của một chương xuống bộ nhớ ngoại tuyến
  /// để khi nghe chạy 0% CPU AI, tiết kiệm pin tối đa và mượt tuyệt đối kể cả khi tắt mạng.
  Future<bool> downloadChapterAudioOffline({
    required Book book,
    required int chapterIndex,
  }) async {
    if (_isDownloadingChapter) return false;
    if (chapterIndex < 0 || chapterIndex >= book.chapters.length) return false;

    final voice = primaryVoice;
    if (voice.engine == VoiceEngineType.deviceOffline) {
      _statusBanner =
          'Giọng hệ điều hành đọc trực tiếp không cần tải sẵn. Hãy chọn giọng VieNeu .onnx để lưu trọn chương offline.';
      notifyListeners();
      return false;
    }

    final queue = buildChapterQueue(book, chapterIndex);
    if (queue.isEmpty) {
      _statusBanner = 'Chương này chưa có nội dung chữ để chuẩn bị âm thanh.';
      notifyListeners();
      return false;
    }

    final speed = _settings.speedForBook(book.id);
    final storageKey = _offlineChapterStorageKey(
      book.id,
      chapterIndex,
      voice.id,
      speed,
    );

    _isDownloadingChapter = true;
    _cancelDownloadRequested = false;
    _chapterDownloadProgress = 0.0;
    _chapterDownloadStatus =
        'Đang chuẩn bị 0/${queue.length} câu (${voice.name})...';
    notifyListeners();

    final rendered = <String, String>{};
    try {
      for (var i = 0; i < queue.length; i++) {
        if (_cancelDownloadRequested) {
          _isDownloadingChapter = false;
          _chapterDownloadStatus = 'Đã hủy tải sẵn âm thanh chương này.';
          notifyListeners();
          return false;
        }
        final sentence = queue[i];
        final prepared = await _runSynthesisOnce(
          sentence: sentence,
          voice: voice,
          speed: speed,
        );
        if (prepared != null) {
          if (prepared.hasOnnxWav) {
            rendered[sentence.id] = prepared.base64Wav!;
          } else if (prepared.hasServerWav) {
            rendered[sentence.id] = base64Encode(prepared.wavBytes!);
          }
        }
        _chapterDownloadProgress = (i + 1) / queue.length;
        _chapterDownloadStatus =
            'Đang lưu sẵn câu ${i + 1}/${queue.length} (${voice.name})...';
        notifyListeners();
      }

      if (rendered.isEmpty) {
        _isDownloadingChapter = false;
        _chapterDownloadStatus =
            'Chưa tổng hợp được âm thanh. Hãy kiểm tra gói VieNeu .onnx đã cài sẵn chưa.';
        notifyListeners();
        return false;
      }

      await VieNeuOnnxBridge.writeLargeString(
        storageKey,
        jsonEncode(rendered),
      );
      _offlineChapterKeys.add(storageKey);
      await _persistOfflineChapterIndex();

      if (_book?.id == book.id && _chapterIndex == chapterIndex) {
        _loadedOfflineChapterKey = storageKey;
        _loadedOfflineChapterMap = rendered;
      }

      _isDownloadingChapter = false;
      _chapterDownloadProgress = 1.0;
      _chapterDownloadStatus =
          'Đã lưu sẵn trọn chương (${rendered.length} câu) — Nghe offline 0% CPU AI!';
      _statusBanner = _chapterDownloadStatus;
      notifyListeners();
      return true;
    } catch (_) {
      _isDownloadingChapter = false;
      _chapterDownloadStatus = 'Không thể lưu bộ đệm chương lúc này.';
      notifyListeners();
      return false;
    }
  }

  void cancelChapterDownload() {
    if (_isDownloadingChapter) {
      _cancelDownloadRequested = true;
      notifyListeners();
    }
  }

  Future<void> clearChapterAudioOffline({
    required String bookId,
    required int chapterIndex,
  }) async {
    final speed = _settings.speedForBook(bookId);
    final key = _offlineChapterStorageKey(
      bookId,
      chapterIndex,
      primaryVoice.id,
      speed,
    );
    await VieNeuOnnxBridge.deleteLargeString(key);
    _offlineChapterKeys.remove(key);
    if (_loadedOfflineChapterKey == key) {
      _loadedOfflineChapterMap = {};
    }
    await _persistOfflineChapterIndex();
    _chapterDownloadStatus = 'Đã xóa bộ đệm âm thanh chương này.';
    notifyListeners();
  }

  Future<void> clearAllOfflineChapterAudio() async {
    final keys = _offlineChapterKeys.toList();
    for (final k in keys) {
      await VieNeuOnnxBridge.deleteLargeString(k);
    }
    _offlineChapterKeys.clear();
    _loadedOfflineChapterMap = {};
    _loadedOfflineChapterKey = null;
    await _persistOfflineChapterIndex();
    _chapterDownloadStatus = 'Đã dọn sạch toàn bộ bộ đệm chương âm thanh.';
    notifyListeners();
  }

  Future<void> selectDialogueVoice(String voiceId) async {
    _clearSynthesisCache();
    await updateSettings(_settings.copyWith(dialogueVoiceId: voiceId));
  }

  Future<void> toggleDialogueVoice(bool enabled) async {
    _clearSynthesisCache();
    await updateSettings(_settings.copyWith(enableDialogueVoice: enabled));
  }

  Future<void> setAmbientSound(AmbientSoundType type) async {
    await updateSettings(_settings.copyWith(ambientSound: type));
  }

  Future<void> setAmbientVolume(double volume) async {
    final clamped = volume.clamp(0.0, 1.0);
    await updateSettings(_settings.copyWith(ambientVolume: clamped));
    await _ambientService.setVolume(clamped);
  }

  Future<void> previewVoice(VoiceProfile voice) async {
    const sampleLine =
        'Xin chào, đây là giọng đọc miền Nam của ứng dụng Thiên Thư. Chúc bạn giờ đọc sách thật bình an.';
    if (!_enablePlatformPlugins) return;
    VieNeuOnnxBridge.unlockAudio();

    if (voice.engine == VoiceEngineType.onnxOffline ||
        voice.onnxVoiceKey != null) {
      _isSynthesizing = true;
      notifyListeners();
      final b64 = await VieNeuOnnxBridge.synthesizeBase64Wav(
        text: sampleLine,
        voiceKey: voice.onnxVoiceKey ?? 'thuc_doan',
        speed: 1.0,
      );
      _isSynthesizing = false;
      _onnxProgress = VieNeuOnnxBridge.getStatus();
      notifyListeners();
      if (b64.isNotEmpty) {
        await VieNeuOnnxBridge.playBase64Wav(b64);
        return;
      }
    }

    if (voice.engine == VoiceEngineType.vieNeuServer) {
      final wav = await _vieNeuClient.synthesize(
        baseUrl: _settings.vieNeuServerUrl,
        text: sampleLine,
        voiceKey: voice.serverVoiceKey ?? 'minh_triet',
        speed: 1.0,
      );
      if (wav != null) {
        final player = _getSpeechPlayerA();
        await player.play(BytesSource(wav, mimeType: 'audio/wav'));
        return;
      }
    }

    if (_flutterTts != null) {
      await _flutterTts!.setLanguage(voice.locale);
      await _flutterTts!.setPitch(voice.pitch);
      await _flutterTts!.setSpeechRate(0.5);
      await _flutterTts!.speak(sampleLine);
    }
  }

  Future<VieNeuHealthResult> checkVieNeuServer() {
    return _vieNeuClient.checkHealth(_settings.vieNeuServerUrl);
  }

  void setSleepTimerMinutes(int minutes) {
    _sleepTicker?.cancel();
    if (minutes <= 0) {
      cancelSleepTimer();
      return;
    }
    _sleepTimerMode = SleepTimerMode.minutes;
    _sleepRemainingSeconds = minutes * 60;
    _sleepTicker = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (_sleepRemainingSeconds <= 1) {
        timer.cancel();
        _sleepTimerMode = SleepTimerMode.off;
        _sleepRemainingSeconds = 0;
        _statusBanner = 'Hẹn giờ tắt ngủ đã kết thúc.';
        pause();
      } else {
        _sleepRemainingSeconds--;
        notifyListeners();
      }
    });
    notifyListeners();
  }

  void setSleepTimerEndOfChapter() {
    _sleepTicker?.cancel();
    _sleepTimerMode = SleepTimerMode.endOfChapter;
    _sleepRemainingSeconds = 0;
    notifyListeners();
  }

  void cancelSleepTimer() {
    _sleepTicker?.cancel();
    _sleepTimerMode = SleepTimerMode.off;
    _sleepRemainingSeconds = 0;
    notifyListeners();
  }

  Future<void> _syncAmbientSound() async {
    if (!_enablePlatformPlugins) return;
    await _ambientService.setAmbient(
      type: _settings.ambientSound,
      volume: _settings.ambientVolume,
      shouldPlay: _isPlaying,
    );
  }

  void _startListeningStatsTimer() {
    _listeningStatsTicker?.cancel();
    _listeningStatsTicker = Timer.periodic(const Duration(seconds: 15), (_) {
      if (_isPlaying) {
        onListeningSecondsRecorded?.call(15);
      }
    });
  }

  void _updateNowPlaying() {
    if (_book == null) {
      _backgroundBridge.updateNowPlaying(null);
      return;
    }
    final coverAsset = _book!.coverAssetPath;
    final artworkPath = (coverAsset != null && coverAsset.isNotEmpty)
        ? 'assets/$coverAsset'
        : 'icons/Icon-512.png';
    _backgroundBridge.updateNowPlaying(
      NowPlayingMetadata(
        bookTitle: _book!.title,
        chapterTitle: _book!.chapters[_chapterIndex].title,
        voiceName: currentSpeakingVoice.name,
        isPlaying: _isPlaying,
        speed: currentSpeed,
        sentenceIndex: _queueIndex,
        totalSentences: _chapterQueue.length,
        artworkPath: artworkPath,
      ),
    );
  }

  @override
  void dispose() {
    _cancelDownloadRequested = true;
    _clearSynthesisCache();
    _wordTicker?.cancel();
    _sleepTicker?.cancel();
    _listeningStatsTicker?.cancel();
    _ambientService.dispose();
    _speechPlayerA?.dispose();
    _speechPlayerB?.dispose();
    super.dispose();
  }
}
