import 'package:church_reading_app/core/constants/app_constants.dart';

enum VoiceEngineType {
  onnxOffline,
  vieNeuServer,
  deviceOffline,
}

enum VoiceRegion {
  southVn,
  northVn,
  centralVn,
}

extension VoiceRegionX on VoiceRegion {
  String get label {
    switch (this) {
      case VoiceRegion.southVn:
        return 'Miền Nam (Sài Gòn)';
      case VoiceRegion.northVn:
        return 'Miền Bắc (Hà Nội)';
      case VoiceRegion.centralVn:
        return 'Miền Trung (Huế)';
    }
  }
}

class VoiceProfile {
  const VoiceProfile({
    required this.id,
    required this.name,
    required this.gender,
    required this.region,
    required this.engine,
    required this.description,
    this.isTurbo = false,
    this.pitch = 1.0,
    this.locale = 'vi-VN',
    this.serverVoiceKey,
    this.onnxVoiceKey,
  });

  final String id;
  final String name;
  final String gender; // 'Nam' | 'Nữ'
  final VoiceRegion region;
  final VoiceEngineType engine;
  final String description;
  final bool isTurbo;
  final double pitch;
  final String locale;
  final String? serverVoiceKey;
  final String? onnxVoiceKey;

  String get badge {
    switch (engine) {
      case VoiceEngineType.onnxOffline:
        return 'VieNeu ONNX';
      case VoiceEngineType.vieNeuServer:
        return 'Server 48kHz';
      case VoiceEngineType.deviceOffline:
        return 'Dự phòng máy';
    }
  }

