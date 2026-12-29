import 'package:material_ui/material_ui.dart';

/// Các chủ đề hiển thị theo chuẩn Apple Books + 3 chế độ lõi Sáng / Sepia / Tối.
enum ReadingThemePreset {
  light,
  warmPaper,
  sepia,
  quiet,
  dark,
}

extension ReadingThemePresetX on ReadingThemePreset {
  String get label {
    switch (this) {
      case ReadingThemePreset.light:
        return 'Sáng';
      case ReadingThemePreset.warmPaper:
        return 'Giấy ấm';
      case ReadingThemePreset.sepia:
        return 'Sepia';
      case ReadingThemePreset.quiet:
        return 'Tĩnh lặng';
      case ReadingThemePreset.dark:
        return 'Tối';
    }
  }

  String get appleStyleSubtitle {
    switch (this) {
      case ReadingThemePreset.light:
        return 'Nguyên bản';
      case ReadingThemePreset.warmPaper:
        return 'Tập trung';
      case ReadingThemePreset.sepia:
        return 'Cổ điển';
      case ReadingThemePreset.quiet:
        return 'Êm dịu';
      case ReadingThemePreset.dark:
        return 'Ban đêm';
    }
  }

  bool get isDark =>
      this == ReadingThemePreset.dark || this == ReadingThemePreset.quiet;
}

/// Bảng màu tập trung đồng bộ 100% thành phần (nền, chữ, khung bìa, trích dẫn, chú thích, highlight Audio).
@immutable
class ReadingPalette {
  const ReadingPalette({
    required this.preset,
    required this.background,
    required this.surface,
    required this.elevatedSurface,
    required this.coverMat,
    required this.textPrimary,
    required this.textSecondary,
    required this.accent,
    required this.accentSoft,
    required this.divider,
    required this.blockquoteBg,
    required this.blockquoteBorder,
    required this.scriptureBg,
    required this.scriptureBorder,
    required this.audioHighlightBg,
    required this.audioWordBg,
    required this.footnoteCardBg,
    required this.spineShadow,
    required this.brightness,
  });

  final ReadingThemePreset preset;
  final Color background;
  final Color surface;
  final Color elevatedSurface;
  final Color coverMat;
  final Color textPrimary;
  final Color textSecondary;
  final Color accent;
  final Color accentSoft;
  final Color divider;
  final Color blockquoteBg;
  final Color blockquoteBorder;
  final Color scriptureBg;
  final Color scriptureBorder;
  final Color audioHighlightBg;
  final Color audioWordBg;
  final Color footnoteCardBg;
  final Color spineShadow;
  final Brightness brightness;

