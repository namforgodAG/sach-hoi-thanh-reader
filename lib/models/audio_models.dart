import 'package:church_reading_app/core/constants/app_constants.dart';

enum VoiceEngineType {
  vieNeuServer,
  deviceOffline,
  onnxOffline,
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

  String get badge => isTurbo ? 'Turbo 48kHz' : 'Offline';

  static const List<VoiceProfile> catalog = [
    // 4 giọng miền Nam chuẩn VieNeu-TTS theo AGENTS.md
    VoiceProfile(
      id: 'vieneu_minh_triet',
      name: 'Minh Triết',
      gender: 'Nam',
      region: VoiceRegion.southVn,
      engine: VoiceEngineType.vieNeuServer,
      description: 'Giọng nam miền Nam trầm ấm, truyền cảm như sách nói phòng thu',
      isTurbo: true,
      pitch: 0.94,
      serverVoiceKey: 'minh_triet',
    ),
    VoiceProfile(
      id: 'vieneu_thai_son',
      name: 'Thái Sơn',
      gender: 'Nam',
      region: VoiceRegion.southVn,
      engine: VoiceEngineType.vieNeuServer,
      description: 'Giọng nam Sài Gòn mạch lạc, dõng dạc, phù hợp sách giải nghĩa',
      isTurbo: true,
      pitch: 0.98,
      serverVoiceKey: 'thai_son',
    ),
    VoiceProfile(
      id: 'vieneu_my_duyen',
      name: 'Mỹ Duyên',
      gender: 'Nữ',
      region: VoiceRegion.southVn,
      engine: VoiceEngineType.vieNeuServer,
      description: 'Giọng nữ miền Nam nhẹ nhàng, sâu lắng cho giờ tĩnh nguyện',
      isTurbo: true,
      pitch: 1.05,
      serverVoiceKey: 'my_duyen',
    ),
    VoiceProfile(
      id: 'vieneu_thuc_doan',
      name: 'Thục Đoan',
      gender: 'Nữ',
      region: VoiceRegion.southVn,
      engine: VoiceEngineType.vieNeuServer,
      description: 'Giọng nữ Sài Gòn trong trẻo, tự nhiên, đọc lời thoại rất cuốn',
      isTurbo: true,
      pitch: 1.08,
      serverVoiceKey: 'thuc_doan',
    ),
    // Các giọng chạy offline ngay trên thiết bị (kiểu LaziBook không cần mạng)
    VoiceProfile(
      id: 'device_south_female',
      name: 'Lan Anh (Trên máy)',
      gender: 'Nữ',
      region: VoiceRegion.southVn,
      engine: VoiceEngineType.deviceOffline,
      description: 'Giọng nữ tiếng Việt chạy trực tiếp trên thiết bị, 100% ngoại tuyến',
      pitch: 1.04,
    ),
    VoiceProfile(
      id: 'device_south_male',
      name: 'Hoàng Nam (Trên máy)',
      gender: 'Nam',
      region: VoiceRegion.southVn,
      engine: VoiceEngineType.deviceOffline,
      description: 'Giọng nam trầm tiếng Việt ngoại tuyến, phản hồi tức thì',
      pitch: 0.88,
    ),
    VoiceProfile(
      id: 'device_north_female',
      name: 'Hà My (Trên máy)',
      gender: 'Nữ',
      region: VoiceRegion.northVn,
      engine: VoiceEngineType.deviceOffline,
      description: 'Giọng nữ miền Bắc chuẩn phát âm, chạy ngay không cần mạng',
      pitch: 1.06,
    ),
    VoiceProfile(
      id: 'device_central_male',
      name: 'Quốc Bảo (Trên máy)',
      gender: 'Nam',
      region: VoiceRegion.centralVn,
      engine: VoiceEngineType.deviceOffline,
      description: 'Giọng nam nhẹ, nhịp đọc thong thả thích hợp nghe trước khi ngủ',
      pitch: 0.92,
    ),
  ];

  static VoiceProfile byId(String id) => catalog.firstWhere(
        (v) => v.id == id,
        orElse: () => catalog.firstWhere(
          (v) => v.engine == VoiceEngineType.deviceOffline,
        ),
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
    this.primaryVoiceId = 'device_south_female',
    this.enableDialogueVoice = true,
    this.dialogueVoiceId = 'device_south_male',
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
      primaryVoiceId: json['primaryVoiceId'] as String? ?? 'device_south_female',
      enableDialogueVoice: json['enableDialogueVoice'] as bool? ?? true,
      dialogueVoiceId: json['dialogueVoiceId'] as String? ?? 'device_south_male',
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