  static const List<VoiceProfile> catalog = [
    // 1. Giọng VieNeu-TTS v3 Nano (.onnx) — chạy 100% trực tiếp trên máy, KHÔNG lệ thuộc thiết bị
    VoiceProfile(
      id: 'vieneu_onnx_thuc_doan',
      name: 'Thục Đoan (Nữ Miền Nam)',
      gender: 'Nữ',
      region: VoiceRegion.southVn,
      engine: VoiceEngineType.onnxOffline,
      description: 'Giọng nữ miền Nam kể chuyện VieNeu-TTS .onnx cài trực tiếp vào máy (100% độc lập thiết bị)',
      isTurbo: true,
      onnxVoiceKey: 'thuc_doan',
    ),
    VoiceProfile(
      id: 'vieneu_onnx_ai_han',
      name: 'Ái Hân (Nữ Miền Nam)',
      gender: 'Nữ',
      region: VoiceRegion.southVn,
      engine: VoiceEngineType.onnxOffline,
      description: 'Giọng nữ miền Nam VieNeu-TTS .onnx tự nhiên, độc lập thiết bị',
      isTurbo: true,
      onnxVoiceKey: 'ai_han',
    ),
    VoiceProfile(
      id: 'vieneu_onnx_adam',
      name: 'Adam (Nam Miền Nam)',
      gender: 'Nam',
      region: VoiceRegion.southVn,
      engine: VoiceEngineType.onnxOffline,
      description: 'Giọng nam miền Nam VieNeu-TTS .onnx trầm ấm, độc lập thiết bị',
      isTurbo: true,
      onnxVoiceKey: 'adam',
    ),
    VoiceProfile(
      id: 'vieneu_onnx_my_duyen',
      name: 'Mỹ Duyên (Đọc truyện)',
      gender: 'Nữ',
      region: VoiceRegion.southVn,
      engine: VoiceEngineType.onnxOffline,
      description: 'Giọng nữ kể chuyện VieNeu-TTS .onnx truyền cảm, dịu nhẹ',
      isTurbo: true,
      onnxVoiceKey: 'my_duyen',
    ),
    VoiceProfile(
      id: 'vieneu_onnx_duc_tri',
      name: 'Đức Trí (Đọc truyện)',
      gender: 'Nam',
      region: VoiceRegion.southVn,
      engine: VoiceEngineType.onnxOffline,
      description: 'Giọng nam đọc sách VieNeu-TTS .onnx rõ chữ, ấm áp',
      isTurbo: true,
      onnxVoiceKey: 'duc_tri',
    ),

    // 2. Giọng VieNeu-TTS Server 48kHz (tùy chọn khi kết nối máy tính LAN)
    VoiceProfile(
      id: 'vieneu_minh_triet',
      name: 'Minh Triết',
      gender: 'Nam',
      region: VoiceRegion.southVn,
      engine: VoiceEngineType.vieNeuServer,
      description: 'Giọng nam miền Nam 48kHz qua server VieNeu-TTS cục bộ',
      isTurbo: true,
      pitch: 0.94,
      serverVoiceKey: 'minh_triet',
      onnxVoiceKey: 'adam',
    ),
    VoiceProfile(
      id: 'vieneu_thai_son',
      name: 'Thái Sơn',
      gender: 'Nam',
      region: VoiceRegion.southVn,
      engine: VoiceEngineType.vieNeuServer,
      description: 'Giọng nam Sài Gòn mạch lạc qua server VieNeu-TTS cục bộ',
      isTurbo: true,
      pitch: 0.98,
      serverVoiceKey: 'thai_son',
      onnxVoiceKey: 'duc_tri',
    ),
    VoiceProfile(
      id: 'vieneu_thuc_doan',
      name: 'Thục Đoan (Server 48kHz)',
      gender: 'Nữ',
      region: VoiceRegion.southVn,
      engine: VoiceEngineType.vieNeuServer,
      description: 'Giọng nữ Sài Gòn 48kHz qua server VieNeu-TTS cục bộ (tự dùng bản ONNX trên máy khi ngoại tuyến)',
      isTurbo: true,
      pitch: 1.0,
      serverVoiceKey: 'thuc_doan',
      onnxVoiceKey: 'thuc_doan',
    ),

    // 3. Giọng dự phòng của hệ điều hành (chỉ dùng khi người dùng tự chọn)
    VoiceProfile(
      id: 'device_south_female',
      name: 'Giọng máy (Nữ)',
      gender: 'Nữ',
      region: VoiceRegion.southVn,
      engine: VoiceEngineType.deviceOffline,
      description: 'Giọng dự phòng có sẵn trên hệ điều hành',
      pitch: 1.04,
    ),
    VoiceProfile(
      id: 'device_south_male',
      name: 'Giọng máy (Nam)',
      gender: 'Nam',
      region: VoiceRegion.southVn,
      engine: VoiceEngineType.deviceOffline,
      description: 'Giọng nam dự phòng có sẵn trên hệ điều hành',
      pitch: 0.88,
    ),
  ];

  static VoiceProfile byId(String id) => catalog.firstWhere(
        (v) => v.id == id,
        orElse: () => catalog.first,
      );
}

/// Kho âm thanh nền thư giãn giống LaziBook (mưa, suối chảy, lửa trại, đêm tĩnh, nhạc nhẹ).
enum AmbientSoundType {
  none,
  gentleRain,
  mountainStream,
  warmCampfire,
  quietNight,
  softPianoPad,
}

extension AmbientSoundTypeX on AmbientSoundType {
  String get label {
    switch (this) {
      case AmbientSoundType.none:
        return 'Tắt âm nền';
      case AmbientSoundType.gentleRain:
        return 'Mưa nhẹ';
      case AmbientSoundType.mountainStream:
        return 'Suối chảy';
      case AmbientSoundType.warmCampfire:
        return 'Lửa trại';
      case AmbientSoundType.quietNight:
        return 'Đêm tĩnh lặng';
      case AmbientSoundType.softPianoPad:
        return 'Nhạc thiền dịu';
    }
  }