  static ReadingPalette fromPreset(ReadingThemePreset preset) {
    switch (preset) {
      case ReadingThemePreset.light:
        return const ReadingPalette(
          preset: ReadingThemePreset.light,
          background: Color(0xFFFFFFFF),
          surface: Color(0xFFF7F7F5),
          elevatedSurface: Color(0xFFFFFFFF),
          coverMat: Color(0xFFF2F1ED),
          textPrimary: Color(0xFF1A1A1A),
          textSecondary: Color(0xFF636366),
          accent: Color(0xFF8B5A2B),
          accentSoft: Color(0x1A8B5A2B),
          divider: Color(0xFFE5E5EA),
          blockquoteBg: Color(0xFFF6F5F0),
          blockquoteBorder: Color(0xFFB08968),
          scriptureBg: Color(0xFFF9F6EE),
          scriptureBorder: Color(0xFFD6C29F),
          audioHighlightBg: Color(0x2EFFC300),
          audioWordBg: Color(0x59FFB703),
          footnoteCardBg: Color(0xFFFCFCFA),
          spineShadow: Color(0x1A000000),
          brightness: Brightness.light,
        );
      case ReadingThemePreset.warmPaper:
        return const ReadingPalette(
          preset: ReadingThemePreset.warmPaper,
          background: Color(0xFFFAF8F3),
          surface: Color(0xFFF2EFE7),
          elevatedSurface: Color(0xFFFFFDF8),
          coverMat: Color(0xFFECE7DB),
          textPrimary: Color(0xFF231F1A),
          textSecondary: Color(0xFF6B6258),
          accent: Color(0xFF8C5319),
          accentSoft: Color(0x1A8C5319),
          divider: Color(0xFFE2D9C8),
          blockquoteBg: Color(0xFFF3EEE3),
          blockquoteBorder: Color(0xFFA67C52),
          scriptureBg: Color(0xFFF5EFE0),
          scriptureBorder: Color(0xFFCBB593),
          audioHighlightBg: Color(0x33E09F3E),
          audioWordBg: Color(0x5EE09F3E),
          footnoteCardBg: Color(0xFFFDFBF6),
          spineShadow: Color(0x1F3E2F1C),
          brightness: Brightness.light,
        );
      case ReadingThemePreset.sepia:
        return const ReadingPalette(
          preset: ReadingThemePreset.sepia,
          background: Color(0xFFF4ECD8),
          surface: Color(0xFFECE2C9),
          elevatedSurface: Color(0xFFF8F1E1),
          coverMat: Color(0xFFE5D8BA),
          textPrimary: Color(0xFF3A2E20),
          textSecondary: Color(0xFF6F5D46),
          accent: Color(0xFF7F4F24),
          accentSoft: Color(0x1F7F4F24),
          divider: Color(0xFFD8C9A8),
          blockquoteBg: Color(0xFFEBE0C6),
          blockquoteBorder: Color(0xFF9C6644),
          scriptureBg: Color(0xFFEDE3CA),
          scriptureBorder: Color(0xFFC3AE82),
          audioHighlightBg: Color(0x38C68B2C),
          audioWordBg: Color(0x66C68B2C),
          footnoteCardBg: Color(0xFFF7EFE0),
          spineShadow: Color(0x264A3720),
          brightness: Brightness.light,
        );
      case ReadingThemePreset.quiet:
        return const ReadingPalette(
          preset: ReadingThemePreset.quiet,
          background: Color(0xFF272B30),
          surface: Color(0xFF30353B),
          elevatedSurface: Color(0xFF383E46),
          coverMat: Color(0xFF1F2327),
          textPrimary: Color(0xFFDCDFE4),
          textSecondary: Color(0xFF9DA5B0),
          accent: Color(0xFFD9A66C),
          accentSoft: Color(0x26D9A66C),
          divider: Color(0xFF3E454E),
          blockquoteBg: Color(0xFF2F343A),
          blockquoteBorder: Color(0xFF9C7B56),
          scriptureBg: Color(0xFF2E3338),
          scriptureBorder: Color(0xFF56606C),
          audioHighlightBg: Color(0x38D9A66C),
          audioWordBg: Color(0x66E2B37B),
          footnoteCardBg: Color(0xFF323840),
          spineShadow: Color(0x52000000),
          brightness: Brightness.dark,
        );
      case ReadingThemePreset.dark:
        return const ReadingPalette(
          preset: ReadingThemePreset.dark,
          background: Color(0xFF141416),
          surface: Color(0xFF1E1E22),
          elevatedSurface: Color(0xFF26262B),
          coverMat: Color(0xFF1C1C20),
          textPrimary: Color(0xFFDCDCE0),
          textSecondary: Color(0xFF9898A0),
          accent: Color(0xFFE0B078),
          accentSoft: Color(0x29E0B078),
          divider: Color(0xFF2E2E34),
          blockquoteBg: Color(0xFF1D1D22),
          blockquoteBorder: Color(0xFF8F6E4B),
          scriptureBg: Color(0xFF1C1E23),
          scriptureBorder: Color(0xFF3E424D),
          audioHighlightBg: Color(0x38E0B078),
          audioWordBg: Color(0x66F0BE82),
          footnoteCardBg: Color(0xFF232328),
          spineShadow: Color(0x66000000),
          brightness: Brightness.dark,
        );
    }
  }
}

