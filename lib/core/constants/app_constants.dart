class AppConstants {
  AppConstants._();

  static const String appName = 'Thiên Thư';
  static const String appTagline = 'Sách Hội Thánh';
  static const String appSubtitle = 'Sách Hội Thánh • Đọc chuẩn Apple Books • Nghe chuẩn LaziBook';
  static const String defaultChurchName = 'Hội Thánh Tin Lành Lời Sống';
  static const String defaultVieNeuServerUrl = 'http://127.0.0.1:8123';

  static const double minFontSize = 14.0;
  static const double maxFontSize = 30.0;
  static const double defaultFontSize = 19.0;

  static const double minLineHeight = 1.35;
  static const double maxLineHeight = 2.0;
  static const double defaultLineHeight = 1.52;

  static const double minAudioSpeed = 0.5;
  static const double maxAudioSpeed = 2.0;
  static const double defaultAudioSpeed = 1.0;

  static const List<double> audioSpeedPresets = [
    0.75,
    0.9,
    1.0,
    1.15,
    1.25,
    1.5,
    1.75,
    2.0,
  ];

  static const List<int> sleepTimerMinutes = [5, 15, 30, 45, 60];

  static const List<String> defaultChurchRoles = [
    'Mục sư',
    'Chấp sự',
    'Trưởng nhóm nhỏ',
    'Thư ký nhóm',
    'Hướng dẫn thờ phượng',
    'Thành viên',
  ];
}