  String get subtitle {
    switch (this) {
      case AmbientSoundType.none:
        return 'Chỉ nghe giọng đọc thuần khiết';
      case AmbientSoundType.gentleRain:
        return 'Tiếng mưa rơi êm dịu trên mái hiên';
      case AmbientSoundType.mountainStream:
        return 'Dòng nước suối trong veo chảy nhẹ';
      case AmbientSoundType.warmCampfire:
        return 'Tiếng củi ấm áp, tĩnh tại ban đêm';
      case AmbientSoundType.quietNight:
        return 'Gió đêm nhẹ nhàng, sâu lắng';
      case AmbientSoundType.softPianoPad:
        return 'Hợp âm ấm áp cho giờ suy ngẫm';
    }
  }
}

class AudioSettings {
  const AudioSettings({
    this.primaryVoiceId = 'vieneu_onnx_thuc_doan',
    this.enableDialogueVoice = true,
    this.dialogueVoiceId = 'vieneu_onnx_adam',
    this.defaultSpeed = AppConstants.defaultAudioSpeed,
    this.perBookSpeeds = const {},
    this.sentencePauseMs = 260,
    this.paragraphPauseMs = 550,
    this.ambientSound = AmbientSoundType.none,
    this.ambientVolume = 0.28,
    this.chapterTransitionChime = true,
    this.autoTurnPage = true,
    this.vieNeuServerUrl = AppConstants.defaultVieNeuServerUrl,
  });

  final String primaryVoiceId;
  final bool enableDialogueVoice;
  final String dialogueVoiceId;
  final double defaultSpeed;
  final Map<String, double> perBookSpeeds;
  final int sentencePauseMs;
  final int paragraphPauseMs;
  final AmbientSoundType ambientSound;
  final double ambientVolume;
  final bool chapterTransitionChime;
  final bool autoTurnPage;
  final String vieNeuServerUrl;

  double speedForBook(String bookId) =>
      perBookSpeeds[bookId] ?? defaultSpeed;

  AudioSettings copyWith({
    String? primaryVoiceId,
    bool? enableDialogueVoice,
    String? dialogueVoiceId,
    double? defaultSpeed,
    Map<String, double>? perBookSpeeds,
    int? sentencePauseMs,
    int? paragraphPauseMs,
    AmbientSoundType? ambientSound,
    double? ambientVolume,
    bool? chapterTransitionChime,
    bool? autoTurnPage,
    String? vieNeuServerUrl,
  }) {
    return AudioSettings(
      primaryVoiceId: primaryVoiceId ?? this.primaryVoiceId,
      enableDialogueVoice: enableDialogueVoice ?? this.enableDialogueVoice,
      dialogueVoiceId: dialogueVoiceId ?? this.dialogueVoiceId,
      defaultSpeed: defaultSpeed ?? this.defaultSpeed,
      perBookSpeeds: perBookSpeeds ?? this.perBookSpeeds,
      sentencePauseMs: sentencePauseMs ?? this.sentencePauseMs,
      paragraphPauseMs: paragraphPauseMs ?? this.paragraphPauseMs,
      ambientSound: ambientSound ?? this.ambientSound,
      ambientVolume: ambientVolume ?? this.ambientVolume,
      chapterTransitionChime:
          chapterTransitionChime ?? this.chapterTransitionChime,
      autoTurnPage: autoTurnPage ?? this.autoTurnPage,
      vieNeuServerUrl: vieNeuServerUrl ?? this.vieNeuServerUrl,
    );
  }

  Map<String, dynamic> toJson() => {
        'primaryVoiceId': primaryVoiceId,
        'enableDialogueVoice': enableDialogueVoice,
        'dialogueVoiceId': dialogueVoiceId,
        'defaultSpeed': defaultSpeed,
        'perBookSpeeds': perBookSpeeds,
        'sentencePauseMs': sentencePauseMs,
        'paragraphPauseMs': paragraphPauseMs,
        'ambientSound': ambientSound.name,
        'ambientVolume': ambientVolume,
        'chapterTransitionChime': chapterTransitionChime,
        'autoTurnPage': autoTurnPage,
        'vieNeuServerUrl': vieNeuServerUrl,
      };