/// Các họ font chữ đọc sách tiếng Việt chuẩn mực nhúng sẵn 100% offline trong ứng dụng:
/// - Literata: chuẩn sách in Google Play Books, cực rõ dấu tiếng Việt
/// - Lora: văn học trang nhã, ấm áp
/// - Be Vietnam Pro: thiết kế riêng cho tiếng Việt, rõ nét cho cả người lớn tuổi
enum ReaderFontFamily {
  serifClassic,
  sansClean,
  bookLiterary,
  readableElderly,
}

extension ReaderFontFamilyX on ReaderFontFamily {
  String get label {
    switch (this) {
      case ReaderFontFamily.serifClassic:
        return 'Literata (Sách in)';
      case ReaderFontFamily.bookLiterary:
        return 'Lora (Văn học)';
      case ReaderFontFamily.sansClean:
        return 'Be Vietnam (Hiện đại)';
      case ReaderFontFamily.readableElderly:
        return 'Rõ nét (Cỡ lớn)';
    }
  }

  String? get fontFamilyName {
    switch (this) {
      case ReaderFontFamily.serifClassic:
        return 'Literata';
      case ReaderFontFamily.bookLiterary:
        return 'Lora';
      case ReaderFontFamily.sansClean:
      case ReaderFontFamily.readableElderly:
        return 'BeVietnamPro';
    }
  }

  List<String> get fallbackFonts {
    switch (this) {
      case ReaderFontFamily.serifClassic:
      case ReaderFontFamily.bookLiterary:
        return const [
          'Lora',
          'Literata',
          'Noto Serif',
          'Georgia',
          'serif',
        ];
      case ReaderFontFamily.sansClean:
      case ReaderFontFamily.readableElderly:
        return const [
          'BeVietnamPro',
          'SF Pro Text',
          'Noto Sans',
          'Roboto',
          'sans-serif',
        ];
    }
  }
}

class AppTheme {
  AppTheme._();

