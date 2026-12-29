import 'dart:async';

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

/// Bộ điều khiển Audio chuẩn LaziBook tích hợp 100% VieNeu-TTS v3 Nano (.onnx) độc lập thiết bị:
/// - Giọng miền Nam (Nữ: Ái Hân, Nam: Adam) & Mỹ Duyên, Đức Trí chạy trực tiếp qua ONNX Runtime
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
  AudioPlayer? _speechPlayer;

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

  SpokenSentence? get currentSentence =>
      (_queueIndex >= 0 && _queueIndex < _chapterQueue.length)
          ? _chapterQueue[_queueIndex]
          : null;

  double get currentSpeed =>
      _book == null ? _settings.defaultSpeed : _settings.speedForBook(_book!.id);

  VoiceProfile get primaryVoice => VoiceProfile.byId(_settings.primaryVoiceId);
  VoiceProfile get dialogueVoice =>
      VoiceProfile.byId(_settings.dialogueVoiceId);

  VoiceProfile get currentSpeakingVoice {
    final s = currentSentence;
    if (s != null && s.isDialogue && _settings.enableDialogueVoice) {
      return dialogueVoice;
    }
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
    _book = book;
    _chapterIndex = chapterIndex.clamp(0, book.chapters.length - 1);
    _chapterQueue = buildChapterQueue(book, _chapterIndex);
    if (_chapterQueue.isEmpty) {
      _statusBanner = 'Chương này chưa có nội dung chữ để đọc.';
      notifyListeners();
      return;
    }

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

  Future<void> _speakCurrentSentence() async {
    final token = ++_playbackToken;
    _wordTicker?.cancel();
    await _stopRawEngines();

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

    // 1. ƯU TIÊN CAO NHẤT: VieNeu-TTS v3 Nano `.onnx` 100% trên thiết bị (Thục Đoan, Ái Hân, Adam... độc lập thiết bị!)
    if (voice.engine == VoiceEngineType.onnxOffline && _enablePlatformPlugins) {
      _isSynthesizing = true;
      notifyListeners();
      final b64Wav = await VieNeuOnnxBridge.synthesizeBase64Wav(
        text: spokenText,
        voiceKey: voice.onnxVoiceKey ?? 'thuc_doan',
        speed: speed,
      );
      if (token != _playbackToken || !_isPlaying) return;
      _isSynthesizing = false;
      _onnxProgress = VieNeuOnnxBridge.getStatus();

      if (b64Wav.isNotEmpty) {
        _statusBanner = null;
        notifyListeners();
        _startFallbackWordTicker(sentence.text, speed, token, autoComplete: false);
        final played = await VieNeuOnnxBridge.playBase64Wav(b64Wav);
        if (token == _playbackToken && _isPlaying && played) {
          _onCurrentSentenceCompleted(token);
        }
        return;
      } else if (_onnxProgress.status == 'error') {
        _statusBanner = _onnxProgress.message;
        notifyListeners();
      }
    }

    // 2. VieNeu-TTS Server 48kHz (nếu người dùng chọn chế độ Server cục bộ)
    if (voice.engine == VoiceEngineType.vieNeuServer && _enablePlatformPlugins) {
      _isSynthesizing = true;
      notifyListeners();
      final wavBytes = await _vieNeuClient.synthesize(
        baseUrl: _settings.vieNeuServerUrl,
        text: spokenText,
        voiceKey: voice.serverVoiceKey ?? 'minh_triet',
        speed: speed,
      );
      if (token != _playbackToken || !_isPlaying) return;
      _isSynthesizing = false;

      if (wavBytes != null) {
        _statusBanner = null;
        notifyListeners();
        await _playWavBytesWithWordSync(wavBytes, sentence.text, speed, token);
        return;
      } else if (voice.onnxVoiceKey != null) {
        // Nếu server chưa bật -> tự động dùng VieNeu ONNX trực tiếp trên thiết bị!
        _isSynthesizing = true;
        notifyListeners();
        final b64Wav = await VieNeuOnnxBridge.synthesizeBase64Wav(
          text: spokenText,
          voiceKey: voice.onnxVoiceKey!,
          speed: speed,
        );
        if (token != _playbackToken || !_isPlaying) return;
        _isSynthesizing = false;
        if (b64Wav.isNotEmpty) {
          _statusBanner = null;
          notifyListeners();
          _startFallbackWordTicker(sentence.text, speed, token, autoComplete: false);
          final played = await VieNeuOnnxBridge.playBase64Wav(b64Wav);
          if (token == _playbackToken && _isPlaying && played) {
            _onCurrentSentenceCompleted(token);
          }
          return;
        }
      }
    }

    // 3. Giọng dự phòng hệ điều hành (flutter_tts)
    if (_flutterTts != null && _enablePlatformPlugins) {
      try {
        await _flutterTts!.setLanguage(voice.locale);
        await _flutterTts!.setPitch(voice.pitch);
        await _flutterTts!.setSpeechRate((speed * 0.5).clamp(0.25, 1.0));
        final result = await _flutterTts!.speak(spokenText);
        if (result == 1) {
          _startFallbackWordTicker(sentence.text, speed, token, autoComplete: false);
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
    int token,
  ) async {
    try {
      final player = _speechPlayer ??= AudioPlayer(playerId: 'lazibook_speech');
      await player.setReleaseMode(ReleaseMode.stop);
      _startFallbackWordTicker(sentenceText, speed, token, autoComplete: false);

      StreamSubscription<void>? completeSub;
      completeSub = player.onPlayerComplete.listen((_) {
        completeSub?.cancel();
        if (token == _playbackToken && _isPlaying) {
          _onCurrentSentenceCompleted(token);
        }
      });

      await player.play(BytesSource(wavBytes, mimeType: 'audio/wav'));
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
        Duration(milliseconds: _settings.paragraphPauseMs),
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

    await Future<void>.delayed(Duration(milliseconds: pauseMs));
    if (token != _playbackToken || !_isPlaying) return;

    _queueIndex++;
    await _speakCurrentSentence();
  }

  Future<void> _stopRawEngines() async {
    if (_enablePlatformPlugins) {
      VieNeuOnnxBridge.stopPlayback();
    }
    try {
      await _flutterTts?.stop();
    } catch (_) {}
    try {
      await _speechPlayer?.stop();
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
    if (_book != null) {
      final updatedMap = Map<String, double>.from(_settings.perBookSpeeds)
        ..[_book!.id] = clamped;
      await updateSettings(
        _settings.copyWith(perBookSpeeds: updatedMap, defaultSpeed: clamped),
      );
    } else {
      await updateSettings(_settings.copyWith(defaultSpeed: clamped));
    }
    if (_isPlaying) {
      await _speakCurrentSentence();
    }
  }

  Future<void> selectPrimaryVoice(String voiceId) async {
    await updateSettings(_settings.copyWith(primaryVoiceId: voiceId));
    if (_isPlaying) {
      await _speakCurrentSentence();
    }
  }

  Future<void> selectDialogueVoice(String voiceId) async {
    await updateSettings(_settings.copyWith(dialogueVoiceId: voiceId));
  }

  Future<void> toggleDialogueVoice(bool enabled) async {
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
        'Xin chào, đây là giọng đọc miền Nam của ứng dụng Sách Hội Thánh. Chúc bạn giờ đọc sách thật bình an.';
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
        final player = _speechPlayer ??= AudioPlayer(playerId: 'lazibook_speech');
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
    _wordTicker?.cancel();
    _sleepTicker?.cancel();
    _listeningStatsTicker?.cancel();
    _ambientService.dispose();
    _speechPlayer?.dispose();
    super.dispose();
  }
}