  factory AudioSettings.fromJson(Map<String, dynamic> json) {
    final rawSpeeds = json['perBookSpeeds'] as Map<String, dynamic>? ?? const {};
    return AudioSettings(
      primaryVoiceId:
          json['primaryVoiceId'] as String? ?? 'vieneu_onnx_thuc_doan',
      enableDialogueVoice: json['enableDialogueVoice'] as bool? ?? true,
      dialogueVoiceId:
          json['dialogueVoiceId'] as String? ?? 'vieneu_onnx_adam',
      defaultSpeed: (json['defaultSpeed'] as num?)?.toDouble() ??
          AppConstants.defaultAudioSpeed,
      perBookSpeeds: rawSpeeds.map(
        (k, v) => MapEntry(k, (v as num).toDouble()),
      ),
      sentencePauseMs: json['sentencePauseMs'] as int? ?? 260,
      paragraphPauseMs: json['paragraphPauseMs'] as int? ?? 550,
      ambientSound: AmbientSoundType.values.firstWhere(
        (e) => e.name == json['ambientSound'],
        orElse: () => AmbientSoundType.none,
      ),
      ambientVolume: (json['ambientVolume'] as num?)?.toDouble() ?? 0.28,
      chapterTransitionChime: json['chapterTransitionChime'] as bool? ?? true,
      autoTurnPage: json['autoTurnPage'] as bool? ?? true,
      vieNeuServerUrl: json['vieNeuServerUrl'] as String? ??
          AppConstants.defaultVieNeuServerUrl,
    );
  }
}

class ReadingStats {
  const ReadingStats({
    this.dailyGoalMinutes = 20,
    this.todayReadSeconds = 420,
    this.todayListenSeconds = 300,
    this.streakDays = 5,
    this.lastActiveDate = '',
  });

  final int dailyGoalMinutes;
  final int todayReadSeconds;
  final int todayListenSeconds;
  final int streakDays;
  final String lastActiveDate;

  int get totalTodayMinutes =>
      ((todayReadSeconds + todayListenSeconds) / 60).round();

  double get goalProgress => dailyGoalMinutes <= 0
      ? 0
      : ((todayReadSeconds + todayListenSeconds) / (dailyGoalMinutes * 60))
          .clamp(0.0, 1.0);

  ReadingStats copyWith({
    int? dailyGoalMinutes,
    int? todayReadSeconds,
    int? todayListenSeconds,
    int? streakDays,
    String? lastActiveDate,
  }) =>
      ReadingStats(
        dailyGoalMinutes: dailyGoalMinutes ?? this.dailyGoalMinutes,
        todayReadSeconds: todayReadSeconds ?? this.todayReadSeconds,
        todayListenSeconds: todayListenSeconds ?? this.todayListenSeconds,
        streakDays: streakDays ?? this.streakDays,
        lastActiveDate: lastActiveDate ?? this.lastActiveDate,
      );

  Map<String, dynamic> toJson() => {
        'dailyGoalMinutes': dailyGoalMinutes,
        'todayReadSeconds': todayReadSeconds,
        'todayListenSeconds': todayListenSeconds,
        'streakDays': streakDays,
        'lastActiveDate': lastActiveDate,
      };

  factory ReadingStats.fromJson(Map<String, dynamic> json) => ReadingStats(
        dailyGoalMinutes: json['dailyGoalMinutes'] as int? ?? 20,
        todayReadSeconds: json['todayReadSeconds'] as int? ?? 420,
        todayListenSeconds: json['todayListenSeconds'] as int? ?? 300,
        streakDays: json['streakDays'] as int? ?? 5,
        lastActiveDate: json['lastActiveDate'] as String? ?? '',
      );
}