  static ThemeData buildTheme(ReadingPalette palette) {
    final isDark = palette.brightness == Brightness.dark;
    final colorScheme = ColorScheme(
      brightness: palette.brightness,
      primary: palette.accent,
      onPrimary: isDark ? const Color(0xFF1A140E) : const Color(0xFFFFFFFF),
      secondary: palette.accent,
      onSecondary: isDark ? const Color(0xFF1A140E) : const Color(0xFFFFFFFF),
      error: isDark ? const Color(0xFFFF7A70) : const Color(0xFFC62828),
      onError: const Color(0xFFFFFFFF),
      surface: palette.surface,
      onSurface: palette.textPrimary,
      surfaceContainerHighest: palette.elevatedSurface,
      outline: palette.divider,
    );

    return ThemeData(
      useMaterial3: true,
      fontFamily: 'BeVietnamPro',
      brightness: palette.brightness,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: palette.background,
      canvasColor: palette.background,
      dividerColor: palette.divider,
      appBarTheme: AppBarTheme(
        backgroundColor: palette.background,
        foregroundColor: palette.textPrimary,
        elevation: 0,
        scrolledUnderElevation: 0.5,
        centerTitle: false,
        toolbarHeight: 64,
        titleTextStyle: TextStyle(
          color: palette.textPrimary,
          fontSize: 23,
          fontWeight: FontWeight.w700,
          letterSpacing: -0.3,
        ),
        iconTheme: IconThemeData(
          color: palette.textPrimary,
          size: 25,
        ),
      ),
      cardTheme: CardThemeData(
        color: palette.elevatedSurface,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: BorderSide(color: palette.divider, width: 0.8),
        ),
      ),
      navigationBarTheme: NavigationBarThemeData(
        height: 68,
        backgroundColor: palette.surface,
        indicatorColor: palette.accentSoft,
        labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
        labelTextStyle: WidgetStateProperty.resolveWith((states) {
          final selected = states.contains(WidgetState.selected);
          return TextStyle(
            fontSize: 13.5,
            fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
            color: selected ? palette.accent : palette.textSecondary,
          );
        }),
        iconTheme: WidgetStateProperty.resolveWith((states) {
          final selected = states.contains(WidgetState.selected);
          return IconThemeData(
            size: 25,
            color: selected ? palette.accent : palette.textSecondary,
          );
        }),
      ),
      tabBarTheme: TabBarThemeData(
        labelColor: palette.accent,
        unselectedLabelColor: palette.textSecondary,
        indicatorColor: palette.accent,
        labelStyle: const TextStyle(
          fontSize: 15.5,
          fontWeight: FontWeight.w700,
        ),
        unselectedLabelStyle: const TextStyle(
          fontSize: 15,
          fontWeight: FontWeight.w500,
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: const Size(48, 46),
          textStyle: const TextStyle(
            fontSize: 15.5,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          minimumSize: const Size(48, 46),
          textStyle: const TextStyle(
            fontSize: 15.5,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          minimumSize: const Size(48, 44),
          textStyle: const TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      chipTheme: ChipThemeData(
        labelStyle: TextStyle(
          fontSize: 14,
          fontWeight: FontWeight.w600,
          color: palette.textPrimary,
        ),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      ),
      inputDecorationTheme: InputDecorationTheme(
        labelStyle: TextStyle(fontSize: 15.5, color: palette.textSecondary),
        hintStyle: TextStyle(fontSize: 15.5, color: palette.textSecondary),
      ),
      listTileTheme: ListTileThemeData(
        titleTextStyle: TextStyle(
          fontSize: 16.5,
          fontWeight: FontWeight.w600,
          color: palette.textPrimary,
        ),
        subtitleTextStyle: TextStyle(
          fontSize: 14,
          color: palette.textSecondary,
          height: 1.4,
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: palette.elevatedSurface,
        titleTextStyle: TextStyle(
          fontSize: 20,
          fontWeight: FontWeight.w700,
          color: palette.textPrimary,
        ),
        contentTextStyle: TextStyle(
          fontSize: 16,
          color: palette.textSecondary,
          height: 1.45,
        ),
      ),
      snackBarTheme: const SnackBarThemeData(
        contentTextStyle: TextStyle(fontSize: 15, height: 1.35),
      ),
      textTheme: TextTheme(
        headlineMedium: TextStyle(
          color: palette.textPrimary,
          fontSize: 28,
          fontWeight: FontWeight.w700,
          letterSpacing: -0.5,
        ),
        headlineSmall: TextStyle(
          color: palette.textPrimary,
          fontSize: 24,
          fontWeight: FontWeight.w700,
          letterSpacing: -0.3,
        ),
        titleLarge: TextStyle(
          color: palette.textPrimary,
          fontSize: 22,
          fontWeight: FontWeight.w700,
        ),
        titleMedium: TextStyle(
          color: palette.textPrimary,
          fontSize: 18,
          fontWeight: FontWeight.w600,
        ),
        titleSmall: TextStyle(
          color: palette.textPrimary,
          fontSize: 16,
          fontWeight: FontWeight.w600,
        ),
        bodyLarge: TextStyle(
          color: palette.textPrimary,
          fontSize: 17.5,
          height: 1.52,
        ),
        bodyMedium: TextStyle(
          color: palette.textSecondary,
          fontSize: 15.5,
          height: 1.48,
        ),
        bodySmall: TextStyle(
          color: palette.textSecondary,
          fontSize: 13.5,
          height: 1.42,
        ),
        labelLarge: TextStyle(
          color: palette.textPrimary,
          fontSize: 15.5,
          fontWeight: FontWeight.w600,
        ),
        labelMedium: TextStyle(
          color: palette.textSecondary,
          fontSize: 13.5,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}
