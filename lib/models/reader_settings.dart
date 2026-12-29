import 'package:church_reading_app/core/constants/app_constants.dart';
import 'package:church_reading_app/core/theme/app_theme.dart';

/// Kiểu chuyển trang y hệt Apple Books: Lật trang cong (Curl), Trượt ngang (Slide), Cuộn dọc (Scroll).
enum PageTurnStyle {
  curl,
  slide,
  verticalScroll,
}

extension PageTurnStyleX on PageTurnStyle {
  String get label {
    switch (this) {
      case PageTurnStyle.curl:
        return 'Lật trang (Apple Books)';
      case PageTurnStyle.slide:
        return 'Trượt ngang';
      case PageTurnStyle.verticalScroll:
        return 'Cuộn dọc';
    }
  }

  String get shortLabel {
    switch (this) {
      case PageTurnStyle.curl:
        return 'Lật trang';
      case PageTurnStyle.slide:
        return 'Trượt';
      case PageTurnStyle.verticalScroll:
        return 'Cuộn dọc';
    }
  }
}

enum ReaderTextAlignMode {
  justify,
  left,
}

extension ReaderTextAlignModeX on ReaderTextAlignMode {
  String get label =>
      this == ReaderTextAlignMode.justify ? 'Căn đều' : 'Căn trái';
}

class ReaderSettings {
  const ReaderSettings({
    this.themePreset = ReadingThemePreset.warmPaper,
    this.fontFamily = ReaderFontFamily.serifClassic,
    this.fontSize = AppConstants.defaultFontSize,
    this.lineHeight = AppConstants.defaultLineHeight,
    this.textAlign = ReaderTextAlignMode.justify,
    this.pageTurnStyle = PageTurnStyle.curl,
    this.twoPageSpreadOnWide = true,
    this.brightnessLevel = 1.0,
    this.quietReadingMode = false,
  });

  final ReadingThemePreset themePreset;
  final ReaderFontFamily fontFamily;
  final double fontSize;
  final double lineHeight;
  final ReaderTextAlignMode textAlign;
  final PageTurnStyle pageTurnStyle;
  final bool twoPageSpreadOnWide;
  final double brightnessLevel;
  final bool quietReadingMode;

  ReaderSettings copyWith({
    ReadingThemePreset? themePreset,
    ReaderFontFamily? fontFamily,
    double? fontSize,
    double? lineHeight,
    ReaderTextAlignMode? textAlign,
    PageTurnStyle? pageTurnStyle,
    bool? twoPageSpreadOnWide,
    double? brightnessLevel,
    bool? quietReadingMode,
  }) {
    return ReaderSettings(
      themePreset: themePreset ?? this.themePreset,
      fontFamily: fontFamily ?? this.fontFamily,
      fontSize: fontSize ?? this.fontSize,
      lineHeight: lineHeight ?? this.lineHeight,
      textAlign: textAlign ?? this.textAlign,
      pageTurnStyle: pageTurnStyle ?? this.pageTurnStyle,
      twoPageSpreadOnWide: twoPageSpreadOnWide ?? this.twoPageSpreadOnWide,
      brightnessLevel: brightnessLevel ?? this.brightnessLevel,
      quietReadingMode: quietReadingMode ?? this.quietReadingMode,
    );
  }

  Map<String, dynamic> toJson() => {
        'themePreset': themePreset.name,
        'fontFamily': fontFamily.name,
        'fontSize': fontSize,
        'lineHeight': lineHeight,
        'textAlign': textAlign.name,
        'pageTurnStyle': pageTurnStyle.name,
        'twoPageSpreadOnWide': twoPageSpreadOnWide,
        'brightnessLevel': brightnessLevel,
        'quietReadingMode': quietReadingMode,
      };

  factory ReaderSettings.fromJson(Map<String, dynamic> json) => ReaderSettings(
        themePreset: ReadingThemePreset.values.firstWhere(
          (e) => e.name == json['themePreset'],
          orElse: () => ReadingThemePreset.warmPaper,
        ),
        fontFamily: ReaderFontFamily.values.firstWhere(
          (e) => e.name == json['fontFamily'],
          orElse: () => ReaderFontFamily.serifClassic,
        ),
        fontSize: (json['fontSize'] as num?)?.toDouble() ??
            AppConstants.defaultFontSize,
        lineHeight: (json['lineHeight'] as num?)?.toDouble() ??
            AppConstants.defaultLineHeight,
        textAlign: ReaderTextAlignMode.values.firstWhere(
          (e) => e.name == json['textAlign'],
          orElse: () => ReaderTextAlignMode.justify,
        ),
        pageTurnStyle: PageTurnStyle.values.firstWhere(
          (e) => e.name == json['pageTurnStyle'],
          orElse: () => PageTurnStyle.curl,
        ),
        twoPageSpreadOnWide: json['twoPageSpreadOnWide'] as bool? ?? true,
        brightnessLevel: (json['brightnessLevel'] as num?)?.toDouble() ?? 1.0,
        quietReadingMode: json['quietReadingMode'] as bool? ?? false,
      );
}
